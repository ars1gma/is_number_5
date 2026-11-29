/// Работа с денежными значениями.
///
/// Деньги всегда хранятся целыми числами в минимальных единицах валюты
/// (например, в центах). Дробные типы для денег не используются: они дают
/// ошибки округления.
abstract final class Money {
  /// Количество знаков после запятой в минимальной единице.
  static const int minorUnitsPerMajor = 100;

  /// Преобразует введённую пользователем строку в минимальные единицы.
  ///
  /// Принимает `1234`, `1234,5`, `1234.56` и пробелы внутри числа.
  /// Возвращает `null`, если строку нельзя разобрать или значение
  /// отрицательное либо слишком большое.
  static int? parseToMinor(String? input) {
    if (input == null) return null;

    final normalized = input
        .trim()
        .replaceAll('\u00A0', '')
        .replaceAll(' ', '')
        .replaceAll(',', '.');

    if (normalized.isEmpty) return null;

    final value = double.tryParse(normalized);
    if (value == null || value.isNaN || value.isInfinite || value < 0) {
      return null;
    }

    // Округляем до минимальной единицы, чтобы 0.1 + 0.2 не превращалось
    // в неожиданное значение.
    final minor = (value * minorUnitsPerMajor).round();
    if (minor < 0) return null;
    return minor;
  }

  /// Форматирует минимальные единицы в строку вида `1 234,56`.
  ///
  /// Разделитель разрядов — неразрывный пробел, разделитель дробной части —
  /// запятая.
  static String formatMinor(int minor, {bool withSign = false}) {
    final negative = minor < 0;
    final absolute = minor.abs();
    final major = absolute ~/ minorUnitsPerMajor;
    final cents = absolute % minorUnitsPerMajor;
    final digits = major.toString();

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('\u00A0');
      }
      buffer.write(digits[i]);
    }

    final centsText = cents.toString().padLeft(2, '0');
    final sign = negative ? '−' : (withSign ? '+' : '');
    return '$sign$buffer,$centsText';
  }

  /// Форматирует минимальные единицы вместе с кодом валюты.
  ///
  /// Валюта в примерах условная, окончательная не утверждена.
  static String formatWithCurrency(int minor, String currency) =>
      '${formatMinor(minor)} $currency';

  /// Склоняет слово «рубль»/«евро»-независимое слово «единица» по числу.
  ///
  /// Используется в текстах, где нельзя обойтись числом.
  static String pluralize(int value, String one, String few, String many) {
    final absolute = value.abs() % 100;
    final last = absolute % 10;
    if (absolute > 10 && absolute < 20) return many;
    if (last == 1) return one;
    if (last >= 2 && last <= 4) return few;
    return many;
  }
}
