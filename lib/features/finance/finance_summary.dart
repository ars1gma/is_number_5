
import '../../core/constants/transaction_type.dart';
import '../../core/database/models/transaction.dart';

/// Период, за который показываются итоги на экране «Финансы».
enum FinancePeriod {
  /// Всё время.
  all('За всё время'),

  /// Текущий календарный месяц.
  month('За месяц');

  const FinancePeriod(this.title);

  final String title;
}

/// Итоги по операциям за выбранный период (значение для интерфейса).
class FinanceSummary {
  const FinanceSummary({
    required this.period,
    required this.operations,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final FinancePeriod period;

  /// Операции, попавшие в период: сначала новые.
  final List<Transaction> operations;

  /// Сумма доходов за период.
  final int incomeMinor;

  /// Сумма расходов за период.
  final int expenseMinor;

  /// Разница между доходами и расходами.
  int get balanceMinor => incomeMinor - expenseMinor;

  /// Считает итоги за период.
  ///
  /// Логика вынесена из экрана, чтобы её можно было проверить тестами:
  /// границы месяца, фильтрация и суммы.
  factory FinanceSummary.from(
    List<Transaction> operations, {
    required FinancePeriod period,
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final firstDayOfMonth = DateTime(moment.year, moment.month);
    // Верхняя граница строго исключающая: первое число следующего месяца уже
    // не относится к текущему.
    final firstDayOfNextMonth = DateTime(moment.year, moment.month + 1);

    final inPeriod = operations.where((operation) {
      if (period == FinancePeriod.all) return true;
      final date = operation.transactionDate;
      // Дата операции хранится без времени, поэтому сравниваем по календарю.
      final calendarDate = DateTime(date.year, date.month, date.day);
      return !calendarDate.isBefore(firstDayOfMonth) &&
          calendarDate.isBefore(firstDayOfNextMonth);
    }).toList();

    int income = 0;
    int expense = 0;
    for (final operation in inPeriod) {
      if (operation.type == TransactionType.income) {
        income += operation.amountMinor;
      } else {
        expense += operation.amountMinor;
      }
    }

    return FinanceSummary(
      period: period,
      operations: inPeriod,
      incomeMinor: income,
      expenseMinor: expense,
    );
  }

  /// Название месяца для подписи итогов. Пример: «ноябрь 2026».
  static String monthTitle(DateTime moment) =>
      '${_months[moment.month - 1]} ${moment.year}';

  static const List<String> _months = [
    'январь',
    'февраль',
    'март',
    'апрель',
    'май',
    'июнь',
    'июль',
    'август',
    'сентябрь',
    'октябрь',
    'ноябрь',
    'декабрь',
  ];
}
