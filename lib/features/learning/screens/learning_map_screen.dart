import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/profile_type.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_headers.dart';

/// Учебный урок в карте обучения.
class _LessonEntry {
  const _LessonEntry({
    required this.slug,
    required this.title,
    required this.description,
    required this.completed,
    required this.available,
  });

  final String slug;
  final String title;
  final String description;
  final bool completed;
  final bool available;
}

/// Раздел «Обучение»: карта модулей и уроков.
///
/// Наполнение учебного контента подключается отдельной задачей. До этого
/// раздел показывает понятное пустое состояние, а не пустой экран.
class LearningMapScreen extends StatefulWidget {
  const LearningMapScreen({super.key});

  @override
  State<LearningMapScreen> createState() => _LearningMapScreenState();
}

class _LearningMapScreenState extends State<LearningMapScreen> {
  List<_LessonEntry> _lessons = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      // Учебные таблицы появятся в задачах FIN-011 и FIN-012. Пока список
      // пуст, но экран уже готов принять данные.
      final lessons = await _loadLessons();
      if (mounted) {
        setState(() {
          _lessons = lessons;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<List<_LessonEntry>> _loadLessons() async {
    // Читаем профиль, чтобы раздел зависел от готовности приложения так же,
    // как остальные экраны.
    context.read<AppState>().profileType;
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completed = _lessons.where((l) => l.completed).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Обучение')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                AppScreenHeader(
                  title: 'Карта обучения',
                  subtitle: 'Короткие уроки с заданиями и разбором ответов',
                ),
                if (_lessons.isEmpty)
                  const AppInlineMessage(
                    title: 'Учебные материалы ещё не загружены',
                    text:
                        'Здесь появятся модули с уроками: основы бюджета, '
                        'доходы и расходы, цели, накопления и финансовая '
                        'безопасность. Каждый урок — теория и несколько '
                        'вопросов с объяснением ответов.',
                  )
                else ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Прогресс',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Пройдено $completed из ${_lessons.length}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final lesson in _lessons) ...[
                    _LessonTile(lesson: lesson),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
                const SizedBox(height: AppSpacing.lg),
                const _ProfileHint(),
              ],
            ),
    );
  }
}

/// Строка урока в карте обучения.
class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson});

  final _LessonEntry lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = lesson.completed
        ? theme.colorScheme.secondary
        : (lesson.available
              ? theme.colorScheme.primary
              : theme.disabledColor);

    return AppCard(
      onTap: lesson.available
          ? () => context.push(AppRoutes.lesson(lesson.slug))
          : null,
      child: Row(
        children: [
          Icon(
            lesson.completed
                ? Icons.check_circle
                : (lesson.available
                      ? Icons.play_circle_outline
                      : Icons.lock_outline),
            color: color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson.title, style: theme.textTheme.titleSmall),
                if (lesson.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    lesson.description,
                    style: theme.textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (lesson.available) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

/// Пояснение, что обучение не влияет на подсказки.
class _ProfileHint extends StatelessWidget {
  const _ProfileHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.select<AppState, ProfileType>(
      (state) => state.profileType,
    );

    return Text(
      'Подсказки подбираются для профиля «${profile.title}». '
      'Прогресс обучения на них не влияет: это отдельный раздел.',
      style: theme.textTheme.bodySmall,
    );
  }
}
