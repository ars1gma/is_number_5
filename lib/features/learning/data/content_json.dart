/// Разбор учебного контента из JSON.
///
/// Контент — обычные данные, а не код: файл лежит в `assets/content/` и
/// заменяется без правки Dart. Формат намеренно прощает автору лишнее:
///
/// * порядок задаётся порядком элементов в массиве, `orderIndex` писать не надо;
/// * `id` вопросов и вариантов не пишутся руками — они выводятся из `slug`
///   урока и позиции в массиве (см. [questionId] и [optionId]);
/// * `completionThreshold` можно не указывать — берётся общий порог.
///
/// Ошибки формата не «молчат»: [ContentFormatException] называет конкретное
/// место (`modules[2].lessons[0].questions[1].options`) и причину.
library;

import 'dart:convert';

import 'content_models.dart';

/// Путь к встроенному набору контента.
const String defaultContentAssetPath = 'assets/content/course_basics.json';

/// Единственная поддерживаемая версия формата.
///
/// Если формат изменится несовместимо, версия увеличится и появится ветка
/// разбора для старой — сейчас старая версия просто отвергается понятной
/// ошибкой вместо тихой поломки.
const int supportedContentSchemaVersion = 1;

/// Ошибка формата контента: где именно и что не так.
class ContentFormatException implements Exception {
  const ContentFormatException(this.path, this.message);

  /// Путь до места ошибки, например `modules[1].lessons[0].title`.
  final String path;

  /// Что не так с этим местом.
  final String message;

  @override
  String toString() => 'Контент: $path — $message';
}

/// Разбирает уже декодированный JSON в [CourseContent].
///
/// Бросает [ContentFormatException], если структура или типы не совпадают с
/// форматом. Смысловые правила (один верный ответ, запрещённые слова и т. п.)
/// проверяет [validateCourseContent] — их нарушение не мешает разбору, но
/// видно в тестах и в отладочной сборке.
CourseContent parseCourseContent(Map<String, dynamic> json) {
  final root = _Node(json, 'content');
  root.expectKeys(const {'schemaVersion', 'slug', 'title', 'description', 'modules'});

  final version = root.integer('schemaVersion');
  if (version != supportedContentSchemaVersion) {
    throw ContentFormatException(
      'content.schemaVersion',
      'поддерживается только версия $supportedContentSchemaVersion, получена $version',
    );
  }

  final modules = <ModuleContent>[];
  final moduleNodes = root.objects('modules');
  if (moduleNodes.isEmpty) {
    throw const ContentFormatException('content.modules', 'нужен хотя бы один модуль');
  }
  for (final node in moduleNodes) {
    modules.add(_parseModule(node));
  }

  return CourseContent(
    slug: root.text('slug'),
    title: root.text('title'),
    description: root.text('description'),
    orderIndex: 0,
    modules: modules,
  );
}

/// Разбирает строку JSON.
CourseContent decodeCourseContent(String source) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException catch (error) {
    throw ContentFormatException('content', 'не разобрать JSON: ${error.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const ContentFormatException('content', 'ожидался объект JSON');
  }
  return parseCourseContent(decoded);
}

ModuleContent _parseModule(_Node node) {
  node.expectKeys(const {'slug', 'title', 'description', 'lessons'});
  final lessons = <LessonContent>[];
  for (final lesson in node.objects('lessons')) {
    lessons.add(_parseLesson(lesson));
  }
  if (lessons.isEmpty) {
    throw ContentFormatException('${node.path}.lessons', 'нужен хотя бы один урок');
  }
  return ModuleContent(
    slug: node.text('slug'),
    title: node.text('title'),
    description: node.text('description'),
    orderIndex: node.index,
    lessons: lessons,
  );
}

