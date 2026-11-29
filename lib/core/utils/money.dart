import 'currency.dart';

/// Работа с денежными значениями.
///
/// Деньги всегда хранятся целыми числами в минимальных единицах валюты, а не
/// дробными: `double` даёт ошибки округления. Для рубля минимальная единица —
/// копейка, но в интерфейсе суммы по умолчанию показываются целыми рублями.
abstract final class Money {
  /// Делитель между обычной и минимальной единицей валюты.
  ///
  /// Для рубля это 100: одна копейка — это `1`, один рубль — `100`.
  static const int minorUnitsPerMajor = 100;

  /// Сколько знаков после запятой показывать в интерфейсе.
  ///
  /// Берётся из [Currency.decimalDigits].
  static int get decimalDigits => Currency.decimalDigits;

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

  /// Строка для подстановки в поле ввода.
  ///
  /// В отличие от [formatMinor] не добавляет разделитель разрядов и знак
  /// минуса, поэтому значение можно отредактировать и сохранить обратно.
  /// Копейки опускаются, если сумма целая: «1234», а не «1234,00».
  static String toEditableString(int minor) {
    final negative = minor < 0;
    final absolute = minor.abs();
    final major = absolute ~/ minorUnitsPerMajor;
    final minorPart = absolute % minorUnitsPerMajor;
    final sign = negative ? '-' : '';
    if (minorPart == 0) return '$sign$major';
    return '$sign$major,${minorPart.toString().padLeft(2, '0')}';
  }

  /// Форматирует минимальные единицы в строку вида `1 234` или `1 234,56`.
  ///
  /// Разделитель разрядов — неразрывный пробел, разделитель дробной части —
  /// запятая.
  static String formatMinor(int minor, {bool withSign = false}) {
    final negative = minor < 0;
    final absolute = minor.abs();
    final major = absolute ~/ minorUnitsPerMajor;
    final minorPart = absolute % minorUnitsPerMajor;
    final digits = decimalDigits;

    final buffer = StringBuffer();
    final majorDigits = major.toString();
    for (var i = 0; i < majorDigits.length; i++) {
      if (i > 0 && (majorDigits.length - i) % 3 == 0) {
        buffer.write('\u00A0');
      }
      buffer.write(majorDigits[i]);
    }

    if (digits > 0) {
      buffer.write(',');
      buffer.write(minorPart.toString().padLeft(2, '0'));
    }

    final sign = negative ? '−' : (withSign ? '+' : '');
    return '$sign$buffer';
  }

  /// Форматирует минимальные единицы вместе с символом валюты.
  ///
  /// Например: `12 000 ₽`.
  static String formatWithCurrency(
    int minor, [
    String? currencyCode,
  ]) => '${formatMinor(minor)} ${_symbolFor(currencyCode)}';

  /// Символ валюты по коду. Для неизвестного кода возвращается сам код.
  static String _symbolFor(String? currencyCode) {
    if (currencyCode == null || currencyCode == Currency.code) {
      return Currency.symbol;
    }
    return currencyCode;
  }

  /// Склоняет слово по числу: `1 рубль`, `2 рубля`, `5 рублей`.
  ///
  /// Нужно для текстов вида «осталось накопить 5 000 рублей».
  static String pluralize(int value, String one, String few, String many) {
    final absolute = value.abs() % 100;
    final last = absolute % 10;
    if (absolute > 10 && absolute < 20) return many;
    if (last == 1) return one;
    if (last >= 2 && last <= 4) return few;
    return many;
  }
}
