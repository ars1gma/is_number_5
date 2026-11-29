import 'dart:io';

import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/repositories/learning_content_repository.dart';
import 'package:finance_assistant/core/database/repositories/learning_progress_repository.dart';
import 'package:finance_assistant/core/database/seeders/learning_content_seeder.dart';
import 'package:finance_assistant/features/learning/data/content_json.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/learning/data/learning_repositories.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Контент → ассет → база: загрузка, повторная загрузка и замена набора.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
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

  Future<CourseContent> loadPack() => const AssetLearningContentSource().load();

  int lessonCount(CourseContent course) =>
      course.modules.fold<int>(0, (sum, module) => sum + module.lessons.length);

  int questionCount(CourseContent course) => course.modules
      .expand((module) => module.lessons)
      .fold<int>(0, (sum, lesson) => sum + lesson.questions.length);

  Future<int> questionsCount() async =>
      (await db.query('questions')).length;

  test('ассет объявлен в pubspec и совпадает с файлом на диске', () async {
    final fromBundle = await loadPack();
    final fromDisk = decodeCourseContent(
      File(defaultContentAssetPath).readAsStringSync(),
    );

    expect(fromBundle.slug, fromDisk.slug);
    expect(fromBundle.title, fromDisk.title);
    expect(fromBundle.modules.length, fromDisk.modules.length);
    expect(lessonCount(fromBundle), lessonCount(fromDisk));
  });

  test('сид переносит в базу весь набор из ассета', () async {
    final course = await loadPack();
    await seeder.seed(course);

    final modules = await content.getModules();
    expect(modules.length, course.modules.length);
    expect(
      modules.map((module) => module.slug).toList(),
      course.modules.map((module) => module.slug).toList(),
    );

    final sourceLessons = course.modules.expand((module) => module.lessons);
    for (final lesson in sourceLessons) {
      final full = await content.getLesson(lesson.slug);
      expect(full, isNotNull, reason: lesson.slug);
      expect(full!.theory, lesson.theory);
      expect(full.completionThreshold, lesson.completionThreshold);
      expect(full.questions.length, lesson.questions.length);
      for (var i = 0; i < lesson.questions.length; i++) {
        final question = full.questions[i];
        expect(question.questionText, lesson.questions[i].questionText);
        expect(question.correctOptionIds.length, 1, reason: question.id);
        expect(question.explanation, lesson.questions[i].explanation);
      }
    }
  });

  test('повторная загрузка не создаёт дубликаты', () async {
    final course = await loadPack();
    await seeder.seed(course);
    await seeder.seed(course);
    await seeder.seedIfEmpty(course);

    expect((await db.query('courses')).length, 1);
    expect((await db.query('modules')).length, course.modules.length);
    expect((await db.query('lessons')).length, lessonCount(course));
    expect((await db.query('questions')).length, questionCount(course));
  });

  test('обновление по slug не стирает прогресс пользователя', () async {
    final course = await loadPack();
    await seeder.seed(course);
    final slug = course.modules.first.lessons.first.slug;
    await progress.recordAttempt(localUserId, slug, 90);

    final renamed = CourseContent(
      slug: course.slug,
      title: 'Обновлённый курс',
      description: course.description,
      orderIndex: course.orderIndex,
      modules: course.modules,
    );
    await seeder.seed(renamed);

    final courses = await db.query('courses');
    expect(courses.length, 1);
    expect(courses.first['title'], 'Обновлённый курс');
    expect((await db.query('lessons')).length, lessonCount(course));

    final saved = await progress.getProgress(localUserId, slug);
    expect(saved, isNotNull);
    expect(saved!.bestScore, 90);
    expect(saved.completed, isTrue);
  });

  test('урок, убранный из набора, исчезает из базы вместе с прогрессом', () async {
    final course = await loadPack();
    final module = course.modules.first;
    final removed = module.lessons[1];
    final kept = module.lessons.first;
    final removedQuestions = removed.questions.length;

    await seeder.seed(course);
    expect((await db.query('lessons')).length, lessonCount(course));
    final questionsBefore = await questionsCount();

    await progress.recordAttempt(localUserId, removed.slug, 100);
    await progress.recordAttempt(localUserId, kept.slug, 80);

    await seeder.seed(_courseWithoutLesson(course, removed.slug));

    expect(await content.getLesson(removed.slug), isNull);
    expect((await db.query('lessons')).length, lessonCount(course) - 1);
    expect(await questionsCount(), questionsBefore - removedQuestions);
    expect(await progress.getProgress(localUserId, removed.slug), isNull);

    final saved = await progress.getProgress(localUserId, kept.slug);
    expect(saved, isNotNull);
    expect(saved!.bestScore, 80);

    final slugs = (await content.getModules())
        .expand((item) => item.lessons)
        .map((lesson) => lesson.slug);
    expect(slugs, isNot(contains(removed.slug)));
  });

  test('новый урок в наборе появляется в базе, не трогая прогресс', () async {
    final course = await loadPack();
    final module = course.modules.first;
    final kept = module.lessons.first;
    await seeder.seed(course);
    await progress.recordAttempt(localUserId, kept.slug, 70);

    final extra = _extraLesson();
    await seeder.seed(_courseWithExtraLesson(course, extra));

    expect(await content.getLesson(extra.slug), isNotNull);
    expect((await db.query('lessons')).length, lessonCount(course) + 1);
    expect((await db.query('questions')).length,
        questionCount(course) + extra.questions.length);
    final saved = await progress.getProgress(localUserId, kept.slug);
    expect(saved!.bestScore, 70);
  });

  test('модуль, убранный из набора, исчезает вместе с уроками и вопросами',
      () async {
    final course = await loadPack();
    final removedModule = course.modules.last;
    final removedLessons = removedModule.lessons.map((lesson) => lesson.slug);
    final removedQuestions = removedModule.lessons
        .fold<int>(0, (sum, lesson) => sum + lesson.questions.length);

    await seeder.seed(course);
    await seeder.seed(_courseWithoutModule(course, removedModule.slug));

    expect((await db.query('modules')).length, course.modules.length - 1);
    expect((await db.query('lessons')).length,
        lessonCount(course) - removedModule.lessons.length);
    expect((await db.query('questions')).length,
        questionCount(course) - removedQuestions);

    final slugs = (await content.getModules())
        .expand((item) => item.lessons)
        .map((lesson) => lesson.slug);
    for (final slug in removedLessons) {
      expect(slugs, isNot(contains(slug)));
    }
  });

  test('replaceAll заменяет набор курсов целиком', () async {
    final course = await loadPack();
    await seeder.seed(course);
    final oldSlug = course.slug;
    final oldLesson = course.modules.first.lessons.first.slug;
    await progress.recordAttempt(localUserId, oldLesson, 100);

    final other = _otherCourse();
    await seeder.replaceAll(<CourseContent>[other]);

    expect((await db.query('courses')).length, 1);
    expect((await content.getModules()).first.slug, other.modules.first.slug);
    expect(await content.getLesson(oldLesson), isNull);
    expect(await progress.getProgress(localUserId, oldLesson), isNull);

    final newLesson = other.modules.first.lessons.first.slug;
    expect(await content.getLesson(newLesson), isNotNull);
    expect((await db.query('lessons')).length, 1);
    expect(oldSlug, isNot(other.slug));
  });

  test('схема и порог по умолчанию на месте', () async {
    final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
    expect(foreignKeys.first.values.first, 1);

    final lessonColumns = await db.rawQuery('PRAGMA table_info(lessons)');
    final threshold = lessonColumns.firstWhere(
      (row) => row['name'] == 'completion_threshold',
    );
    expect(threshold['dflt_value'], '60');
  });
}

