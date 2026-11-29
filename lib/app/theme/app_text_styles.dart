import 'package:flutter/material.dart';

/// Текстовые стили приложения.
///
/// Задаются через [TextTheme] темы, поэтому экраны не создают стили вручную.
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

  /// Крупное число: сумма накоплений, процент прогресса.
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
