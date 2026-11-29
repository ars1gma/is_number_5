import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_data.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';

void main() {
  final course = learningContent;
  final lessons = course.modules.expand((module) => module.lessons).toList();
  final questions = lessons.expand((lesson) => lesson.questions).toList();

  test('все идентификаторы уникальны', () {
    final ids = <String>[
      course.slug,
      ...course.modules.map((module) => module.slug),
      ...lessons.map((lesson) => lesson.slug),
      ...questions.map((question) => question.id),
      ...questions.expand((question) => question.options.map((option) => option.id)),
    ];
    expect(ids.toSet().length, ids.length, reason: 'id и slug должны быть уникальны');
    expect(course.slug, 'course-basics');
  });

  test('контент отвечает рекомендованному объёму гида', () {
    expect(course.modules.length, 5);
    expect(course.modules.map((module) => module.lessons.length), <int>[2, 2, 2, 2, 2]);
    expect(lessons.length, 10);
    for (final lesson in lessons) {
      expect(lesson.questions.length, greaterThanOrEqualTo(3), reason: lesson.slug);
      expect(lesson.title.trim().isNotEmpty, isTrue, reason: lesson.slug);
      expect(lesson.description.trim().isNotEmpty, isTrue, reason: lesson.slug);
      expect(lesson.theory.trim().isNotEmpty, isTrue, reason: lesson.slug);
      expect(lesson.completionThreshold, completionThreshold, reason: lesson.slug);
    }
  });

  test('у каждого вопроса один верный ответ и объяснение', () {
    final positions = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};
    for (final question in questions) {
      expect(question.questionType, QuestionType.single, reason: question.id);
      expect(question.explanation.trim().isNotEmpty, isTrue, reason: question.id);
      expect(question.options.length, inInclusiveRange(3, 4), reason: question.id);
      final correct = question.options.where((option) => option.isCorrect).toList();
      expect(correct.length, 1, reason: question.id);
      positions[correct.first.orderIndex] =
          (positions[correct.first.orderIndex] ?? 0) + 1;
    }
    expect(positions.values.every((count) => count > 0), isTrue,
        reason: 'правильные ответы должны быть на разных позициях: $positions');
  });

  test('идентификаторы вопросов и вариантов воспроизводимы', () {
    for (final lesson in lessons) {
      for (final question in lesson.questions) {
        expect(question.id,
            questionId(lesson.slug, question.orderIndex),
            reason: lesson.slug);
        for (final option in question.options) {
          expect(option.id,
              optionId(question.id, option.orderIndex),
              reason: question.id);
        }
      }
    }
  });

  test('в контенте нет запрещённых слов', () {
    const forbidden = <String>[
      'банк',
      'акци',
      'облигац',
      'кредит',
      'вклад',
      'ETF',
      'брокер',
      'страхов',
    ];
    final buffer = StringBuffer()
      ..writeln(course.title)
      ..writeln(course.description);
    for (final module in course.modules) {
      buffer
        ..writeln(module.title)
        ..writeln(module.description);
      for (final lesson in module.lessons) {
        buffer
          ..writeln(lesson.title)
          ..writeln(lesson.description)
          ..writeln(lesson.theory);
        for (final question in lesson.questions) {
          buffer
            ..writeln(question.questionText)
            ..writeln(question.explanation);
          for (final option in question.options) {
            buffer.writeln(option.optionText);
          }
        }
      }
    }
    final text = buffer.toString();
    final lower = text.toLowerCase();
    for (final word in forbidden) {
      final index = lower.indexOf(word.toLowerCase());
      if (index >= 0) {
        final start = math.max(0, index - 40);
        final end = math.min(text.length, index + word.length + 40);
        fail('Запрещённое слово "$word" в контексте: '
            '...${text.substring(start, end).replaceAll('\n', ' ')}...');
      }
    }
  });
}