/// Копия набора без одного модуля.
CourseContent _courseWithoutModule(CourseContent course, String moduleSlug) =>
    CourseContent(
      slug: course.slug,
      title: course.title,
      description: course.description,
      orderIndex: course.orderIndex,
      modules: course.modules
          .where((module) => module.slug != moduleSlug)
          .toList(growable: false),
    );

/// Копия набора с дополнительным уроком в первом модуле.
CourseContent _courseWithExtraLesson(
  CourseContent course,
  LessonContent extra,
) =>
    CourseContent(
      slug: course.slug,
      title: course.title,
      description: course.description,
      orderIndex: course.orderIndex,
      modules: course.modules.map((module) {
        if (module != course.modules.first) return module;
        return ModuleContent(
          slug: module.slug,
          title: module.title,
          description: module.description,
          orderIndex: module.orderIndex,
          lessons: <LessonContent>[...module.lessons, extra],
        );
      }).toList(),
    );

/// Урок, которого нет во встроенном наборе.
LessonContent _extraLesson() {
  const slug = 'lesson-extra-check';
  final first = questionId(slug, 0);
  return LessonContent(
    slug: slug,
    title: 'Добавленный урок',
    description: 'Проверка появления нового урока.',
    theory: 'Короткая теория добавленного урока.',
    orderIndex: 2,
    questions: <QuestionContent>[
      QuestionContent(
        id: first,
        questionText: 'Появился ли новый урок?',
        questionType: QuestionType.single,
        orderIndex: 0,
        explanation: 'Он появился в базе после загрузки набора.',
        options: <AnswerOption>[
          AnswerOption(
            id: optionId(first, 0),
            optionText: 'Да, появился',
            isCorrect: true,
            orderIndex: 0,
          ),
          AnswerOption(
            id: optionId(first, 1),
            optionText: 'Нет, не появился',
            isCorrect: false,
            orderIndex: 1,
          ),
          AnswerOption(
            id: optionId(first, 2),
            optionText: 'Не знаю',
            isCorrect: false,
            orderIndex: 2,
          ),
        ],
      ),
    ],
  );
}

