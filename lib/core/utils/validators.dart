import '../constants/app_sizes.dart';
import 'money.dart';

/// Проверки пользовательского ввода.
///
/// Возвращают `null`, если значение корректно, и текст ошибки, если нет.
/// Тексты показываются прямо под полем ввода.
abstract final class Validators {
  /// Проверка названия: не пустое и не слишком длинное.
  static String? title(String? value, {String fieldName = 'Название'}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$fieldName не может быть пустым';
    if (text.length > AppLimits.textMaxLength) {
      return '$fieldName слишком длинное: максимум '
          '${AppLimits.textMaxLength} символов';
    }
    return null;
  }

  /// Проверка описания: поле необязательное, но ограничено по длине.
  static String? optionalDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > AppLimits.textMaxLength) {
      return 'Описание слишком длинное: максимум '
          '${AppLimits.textMaxLength} символов';
    }
    return null;
  }

  /// Проверка суммы в минимальных единицах.
  static String? amountMinor(int? minor) {
    if (minor == null) return 'Введите сумму';
    if (minor <= 0) return 'Сумма должна быть больше нуля';
    if (minor > AppLimits.maxAmountMinor) return 'Слишком большая сумма';
    return null;
  }

  /// Проверка суммы, введённой текстом.
  static String? amountText(String? value) =>
      amountMinor(Money.parseToMinor(value));

  /// Проверка срока цели.
  ///
  /// Срок необязателен, но если указан — должен быть в будущем.
  static String? targetDate(DateTime? value, {DateTime? now}) {
    if (value == null) return null;
    final today = _dateOnly(now ?? DateTime.now());
    final date = _dateOnly(value);
    if (date.isBefore(today)) return 'Дата не может быть в прошлом';
    final limit = today.add(const Duration(days: AppLimits.goalMaxDaysAhead));
    if (date.isAfter(limit)) return 'Слишком далёкая дата';
    return null;
  }

  /// Проверка даты операции.
  ///
  /// Операцию можно записать сегодня или задним числом, но не в будущем.
  static String? transactionDate(DateTime? value, {DateTime? now}) {
    if (value == null) return 'Укажите дату';
    final today = _dateOnly(now ?? DateTime.now());
    if (_dateOnly(value).isAfter(today)) {
      return 'Дата операции не может быть в будущем';
    }
    return null;
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
