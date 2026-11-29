import '../data/content_models.dart';
import '../data/progress_models.dart';

class AnswerView {
  const AnswerView({required this.id, required this.text});

  final String id;
  final String text;

  @override
  String toString() => text;
}

class QuestionResult {
  const QuestionResult({
    required this.questionId,
    required this.questionText,
    required this.selected,
    required this.correct,
    required this.isCorrect,
    required this.explanation,
  });

  final String questionId;
  final String questionText;
  final List<AnswerView> selected;
  final List<AnswerView> correct;
  final bool isCorrect;
  final String explanation;
}

class LessonResult {
  const LessonResult({
    required this.lessonId,
    required this.lessonTitle,
    required this.score,
    required this.correctCount,
    required this.total,
    required this.questions,
  });

  final String lessonId;
  final String lessonTitle;
  final int score;
  final int correctCount;
  final int total;
  final List<QuestionResult> questions;

  /// Порог зафиксирован в гиде: урок считается пройденным с 60%.
  bool get passed => score >= completionThreshold;
}

/// Чистая проверка ответов. Без UI и без базы данных.
abstract final class AnswerChecker {
  static QuestionResult evaluateQuestion(
    QuestionContent question,
    String? selectedId,
  ) {
    final correctIds = question.correctOptionIds;
    final isCorrect = selectedId != null &&
        correctIds.length == 1 &&
        correctIds.contains(selectedId);
    return QuestionResult(
      questionId: question.id,
      questionText: question.questionText,
      selected: _views(
        question,
        selectedId == null ? const <String>[] : <String>[selectedId],
      ),
      correct: _views(
        question,
        correctIds.isEmpty ? const <String>[] : correctIds.take(1),
      ),
      isCorrect: isCorrect,
      explanation: question.explanation,
    );
  }

  static LessonResult evaluateLesson({
    required String lessonId,
    required String lessonTitle,
    required List<QuestionContent> questions,
    required Map<String, String> selections,
  }) {
    final results = <QuestionResult>[];
    for (final question in questions) {
      results.add(evaluateQuestion(question, selections[question.id]));
    }
    final correctCount = results.where((result) => result.isCorrect).length;
    final total = questions.length;
    final score = total == 0
        ? minScore
        : (correctCount * maxScore / total).round().clamp(minScore, maxScore);
    return LessonResult(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      score: score,
      correctCount: correctCount,
      total: total,
      questions: List<QuestionResult>.unmodifiable(results),
    );
  }

  static List<AnswerView> _views(
    QuestionContent question,
    Iterable<String> ids,
  ) =>
      question.options
          .where((option) => ids.contains(option.id))
          .map((option) => AnswerView(id: option.id, text: option.optionText))
          .toList(growable: false);
}
