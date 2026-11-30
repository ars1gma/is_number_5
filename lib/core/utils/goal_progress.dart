/// Расчёт прогресса цели накопления.
///
/// Логика отделена от интерфейса, чтобы её можно было проверить тестами
/// независимо от экранов.
class GoalProgress {
  const GoalProgress({
    required this.targetAmountMinor,
    required this.currentAmountMinor,
  });

  /// Целевая сумма в минимальных единицах валюты.
  final int targetAmountMinor;

  /// Накопленная сумма в минимальных единицах валюты.
  final int currentAmountMinor;

  /// Накоплено ли уже достаточно.
  ///
  /// При некорректной целевой сумме цель не считается достигнутой — так же,
  /// как [ratio] и [percent] возвращают 0 в этом случае.
  bool get isReached =>
      targetAmountMinor > 0 && currentAmountMinor >= targetAmountMinor;

  /// Сколько осталось накопить. Никогда не бывает отрицательным.
  int get remainingAmountMinor {
    final remaining = targetAmountMinor - currentAmountMinor;
    return remaining > 0 ? remaining : 0;
  }

  /// Доля выполнения от 0.0 до 1.0.
  ///
  /// Если целевая сумма некорректна (ноль или отрицательная), возвращает 0.0:
  /// делить на неё нельзя, а показывать бесконечный прогресс бессмысленно.
  double get ratio {
    if (targetAmountMinor <= 0) return 0;
    final value = currentAmountMinor / targetAmountMinor;
    if (value.isNaN) return 0;
    if (value < 0) return 0;
    if (value > 1) return 1;
    return value;
  }

  /// Процент выполнения, округлённый до целого, от 0 до 100.
  int get percent => (ratio * 100).round();

  /// Процент для индикатора: значение всегда в допустимом диапазоне.
  double get indicatorValue => ratio;
}
