import 'dart:io';

import 'package:finance_assistant/features/learning/data/content_json.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/content_validator.dart';
import 'package:flutter_test/flutter_test.dart';

/// Проверки самого набора контента.
///
/// Здесь нет зашитых чисел вроде «5 модулей»: набор можно расширять и заменять,
/// а тесты следят за тем, чтобы он оставался корректным и не терял правила
/// продукта. Числа проверяются только там, где это правило, а не перепись
/// текущего содержимого.
void main() {
  CourseContent? cached;

  /// Набор читается с диска — так проверяется именно тот файл, который попадёт
  /// в сборку.
  CourseContent pack() =>
      cached ??= decodeCourseContent(File(defaultContentAssetPath).readAsStringSync());

  test('встроенный набор разбирается и не пустой', () {
    final course = pack();
    expect(course.slug.trim(), isNotEmpty);
    expect(course.title.trim(), isNotEmpty);
    expect(course.modules, isNotEmpty);
    for (final module in course.modules) {
      expect(module.lessons, isNotEmpty, reason: module.slug);
    }
  });

  test('встроенный набор проходит содержательные проверки', () {
    expect(validateCourseContent(pack()), isEmpty);
  });

  test('идентификаторы выводятся из slug и позиции, а не пишутся руками', () {
    for (final module in pack().modules) {
      for (final lesson in module.lessons) {
        for (var q = 0; q < lesson.questions.length; q++) {
          final question = lesson.questions[q];
          expect(question.orderIndex, q, reason: lesson.slug);
          expect(question.id, questionId(lesson.slug, q));
          for (var o = 0; o < question.options.length; o++) {
            final option = question.options[o];
            expect(option.orderIndex, o, reason: question.id);
            expect(option.id, optionId(question.id, o));
          }
        }
      }
    }
  });

  test('порядок в наборе задаётся массивами, порядковые номера идут подряд', () {
    final course = pack();
    for (var m = 0; m < course.modules.length; m++) {
      expect(course.modules[m].orderIndex, m);
      for (var l = 0; l < course.modules[m].lessons.length; l++) {
        expect(course.modules[m].lessons[l].orderIndex, l);
      }
    }
  });

  test('версия формата проверяется', () {
    const source = '{"schemaVersion": 99, "slug": "c", "title": "T", '
        '"description": "D", "modules": []}';
    expect(
      () => decodeCourseContent(source),
      throwsA(
        isA<ContentFormatException>().having(
          (error) => error.message,
          'message',
          contains('99'),
        ),
      ),
    );
  });

  test('опечатка в поле не проходит молча', () {
    const source = '{"schemaVersion": 1, "slug": "c", "titel": "T", '
        '"description": "D", "modules": []}';
    expect(
      () => decodeCourseContent(source),
      throwsA(
        isA<ContentFormatException>().having(
          (error) => error.message,
          'message',
          contains('titel'),
        ),
      ),
    );
  });

  test('ошибка разбора указывает место', () {
    const source = '{"schemaVersion": 1, "slug": "c", "title": "T", '
        '"description": "D", "modules": [{"slug": "m", "title": "M", '
        '"description": "D", "lessons": [{"slug": "l", "title": "L", '
        '"description": "D", "questions": []}]}]}';
    expect(
      () => decodeCourseContent(source),
      throwsA(
        isA<ContentFormatException>().having(
          (error) => error.path,
          'path',
          'content.modules[0].lessons[0].questions',
        ),
      ),
    );
  });

  group('проверка позиций верных ответов', () {
    test('при трёх вариантах четвёртая позиция не требуется', () {
      // Позиции 3 не существует, если во всех вопросах по три варианта.
      // Встроенный набор именно такой, и он обязан проходить проверку.
      final course = pack();
      final optionsCounts = {
        for (final module in course.modules)
          for (final lesson in module.lessons)
            for (final question in lesson.questions) question.options.length,
      };
      expect(optionsCounts, {3});

      final problems = validateCourseContent(course);
      expect(
        problems.where((p) => p.contains('позиции')),
        isEmpty,
        reason: 'требуется позиция, которой не может быть',
      );
    });

    test('одинаковая позиция верных ответов ловится', () {
      // Все верные ответы на одной позиции: ученик угадает, не читая вопрос.
      final course = pack();
      final patched = CourseContent(
        slug: course.slug,
        title: course.title,
        description: course.description,
        orderIndex: course.orderIndex,
        modules: [
          for (final module in course.modules)
            ModuleContent(
              slug: module.slug,
              title: module.title,
              description: module.description,
              orderIndex: module.orderIndex,
              lessons: [
                for (final lesson in module.lessons)
                  lesson.withQuestions([
                    for (final question in lesson.questions)
                      QuestionContent(
                        id: question.id,
                        questionText: question.questionText,
                        questionType: question.questionType,
                        orderIndex: question.orderIndex,
                        explanation: question.explanation,
                        options: [
                          for (var i = 0; i < question.options.length; i++)
                            AnswerOption(
                              id: question.options[i].id,
                              optionText: question.options[i].optionText,
                              orderIndex: question.options[i].orderIndex,
                              isCorrect: i == 0,
                            ),
                        ],
                      ),
                  ]),
              ],
            ),
        ],
      );

      expect(
        validateCourseContent(patched).join('\n'),
        contains('позиции верных ответов нужно чередовать'),
      );
    });
  });

  group('проверки ловят нарушения', () {
    test('два верных ответа в одиночном вопросе', () {
      final broken = _courseWithFirstOption(broken: (options) {
        options[1] = _option(options[1], isCorrect: true);
      });
      expect(
        validateCourseContent(broken).join('\n'),
        contains('верных ответов 2'),
      );
    });

    test('запрещённое слово', () {
      final broken = _courseWithFirstOption(
        broken: (options) =>
            options[0] = _option(options[0], optionText: 'Открыть вклад'),
      );
      expect(
        validateCourseContent(broken).join('\n'),
        contains('запрещённое слово'),
      );
    });

    test('одинаковые варианты ответа', () {
      final broken = _courseWithFirstOption(
        broken: (options) =>
            options[1] = _option(options[1], optionText: options[0].optionText),
      );
      expect(validateCourseContent(broken).join('\n'), contains('повторяется'));
    });
  });
}

