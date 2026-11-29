import 'package:flutter_test/flutter_test.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:finance_assistant/features/learning/session/lesson_result.dart';
import 'package:finance_assistant/features/learning/session/lesson_session.dart';

QuestionContent _question(String id, int correctPosition) => QuestionContent(
      id: id,
      questionText: 'Вопрос $id',
      questionType: QuestionType.single,
      orderIndex: 0,
      explanation: 'Объяснение $id',
      options: <AnswerOption>[
        AnswerOption(
          id: '$id-a',
          optionText: 'A',
          isCorrect: correctPosition == 0,
          orderIndex: 0,
        ),
        AnswerOption(
          id: '$id-b',
          optionText: 'B',
          isCorrect: correctPosition == 1,
          orderIndex: 1,
        ),
        AnswerOption(
          id: '$id-c',
          optionText: 'C',
          isCorrect: correctPosition == 2,
          orderIndex: 2,
        ),
      ],
    );

void main() {
  test('верный ответ принимается, неверный — нет', () {
    final question = _question('q1', 0);
    expect(
      AnswerChecker.evaluateQuestion(question, 'q1-a').isCorrect,
      isTrue,
    );
    expect(
      AnswerChecker.evaluateQuestion(question, 'q1-b').isCorrect,
      isFalse,
    );
    expect(
      AnswerChecker.evaluateQuestion(question, null).isCorrect,
      isFalse,
    );
  });

  test('процент округляется до целого', () {
    final questions = <QuestionContent>[
      _question('q1', 0),
      _question('q2', 1),
      _question('q3', 2),
    ];
    final result = AnswerChecker.evaluateLesson(
      lessonId: 'lesson-test',
      lessonTitle: 'Тест',
      questions: questions,
      selections: <String, String>{
        'q1': 'q1-a',
        'q2': 'q2-a',
        'q3': 'q3-a',
      },
    );
    expect(result.correctCount, 1);
    expect(result.total, 3);
    expect(result.score, 33);
    expect(result.passed, isFalse);
    expect(result.questions.first.explanation, 'Объяснение q1');
  });

  test('порог 60% достигается тремя верными из пяти', () {
    final questions = <QuestionContent>[
      for (var i = 0; i < 5; i++) _question('q$i', 0),
    ];
    final result = AnswerChecker.evaluateLesson(
      lessonId: 'lesson-test',
      lessonTitle: 'Тест',
      questions: questions,
      selections: <String, String>{
        for (var i = 0; i < 5; i++) 'q$i': i < 3 ? 'q$i-a' : 'q$i-b',
        'q3': 'q3-b',
        'q4': 'q4-b',
      },
    );
    expect(result.score, completionThreshold);
    expect(result.passed, isTrue);
  });

  test('без ответа переход запрещён, повторный выбор заменяет ответ', () {
    final session = LessonSession(
      lessonId: 'lesson-test',
      lessonTitle: 'Тест',
      theory: 'Краткая теория',
      questions: <QuestionContent>[_question('q1', 0), _question('q2', 1)],
    );

    expect(session.canAdvance, isFalse);
    expect(session.canFinish, isFalse);
    session.next();
    expect(session.currentIndex, 0, reason: 'без ответа идти нельзя');
    expect(() => session.finish(), throwsStateError);

    session.selectOption('q1', 'q1-a');
    expect(session.canAdvance, isTrue);
    session.next();
    expect(session.currentIndex, 1);

    session.selectOption('q2', 'q2-c');
    session.selectOption('q2', 'q2-b');
    expect(session.selectedOptionId('q2'), 'q2-b');
    expect(session.canFinish, isTrue);

    final result = session.finish();
    expect(result.score, 100);
    expect(result.questions.last.selected.single.text, 'B');
    expect(result.questions.last.correct.single.text, 'B');
    expect(session.isFinished, isTrue);
  });
}

