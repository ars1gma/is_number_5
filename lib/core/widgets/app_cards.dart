import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_semantic_colors.dart';

/// Базовая карточка приложения.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.cardTheme;

    return Card(
      color: backgroundColor ?? base.color,
      margin: EdgeInsets.zero,
      shape: borderColor == null
          ? base.shape
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(color: borderColor!),
            ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Карточка финансовой подсказки.
///
/// Структура объясняет пользователю три вещи: что заметили, почему это важно
/// и что можно попробовать. Это требование объяснимости подсказок.
class InsightCard extends StatelessWidget {
  const InsightCard({
    super.key,
    required this.title,
    required this.whatNoticed,
    required this.whyItMatters,
    required this.suggestion,
    this.onDetails,
  });

  final String title;
  final String whatNoticed;
  final String whyItMatters;
  final String suggestion;

  /// Необязательное действие: показать подробнее или открыть обучение.
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics = AppSemanticColors.of(context);

    return AppCard(
      backgroundColor: theme.colorScheme.primary.withValues(
        alpha: AppOpacity.selected,
      ),
      borderColor: theme.colorScheme.primary.withValues(
        alpha: AppOpacity.outline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                size: AppIconSize.md,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InsightRow(
            label: 'Что заметили',
            text: whatNoticed,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          _InsightRow(
            label: 'Почему это важно',
            text: whyItMatters,
            color: semantics.warningText,
          ),
          const SizedBox(height: AppSpacing.sm),
          _InsightRow(
            label: 'Что можно попробовать',
            text: suggestion,
            color: semantics.accentText,
          ),
          if (onDetails != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onDetails,
                child: const Text('Подробнее'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.label,
    required this.text,
    required this.color,
  });

  final String label;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 34,
          margin: const EdgeInsets.only(top: 2, right: AppSpacing.sm),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(text, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
