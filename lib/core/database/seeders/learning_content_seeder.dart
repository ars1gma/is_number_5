import 'package:sqflite/sqflite.dart';

import '../../../features/learning/data/content_models.dart';

/// Переносит контент из [CourseContent] в SQLite.
///
/// Правила, ради которых сидер устроен именно так:
///
/// * **повторный запуск безопасен** — курс, модули и уроки ищутся по `slug`,
///   вопросы и варианты — по тексту внутри родителя, дубликатов не появляется;
/// * **контент можно заменять** — то, чего больше нет в наборе, удаляется
///   ([seed] внутри курса, [replaceAll] для всего набора);
/// * **прогресс не теряется зря** — `lesson_progress` не трогается, пока урок
///   остаётся в наборе. Удаление или переименование урока (смена `slug`)
///   уносит его прогресс вместе с ним: это осознанная плата за замену.
class LearningContentSeeder {
  const LearningContentSeeder(this._db);

  final Database _db;

  /// Есть ли в базе хоть один курс.
  Future<bool> isEmpty() async {
    final rows = await _db.query('courses', columns: ['id'], limit: 1);
    return rows.isEmpty;
  }

  /// Загружает курс, только если база ещё пуста.
  Future<void> seedIfEmpty(CourseContent course) async {
    if (!await isEmpty()) return;
    await seed(course);
  }

  /// Обновляет один курс и приводит его содержимое к [course].
  ///
  /// Модули и уроки, которых нет в наборе, удаляются вместе с вопросами.
  /// Другие курсы в базе не затрагиваются.
  Future<void> seed(CourseContent course) => _db.transaction(
        (txn) => _seedCourse(txn, course),
      );

  /// Полностью заменяет набор контента на [courses].
  ///
  /// Всё, чего нет в новом наборе, удаляется — включая курсы, которых больше
  /// нет в списке. Прогресс по урокам, которые остались (совпал `slug`),
  /// сохраняется.
  Future<void> replaceAll(List<CourseContent> courses) => _db.transaction(
        (txn) async {
          final keptCourseIds = <int>[];
          for (final course in courses) {
            keptCourseIds.add(await _seedCourse(txn, course));
          }
          if (keptCourseIds.isEmpty) {
            await txn.delete('courses');
            return;
          }
          await txn.delete(
            'courses',
            where: 'id NOT IN (${_placeholders(keptCourseIds.length)})',
            whereArgs: keptCourseIds,
          );
        },
      );

  Future<int> _seedCourse(Transaction txn, CourseContent course) async {
    final courseId = await _upsertBySlug(
      txn,
      'courses',
      course.slug,
      <String, dynamic>{
        'title': course.title,
        'description': course.description,
        'order_index': course.orderIndex,
        'is_published': 1,
      },
    );

    final keptModuleIds = <int>[];
    for (final module in course.modules) {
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
      keptModuleIds.add(moduleId);

      final keptLessonIds = <int>[];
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
        keptLessonIds.add(lessonId);
        await _seedQuestions(txn, lessonId, lesson.questions);
      }

      await _deleteMissing(
        txn,
        table: 'lessons',
        parentColumn: 'module_id',
        parentIds: <int>[moduleId],
        keptIds: keptLessonIds,
      );
    }

    await _deleteMissing(
      txn,
      table: 'modules',
      parentColumn: 'course_id',
      parentIds: <int>[courseId],
      keptIds: keptModuleIds,
    );
    return courseId;
  }

  /// Удаляет строки [table], которых нет в [keptIds], внутри [parentIds].
  Future<void> _deleteMissing(
    Transaction txn, {
    required String table,
    required String parentColumn,
    required List<int> parentIds,
    required List<int> keptIds,
  }) async {
    final parents = _placeholders(parentIds.length);
    if (keptIds.isEmpty) {
      await txn.delete(
        table,
        where: '$parentColumn IN ($parents)',
        whereArgs: parentIds,
      );
      return;
    }
    await txn.delete(
      table,
      where: '$parentColumn IN ($parents) '
          'AND id NOT IN (${_placeholders(keptIds.length)})',
      whereArgs: <dynamic>[...parentIds, ...keptIds],
    );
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

    await _deleteMissing(
      txn,
      table: 'questions',
      parentColumn: 'lesson_id',
      parentIds: <int>[lessonId],
      keptIds: keptIds,
    );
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

    await _deleteMissing(
      txn,
      table: 'answer_options',
      parentColumn: 'question_id',
      parentIds: <int>[questionId],
      keptIds: keptIds,
    );
  }

  static String _placeholders(int count) =>
      List<String>.filled(count, '?').join(', ');
}
