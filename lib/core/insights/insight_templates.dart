import '../constants/profile_type.dart';

/// Готовая финансовая подсказка.
///
/// Тексты подготовлены заранее: генерации и анализа реальных операций нет.
/// Карточка объясняет три вещи — что заметили, почему это важно и что можно
/// попробовать, — чтобы подсказка была понятной и учебной.
class Insight {
  const Insight({
    required this.code,
    required this.title,
    required this.whatNoticed,
    required this.whyItMatters,
    required this.suggestion,
    required this.profileType,
    this.priority = 0,
  });

  final String code;
  final String title;
  final String whatNoticed;
  final String whyItMatters;
  final String suggestion;

  /// Профиль, для которого предназначена подсказка.
  final ProfileType profileType;

  /// Чем больше значение, тем выше подсказка в списке.
  final int priority;

  /// Копия подсказки для другого профиля.
  ///
  /// Правила по целям не привязаны к профилю, поэтому профиль подставляется
  /// при выдаче — так подсказка остаётся одной и той же для всех.
  Insight forProfile(ProfileType type) => Insight(
    code: code,
    title: title,
    whatNoticed: whatNoticed,
    whyItMatters: whyItMatters,
    suggestion: suggestion,
    profileType: type,
    priority: priority,
  );
}

/// Каталог подготовленных подсказок.
///
/// Подсказка выбирается по профилю пользователя. Ни доходы, ни расходы, ни
/// прогресс целей на выбор не влияют — это требование продукта.
abstract final class InsightCatalog {
  /// Подсказка, которая показывается, если для профиля ничего не нашлось.
  ///
  /// Пустого экрана быть не должно: лучше общий совет, чем отсутствие ответа.
  static const Insight fallback = Insight(
    code: 'GENERAL_BUDGET_BASICS',
    profileType: ProfileType.student,
    title: 'Начните с простого правила',
    whatNoticed:
        'Планировать траты проще, когда видно, сколько денег приходит и '
        'сколько уходит.',
    whyItMatters:
        'Без общей картины сложно понять, куда уходит большая часть денег, '
        'и решение о крупной покупке принимается наугад.',
    suggestion:
        'Запишите доходы и расходы за последнюю неделю в разделе «Финансы». '
        'Этого достаточно, чтобы заметить первые закономерности.',
  );

