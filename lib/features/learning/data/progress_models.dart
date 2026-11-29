// Идентификатор пользователя один на всё приложение: значение живёт в core,
// а здесь реэкспортируется, чтобы код обучения не заводил вторую константу.
export '../../../core/constants/local_user.dart' show localUserId;

/// Шкала, порог и локальный профиль зафиксированы в гиде (FIN-011, FIN-015).
const int minScore = 0;
const int maxScore = 100;
const int completionThreshold = 60;

class LessonProgress {
  const LessonProgress({
    required this.userId,
    required this.lessonSlug,
    required this.bestScore,
    required this.completed,
    required this.attemptCount,
    required this.lastCompletedAt,
  });

  final String userId;
  final String lessonSlug;
  final int bestScore;
  final bool completed;
  final int attemptCount;
  final DateTime? lastCompletedAt;

  static LessonProgress fromDb(Map<String, dynamic> row) {
    final rawDate = row['last_completed_at'] as String?;
    return LessonProgress(
      userId: row['user_id'] as String,
      lessonSlug: row['lesson_slug'] as String,
      bestScore: row['best_score'] as int,
      completed: (row['completed'] as int) == 1,
      attemptCount: row['attempt_count'] as int,
      lastCompletedAt:
          rawDate == null || rawDate.isEmpty ? null : DateTime.parse(rawDate),
    );
  }
}

int clampScore(int score) => score < minScore
    ? minScore
    : (score > maxScore ? maxScore : score);

bool isCompletedScore(int score) => score >= completionThreshold;
