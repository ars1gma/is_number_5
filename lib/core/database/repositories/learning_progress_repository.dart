import 'package:sqflite/sqflite.dart';

import '../../../features/learning/data/learning_repositories.dart';
import '../../../features/learning/data/progress_models.dart';

/// Хранит только лучший результат и факты прохождения.
///
/// Ответы попыток в базу не пишутся: они живут в сессии до экрана результата.
class SqliteLearningProgressRepository implements LearningProgressRepository {
  const SqliteLearningProgressRepository(this._db);

  static const String _select = '''
SELECT p.user_id AS user_id,
       l.slug AS lesson_slug,
       p.best_score AS best_score,
       p.completed AS completed,
       p.attempt_count AS attempt_count,
       p.last_completed_at AS last_completed_at
FROM lesson_progress AS p
INNER JOIN lessons AS l ON l.id = p.lesson_id''';

  final Database _db;

  @override
  Future<LessonProgress?> getProgress(String userId, String lessonSlug) async {
    final rows = await _db.rawQuery(
      '$_select WHERE p.user_id = ? AND l.slug = ? LIMIT 1',
      <dynamic>[userId, lessonSlug],
    );
    if (rows.isEmpty) return null;
    return LessonProgress.fromDb(rows.first);
  }

  @override
  Future<List<LessonProgress>> getAllProgress(String userId) async {
    final rows = await _db.rawQuery(
      '$_select WHERE p.user_id = ? ORDER BY l.slug ASC',
      <dynamic>[userId],
    );
    return rows.map(LessonProgress.fromDb).toList(growable: false);
  }

  @override
  Future<void> recordAttempt(
    String userId,
    String lessonSlug,
    int score,
  ) async {
    final lessonRows = await _db.query(
      'lessons',
      columns: ['id'],
      where: 'slug = ?',
      whereArgs: <dynamic>[lessonSlug],
      limit: 1,
    );
    if (lessonRows.isEmpty) {
      throw StateError('Урок не найден: $lessonSlug');
    }
    final lessonId = lessonRows.first['id'];
    final current = await getProgress(userId, lessonSlug);
    final normalized = clampScore(score);
    final completed =
        (current?.completed ?? false) || isCompletedScore(normalized);
    final values = <String, dynamic>{
      'best_score': current == null
          ? normalized
          : (current.bestScore > normalized ? current.bestScore : normalized),
      'completed': completed ? 1 : 0,
      'attempt_count': (current?.attemptCount ?? 0) + 1,
      'last_completed_at': isCompletedScore(normalized)
          ? DateTime.now().toUtc().toIso8601String()
          : current?.lastCompletedAt?.toUtc().toIso8601String(),
    };

    if (current == null) {
      await _db.insert(
        'lesson_progress',
        <String, dynamic>{
          'user_id': userId,
          'lesson_id': lessonId,
          ...values,
        },
      );
      return;
    }
    await _db.update(
      'lesson_progress',
      values,
      where: 'user_id = ? AND lesson_id = ?',
      whereArgs: <dynamic>[userId, lessonId],
    );
  }

  /// Удаляет весь прогресс пользователя.
  ///
  /// Нужно при очистке пользовательских данных: учебный контент остаётся,
  /// а отметки о пройденных уроках сбрасываются.
  @override
  Future<int> deleteAllProgress(String userId) => _db.delete(
    'lesson_progress',
    where: 'user_id = ?',
    whereArgs: <dynamic>[userId],
  );
}
