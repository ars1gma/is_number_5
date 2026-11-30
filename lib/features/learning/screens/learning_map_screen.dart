import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/profile_type.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_headers.dart';
import '../../../core/widgets/app_progress.dart';
import '../data/content_models.dart';
import '../data/learning_repositories.dart';
import '../data/progress_models.dart';

/// Раздел «Обучение»: карта модулей и уроков.
///
/// Все уроки открыты сразу: состояний «закрыт» и замков нет. Урок бывает
/// только пройденным или не пройденным. Карта перечитывает прогресс, когда
/// состояние приложения меняется после завершения урока.
class LearningMapScreen extends StatefulWidget {
  const LearningMapScreen({
    super.key,
    this.contentRepository,
    this.progressRepository,
  });

  /// Подмена репозиториев в тестах. В приложении берутся из [AppState].
  final LearningContentRepository? contentRepository;
  final LearningProgressRepository? progressRepository;

  @override
  State<LearningMapScreen> createState() => _LearningMapScreenState();
}

class _LearningMapScreenState extends State<LearningMapScreen> {
  late final AppState _appState;
  List<ModuleContent> _modules = const <ModuleContent>[];
  Map<String, LessonProgress> _progress = const <String, LessonProgress>{};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    _appState.addListener(_reload);
    _load();
  }

  @override
  void dispose() {
    _appState.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = widget.contentRepository ?? _appState.learningContent;
      final progress = widget.progressRepository ?? _appState.learningProgress;
      final modules = await content.getModules();
      final items = await progress.getAllProgress(localUserId);
      if (!mounted) return;
      setState(() {
        _modules = modules;
        _progress = <String, LessonProgress>{
          for (final item in items) item.lessonSlug: item,
        };
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lessons = _modules.expand((module) => module.lessons).toList();
    final completed = lessons
        .where((lesson) => _progress[lesson.slug]?.completed ?? false)
        .length;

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
                if (_error != null) ...[
                  AppInlineMessage(
                    title: 'Не удалось загрузить обучение',
                    text: _error!,
                    tone: AppMessageTone.error,
                    action: AppSecondaryButton(
                      label: 'Повторить',
                      onPressed: _load,
                      expand: false,
                    ),
                  ),
                ] else if (_modules.isEmpty)
                  const AppEmptyState(
                    title: 'Учебные материалы ещё не загружены',
                    message:
                        'Здесь появятся модули с уроками: основы бюджета, '
                        'доходы и расходы, цели, накопления и безопасность.',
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
                        LearningProgressBar(
                          completed: completed,
                          total: lessons.length,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final module in _modules) ...[
                    _ModuleCard(module: module, progress: _progress),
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

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.progress});

  final ModuleContent module;
  final Map<String, LessonProgress> progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(module.title, style: theme.textTheme.titleSmall),
          if (module.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(module.description, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final lesson in module.lessons)
            _LessonTile(
              lesson: lesson,
              completed: progress[lesson.slug]?.completed ?? false,
            ),
        ],
      ),
    );
  }
}

/// Все уроки доступны: нажатие работает и для пройденных, и для новых.
class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson, required this.completed});

  final LessonContent lesson;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      // Урок открывается с теории: сначала объяснение, потом задания.
      onTap: () => context.push(AppRoutes.lessonTheory(lesson.slug)),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle : Icons.play_circle_outline,
            color: completed
                ? theme.colorScheme.secondary
                : theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson.title, style: theme.textTheme.titleSmall),
                Text(
                  completed ? 'Пройден' : 'Не пройден',
                  style: theme.textTheme.bodySmall,
                ),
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
          const Icon(Icons.chevron_right),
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
