import 'package:finance_assistant/core/utils/money.dart';
import 'package:finance_assistant/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.parseToMinor', () {
    test('разбирает целое число', () {
      expect(Money.parseToMinor('1000'), 100000);
    });

    test('разбирает запятую как десятичный разделитель', () {
      expect(Money.parseToMinor('1234,5'), 123450);
    });

    test('разбирает точку как десятичный разделитель', () {
      expect(Money.parseToMinor('1234.56'), 123456);
    });

    test('игнорирует пробелы и неразрывные пробелы', () {
      expect(Money.parseToMinor('1 234,56'), 123456);
      expect(Money.parseToMinor('1\u00A0234,56'), 123456);
    });

    test('округляет дробную часть до минимальной единицы', () {
      expect(Money.parseToMinor('0.005'), 1);
      expect(Money.parseToMinor('0.004'), 0);
    });

    test('возвращает null для некорректных значений', () {
      expect(Money.parseToMinor(null), isNull);
      expect(Money.parseToMinor(''), isNull);
      expect(Money.parseToMinor('abc'), isNull);
      expect(Money.parseToMinor('-100'), isNull);
    });

    test('не использует float для денег', () {
      // 0.1 + 0.2 в дробных числах даёт 0.30000000000000004.
      final a = Money.parseToMinor('0.1')!;
      final b = Money.parseToMinor('0.2')!;
      expect(a + b, 30);
    });
  });

  group('Money.formatMinor', () {
    test('добавляет разделитель разрядов', () {
      expect(Money.formatMinor(123456), '1\u00A0234,56');
    });

    test('дополняет копейки нулём', () {
      expect(Money.formatMinor(1050), '10,50');
    });

    test('показывает ноль', () {
      expect(Money.formatMinor(0), '0,00');
    });

    test('показывает знак по запросу', () {
      expect(Money.formatMinor(500, withSign: true), '+5,00');
      expect(Money.formatMinor(-500), '−5,00');
    });

    test('форматирует вместе с валютой', () {
      expect(Money.formatWithCurrency(80000, 'EUR'), '800,00 EUR');
    });
  });

  group('Validators', () {
    test('проверяет пустое название', () {
      expect(Validators.title(''), isNotNull);
      expect(Validators.title('   '), isNotNull);
      expect(Validators.title('Поездка'), isNull);
    });

    test('ограничивает длину названия', () {
      expect(Validators.title('a' * 121), isNotNull);
      expect(Validators.title('a' * 120), isNull);
    });

    test('проверяет сумму', () {
      expect(Validators.amountMinor(null), isNotNull);
      expect(Validators.amountMinor(0), isNotNull);
      expect(Validators.amountMinor(-1), isNotNull);
      expect(Validators.amountMinor(100), isNull);
    });

    test('не принимает дату операции в будущем', () {
      final now = DateTime(2026, 11, 29);
      expect(
        Validators.transactionDate(DateTime(2026, 12, 1), now: now),
        isNotNull,
      );
      expect(
        Validators.transactionDate(DateTime(2026, 11, 29), now: now),
        isNull,
      );
      expect(
        Validators.transactionDate(DateTime(2026, 1, 1), now: now),
        isNull,
      );
    });

    test('не принимает срок цели в прошлом', () {
      final now = DateTime(2026, 11, 29);
      expect(
        Validators.targetDate(DateTime(2026, 1, 1), now: now),
        isNotNull,
      );
      expect(
        Validators.targetDate(DateTime(2027, 1, 1), now: now),
        isNull,
      );
      expect(Validators.targetDate(null, now: now), isNull);
    });
  });
}
