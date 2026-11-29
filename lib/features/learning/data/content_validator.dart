/// Смысловые проверки учебного контента.
///
/// Разбор ([parseCourseContent]) отвечает на вопрос «это правильный JSON?».
/// Этот файл отвечает на другой вопрос: «из этого набора получится хороший
/// урок?». Проверки работают и для контента из JSON, и для контента, собранного
/// в коде, поэтому их можно использовать где угодно.
///
/// Функции ничего не бросают: они возвращают список проблем. Так тесты могут
/// показать сразу все ошибки набора, а не первую.
library;

import 'content_models.dart';

/// Слова, которых не должно быть в учебном контенте MVP.
///
/// Курс объясняет базовые привычки и не рассказывает о банковских продуктах,
/// поэтому такие темы остаются вне материалов. Проверка идёт по подстроке,
/// так что «вкладывать» тоже попадёт под правило про «вклад».
const List<String> forbiddenContentWords = <String>[
  'банк',
  'акци',
  'облигац',
  'кредит',
  'вклад',
  'ETF',
  'брокер',
  'страхов',
];

/// Минимум вопросов в уроке.
const int minQuestionsPerLesson = 3;

/// Допустимое число вариантов ответа в вопросе.
const int minOptionsPerQuestion = 3;
const int maxOptionsPerQuestion = 5;

/// Сколько разных позиций верного ответа должно встречаться в курсе.
///
/// Требование ограничено снизу числом вариантов в вопросах: если во всём курсе
/// по три варианта, позиции 3 не существует, и требовать её нельзя. Ориентир —
/// [maxOptionsPerQuestion], но не больше фактического числа вариантов.
const int variedCorrectPositions = 4;

/// Проверяет набор контента и возвращает список найденных проблем.
///
/// Пустой список означает, что набор готов к использованию.
List<String> validateCourseContent(CourseContent course) {
  final problems = <String>[];

  _checkUniqueIdentifiers(course, problems);

  var questionTotal = 0;
  var maxOptionsSeen = 0;
  final correctPositions = <int>{};

  for (final module in course.modules) {
    _checkText(problems, 'модуль ${module.slug}: title', module.title);
    _checkText(problems, 'модуль ${module.slug}: description', module.description);

    for (final lesson in module.lessons) {
      final where = 'урок ${lesson.slug}';
      _checkText(problems, '$where: title', lesson.title);
      _checkText(problems, '$where: description', lesson.description);
      _checkText(problems, '$where: theory', lesson.theory);

      if (lesson.completionThreshold < 1 || lesson.completionThreshold > 100) {
        problems.add(
          '$where: порог прохождения ${lesson.completionThreshold} '
          'вне диапазона 1..100',
        );
      }
      if (lesson.questions.length < minQuestionsPerLesson) {
        problems.add(
          '$where: вопросов ${lesson.questions.length}, '
          'нужно минимум $minQuestionsPerLesson',
        );
      }

      for (final question in lesson.questions) {
        questionTotal++;
        if (question.options.length > maxOptionsSeen) {
          maxOptionsSeen = question.options.length;
        }
        problems.addAll(_checkQuestion(question));
        if (question.questionType == QuestionType.single) {
          final correct = question.options.where((option) => option.isCorrect);
          if (correct.isNotEmpty) correctPositions.add(correct.first.orderIndex);
        }
      }
    }
  }

  // Верные ответы не должны стоять на одной позиции во всём курсе: иначе
  // ученик угадывает, не читая вопрос. Сколько позиций требовать — зависит от
  // числа вариантов: при трёх вариантах позиции 3 не существует.
  final requiredPositions = variedCorrectPositions <= maxOptionsSeen
      ? variedCorrectPositions
      : maxOptionsSeen;
  if (questionTotal >= requiredPositions) {
    for (var position = 0; position < requiredPositions; position++) {
      if (correctPositions.contains(position)) continue;
      problems.add(
        'во всём курсе нет ни одного верного ответа на позиции $position: '
        'позиции верных ответов нужно чередовать',
      );
    }
  }

  _checkForbiddenWords(course, problems);
  return problems;
}

List<String> _checkQuestion(QuestionContent question) {
  final problems = <String>[];
  final where = 'вопрос ${question.id}';

  _checkText(problems, '$where: questionText', question.questionText);
  _checkText(problems, '$where: explanation', question.explanation);

  final options = question.options;
  if (options.length < minOptionsPerQuestion ||
      options.length > maxOptionsPerQuestion) {
    problems.add(
      '$where: вариантов ${options.length}, '
      'нужно от $minOptionsPerQuestion до $maxOptionsPerQuestion',
    );
  }

  final seenOptions = <String>{};
  for (final option in options) {
    _checkText(problems, 'вариант ${option.id}: optionText', option.optionText);
    if (!seenOptions.add(option.optionText.trim().toLowerCase())) {
      problems.add('$where: вариант "${option.optionText}" повторяется');
    }
  }

  final correctCount = options.where((option) => option.isCorrect).length;
  switch (question.questionType) {
    case QuestionType.single:
      if (correctCount != 1) {
        problems.add('$where: верных ответов $correctCount, а нужен ровно один');
      }
    case QuestionType.multiple:
      if (correctCount < 1) {
        problems.add('$where: нет ни одного верного ответа');
      }
  }
  return problems;
}

void _checkUniqueIdentifiers(CourseContent course, List<String> problems) {
  final seen = <String, String>{};
  void check(String id, String where) {
    final previous = seen[id];
    if (previous != null) {
      problems.add('идентификатор "$id" повторяется: $previous и $where');
    } else {
      seen[id] = where;
    }
  }

  check(course.slug, 'курс');
  for (final module in course.modules) {
    check(module.slug, 'модуль');
    for (final lesson in module.lessons) {
      check(lesson.slug, 'урок');
      for (final question in lesson.questions) {
        check(question.id, 'вопрос');
        for (final option in question.options) {
          check(option.id, 'вариант');
        }
      }
    }
  }
}

void _checkText(List<String> problems, String where, String value) {
  if (value.trim().isEmpty) problems.add('$where: текст не должен быть пустым');
}

void _checkForbiddenWords(CourseContent course, List<String> problems) {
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
  for (final word in forbiddenContentWords) {
    final index = lower.indexOf(word.toLowerCase());
    if (index < 0) continue;
    final start = index - 40 < 0 ? 0 : index - 40;
    final end =
        index + word.length + 40 > text.length ? text.length : index + word.length + 40;
    final context = text.substring(start, end).replaceAll('\n', ' ').trim();
    problems.add('запрещённое слово "$word" в тексте: ...$context...');
  }
}
