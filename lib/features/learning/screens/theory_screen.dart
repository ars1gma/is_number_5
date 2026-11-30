import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';

/// Экран теории урока. Текст берётся из поля `lessons.theory`.
class TheoryScreen extends StatelessWidget {
  const TheoryScreen({super.key, required this.lessonSlug});

  final String lessonSlug;

  @override
  Widget build(BuildContext context) {
    final future = context.read<AppState>().learningContent.getLesson(lessonSlug);

    return Scaffold(
      appBar: AppBar(title: const Text('Теория')),
      body: FutureBuilder(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppInlineMessage(
                  title: 'Материал не найден',
                  text: 'Теория для этого урока пока недоступна.',
                  tone: AppMessageTone.warning,
                  action: AppSecondaryButton(
                    label: 'К карте обучения',
                    onPressed: () => Navigator.of(context).maybePop(),
                    expand: false,
                  ),
                ),
              ),
            );
          }

          final lesson = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lesson.title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(lesson.theory, style: Theme.of(context).textTheme.bodyMedium),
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
              const SizedBox(height: AppSpacing.lg),
              // Дальше — задания. Заменяем теорию в стеке, чтобы возврат с
              // экрана вопросов вёл к карте обучения, а не обратно к теории.
              AppPrimaryButton(
                label: 'К заданиям',
                onPressed: () =>
                    context.pushReplacement(AppRoutes.lesson(lessonSlug)),
              ),
            ],
          );
        },
      ),
    );
  }
}
