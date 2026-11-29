import 'package:flutter/foundation.dart';

import '../data/content_models.dart';
import 'lesson_result.dart';

/// Вся логика прохождения урока. Ответы живут только в памяти.
class LessonSession extends ChangeNotifier {
  LessonSession({
    required this.lessonId,
    required this.lessonTitle,
    required this.theory,
    required List<QuestionContent> questions,
  }) : _questions = List<QuestionContent>.unmodifiable(questions);

  /// `lessonId` — это slug урока из контента.
  final String lessonId;
  final String lessonTitle;
  final String theory;
  final List<QuestionContent> _questions;
  final Map<String, String> _selections = <String, String>{};

  int _currentIndex = 0;
  LessonResult? _result;

  int get currentIndex => _currentIndex;
  int get totalQuestions => _questions.length;
  QuestionContent get currentQuestion => _questions[_currentIndex];
  LessonResult? get result => _result;
  bool get isFinished => _result != null;

  String get progressLabel => 'Вопрос ${_currentIndex + 1} из $totalQuestions';

  bool get canGoBack => _currentIndex > 0;

  /// Без ответа на текущий вопрос идти дальше нельзя.
  bool get canAdvance => _selections.containsKey(currentQuestion.id);

  bool get canFinish =>
      _questions.every((question) => _selections.containsKey(question.id));

  String? selectedOptionId(String questionId) => _selections[questionId];

  bool isSelected(String questionId, String optionId) =>
      _selections[questionId] == optionId;

  /// В MVP у вопроса ровно один правильный ответ — выбранных всегда один.
  void selectOption(String questionId, String optionId) {
    if (_result != null) return;
    _selections[questionId] = optionId;
    notifyListeners();
  }

  void toggleOption(String questionId, String optionId) =>
      selectOption(questionId, optionId);

  void next() {
    if (!canAdvance || _currentIndex >= _questions.length - 1) return;
    _currentIndex++;
    notifyListeners();
  }

  void back() {
    if (_currentIndex == 0 || _result != null) return;
    _currentIndex--;
    notifyListeners();
  }

  /// Результат остаётся в памяти до закрытия экрана результата.
  LessonResult finish() {
    if (!canFinish) {
      throw StateError('Ответь на все вопросы, прежде чем завершить урок');
    }
    final computed = AnswerChecker.evaluateLesson(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      questions: _questions,
      selections: _selections,
    );
    _result = computed;
    notifyListeners();
    return computed;
  }
}
