import 'content_models.dart';
import 'progress_models.dart';

/// Интерфейсы для UI и сессии. SQL живёт только в `lib/core/database/`.
abstract class LearningContentRepository {
  /// Модули вместе с уроками.
  Future<List<ModuleContent>> getModules();

  /// Урок вместе с вопросами и вариантами ответов.
  Future<LessonContent?> getLesson(String lessonSlug);

  /// Вопросы урока вместе с вариантами ответов.
  Future<List<QuestionContent>> getQuestionsByLesson(String lessonSlug);
}

abstract class LearningProgressRepository {
  Future<LessonProgress?> getProgress(String userId, String lessonSlug);

  Future<List<LessonProgress>> getAllProgress(String userId);

  /// Увеличивает число попыток и сохраняет лучший результат.
  Future<void> recordAttempt(String userId, String lessonSlug, int score);

  /// Удаляет весь прогресс пользователя.
  ///
  /// Нужно при очистке пользовательских данных: учебный контент остаётся.
  Future<int> deleteAllProgress(String userId);
}
