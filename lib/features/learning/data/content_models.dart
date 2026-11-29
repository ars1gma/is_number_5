/// Модели учебного контента.
///
/// В объектах нет SQL и нет виджетов. Внешний ключ — `slug`, а не числовой id
/// из SQLite: он остаётся тем же при повторной загрузке контента.
enum QuestionType { single, multiple }

QuestionType questionTypeFromCode(String code) {
  switch (code.toUpperCase()) {
    case 'SINGLE':
      return QuestionType.single;
    case 'MULTIPLE':
      return QuestionType.multiple;
    default:
      throw FormatException('Неизвестный тип вопроса: $code');
  }
}

String questionTypeCode(QuestionType type) =>
    type == QuestionType.single ? 'SINGLE' : 'MULTIPLE';

/// Стабильный идентификатор вопроса внутри урока.
String questionId(String lessonSlug, int orderIndex) =>
    '$lessonSlug-q-${orderIndex + 1}';

/// Стабильный идентификатор варианта ответа внутри вопроса.
String optionId(String questionId, int orderIndex) =>
    '$questionId-o-${orderIndex + 1}';

class AnswerOption {
  const AnswerOption({
    required this.id,
    required this.optionText,
    required this.isCorrect,
    required this.orderIndex,
  });

  final String id;
  final String optionText;
  final bool isCorrect;
  final int orderIndex;

  static AnswerOption fromDb(
    Map<String, dynamic> row, {
    String? id,
  }) =>
      AnswerOption(
        id: id ?? row['id'].toString(),
        optionText: row['option_text'] as String,
        isCorrect: (row['is_correct'] as int) == 1,
        orderIndex: row['order_index'] as int,
      );
}

class QuestionContent {
  const QuestionContent({
    required this.id,
    required this.questionText,
    required this.questionType,
    required this.orderIndex,
    required this.explanation,
    required this.options,
  });

  final String id;
  final String questionText;
  final QuestionType questionType;
  final int orderIndex;
  final String explanation;
  final List<AnswerOption> options;

  static QuestionContent fromDb(
    Map<String, dynamic> row,
    List<AnswerOption> options, {
    required String id,
  }) =>
      QuestionContent(
        id: id,
        questionText: row['question_text'] as String,
        questionType: questionTypeFromCode(row['question_type'] as String),
        orderIndex: row['order_index'] as int,
        explanation: row['explanation'] as String,
        options: options,
      );

  Set<String> get correctOptionIds => options
      .where((option) => option.isCorrect)
      .map((option) => option.id)
      .toSet();
}

class LessonContent {
  const LessonContent({
    required this.slug,
    required this.title,
    required this.description,
    required this.theory,
    required this.orderIndex,
    required this.questions,
    this.completionThreshold = defaultCompletionThreshold,
  });

  /// Порог прохождения по умолчанию, если урок не задал свой.
  static const int defaultCompletionThreshold = 60;

  final String slug;
  final String title;
  final String description;
  final String theory;
  final int orderIndex;
  final List<QuestionContent> questions;
  final int completionThreshold;

  LessonContent withQuestions(List<QuestionContent> value) => LessonContent(
        slug: slug,
        title: title,
        description: description,
        theory: theory,
        orderIndex: orderIndex,
        questions: value,
        completionThreshold: completionThreshold,
      );

  static LessonContent fromDb(Map<String, dynamic> row) => LessonContent(
        slug: row['slug'] as String,
        title: row['title'] as String,
        description: row['description'] as String,
        theory: row['theory'] as String,
        orderIndex: row['order_index'] as int,
        completionThreshold: row['completion_threshold'] as int,
        questions: const <QuestionContent>[],
      );
}

class ModuleContent {
  const ModuleContent({
    required this.slug,
    required this.title,
    required this.description,
    required this.orderIndex,
    required this.lessons,
  });

  final String slug;
  final String title;
  final String description;
  final int orderIndex;
  final List<LessonContent> lessons;

  static ModuleContent fromDb(Map<String, dynamic> row) => ModuleContent(
        slug: row['slug'] as String,
        title: row['title'] as String,
        description: row['description'] as String,
        orderIndex: row['order_index'] as int,
        lessons: const <LessonContent>[],
      );
}

class CourseContent {
  const CourseContent({
    required this.slug,
    required this.title,
    required this.description,
    required this.orderIndex,
    required this.modules,
  });

  final String slug;
  final String title;
  final String description;
  final int orderIndex;
  final List<ModuleContent> modules;

  static CourseContent fromDb(Map<String, dynamic> row) => CourseContent(
        slug: row['slug'] as String,
        title: row['title'] as String,
        description: row['description'] as String,
        orderIndex: row['order_index'] as int,
        modules: const <ModuleContent>[],
      );
}
