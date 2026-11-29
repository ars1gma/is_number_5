/// Границы и общие значения интерфейса.
///
/// Здесь только те числа, которые действительно повторяются на разных экранах.
/// Если значение нужно в одном месте — держим его рядом с этим местом.
abstract final class AppSpacing {
  /// Минимальный отступ, например между иконкой и подписью.
  static const double xs = 4;

  /// Отступ внутри плотных элементов.
  static const double sm = 8;

  /// Базовый отступ между связанными элементами.
  static const double md = 16;

  /// Отступ между смысловыми блоками.
  static const double lg = 24;

  /// Отступ между крупными разделами экрана.
  static const double xl = 32;

  /// Горизонтальные поля содержимого экрана.
  static const double screenHorizontal = 16;
}

/// Радиусы скругления.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;

  /// Скругление для «таблеток» и круглых индикаторов.
  static const double pill = 999;
}

/// Общие ограничения данных. Используются и в валидации, и в подсказках.
abstract final class AppLimits {
  /// Максимальная длина названия цели или описания операции.
  static const int textMaxLength = 120;

  /// Максимальная сумма операции в минимальных единицах валюты.
  ///
  /// Ограничение защищает от случайного ввода лишних нулей.
  static const int maxAmountMinor = 1000000000000; // 10 000 000 000.00

  /// Сколько дней вперёд можно поставить срок цели.
  static const int goalMaxDaysAhead = 365 * 30;
}
