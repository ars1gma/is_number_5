import '../constants/profile_type.dart';
import '../database/models/savings_goal.dart';
import '../utils/money.dart';
import 'insight_templates.dart';

/// Правила подсказок по целям накопления.
///
/// Источник — только цели. Операции клиента (и `USER`, и `TEST`) сюда не
/// попадают: это осознанное требование продукта, чтобы подсказка не строилась
/// на реальных операциях.
///
/// Правила детерминированные и объяснимые: фиксированный порог даёт
/// фиксированную подсказку. Никакого ML и генерации текста.
class GoalInsightRules {
  /// Правила по целям, от самого важного к менее важному.
  ///
  /// Порядок задаёт приоритет: если подходит несколько правил, показываем
  /// первое. Сначала отставание по сроку, потом остаток, потом достижение.
  static final List<GoalInsightRule> rules = [
    _GoalBehindScheduleRule(),
    _GoalAlmostThereRule(),
    _GoalReachedRule(),
  ];

  /// Подсказки по целям, подходящие под текущие цели.
  ///
  /// Возвращает список в порядке приоритета правил.
  static List<Insight> evaluate({
    required List<SavingsGoal> goals,
    required ProfileType profileType,
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final result = <Insight>[];
    for (final rule in rules) {
      final insight = rule.evaluate(goals, moment);
      if (insight != null) {
        result.add(insight.forProfile(profileType));
      }
    }
    return result;
  }
}

/// Одно правило: по набору целей либо даёт подсказку, либо нет.
abstract class GoalInsightRule {
  const GoalInsightRule();

  /// Код правила. Совпадает с `Insight.code` и пишется в историю показов.
  String get code;

  /// Подсказка, если правило сработало.
  Insight? evaluate(List<SavingsGoal> goals, DateTime now);
}

/// Цель отстаёт от планового графика.
///
/// Правило: у активной цели есть срок, и для его достижения нужно больше
/// времени, чем осталось. Оценка грубая и мягкая: сравниваем требуемый
/// месячный темп с тем, сколько осталось месяцев.
class _GoalBehindScheduleRule extends GoalInsightRule {
  const _GoalBehindScheduleRule();

  /// Минимальный срок, при котором правило имеет смысл.
  ///
  /// Если до срока меньше двух недель, говорить «пересмотрите срок» поздно и
  /// невежливо: лучше сработает правило про почти достигнутую цель.
  static const int minimumDaysLeft = 14;

  @override
  String get code => 'GOAL_BEHIND_SCHEDULE';

  @override
  Insight? evaluate(List<SavingsGoal> goals, DateTime now) {
    for (final goal in goals) {
      if (goal.status != SavingsGoalStatus.active) continue;

      final target = goal.targetDate;
      if (target == null) continue;

      final daysLeft = target.difference(now).inDays;
      if (daysLeft < minimumDaysLeft) continue;

      final progress = goal.progress;
      if (progress.isReached) continue;

      // Сколько нужно откладывать в месяц, чтобы успеть к сроку.
      final monthsLeft = (daysLeft / 30).ceil().clamp(1, 1200);
      final requiredPerMonth = (progress.remainingAmountMinor / monthsLeft)
          .ceil();

      return Insight(
        code: code,
        profileType: ProfileType.student,
        priority: 30,
        title: 'Цель немного отстаёт от плана',
        whatNoticed:
            'До срока цели «${goal.title}» осталось около $monthsLeft '
            '${_monthsWord(monthsLeft)}, накоплено ${progress.percent}%. '
            'Чтобы успеть, нужно откладывать примерно '
            '${Money.formatWithCurrency(requiredPerMonth, goal.currency)} '
            'в месяц.',
        whyItMatters:
            'Если ничего не менять, к сроку может не хватить суммы, и цель '
            'придётся отложить.',
        suggestion:
            'Можно сдвинуть срок, уменьшить целевую сумму или откладывать '
            'чуть больше в месяц. Подойдёт любой вариант — важно выбрать '
            'тот, который реально выполнять.',
      );
    }
    return null;
  }

  static String _monthsWord(int months) {
    final mod100 = months % 100;
    final mod10 = months % 10;
    if (mod100 > 10 && mod100 < 20) return 'месяцев';
    if (mod10 == 1) return 'месяц';
    if (mod10 >= 2 && mod10 <= 4) return 'месяца';
    return 'месяцев';
  }
}

/// Цель почти достигнута.
///
/// Правило: накоплено не меньше 80%, но цель ещё не закрыта. Подсказка
/// поддерживает интерес на финише.
class _GoalAlmostThereRule extends GoalInsightRule {
  const _GoalAlmostThereRule();

  /// Порог «почти достигнута», в процентах.
  static const int thresholdPercent = 80;

  @override
  String get code => 'GOAL_ALMOST_THERE';

  @override
  Insight? evaluate(List<SavingsGoal> goals, DateTime now) {
    for (final goal in goals) {
      if (goal.status != SavingsGoalStatus.active) continue;

      final progress = goal.progress;
      if (progress.isReached) continue;
      if (progress.percent < thresholdPercent) continue;

      return Insight(
        code: code,
        profileType: ProfileType.student,
        priority: 40,
        title: 'До цели остался последний шаг',
        whatNoticed:
            'По цели «${goal.title}» накоплено ${progress.percent}%: осталось '
            'немного.',
        whyItMatters:
            'На финише легко потерять интерес и потратить отложенное на '
            'что-то другое.',
        suggestion:
            'Попробуйте закрыть цель небольшими суммами: например, '
            'откладывать остаток частями. Так проще не сворачивать с пути.',
      );
    }
    return null;
  }
}

/// Цель достигнута.
///
/// Правило: есть цель со статусом `COMPLETED`. Это не подсказка-задание, а
/// поддержка: достижение стоит заметить.
class _GoalReachedRule extends GoalInsightRule {
  const _GoalReachedRule();

  @override
  String get code => 'GOAL_REACHED';

  @override
  Insight? evaluate(List<SavingsGoal> goals, DateTime now) {
    for (final goal in goals) {
      if (goal.status != SavingsGoalStatus.completed) continue;

      return Insight(
        code: code,
        profileType: ProfileType.student,
        priority: 50,
        title: 'Цель достигнута',
        whatNoticed:
            'По цели «${goal.title}» накоплена вся нужная сумма.',
        whyItMatters:
            'Достигнутая цель — хороший момент закрепить привычку копить, '
            'пока она ещё работает.',
        suggestion:
            'Можно поставить следующую цель: например, резерв на несколько '
            'месяцев обязательных трат.',
      );
    }
    return null;
  }
}
