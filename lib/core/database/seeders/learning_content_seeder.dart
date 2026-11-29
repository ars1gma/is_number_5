import 'package:sqflite/sqflite.dart';

import '../../../features/learning/data/content_models.dart';
import '../../../features/learning/data/learning_content_data.dart';

/// Загружает контент из Dart-констант.
///
/// Курс, модули и уроки узнаются по `slug`; вопросы и варианты — по тексту
/// внутри родителя. Повторная загрузка не создаёт дубликаты и не трогает
/// `lesson_progress`.
class LearningContentSeeder {
  const LearningContentSeeder(this._db);

  final Database _db;

  Future<bool> isEmpty() async {
    final rows = await _db.query('courses', columns: ['id'], limit: 1);
    return rows.isEmpty;
  }

  Future<void> seedIfEmpty([CourseContent? course]) async {
    if (!await isEmpty()) return;
    await seed(course);
  }

  Future<void> seed([CourseContent? course]) async {
    final content = course ?? learningContent;
    await _db.transaction((txn) async {
      final courseId = await _upsertBySlug(
        txn,
        'courses',
        content.slug,
        <String, dynamic>{
          'title': content.title,
          'description': content.description,
          'order_index': content.orderIndex,
          'is_published': 1,
        },
      );

      for (final module in content.modules) {
        final moduleId = await _upsertBySlug(
          txn,
          'modules',
          module.slug,
          <String, dynamic>{
            'course_id': courseId,
            'title': module.title,
            'description': module.description,
            'order_index': module.orderIndex,
          },
        );

        for (final lesson in module.lessons) {
          final lessonId = await _upsertBySlug(
            txn,
            'lessons',
            lesson.slug,
            <String, dynamic>{
              'module_id': moduleId,
              'title': lesson.title,
              'description': lesson.description,
              'theory': lesson.theory,
              'order_index': lesson.orderIndex,
              'completion_threshold': lesson.completionThreshold,
            },
          );
          await _seedQuestions(txn, lessonId, lesson.questions);
        }
      }
    });
  }

  Future<int> _upsertBySlug(
    Transaction txn,
    String table,
    String slug,
    Map<String, dynamic> values,
  ) async {
    final rows = await txn.query(
      table,
      columns: ['id'],
      where: 'slug = ?',
      whereArgs: <dynamic>[slug],
      limit: 1,
    );
    if (rows.isEmpty) {
      return txn.insert(table, <String, dynamic>{'slug': slug, ...values});
    }
    final id = rows.first['id'] as int;
    await txn.update(table, values, where: 'id = ?', whereArgs: <dynamic>[id]);
    return id;
  }

  Future<void> _seedQuestions(
    Transaction txn,
    int lessonId,
    List<QuestionContent> questions,
  ) async {
    final keptIds = <int>[];
    for (final question in questions) {
      final questionId = await _upsertQuestion(txn, lessonId, question);
      keptIds.add(questionId);
      await _seedOptions(txn, questionId, question.options);
    }

    final existing = await txn.query(
      'questions',
      columns: ['id'],
      where: 'lesson_id = ?',
      whereArgs: <dynamic>[lessonId],
    );
    for (final row in existing) {
      final id = row['id'] as int;
      if (!keptIds.contains(id)) {
        await txn.delete('questions', where: 'id = ?', whereArgs: <dynamic>[id]);
      }
    }
  }

  Future<int> _upsertQuestion(
    Transaction txn,
    int lessonId,
    QuestionContent question,
  ) async {
    final values = <String, dynamic>{
      'lesson_id': lessonId,
      'question_text': question.questionText,
      'question_type': questionTypeCode(question.questionType),
      'explanation': question.explanation,
      'order_index': question.orderIndex,
    };
    final rows = await txn.query(
      'questions',
      columns: ['id'],
      where: 'lesson_id = ? AND question_text = ?',
      whereArgs: <dynamic>[lessonId, question.questionText],
      limit: 1,
    );
    if (rows.isEmpty) return txn.insert('questions', values);
    final id = rows.first['id'] as int;
    await txn.update('questions', values, where: 'id = ?', whereArgs: <dynamic>[id]);
    return id;
  }

  Future<void> _seedOptions(
    Transaction txn,
    int questionId,
    List<AnswerOption> options,
  ) async {
    final keptIds = <int>[];
    for (final option in options) {
      final values = <String, dynamic>{
        'question_id': questionId,
        'option_text': option.optionText,
        'is_correct': option.isCorrect ? 1 : 0,
        'order_index': option.orderIndex,
      };
      final rows = await txn.query(
        'answer_options',
        columns: ['id'],
        where: 'question_id = ? AND option_text = ?',
        whereArgs: <dynamic>[questionId, option.optionText],
        limit: 1,
      );
      if (rows.isEmpty) {
        keptIds.add(await txn.insert('answer_options', values));
      } else {
        final id = rows.first['id'] as int;
        await txn.update(
          'answer_options',
          values,
          where: 'id = ?',
          whereArgs: <dynamic>[id],
        );
        keptIds.add(id);
      }
    }

    final existing = await txn.query(
      'answer_options',
      columns: ['id'],
      where: 'question_id = ?',
      whereArgs: <dynamic>[questionId],
    );
    for (final row in existing) {
      final id = row['id'] as int;
      if (!keptIds.contains(id)) {
        await txn.delete(
          'answer_options',
          where: 'id = ?',
          whereArgs: <dynamic>[id],
        );
      }
    }
  }
}
