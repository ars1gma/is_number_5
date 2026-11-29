import 'package:finance_assistant/core/utils/goal_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GoalProgress: процент выполнения', () {
    test('считает ровно половину', () {
      const progress = GoalProgress(
        targetAmountMinor: 100000,
        currentAmountMinor: 50000,
      );
      expect(progress.percent, 50);
      expect(progress.ratio, 0.5);
    });

    test('считает полное выполнение', () {
      const progress = GoalProgress(
        targetAmountMinor: 100000,
        currentAmountMinor: 100000,
      );
      expect(progress.percent, 100);
      expect(progress.isReached, isTrue);
      expect(progress.remainingAmountMinor, 0);
    });

    test('ограничивает прогресс сотней процентов при перевыполнении', () {
      const progress = GoalProgress(
        targetAmountMinor: 100000,
        currentAmountMinor: 150000,
      );
      expect(progress.percent, 100);
      expect(progress.ratio, 1.0);
      expect(progress.remainingAmountMinor, 0);
    });

    test('не делит на нулевую целевую сумму', () {
      const progress = GoalProgress(
        targetAmountMinor: 0,
        currentAmountMinor: 50000,
      );
      expect(progress.percent, 0);
      expect(progress.ratio, 0.0);
      expect(progress.remainingAmountMinor, 0);
    });

    test('не делит на отрицательную целевую сумму', () {
      const progress = GoalProgress(
        targetAmountMinor: -100,
        currentAmountMinor: 5000,
      );
      expect(progress.percent, 0);
      expect(progress.remainingAmountMinor, 0);
    });

    test('остаток считается от нуля, если накоплено больше цели', () {
      const progress = GoalProgress(
        targetAmountMinor: 1000,
        currentAmountMinor: 0,
      );
      expect(progress.remainingAmountMinor, 1000);
      expect(progress.percent, 0);
    });
  });
}
