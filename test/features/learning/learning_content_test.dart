import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/repositories/learning_content_repository.dart';
import 'package:finance_assistant/core/database/repositories/learning_progress_repository.dart';
import 'package:finance_assistant/core/database/seeders/learning_content_seeder.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_data.dart';
import 'package:finance_assistant/features/learning/data/learning_repositories.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase database;
  late Database db;
  late LearningContentSeeder seeder;
  late LearningContentRepository content;
  late LearningProgressRepository progress;

  setUp(() async {
    database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    db = await database.open();
    seeder = LearningContentSeeder(db);
    content = SqliteLearningContentRepository(db);
    progress = SqliteLearningProgressRepository(db);
  });

  tearDown(() async => database.close());

  int lessonCount() => learningContent.modules
      .fold<int>(0, (sum, module) => sum + module.lessons.length);

  int questionCount() => learningContent.modules
      .expand((module) => module.lessons)
      .fold<int>(0, (sum, lesson) => sum + lesson.questions.length);

  int optionCount() => learningContent.modules
      .expand((module) => module.lessons)
      .expand((lesson) => lesson.questions)
      .fold<int>(0, (sum, question) => sum + question.options.length);

  test('сид загружает курс, модули, уроки и вопросы', () async {
    await seeder.seed();

    final modules = await content.getModules();
    expect(modules.length, learningContent.modules.length);
    expect(
      modules.map((module) => module.slug).toList(),
      learningContent.modules.map((module) => module.slug).toList(),
    );

    final lessons = modules.expand((module) => module.lessons).toList();
    expect(lessons.length, lessonCount());
    final sourceLessons = learningContent.modules
        .expand((module) => module.lessons)
        .toList();
    for (final lesson in lessons) {
      expect(lesson.theory.isNotEmpty, isTrue, reason: lesson.slug);
      expect(lesson.completionThreshold, completionThreshold);

      final full = (await content.getLesson(lesson.slug))!;
      final source = sourceLessons.firstWhere((item) => item.slug == lesson.slug);
      expect(full.questions.length, source.questions.length);
      for (final question in full.questions) {
        expect(question.questionType, QuestionType.single);
        expect(question.explanation.isNotEmpty, isTrue);
        expect(question.correctOptionIds.length, 1, reason: question.id);
      }
    }
  });

  test('повторная загрузка не создаёт дубликаты', () async {
    await seeder.seed();
    await seeder.seed();
    await seeder.seedIfEmpty();

    expect((await db.query('courses')).length, 1);
    expect((await db.query('modules')).length, learningContent.modules.length);
    expect((await db.query('lessons')).length, lessonCount());
    expect((await db.query('questions')).length, questionCount());
    expect((await db.query('answer_options')).length, optionCount());
  });

  test('обновление по slug не стирает прогресс пользователя', () async {
    await seeder.seed();
    const slug = 'lesson-budget-basics';
    await progress.recordAttempt(localUserId, slug, 90);

    final updated = CourseContent(
      slug: learningContent.slug,
      title: 'Обновлённый курс',
      description: learningContent.description,
      orderIndex: learningContent.orderIndex,
      modules: learningContent.modules,
    );
    await seeder.seed(updated);
    await seeder.seedIfEmpty();

    final courses = await db.query('courses');
    expect(courses.length, 1);
    expect(courses.first['title'], 'Обновлённый курс');
    expect((await db.query('lessons')).length, lessonCount());
    expect((await db.query('questions')).length, questionCount());

    final saved = (await progress.getProgress(localUserId, slug))!;
    expect(saved.lessonSlug, slug);
    expect(saved.bestScore, 90);
    expect(saved.attemptCount, 1);
    expect(saved.completed, isTrue);
  });

  test('все уроки доступны, ключи и порог соответствуют схеме', () async {
    final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
    expect(foreignKeys.first.values.first, 1);

    await seeder.seed();
    final slugs = (await content.getModules())
        .expand((module) => module.lessons)
        .map((lesson) => lesson.slug)
        .toList();
    expect(slugs.length, lessonCount());
    for (final slug in slugs) {
      expect(await content.getLesson(slug), isNotNull, reason: slug);
    }

    final lessonColumns = await db.rawQuery('PRAGMA table_info(lessons)');
    final threshold = lessonColumns.firstWhere(
      (row) => row['name'] == 'completion_threshold',
    );
    expect(threshold['dflt_value'], '60');
  });
}
