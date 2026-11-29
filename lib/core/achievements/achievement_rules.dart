/// Код условия разблокировки достижения.
///
/// В базе в поле `unlock_condition` хранится именно этот код, а не текст.
/// Текст пришлось бы разбирать, а это хрупко: правило должно быть явным и
/// покрытым тестами.
enum AchievementRule {
  /// Завершён хотя бы один урок.
  firstLesson('FIRST_LESSON'),

  /// Завершено пять уроков.
  fiveLessons('FIVE_LESSONS'),

  /// Завершены все уроки курса.
  allLessons('ALL_LESSONS'),

  /// Урок пройден на 100%.
  perfectLesson('PERFECT_LESSON');

  const AchievementRule(this.code);

  /// Значение, которое хранится в поле `unlock_condition`.
  final String code;

  static AchievementRule? fromCode(String? code) {
    if (code == null) return null;
    for (final rule in AchievementRule.values) {
      if (rule.code == code) return rule;
    }
    return null;
  }
}

/// Достижение из каталога.
///
/// Достижения визуальные: значок, название и описание. XP и очков нет, на
/// подсказки они не влияют.
class Achievement {
  const Achievement({
    required this.code,
    required this.title,
    required this.description,
    required this.iconKey,
    required this.rule,
  });

  final String code;
  final String title;
  final String description;

  /// Ключ иконки для интерфейса.
  final String iconKey;

  final AchievementRule rule;
}

/// Каталог достижений приложения.
///
/// Названия и описания живут в коде; в базу они попадают при первой загрузке,
/// чтобы таблицу `achievements` можно было использовать в запросах.
abstract final class AchievementCatalog {
  static const Achievement firstLesson = Achievement(
    code: 'FIRST_LESSON',
    title: 'Первый шаг',
    description: 'Завершён первый урок',
    iconKey: 'flag',
    rule: AchievementRule.firstLesson,
  );

  static const Achievement fiveLessons = Achievement(
    code: 'FIVE_LESSONS',
    title: 'Пять тем позади',
    description: 'Завершено пять уроков',
    iconKey: 'star',
    rule: AchievementRule.fiveLessons,
  );

  static const Achievement allLessons = Achievement(
    code: 'ALL_LESSONS',
    title: 'Курс пройден',
    description: 'Завершены все уроки курса',
    iconKey: 'school',
    rule: AchievementRule.allLessons,
  );

  static const Achievement perfectLesson = Achievement(
    code: 'PERFECT_LESSON',
    title: 'Без ошибок',
    description: 'Урок пройден на 100%',
    iconKey: 'check',
    rule: AchievementRule.perfectLesson,
  );

  /// Все достижения каталога.
  static const List<Achievement> all = [
    firstLesson,
    fiveLessons,
    allLessons,
    perfectLesson,
  ];

  /// Количество уроков, нужное для [fiveLessons].
  ///
  /// Вынесено константой, потому что используется и в правиле разблокировки,
  /// и в его описании.
  static const int fiveLessonsThreshold = 5;
}
