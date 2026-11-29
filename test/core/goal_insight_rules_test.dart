import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/database/models/savings_goal.dart';
import 'package:finance_assistant/core/insights/goal_insight_rules.dart';
import 'package:flutter_test/flutter_test.dart';

SavingsGoal _goal({
  required int target,
  required int current,
  DateTime? targetDate,
  String title = 'Цель',
  SavingsGoalStatus status = SavingsGoalStatus.active,
}) => SavingsGoal(
  title: title,
  targetAmountMinor: target,
  currentAmountMinor: current,
  currency: 'RUB',
  targetDate: targetDate,
  status: status,
);

List<String> _codes(List<SavingsGoal> goals, DateTime now) => GoalInsightRules.evaluate(
  goals: goals,
  profileType: ProfileType.student,
  now: now,
).map((insight) => insight.code).toList();

void main() {
  final now = DateTime(2026, 11, 29);

  group('Правило отставания от срока', () {
    test('срабатывает на цели с далёким сроком', () {
      final codes = _codes([
        _goal(
          target: 1000000,
          current: 10000,
          targetDate: DateTime(2027, 6, 1),
          title: 'Поездка',
        ),
      ], now);
      expect(codes, contains('GOAL_BEHIND_SCHEDULE'));
    });

    test('не срабатывает без срока: планировать не от чего', () {
      expect(
        _codes([_goal(target: 1000000, current: 10000)], now),
        isNot(contains('GOAL_BEHIND_SCHEDULE')),
      );
    });

    test('не срабатывает, когда срок слишком близко', () {
      // Меньше двух недель: советовать «пересмотрите срок» поздно.
      expect(
        _codes([
          _goal(
            target: 1000000,
            current: 10000,
            targetDate: now.add(const Duration(days: 5)),
          ),
        ], now),
        isNot(contains('GOAL_BEHIND_SCHEDULE')),
      );
    });

    test('не срабатывает на достигнутую цель', () {
      expect(
        _codes([
          _goal(
            target: 100000,
            current: 100000,
            targetDate: DateTime(2027, 6, 1),
          ),
        ], now),
        isNot(contains('GOAL_BEHIND_SCHEDULE')),
      );
    });

    test('не срабатывает на цель в архиве', () {
      expect(
        _codes([
          _goal(
            target: 1000000,
            current: 0,
            targetDate: DateTime(2027, 6, 1),
            status: SavingsGoalStatus.archived,
          ),
        ], now),
        isNot(contains('GOAL_BEHIND_SCHEDULE')),
      );
    });

    test('в подсказке есть срок, процент и нужный темп', () {
      final insight = GoalInsightRules.evaluate(
        goals: [
          _goal(
            target: 1000000,
            current: 100000,
            targetDate: DateTime(2027, 6, 1),
            title: 'Поездка',
          ),
        ],
        profileType: ProfileType.student,
        now: now,
      ).first;

      expect(insight.whatNoticed, contains('Поездка'));
      expect(insight.whatNoticed, contains('10%'));
      expect(insight.whatNoticed, contains('₽'));
    });
  });

  group('Правило почти достигнутой цели', () {
    test('срабатывает от 80%', () {
      expect(
        _codes([_goal(target: 100000, current: 80000)], now),
        contains('GOAL_ALMOST_THERE'),
      );
    });

    test('не срабатывает ниже порога', () {
      expect(
        _codes([_goal(target: 100000, current: 79000)], now),
        isNot(contains('GOAL_ALMOST_THERE')),
      );
    });

    test('не срабатывает на полностью накопленную цель', () {
      expect(
        _codes([_goal(target: 100000, current: 100000)], now),
        isNot(contains('GOAL_ALMOST_THERE')),
      );
    });
  });

  group('Правило достигнутой цели', () {
    test('срабатывает по статусу COMPLETED', () {
      expect(
        _codes([
          _goal(
            target: 100000,
            current: 100000,
            status: SavingsGoalStatus.completed,
          ),
        ], now),
        contains('GOAL_REACHED'),
      );
    });

    test('не срабатывает на активную цель', () {
      expect(
        _codes([_goal(target: 100000, current: 100000)], now),
        isNot(contains('GOAL_REACHED')),
      );
    });
  });

  group('Приоритет правил', () {
    test('отставание важнее почти достигнутой цели', () {
      final codes = _codes([
        _goal(
          target: 1000000,
          current: 850000,
          targetDate: DateTime(2027, 6, 1),
        ),
      ], now);
      // Сработали оба, но первым идёт отставание.
      expect(codes.first, 'GOAL_BEHIND_SCHEDULE');
    });

    test('без целей правил не срабатывает', () {
      expect(_codes(const [], now), isEmpty);
    });

    test('профиль подставляется в подсказку', () {
      final insight = GoalInsightRules.evaluate(
        goals: [_goal(target: 100000, current: 80000)],
        profileType: ProfileType.beginnerSaver,
        now: now,
      ).single;
      expect(insight.profileType, ProfileType.beginnerSaver);
    });
  });
}
