import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_progress.dart';
import '../../../features/learning/data/progress_models.dart';
import '../../../features/learning/session/lesson_result.dart';

/// Экран результата урока.
///
/// Разбор ответов делается здесь же: видны процент, порог, выбранный вариант,
/// правильный вариант и объяснение. Повторное прохождение доступно всегда.
class LessonResultScreen extends StatelessWidget {
  const LessonResultScreen({super.key, required this.result});

  final LessonResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Результат урока')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.passed ? 'Урок пройден' : 'Урок не пройден',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: result.passed
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${result.score}%',
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Правильных ответов: ${result.correctCount} из ${result.total}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Порог — $completionThreshold%',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                LearningProgressBar(
                  completed: result.score,
                  total: maxScore,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final question in result.questions)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        question.isCorrect
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color: question.isCorrect
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.error,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          question.questionText,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Твой ответ: ${_join(question.selected)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    'Правильный ответ: ${_join(question.correct)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Почему: ${question.explanation}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            label: 'Пройти заново',
            icon: Icons.refresh,
            onPressed: () => context.go(AppRoutes.lesson(result.lessonId)),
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

  static String _join(List<AnswerView> answers) =>
      answers.isEmpty ? '—' : answers.map((answer) => answer.text).join(', ');
}
