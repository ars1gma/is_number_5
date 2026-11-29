/// Тип операции: доход или расход.
enum TransactionType {
  income('INCOME', 'Доход'),
  expense('EXPENSE', 'Расход');

  const TransactionType(this.code, this.title);

  final String code;
  final String title;

  static TransactionType? fromCode(String? code) {
    if (code == null) return null;
    for (final value in TransactionType.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}

/// Источник операции.
///
/// `TEST` — подготовленные учебные операции. Только они могут использоваться
/// в финансовых подсказках.
///
/// `USER` — операции, которые пользователь ввёл сам. Они предназначены для
/// личного учёта и не влияют на подсказки.
enum TransactionSource {
  test('TEST'),
  user('USER');

  const TransactionSource(this.code);

  final String code;

  static TransactionSource? fromCode(String? code) {
    if (code == null) return null;
    for (final value in TransactionSource.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}
