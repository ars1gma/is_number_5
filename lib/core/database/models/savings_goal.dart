import '../../utils/goal_progress.dart';

/// Статус цели накопления.
enum SavingsGoalStatus {
  active('ACTIVE', 'Активная'),
  completed('COMPLETED', 'Достигнута'),
  archived('ARCHIVED', 'В архиве');

  const SavingsGoalStatus(this.code, this.title);

  final String code;
  final String title;

  static SavingsGoalStatus? fromCode(String? code) {
    if (code == null) return null;
    for (final value in SavingsGoalStatus.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}

/// Цель накопления.
class SavingsGoal {
  const SavingsGoal({
    this.id,
    required this.title,
    this.description = '',
    required this.targetAmountMinor,
    required this.currentAmountMinor,
    required this.currency,
    this.targetDate,
    this.status = SavingsGoalStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String title;
  final String description;
  final int targetAmountMinor;
  final int currentAmountMinor;
  final String currency;

  /// Желаемая дата достижения. Может быть не указана.
  final DateTime? targetDate;

  final SavingsGoalStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Расчёт прогресса вынесен в отдельный класс, чтобы его можно было
  /// тестировать без интерфейса.
  GoalProgress get progress => GoalProgress(
    targetAmountMinor: targetAmountMinor,
    currentAmountMinor: currentAmountMinor,
  );

  SavingsGoal copyWith({
    int? id,
    String? title,
    String? description,
    int? targetAmountMinor,
    int? currentAmountMinor,
    String? currency,
    DateTime? targetDate,
    bool clearTargetDate = false,
    SavingsGoalStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SavingsGoal(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    targetAmountMinor: targetAmountMinor ?? this.targetAmountMinor,
    currentAmountMinor: currentAmountMinor ?? this.currentAmountMinor,
    currency: currency ?? this.currency,
    targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory SavingsGoal.fromMap(Map<String, Object?> map) => SavingsGoal(
    id: map['id'] as int?,
    title: map['title']! as String,
    description: (map['description'] as String?) ?? '',
    targetAmountMinor: map['target_amount']! as int,
    currentAmountMinor: map['current_amount']! as int,
    currency: map['currency']! as String,
    targetDate: map['target_date'] == null
        ? null
        : DateTime.parse(map['target_date']! as String),
    status:
        SavingsGoalStatus.fromCode(map['status'] as String?) ??
        SavingsGoalStatus.active,
    createdAt: map['created_at'] == null
        ? null
        : DateTime.parse(map['created_at']! as String),
    updatedAt: map['updated_at'] == null
        ? null
        : DateTime.parse(map['updated_at']! as String),
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'description': description,
    'target_amount': targetAmountMinor,
    'current_amount': currentAmountMinor,
    'currency': currency,
    'target_date': targetDate == null ? null : _formatDate(targetDate!),
    'status': status.code,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
  };

  static String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
