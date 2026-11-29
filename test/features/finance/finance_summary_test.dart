import 'package:finance_assistant/core/constants/transaction_category.dart';
import 'package:finance_assistant/core/constants/transaction_type.dart';
import 'package:finance_assistant/core/database/models/transaction.dart';
import 'package:finance_assistant/features/finance/finance_summary.dart';
import 'package:flutter_test/flutter_test.dart';

/// Операция для тестов: дата задаётся без времени.
Transaction _operation({
  required int amountMinor,
  required TransactionType type,
  required DateTime date,
  TransactionSource source = TransactionSource.user,
  String description = 'Операция',
}) => Transaction(
  amountMinor: amountMinor,
  currency: 'RUB',
  type: type,
  category: type == TransactionType.income
      ? TransactionCategory.mainIncome
      : TransactionCategory.food,
  description: description,
  transactionDate: date,
  source: source,
);

void main() {
  final now = DateTime(2026, 11, 29);

  group('FinanceSummary: период «За всё время»', () {
    test('складывает доходы и расходы', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 100000,
            type: TransactionType.income,
            date: DateTime(2026, 11, 1),
          ),
          _operation(
            amountMinor: 40000,
            type: TransactionType.expense,
            date: DateTime(2026, 3, 5),
          ),
          _operation(
            amountMinor: 15000,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 20),
          ),
        ],
        period: FinancePeriod.all,
        now: now,
      );

      expect(summary.incomeMinor, 100000);
      expect(summary.expenseMinor, 55000);
      expect(summary.balanceMinor, 45000);
      expect(summary.operations.length, 3);
    });

    test('на пустом списке даёт нули', () {
      final summary = FinanceSummary.from(
        const [],
        period: FinancePeriod.all,
        now: now,
      );
      expect(summary.incomeMinor, 0);
      expect(summary.expenseMinor, 0);
      expect(summary.balanceMinor, 0);
      expect(summary.operations, isEmpty);
    });
  });

  group('FinanceSummary: период «За месяц»', () {
    test('отбрасывает операции прошлых месяцев', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 50000,
            type: TransactionType.income,
            date: DateTime(2026, 11, 2),
          ),
          // Октябрь — в период не попадает.
          _operation(
            amountMinor: 999999,
            type: TransactionType.income,
            date: DateTime(2026, 10, 31),
          ),
          // То же число, но прошлый год — тоже не попадает.
          _operation(
            amountMinor: 888888,
            type: TransactionType.expense,
            date: DateTime(2025, 11, 15),
          ),
        ],
        period: FinancePeriod.month,
        now: now,
      );

      expect(summary.incomeMinor, 50000);
      expect(summary.expenseMinor, 0);
      expect(summary.operations.length, 1);
    });

    test('включает первое число месяца', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 1000,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 1),
          ),
        ],
        period: FinancePeriod.month,
        now: now,
      );
      expect(summary.operations.length, 1);
    });

    test('не включает первое число следующего месяца', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 1000,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 1),
          ),
        ],
        period: FinancePeriod.month,
        now: now,
      );
      expect(summary.operations, isEmpty);
    });

    test('итоги считаются только по операциям месяца', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 30000,
            type: TransactionType.income,
            date: DateTime(2026, 11, 10),
          ),
          _operation(
            amountMinor: 12000,
            type: TransactionType.expense,
            date: DateTime(2026, 11, 11),
          ),
          _operation(
            amountMinor: 500000,
            type: TransactionType.expense,
            date: DateTime(2026, 9, 11),
          ),
        ],
        period: FinancePeriod.month,
        now: now,
      );

      expect(summary.incomeMinor, 30000);
      expect(summary.expenseMinor, 12000);
      expect(summary.balanceMinor, 18000);
    });
  });

  group('FinanceSummary: подписи', () {
    test('название месяца в родительном падеже', () {
      expect(FinanceSummary.monthTitle(DateTime(2026, 11, 29)), 'ноябрь 2026');
      expect(FinanceSummary.monthTitle(DateTime(2027, 1, 1)), 'январь 2027');
      expect(FinanceSummary.monthTitle(DateTime(2026, 12, 31)), 'декабрь 2026');
    });
  });

  group('Источники операций', () {
    test('учебные и свои операции попадают в итоги одинаково', () {
      final summary = FinanceSummary.from(
        [
          _operation(
            amountMinor: 10000,
            type: TransactionType.income,
            date: DateTime(2026, 11, 5),
            source: TransactionSource.test,
          ),
          _operation(
            amountMinor: 20000,
            type: TransactionType.income,
            date: DateTime(2026, 11, 6),
            source: TransactionSource.user,
          ),
        ],
        period: FinancePeriod.all,
        now: now,
      );

      // На экране источники не разделяются, поэтому в итоги входят оба.
      expect(summary.incomeMinor, 30000);
      expect(summary.operations.where((o) => o.isTestOperation).length, 1);
      expect(summary.operations.where((o) => o.isUserOperation).length, 1);
    });
  });
}
