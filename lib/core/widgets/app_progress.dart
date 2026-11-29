import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../../app/theme/app_colors.dart';
import '../utils/money.dart';

/// Индикатор прогресса цели: полоса, процент и подписи сумм.
class GoalProgressBar extends StatelessWidget {
  const GoalProgressBar({
    super.key,
    required this.percent,
    required this.value,
    this.currency,
    this.currentAmountMinor,
    this.targetAmountMinor,
  });

  /// Процент выполнения от 0 до 100.
  final int percent;

  /// Доля выполнения от 0.0 до 1.0 для полосы.
  final double value;

  final String? currency;
  final int? currentAmountMinor;
  final int? targetAmountMinor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = percent >= 100;
    final color = reached ? AppColors.accent : theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            color: color,
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            if (currentAmountMinor != null && targetAmountMinor != null)
              Expanded(
                child: Text(
                  '${Money.formatMinor(currentAmountMinor!)}'
                  '${currency == null ? '' : ' $currency'} '
                  'из ${Money.formatMinor(targetAmountMinor!)}'
                  '${currency == null ? '' : ' $currency'}',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              const Spacer(),
            Text(
              '$percent%',
              style: theme.textTheme.titleSmall?.copyWith(color: color),
            ),
          ],
        ),
      ],
    );
  }
}

/// Сводный индикатор обучения: пройдено уроков из общего числа.
class LearningProgressBar extends StatelessWidget {
  const LearningProgressBar({
    super.key,
    required this.completed,
    required this.total,
  });

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            color: AppColors.accent,
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Пройдено $completed из $total',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
