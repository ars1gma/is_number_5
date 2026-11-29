import 'transaction_type.dart';

/// Категория операции с фиксированным машинным кодом.
///
/// Коды едины для всего приложения: они хранятся в базе, а подписи берутся
/// отсюда для интерфейса.
enum TransactionCategory {
  mainIncome('MAIN_INCOME', 'Основной доход', TransactionType.income),
  gift('GIFT', 'Подарки', TransactionType.income),
  sideJob('SIDE_JOB', 'Подработка', TransactionType.income),
  scholarship('SCHOLARSHIP', 'Стипендия', TransactionType.income),
  otherIncome('OTHER_INCOME', 'Прочее', TransactionType.income),

  food('FOOD', 'Еда', TransactionType.expense),
  transport('TRANSPORT', 'Транспорт', TransactionType.expense),
  entertainment('ENTERTAINMENT', 'Развлечения', TransactionType.expense),
  shopping('SHOPPING', 'Покупки', TransactionType.expense),
  education('EDUCATION', 'Образование', TransactionType.expense),
  health('HEALTH', 'Здоровье', TransactionType.expense),
  otherExpense('OTHER_EXPENSE', 'Прочее', TransactionType.expense);

  const TransactionCategory(this.code, this.title, this.type);

  final String code;
  final String title;

  /// К какому типу операции относится категория.
  final TransactionType type;

  /// Категории дохода.
  static List<TransactionCategory> get incomeCategories =>
      values.where((c) => c.type == TransactionType.income).toList();

  /// Категории расхода.
  static List<TransactionCategory> get expenseCategories =>
      values.where((c) => c.type == TransactionType.expense).toList();

  /// Категории для конкретного типа операции.
  static List<TransactionCategory> forType(TransactionType type) =>
      type == TransactionType.income ? incomeCategories : expenseCategories;

  static TransactionCategory? fromCode(String? code) {
    if (code == null) return null;
    for (final value in TransactionCategory.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}