AnswerOption _option(AnswerOption source, {String? optionText, bool? isCorrect}) =>
    AnswerOption(
      id: source.id,
      optionText: optionText ?? source.optionText,
      isCorrect: isCorrect ?? source.isCorrect,
      orderIndex: source.orderIndex,
    );

/// Копия встроенного набора с испорченным первым вопросом.
CourseContent _courseWithFirstOption({
  required void Function(List<AnswerOption> options) broken,
}) {
  final course = decodeCourseContent(
    File(defaultContentAssetPath).readAsStringSync(),
  );
  final module = course.modules.first;
  final lesson = module.lessons.first;
  final question = lesson.questions.first;
  final options = List<AnswerOption>.of(question.options);
  broken(options);

  final patchedQuestion = QuestionContent(
    id: question.id,
    questionText: question.questionText,
    questionType: question.questionType,
    orderIndex: question.orderIndex,
    explanation: question.explanation,
    options: options,
  );
  final patchedLesson = lesson.withQuestions(<QuestionContent>[
    patchedQuestion,
    ...lesson.questions.skip(1),
  ]);
  final patchedModule = ModuleContent(
    slug: module.slug,
    title: module.title,
    description: module.description,
    orderIndex: module.orderIndex,
    lessons: <LessonContent>[
      patchedLesson,
      ...module.lessons.skip(1),
    ],
  );
  return CourseContent(
    slug: course.slug,
    title: course.title,
    description: course.description,
    orderIndex: course.orderIndex,
    modules: <ModuleContent>[patchedModule, ...course.modules.skip(1)],
  );
}