  /// Все подсказки каталога.
  static const List<Insight> all = [
    // Студент.
    Insight(
      code: 'STUDENT_IRREGULAR_INCOME',
      profileType: ProfileType.student,
      priority: 30,
      title: 'Доход приходит неравномерно',
      whatNoticed:
          'Стипендия, подработки и подарки приходят в разные даты и разными '
          'суммами.',
      whyItMatters:
          'Когда доход нерегулярный, легко потратить больше в удачный месяц '
          'и не хватить в неудачный.',
      suggestion:
          'Попробуйте считать бюджет не по месяцу, а по среднему доходу за '
          'три месяца: так спокойнее планировать обязательные траты.',
    ),
    Insight(
      code: 'STUDENT_SMALL_DAILY_SPENDING',
      profileType: ProfileType.student,
      priority: 20,
      title: 'Мелкие траты складываются в крупные',
      whatNoticed:
          'Несколько небольших покупок в день почти незаметны по отдельности.',
      whyItMatters:
          'Именно такие траты чаще всего съедают бюджет: за месяц сумма '
          'оказывается больше, чем ожидалось.',
      suggestion:
          'Выберите одну категорию, например кофе или доставку, и неделю '
          'записывайте только её. Так видно реальный масштаб.',
    ),
    Insight(
      code: 'STUDENT_EDUCATION_INVESTMENT',
      profileType: ProfileType.student,
      priority: 10,
      title: 'Образование — это тоже расход',
      whatNoticed:
          'Курсы, книги и подписки на учёбу легко забыть при подсчёте трат.',
      whyItMatters:
          'Это вложения в будущий доход, и их полезно видеть отдельно от '
          'повседневных расходов.',
      suggestion:
          'Отмечайте такие траты категорией «Образование». Через месяц будет '
          'видно, сколько вы вкладываете в себя.',
    ),

    // Начинающий специалист.
    Insight(
      code: 'SPECIALIST_FIRST_SALARY_HABITS',
      profileType: ProfileType.beginnerSpecialist,
      priority: 30,
      title: 'Первая зарплата задаёт привычки',
      whatNoticed:
          'Постоянный доход появляется недавно, и траты растут вместе с ним.',
      whyItMatters:
          'Привычки первых месяцев держатся годами: если сразу откладывать '
          'часть дохода, это даётся легче, чем позже.',
      suggestion:
          'Определите долю дохода, которую откладываете сразу после '
          'поступления. Даже 5–10% дают заметный результат за год.',
    ),
    Insight(
      code: 'SPECIALIST_SUBSCRIPTIONS',
      profileType: ProfileType.beginnerSpecialist,
      priority: 20,
      title: 'Подписки списываются незаметно',
      whatNoticed:
          'Регулярные небольшие списания не воспринимаются как расход.',
      whyItMatters:
          'За год несколько подписок могут стоить как крупная покупка, '
          'а пользу вы получаете не от всех.',
      suggestion:
          'Выпишите все активные подписки и отметьте те, которыми не '
          'пользовались месяц. Отказ от одной уже освобождает деньги.',
    ),
    Insight(
      code: 'SPECIALIST_EMERGENCY_FUND',
      profileType: ProfileType.beginnerSpecialist,
      priority: 25,
      title: 'Запас на непредвиденное',
      whatNoticed:
          'Регулярные обязательные платежи уже есть, а резерва пока нет.',
      whyItMatters:
          'Неожиданный расход — ремонт, лечение, увольнение — без запаса '
          'приводит к долгам.',
      suggestion:
          'Поставьте цель «Резерв» на сумму месячных обязательных трат и '
          'пополняйте её небольшими суммами.',
    ),

    // Начинающий накопитель.
    Insight(
      code: 'SAVER_GOAL_TOO_FAR',
      profileType: ProfileType.beginnerSaver,
      priority: 30,
      title: 'Большая цель кажется недостижимой',
      whatNoticed:
          'Когда цель крупная, прогресс растёт медленно и мотивация падает.',
      whyItMatters:
          'Далёкая цель без промежуточных шагов чаще всего остаётся '
          'незавершённой.',
      suggestion:
          'Разделите цель на этапы по 10% и отмечайте каждый. Небольшие '
          'достижения поддерживают интерес.',
    ),
    Insight(
      code: 'SAVER_REGULAR_AMOUNT',
      profileType: ProfileType.beginnerSaver,
      priority: 25,
      title: 'Регулярность важнее суммы',
      whatNoticed:
          'Копить получается не каждый месяц: суммы сильно отличаются.',
      whyItMatters:
          'Небольшие, но постоянные взносы дают предсказуемый результат и '
          'меньше зависят от настроения.',
      suggestion:
          'Выберите комфортную сумму, которую готовы откладывать каждый '
          'месяц, и сделайте её привычкой. Увеличить можно позже.',
    ),
    Insight(
      code: 'SAVER_SEPARATE_ACCOUNT',
      profileType: ProfileType.beginnerSaver,
      priority: 20,
      title: 'Накопления и траты в одном месте',
      whatNoticed:
          'Отложенные деньги легко потратить, если они лежат вместе с '
          'остальными.',
      whyItMatters:
          'Отдельное место для накоплений снижает соблазн потратить их '
          'случайно.',
      suggestion:
          'Заведите отдельную цель для накоплений или отдельный счёт — так '
          'сложнее потратить отложенное не подумав.',
    ),
  ];

  /// Подсказки для конкретного профиля, отсортированные по приоритету.
  static List<Insight> forProfile(ProfileType type) {
    final list = all.where((i) => i.profileType == type).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    return list;
  }

  /// Подсказка по коду.
  static Insight? byCode(String code) {
    for (final insight in all) {
      if (insight.code == code) return insight;
    }
    return null;
  }
}
