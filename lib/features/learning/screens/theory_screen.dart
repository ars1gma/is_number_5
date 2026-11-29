import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';

/// Экран теории урока.
///
/// Текст теории приходит из учебного контента (FIN-011, FIN-012). До его
/// подключения экран объясняет, что здесь появится.
class TheoryScreen extends StatelessWidget {
  const TheoryScreen({super.key, required this.lessonSlug});

  final String lessonSlug;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Теория')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Материал урока $lessonSlug',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Здесь будет краткая теория: основные понятия и примеры. '
                  'После теории — несколько вопросов, чтобы закрепить тему.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppInlineMessage(
            title: 'Только учебные материалы',
            text:
                'Материалы объясняют принципы и не содержат рекомендаций '
                'покупать конкретные бумаги или оформлять кредитные продукты.',
          ),
        ],
      ),
    );
  }
}
