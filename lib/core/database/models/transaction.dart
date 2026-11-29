import '../../constants/transaction_category.dart';
import '../../constants/transaction_type.dart';

/// Финансовая операция.
///
/// Сумма всегда положительная и хранится в минимальных единицах валюты.
/// Направление операции задаёт [type], а не знак суммы.
class Transaction {
  const Transaction({
    this.id,
    required this.amountMinor,
    required this.currency,
    required this.type,
    required this.category,
    required this.description,
    required this.transactionDate,
    required this.source,
    this.scenarioId,
    this.createdAt,
  });

  final int? id;
  final int amountMinor;
  final String currency;
  final TransactionType type;
  final TransactionCategory category;
  final String description;
  final DateTime transactionDate;

  /// Источник операции. Определяет, попадает ли она в финансовый анализ.
  final TransactionSource source;

  /// Идентификатор учебного сценария. Для операций пользователя всегда `null`.
  final String? scenarioId;

  final DateTime? createdAt;

  /// Операция введена пользователем, а не взята из учебного сценария.
  bool get isUserOperation => source == TransactionSource.user;

  /// Операция из подготовленного учебного сценария.
  bool get isTestOperation => source == TransactionSource.test;

  Transaction copyWith({
    int? id,
    int? amountMinor,
    String? currency,
    TransactionType? type,
    TransactionCategory? category,
    String? description,
    DateTime? transactionDate,
    TransactionSource? source,
    String? scenarioId,
    bool clearScenarioId = false,
    DateTime? createdAt,
  }) => Transaction(
    id: id ?? this.id,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    type: type ?? this.type,
    category: category ?? this.category,
    description: description ?? this.description,
    transactionDate: transactionDate ?? this.transactionDate,
    source: source ?? this.source,
    // `null` в copyWith означает «оставить как было», поэтому для сброса
    // сценария нужен отдельный признак.
    scenarioId: clearScenarioId ? null : (scenarioId ?? this.scenarioId),
    createdAt: createdAt ?? this.createdAt,
  );

  factory Transaction.fromMap(Map<String, Object?> map) => Transaction(
    id: map['id'] as int?,
    amountMinor: map['amount']! as int,
    currency: map['currency']! as String,
    type:
        TransactionType.fromCode(map['type'] as String?) ??
        TransactionType.expense,
    category:
        TransactionCategory.fromCode(map['category'] as String?) ??
        TransactionCategory.otherExpense,
    description: (map['description'] as String?) ?? '',
    transactionDate: DateTime.parse(map['transaction_date']! as String),
    source:
        TransactionSource.fromCode(map['source'] as String?) ??
        TransactionSource.user,
    scenarioId: map['scenario_id'] as String?,
    createdAt: map['created_at'] == null
        ? null
        : DateTime.parse(map['created_at']! as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'amount': amountMinor,
    'currency': currency,
    'type': type.code,
    'category': category.code,
    'description': description,
    'transaction_date': _formatDate(transactionDate),
    'source': source.code,
    'scenario_id': scenarioId,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  /// Дата операции хранится без времени: `YYYY-MM-DD`.
  static String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
