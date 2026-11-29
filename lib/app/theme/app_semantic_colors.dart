import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Смысловые цвета, подобранные под текущую яркость темы.
///
/// В Material-схеме есть только `primary`, `secondary` и `error`, поэтому
/// остальные смыслы (успех, предупреждение, подсказка) живут здесь.
/// Виджеты берут цвета через [of], а не из палитры напрямую: так один и тот же
/// виджет выглядит правильно и в светлой, и в тёмной теме.
///
/// У части цветов есть пара «тон для текста»:
///
/// - [accent]/[accentText] — зелёный;
/// - [warning]/[warningText] — жёлтый.
///
/// Базовые тона рассчитаны на заливки, иконки и линии. Как текст на светлом
/// фоне они дают контраст меньше 4.5:1, поэтому для текста (в том числе для
/// заголовка сообщения) бери `*Text`. У [error] и [info] отдельной пары нет:
/// они проходят по контрасту в обеих темах.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.accent,
    required this.accentText,
    required this.warning,
    required this.warningText,
    required this.error,
    required this.info,
  });

  /// Зелёный акцент: прогресс, выполненные задания, достижения.
  final Color accent;

  /// Зелёный, читаемый как текст и мелкая иконка.
  final Color accentText;

  /// Предупреждение: заливка и иконка.
  final Color warning;

  /// Предупреждение, читаемое как текст.
  final Color warningText;

  /// Ошибка: заливка, иконка, текст.
  final Color error;

  /// Нейтральная подсказка: заливка, иконка, текст.
  final Color info;

  /// Набор для светлой темы.
  static const AppSemanticColors light = AppSemanticColors(
    accent: AppColors.accent,
    accentText: AppColors.accentText,
    warning: AppColors.warning,
    warningText: AppColors.warningText,
    error: AppColors.error,
    info: AppColors.info,
  );

  /// Набор для тёмной темы.
  static const AppSemanticColors dark = AppSemanticColors(
    accent: AppColors.darkAccent,
    accentText: AppColors.darkAccent,
    warning: AppColors.darkWarning,
    warningText: AppColors.darkWarning,
    error: AppColors.darkError,
    info: AppColors.darkInfo,
  );

  /// Цвета текущей темы.
  ///
  /// Если тему собрали без расширения (например, в тесте виджета), вернётся
  /// светлый набор — интерфейс не сломается.
  static AppSemanticColors of(BuildContext context) =>
      Theme.of(context).extension<AppSemanticColors>() ?? light;

  @override
  AppSemanticColors copyWith({
    Color? accent,
    Color? accentText,
    Color? warning,
    Color? warningText,
    Color? error,
    Color? info,
  }) {
    return AppSemanticColors(
      accent: accent ?? this.accent,
      accentText: accentText ?? this.accentText,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      error: error ?? this.error,
      info: info ?? this.info,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      accent: Color.lerp(accent, other.accent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}
