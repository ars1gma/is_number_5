import 'package:flutter/material.dart';

/// Текстовые стили приложения.
///
/// Задаются через [TextTheme] темы, поэтому экраны не создают стили вручную.
/// Соответствие «стиль → роль в теме»:
///
/// | Стиль | Роль в `Theme.of(context).textTheme` | Где использовать |
/// |---|---|---|
/// | [headline] | `headlineMedium`, `headlineLarge` | заголовок экрана |
/// | [title] | `titleMedium` | заголовок карточки, секции |
/// | [subtitle] | `titleSmall` | подзаголовок, акцентная подпись |
/// | [body] | `bodyMedium`, `bodyLarge` | обычный текст |
/// | [caption] | `bodySmall`, `labelSmall` | пояснения, подписи |
/// | [label] | `labelMedium` | бейджи и мелкие пометки |
/// | [number] | `displaySmall` | суммы и проценты |
/// | [button] | `labelLarge` | подпись на кнопке |
///
/// Стили не содержат цвет: его добавляет тема (`copyWith(color: ...)`), иначе
/// текст не переключится между светлой и тёмной темой.
abstract final class AppTextStyles {
  /// Заголовок экрана или крупного блока.
  static const TextStyle headline = TextStyle(
    fontSize: 24,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Заголовок карточки или секции.
  static const TextStyle title = TextStyle(
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  /// Подзаголовок и акцентная подпись.
  static const TextStyle subtitle = TextStyle(
    fontSize: 15,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );

  /// Обычный текст.
  static const TextStyle body = TextStyle(fontSize: 15, height: 1.45);

  /// Второстепенный текст: пояснения, подписи под полями.
  static const TextStyle caption = TextStyle(fontSize: 13, height: 1.4);

  /// Мелкая пометка: бейдж источника операции, тег, статус.
  ///
  /// Кегль меньше [caption], но с полужирным начертанием — такую подпись
  /// видно в цветной плашке.
  static const TextStyle label = TextStyle(
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );

  /// Крупное число: сумма накоплений, процент прогресса.
  ///
  /// Табличные цифры включены намеренно: без них число «дрожит» при
  /// обновлении, потому что у цифр разная ширина.
  static const TextStyle number = TextStyle(
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Подпись на кнопке.
  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
}