LessonContent _parseLesson(_Node node) {
  node.expectKeys(
    const {'slug', 'title', 'description', 'theory', 'completionThreshold', 'questions'},
  );
  final questions = <QuestionContent>[];
  for (final question in node.objects('questions')) {
    questions.add(_parseQuestion(question, node.text('slug')));
  }
  if (questions.isEmpty) {
    throw ContentFormatException('${node.path}.questions', 'нужен хотя бы один вопрос');
  }
  return LessonContent(
    slug: node.text('slug'),
    title: node.text('title'),
    description: node.text('description'),
    theory: node.text('theory'),
    orderIndex: node.index,
    completionThreshold: node.optionalInteger(
      'completionThreshold',
      LessonContent.defaultCompletionThreshold,
    ),
    questions: questions,
  );
}

QuestionContent _parseQuestion(_Node node, String lessonSlug) {
  node.expectKeys(
    const {'questionText', 'questionType', 'explanation', 'options'},
  );
  final id = questionId(lessonSlug, node.index);

  final typeCode = node.text('questionType');
  final QuestionType type;
  try {
    type = questionTypeFromCode(typeCode);
  } on FormatException {
    throw ContentFormatException(
      '${node.path}.questionType',
      'ожидалось SINGLE или MULTIPLE, получено "$typeCode"',
    );
  }

  final options = <AnswerOption>[];
  final optionNodes = node.objects('options');
  for (final option in optionNodes) {
    option.expectKeys(const {'optionText', 'isCorrect'});
    options.add(AnswerOption(
      id: optionId(id, option.index),
      optionText: option.text('optionText'),
      isCorrect: option.boolean('isCorrect'),
      orderIndex: option.index,
    ));
  }
  if (options.isEmpty) {
    throw ContentFormatException('${node.path}.options', 'нужен хотя бы один вариант');
  }

  return QuestionContent(
    id: id,
    questionText: node.text('questionText'),
    questionType: type,
    orderIndex: node.index,
    explanation: node.text('explanation'),
    options: options,
  );
}

/// Обёртка над объектом JSON: знает свой путь и не пропускает опечатки.
class _Node {
  const _Node(this.map, this.path, [this.index = 0]);

  final Map<String, dynamic> map;
  final String path;
  final int index;

  /// Падает на незнакомых ключах: опечатка в поле не должна молча теряться.
  void expectKeys(Set<String> allowed) {
    final unknown = map.keys.where((key) => !allowed.contains(key)).toList();
    if (unknown.isNotEmpty) {
      throw ContentFormatException(
        path,
        'неизвестные поля: ${unknown.join(', ')}; допустимы: ${allowed.join(', ')}',
      );
    }
  }

  String text(String key) {
    final value = map[key];
    if (value == null) {
      throw ContentFormatException('$path.$key', 'поле обязательно');
    }
    if (value is! String) {
      throw ContentFormatException('$path.$key', 'ожидалась строка');
    }
    if (value.trim().isEmpty) {
      throw ContentFormatException('$path.$key', 'строка не должна быть пустой');
    }
    return value;
  }

  int integer(String key) {
    final value = map[key];
    if (value == null) {
      throw ContentFormatException('$path.$key', 'поле обязательно');
    }
    if (value is! int) {
      throw ContentFormatException('$path.$key', 'ожидалось целое число');
    }
    return value;
  }

  int optionalInteger(String key, int fallback) =>
      map.containsKey(key) ? integer(key) : fallback;

  bool boolean(String key) {
    final value = map[key];
    if (value == null) {
      throw ContentFormatException('$path.$key', 'поле обязательно');
    }
    if (value is! bool) {
      throw ContentFormatException('$path.$key', 'ожидалось true или false');
    }
    return value;
  }

  /// Массив объектов; каждый получает путь с индексом.
  List<_Node> objects(String key) {
    final value = map[key];
    if (value == null) {
      throw ContentFormatException('$path.$key', 'поле обязательно');
    }
    if (value is! List) {
      throw ContentFormatException('$path.$key', 'ожидался массив');
    }
    final nodes = <_Node>[];
    for (var i = 0; i < value.length; i++) {
      final item = value[i];
      if (item is! Map<String, dynamic>) {
        throw ContentFormatException('$path.$key[$i]', 'ожидался объект');
      }
      nodes.add(_Node(item, '$path.$key[$i]', i));
    }
    return nodes;
  }
}
