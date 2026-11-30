import 'package:flutter/material.dart';

import '../../core/constants/app_sizes.dart';
import 'app_colors.dart';
import 'app_semantic_colors.dart';
import 'app_text_styles.dart';

/// Тема приложения.
///
/// Все экраны используют цвета, отступы и текстовые стили отсюда, чтобы
/// оформление не расходилось между разделами. Компонентные темы заполнены
/// намеренно: экран не должен настраивать вид кнопки, карточки или поля ввода
/// сам.
abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.textOnPrimary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.error,
    );

    return _base(scheme, isDark: false);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.primaryDark,
      // В тёмной теме зелёный должен быть светлее: светлый оттенок на тёмном
      // фоне читается, а базовый [AppColors.accent] — нет. Значение берём из
      // смысловых цветов, чтобы роль `secondary` и расширение темы не
      // расходились между собой.
      secondary: AppSemanticColors.dark.accent,
      surface: AppColors.darkSurface,
      error: AppColors.darkError,
    );

    return _base(scheme, isDark: true);
  }

  static ThemeData _base(ColorScheme scheme, {required bool isDark}) {
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final scaffold = isDark ? AppColors.darkBackground : AppColors.background;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final surfaceMuted = isDark
        ? AppColors.darkSurfaceMuted
        : AppColors.surfaceMuted;
    final disabled = isDark
        ? AppColors.darkTextDisabled
        : AppColors.textDisabled;
    final semantics = isDark ? AppSemanticColors.dark : AppSemanticColors.light;

    final textTheme = TextTheme(
      headlineMedium: AppTextStyles.headline.copyWith(color: textColor),
      titleLarge: AppTextStyles.headline.copyWith(color: textColor),
      titleMedium: AppTextStyles.title.copyWith(color: textColor),
      titleSmall: AppTextStyles.subtitle.copyWith(color: textColor),
      bodyLarge: AppTextStyles.body.copyWith(color: textColor),
      bodyMedium: AppTextStyles.body.copyWith(color: textColor),
      bodySmall: AppTextStyles.caption.copyWith(color: secondaryText),
      labelLarge: AppTextStyles.button,
      labelMedium: AppTextStyles.label.copyWith(color: secondaryText),
      labelSmall: AppTextStyles.caption.copyWith(color: secondaryText),
      displaySmall: AppTextStyles.number.copyWith(color: textColor),
    );

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: border),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      disabledColor: disabled,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[semantics],
      appBarTheme: AppBarThemeData(
        backgroundColor: scaffold,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: AppTextStyles.title.copyWith(color: textColor),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        titleTextStyle: AppTextStyles.headline.copyWith(color: textColor),
        contentTextStyle: AppTextStyles.body.copyWith(color: secondaryText),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // Ширина конечная: `Size.fromHeight` даёт `Size(double.infinity, h)`,
          // и кнопка требует бесконечную ширину. В `Row` это ломает layout,
          // а полную ширину задаёт `expand` в AppPrimaryButton/AppSecondaryButton.
          minimumSize: const Size(64, AppControlSize.buttonHeight),
          textStyle: AppTextStyles.button,
          shape: buttonShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          // Ширина конечная: `Size.fromHeight` даёт `Size(double.infinity, h)`,
          // и кнопка требует бесконечную ширину. В `Row` это ломает layout,
          // а полную ширину задаёт `expand` в AppPrimaryButton/AppSecondaryButton.
          minimumSize: const Size(64, AppControlSize.buttonHeight),
          textStyle: AppTextStyles.button,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          // Ширина конечная: `Size.fromHeight` даёт `Size(double.infinity, h)`,
          // и кнопка требует бесконечную ширину. В `Row` это ломает layout,
          // а полную ширину задаёт `expand` в AppPrimaryButton/AppSecondaryButton.
          minimumSize: const Size(64, AppControlSize.buttonHeight),
          textStyle: AppTextStyles.button,
          side: BorderSide(color: border),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: AppTextStyles.button),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        extendedTextStyle: AppTextStyles.button,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primary.withValues(
            alpha: AppOpacity.tint,
          ),
          // В светлой теме основной цвет тёмный, в тёмной — светлый,
          // поэтому подпись выбранного сегмента всегда берём из схемы.
          selectedForegroundColor: scheme.primary,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppTextStyles.subtitle,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isDark ? surfaceMuted : surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: AppTextStyles.body.copyWith(color: secondaryText),
        floatingLabelStyle: AppTextStyles.caption.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: AppTextStyles.body.copyWith(color: disabled),
        helperStyle: AppTextStyles.caption.copyWith(color: secondaryText),
        errorStyle: AppTextStyles.caption.copyWith(color: semantics.error),
        counterStyle: AppTextStyles.caption.copyWith(color: secondaryText),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: semantics.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: semantics.error, width: 2),
        ),
        disabledBorder: fieldBorder.copyWith(
          borderSide: BorderSide(
            color: disabled.withValues(alpha: AppOpacity.disabled),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: isDark ? surfaceMuted : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primary.withValues(alpha: AppOpacity.navigation),
        elevation: 0,
        height: AppControlSize.navigationBar,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.caption.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : secondaryText,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      listTileTheme: ListTileThemeData(shape: buttonShape),
    );
  }
}
