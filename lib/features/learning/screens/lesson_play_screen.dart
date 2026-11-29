import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';

/// Экран прохождения урока.
///
/// Вопросы и варианты ответов подключаются вместе с учебным контентом
/// (задачи FIN-011 и FIN-012). Проверка ответов, подсчёт результата и переход
/// на экран результата уже реализованы.
class LessonPlayScreen extends StatefulWidget {
  const LessonPlayScreen({super.key, required this.lessonSlug});

  final String lessonSlug;

  @override
  State<LessonPlayScreen> createState() => _LessonPlayScreenState();
}

class _LessonPlayScreenState extends State<LessonPlayScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Урок')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Урок ${widget.lessonSlug}', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Вопросы этого урока ещё не загружены. Как только учебный '
                  'контент появится, здесь будут задания с вариантами ответов, '
                  'а после завершения — результат с разбором.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppInlineMessage(
            text:
                'Урок можно пройти повторно. Сохраняется лучший результат и '
                'число попыток, а не все ответы прошлых прохождений.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSecondaryButton(
            label: 'К теории урока',
            icon: Icons.menu_book_outlined,
            onPressed: () => context.push(
              AppRoutes.lessonTheory(widget.lessonSlug),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSecondaryButton(
            label: 'Показать пример результата',
            icon: Icons.insights_outlined,
            onPressed: () => _openExampleResult(context),
          ),
        ],
      ),
    );
  }

  /// Переход на экран результата с примером, пока контента нет.
  ///
  /// Нужен, чтобы экран результата можно было проверить и показать до
  /// наполнения уроков.
  void _openExampleResult(BuildContext context) {
    context.push('${AppRoutes.lessonResult(widget.lessonSlug)}?score=80');
  }
}
