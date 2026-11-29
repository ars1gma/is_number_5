import 'package:sqflite/sqflite.dart';

import '../../../features/learning/data/content_models.dart';
import '../../../features/learning/data/learning_repositories.dart';

/// Чтение учебного контента. Наружу уроки и модули отдаются по `slug`.
class SqliteLearningContentRepository implements LearningContentRepository {
  const SqliteLearningContentRepository(this._db);

  final Database _db;

  @override
  Future<List<ModuleContent>> getModules() async {
    final rows = await _db.query(
      'modules',
      orderBy: 'order_index ASC, id ASC',
    );
    final modules = <ModuleContent>[];
    for (final row in rows) {
      final lessonRows = await _db.query(
        'lessons',
        where: 'module_id = ?',
        whereArgs: <dynamic>[row['id']],
        orderBy: 'order_index ASC, id ASC',
      );
      modules.add(ModuleContent(
        slug: row['slug'] as String,
        title: row['title'] as String,
        description: row['description'] as String,
        orderIndex: row['order_index'] as int,
        lessons: lessonRows
            .map(LessonContent.fromDb)
            .toList(growable: false),
      ));
    }
    return modules;
  }

  @override
  Future<LessonContent?> getLesson(String lessonSlug) async {
    final rows = await _db.query(
      'lessons',
      where: 'slug = ?',
      whereArgs: <dynamic>[lessonSlug],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final lesson = LessonContent.fromDb(rows.first);
    return lesson.withQuestions(await getQuestionsByLesson(lessonSlug));
  }

  @override
  Future<List<QuestionContent>> getQuestionsByLesson(String lessonSlug) async {
    final lessonRows = await _db.query(
      'lessons',
      columns: ['id'],
      where: 'slug = ?',
      whereArgs: <dynamic>[lessonSlug],
      limit: 1,
    );
    if (lessonRows.isEmpty) return const <QuestionContent>[];
    final lessonId = lessonRows.first['id'];

    final rows = await _db.query(
      'questions',
      where: 'lesson_id = ?',
      whereArgs: <dynamic>[lessonId],
      orderBy: 'order_index ASC, id ASC',
    );
    final questions = <QuestionContent>[];
    for (final row in rows) {
      final orderIndex = row['order_index'] as int;
      final id = questionId(lessonSlug, orderIndex);
      final optionRows = await _db.query(
        'answer_options',
        where: 'question_id = ?',
        whereArgs: <dynamic>[row['id']],
        orderBy: 'order_index ASC, id ASC',
      );
      final options = optionRows
          .map(
            (optionRow) => AnswerOption.fromDb(
              optionRow,
              id: optionId(id, optionRow['order_index'] as int),
            ),
          )
          .toList(growable: false);
      questions.add(QuestionContent.fromDb(row, options, id: id));
    }
    return questions;
  }
}
