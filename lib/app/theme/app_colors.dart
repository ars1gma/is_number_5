import 'package:flutter/material.dart';

/// Палитра приложения.
///
/// Направление: спокойные «финансовые» экраны с акцентом на главное действие.
/// Базовый цвет — глубокий синий, акцент — тёплый зелёный для прогресса
/// и успешных действий.
///
/// Правила:
///
/// - на экранах берём цвета из темы: `Theme.of(context).colorScheme` или
///   [AppSemanticColors]. Прямое обращение к [AppColors] допустимо только
///   внутри виджетов дизайн-системы;
/// - у каждой заливки есть пара «тон для текста», если базовый тон не
///   проходит по контрасту 4.5:1 на светлом фоне: [accentText], [warningText];
/// - тёмная тема не переиспользует светлые тона текста и границ, у неё свои
///   значения (`dark*`).
abstract final class AppColors {
  /// Основной цвет бренда.
  static const Color primary = Color(0xFF2E5AAC);
  static const Color primaryDark = Color(0xFF1B3A75);

  /// Светлая подложка основного цвета: дорожка прогресса, фон плашки.
  static const Color primaryLight = Color(0xFFDCE6F8);

  /// Акцент для прогресса, выполненных заданий и достижений.
  ///
  /// Годится для заливок и крупных иконок. Для мелкого текста на светлом
  /// фоне используй [accentText]: у [accent] контраст 3.4:1, этого мало.
  static const Color accent = Color(0xFF2E9E6B);
  static const Color accentLight = Color(0xFFDCF2E7);

  /// Акцент, читаемый как текст на светлом фоне (контраст 5.3:1).
  static const Color accentText = Color(0xFF1E7A50);

  /// Фон и поверхности.
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFF1F7);

  /// Текст.
  static const Color textPrimary = Color(0xFF1B1F27);
  static const Color textSecondary = Color(0xFF5C6472);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  /// Неактивные элементы и подписи отключённых кнопок.
  static const Color textDisabled = Color(0xFF9AA2B1);

  /// Границы и разделители.
  static const Color border = Color(0xFFDFE3EC);

  /// Смысловые цвета.
  ///
  /// [success] совпадает с [accent] — это один и тот же зелёный, разные
  /// только названия: «акцент» для прогресса, «успех» для результата.
  static const Color success = accent;
  static const Color warning = Color(0xFFE0A106);
  static const Color error = Color(0xFFD14343);
  static const Color info = Color(0xFF2E5AAC);

  /// Предупреждение, читаемое как текст на светлом фоне (контраст 5.5:1).
  ///
  /// У [warning] контраст 2.3:1: он подходит только для заливок, иконок
  /// и линий.
  static const Color warningText = Color(0xFF8A6100);

  /// Доход и расход на экране финансов.
  ///
  /// На экранах берём из схемы темы: `colorScheme.secondary` для дохода,
  /// `colorScheme.error` для расхода — так работают оба режима.
  static const Color income = accent;
  static const Color expense = error;

  /// Тёмная тема.
  static const Color darkBackground = Color(0xFF14171E);
  static const Color darkSurface = Color(0xFF1D2129);
  static const Color darkSurfaceMuted = Color(0xFF262B35);
  static const Color darkTextPrimary = Color(0xFFF1F3F7);
  static const Color darkTextSecondary = Color(0xFFA5ADBC);
  static const Color darkTextDisabled = Color(0xFF6E7686);
  static const Color darkBorder = Color(0xFF333A47);

  /// Смысловые цвета тёмной темы: светлее светлых, чтобы читались
  /// на тёмной поверхности.
  static const Color darkAccent = Color(0xFF4CC38A);
  static const Color darkWarning = Color(0xFFF0B429);
  static const Color darkError = Color(0xFFF06A6A);
  static const Color darkInfo = Color(0xFF8FB2F0);
}

/// Доли прозрачности для подложек, рамок и индикаторов.
///
/// Одна и та же роль должна выглядеть одинаково на всех экранах, поэтому
/// вместо чисел `0.06`, `0.12` в виджетах берём значения отсюда.
abstract final class AppOpacity {
  /// Подложка выбранного элемента: выбранная карточка, активный профиль.
  static const double selected = 0.06;

  /// Фон информационного сообщения.
  static const double message = 0.08;

  /// Подложка бейджа, дорожка индикатора прогресса.
  static const double tint = 0.12;

  /// Индикатор активного раздела в нижней навигации.
  static const double navigation = 0.14;

  /// Рамка акцентной карточки.
  static const double outline = 0.20;

  /// Рамка информационного сообщения.
  static const double messageBorder = 0.28;

  /// Граница отключённого поля ввода.
  static const double disabled = 0.5;
}
