import 'package:flutter/material.dart';

/// Палитра приложения.
///
/// Направление: спокойные «финансовые» экраны с акцентом на главное действие.
/// Базовый цвет — глубокий синий, акцент — тёплый зелёный для прогресса
/// и успешных действий.
abstract final class AppColors {
  /// Основной цвет бренда.
  static const Color primary = Color(0xFF2E5AAC);
  static const Color primaryDark = Color(0xFF1B3A75);
  static const Color primaryLight = Color(0xFFDCE6F8);

  /// Акцент для прогресса, выполненных заданий и достижений.
  static const Color accent = Color(0xFF2E9E6B);
  static const Color accentLight = Color(0xFFDCF2E7);

  /// Фон и поверхности.
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFF1F7);

  /// Текст.
  static const Color textPrimary = Color(0xFF1B1F27);
  static const Color textSecondary = Color(0xFF5C6472);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  /// Границы и разделители.
  static const Color border = Color(0xFFDFE3EC);

  /// Смысловые цвета.
  static const Color success = Color(0xFF2E9E6B);
  static const Color warning = Color(0xFFE0A106);
  static const Color error = Color(0xFFD14343);
  static const Color info = Color(0xFF2E5AAC);

  /// Доход и расход на экране финансов.
  static const Color income = Color(0xFF2E9E6B);
  static const Color expense = Color(0xFFD14343);

  /// Тёмная тема.
  static const Color darkBackground = Color(0xFF14171E);
  static const Color darkSurface = Color(0xFF1D2129);
  static const Color darkSurfaceMuted = Color(0xFF262B35);
  static const Color darkTextPrimary = Color(0xFFF1F3F7);
  static const Color darkTextSecondary = Color(0xFFA5ADBC);
  static const Color darkBorder = Color(0xFF333A47);
}
