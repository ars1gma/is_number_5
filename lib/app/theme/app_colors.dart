import 'package:flutter/material.dart';

/// Палитра приложения FinBuddy (с маскотом Финни).
abstract final class AppColors {
  /// Основной цвет бренда (тёплый хвойный FinBuddy).
  static const Color primary = Color(0xFF426B55);
  static const Color primaryDark = Color(0xFF293C30);

  /// Светлая мятная подложка.
  static const Color primaryLight = Color(0xFFE2F0E5);

  /// Акцент для прогресса и достижений.
  static const Color accent = Color(0xFF426B55);
  static const Color accentLight = Color(0xFFB9DCC5);
  static const Color accentText = Color(0xFF293C30);

  /// Дополнительные пастельные акценты из макета (персиковый и лавандовый).
  static const Color peach = Color(0xFFFFE9D9);
  static const Color lavender = Color(0xFFEDE9F8);

  /// Фон и поверхности.
  static const Color background = Color(0xFFF5F8F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF5EC);

  /// Текст.
  static const Color textPrimary = Color(0xFF293C30);
  static const Color textSecondary = Color(0xFF5C6B61);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textDisabled = Color(0xFF87968A);

  /// Границы и разделители.
  static const Color border = Color(0xFFD5E3D9);

  /// Смысловые цвета.
  static const Color success = Color(0xFF426B55);
  static const Color warning = Color(0xFFE0A106);
  static const Color error = Color(0xFFD14343);
  static const Color info = Color(0xFF426B55);
  static const Color warningText = Color(0xFF8A6100);

  /// Доход и расход.
  static const Color income = Color(0xFF426B55);
  static const Color expense = error;

  /// Тёмная тема.
  static const Color darkBackground = Color(0xFF121A16);
  static const Color darkSurface = Color(0xFF1A2520);
  static const Color darkSurfaceMuted = Color(0xFF23322B);
  static const Color darkTextPrimary = Color(0xFFF2F6F3);
  static const Color darkTextSecondary = Color(0xFFA5B5AA);
  static const Color darkTextDisabled = Color(0xFF6B7B70);
  static const Color darkBorder = Color(0xFF2F4239);

  static const Color darkAccent = Color(0xFF7EC49B);
  static const Color darkWarning = Color(0xFFF0B429);
  static const Color darkError = Color(0xFFF06A6A);
  static const Color darkInfo = Color(0xFFB9DCC5);
}

abstract final class AppOpacity {
  static const double selected = 0.08;
  static const double message = 0.10;
  static const double tint = 0.16;
  static const double navigation = 0.22;
  static const double outline = 0.24;
  static const double messageBorder = 0.30;
  static const double disabled = 0.5;
}
