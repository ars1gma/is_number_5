import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_progress.dart';

/// Экран результата урока.
///
/// Показывает процент правильных ответов, выбранные и правильные варианты с
/// объяснениями и позволяет пройти урок заново. Разбор ответов — требование
/// продукта: урок должен учить, а не просто выставлять оценку.
class LessonResultScreen extends StatelessWidget {
  const LessonResultScreen({
    super.key,
    required this.lessonSlug,
    this.score,
  });

  final String lessonSlug;

  /// Процент правильных ответов. `null`, если урок ещё не пройден.
  final int? score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = score;
    final passed = value != null && value >= 60;

    return Scaffold(
      appBar: AppBar(title: const Text('Результат')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  passed ? 'Урок пройден' : 'Урок завершён',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (value == null)
                  Text(
                    'Результат появится после прохождения урока.',
                    style: theme.textTheme.bodyMedium,
                  )
                else ...[
                  Text(
                    'Правильных ответов: $value%',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LearningProgressBar(completed: value, total: 100),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppInlineMessage(
            title: 'Разбор ответов',
            text:
                'Здесь появятся ваши ответы, правильные варианты и пояснения. '
                'Ошибиться нормально: разбор помогает понять тему спокойно.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            label: 'Пройти заново',
            icon: Icons.refresh,
            onPressed: () => context.go(AppRoutes.lesson(lessonSlug)),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: 'К карте обучения',
            onPressed: () => context.go(AppRoutes.learning),
          ),
        ],
      ),
    );
  }
}