/// Копия набора без одного урока.
CourseContent _courseWithoutLesson(CourseContent course, String lessonSlug) =>
    CourseContent(
      slug: course.slug,
      title: course.title,
      description: course.description,
      orderIndex: course.orderIndex,
      modules: course.modules.map((module) {
        final lessons =
            module.lessons.where((lesson) => lesson.slug != lessonSlug).toList();
        return ModuleContent(
          slug: module.slug,
          title: module.title,
          description: module.description,
          orderIndex: module.orderIndex,
          lessons: lessons,
        );
      }).toList(),
    );

/// Небольшой второй курс: проверяет полную замену набора.
CourseContent _otherCourse() {
  const lessonSlug = 'lesson-other-intro';
  final firstQuestionId = questionId(lessonSlug, 0);
  return CourseContent(
    slug: 'course-other',
    title: 'Другой курс',
    description: 'Набор для проверки замены контента.',
    orderIndex: 0,
    modules: <ModuleContent>[
      ModuleContent(
        slug: 'mod-other',
        title: 'Другой модуль',
        description: 'Проверка замены.',
        orderIndex: 0,
        lessons: <LessonContent>[
          LessonContent(
            slug: lessonSlug,
            title: 'Другой урок',
            description: 'Проверка замены.',
            theory: 'Короткая теория для проверки замены набора.',
            orderIndex: 0,
            questions: <QuestionContent>[
              QuestionContent(
                id: firstQuestionId,
                questionText: 'Что проверяет этот вопрос?',
                questionType: QuestionType.single,
                orderIndex: 0,
                explanation: 'Он проверяет замену набора контента.',
                options: <AnswerOption>[
                  AnswerOption(
                    id: optionId(firstQuestionId, 0),
                    optionText: 'Замену набора',
                    isCorrect: true,
                    orderIndex: 0,
                  ),
                  AnswerOption(
                    id: optionId(firstQuestionId, 1),
                    optionText: 'Что-то другое',
                    isCorrect: false,
                    orderIndex: 1,
                  ),
                  AnswerOption(
                    id: optionId(firstQuestionId, 2),
                    optionText: 'Ничего',
                    isCorrect: false,
                    orderIndex: 2,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
