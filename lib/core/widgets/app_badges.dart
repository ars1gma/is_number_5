import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_semantic_colors.dart';

/// Компактная пометка рядом с элементом: источник операции, статус цели,
/// тег достижения.
///
/// Плашка занимает одну строку: длинная подпись обрезается многоточием, чтобы
/// строка списка не меняла высоту.
///
/// Цвет заливки и цвет подписи задаются отдельно. Если тон не читается как
/// текст на светлом фоне, передай пару из [AppSemanticColors]:
///
/// ```dart
/// final semantics = AppSemanticColors.of(context);
/// AppBadge(
///   label: 'учебная',
///   color: semantics.accent,
///   textColor: semantics.accentText,
/// );
/// ```
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.color,
    this.textColor,
    this.icon,
  });

  final String label;

  /// Цвет заливки. По умолчанию — основной цвет темы.
  final Color? color;

  /// Цвет подписи и иконки. По умолчанию совпадает с [color].
  final Color? textColor;

  /// Необязательная иконка слева от подписи.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = color ?? theme.colorScheme.primary;
    final foreground = textColor ?? fill;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: fill.withValues(alpha: AppOpacity.tint),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppIconSize.sm, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
