import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/database/models/savings_goal.dart';
import '../../../core/insights/insight_templates.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_headers.dart';
import '../../../core/widgets/app_progress.dart';

/// Данные для главного экрана.
class _HomeData {
  const _HomeData({
    required this.insight,
    required this.goals,
    required this.completedLessons,
    required this.totalLessons,
  });

  final Insight insight;
  final List<SavingsGoal> goals;
  final int completedLessons;
  final int totalLessons;
}

/// Главный экран: подсказка дня и краткая сводка прогресса.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<_HomeData>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final state = context.read<AppState>();

    // Цели нужны и для сводки, и для правил подсказки. Берём все неархивные,
    // а не только активные: иначе правило «цель достигнута» не сработает
    // никогда — выполненная цель получает статус COMPLETED и из активных
    // выпадает.
    final goals = await state.goals.getAll();
    final insight =
        await state.insights.selectFor(state.profileType, goals: goals) ??
        InsightCatalog.fallback;

    // Показ фиксируем сразу: история нужна, чтобы не повторять одну и ту же
    // подсказку каждый день.
    await state.insights.recordShown(insight);

    // Учебных таблиц пока нет — наполнение появится в задачах по обучению.
    const totalLessons = 0;
    const completedLessons = 0;

    return _HomeData(
      insight: insight,
      goals: goals,
      completedLessons: completedLessons,
      totalLessons: totalLessons,
    );
  }

  Future<void> _reload() async {
    // Работу запускаем до setState: если вернуть Future прямо из замыкания,
    // Flutter сообщает об ошибке «setState() callback argument returned a
    // Future».
    final future = _load();
    setState(() {
      _future = future;
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Главная'),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Не удалось загрузить данные: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                const AppScreenHeader(
                  title: 'Сегодня',
                  subtitle: 'Подсказка и ваш прогресс',
                ),
                InsightCard(
                  title: data.insight.title,
                  whatNoticed: data.insight.whatNoticed,
                  whyItMatters: data.insight.whyItMatters,
                  suggestion: data.insight.suggestion,
                  onDetails: () => context.go(AppRoutes.learning),
                ),
                const SizedBox(height: AppSpacing.lg),
                _GoalsSummary(goals: data.goals),
                const SizedBox(height: AppSpacing.lg),
                _LearningSummary(
                  completed: data.completedLessons,
                  total: data.totalLessons,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Краткая сводка целей: сколько активных и как продвигается ближайшая.
class _GoalsSummary extends StatelessWidget {
  const _GoalsSummary({required this.goals});

  /// Все неархивные цели. В сводке показываем только активные.
  final List<SavingsGoal> goals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = goals
        .where((goal) => goal.status == SavingsGoalStatus.active)
        .toList();

    if (active.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            title: 'Цели',
            subtitle: 'Пока ни одной цели',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            onTap: () => context.go(AppRoutes.goals),
            child: Row(
              children: [
                Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: Text(
                    'Поставьте первую цель: например, накопить на поездку '
                    'или на резерв.',
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      );
    }

    final primary = active.first;
    final progress = primary.progress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: 'Цели',
          subtitle: active.length == 1
              ? '1 активная цель'
              : '${active.length} активных целей',
          trailing: TextButton(
            onPressed: () => context.go(AppRoutes.goals),
            child: const Text('Все'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          onTap: () => context.go(AppRoutes.goals),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(primary.title, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              GoalProgressBar(
                percent: progress.percent,
                value: progress.indicatorValue,
                currentAmountMinor: primary.currentAmountMinor,
                targetAmountMinor: primary.targetAmountMinor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Краткая сводка обучения.
class _LearningSummary extends StatelessWidget {
  const _LearningSummary({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Обучение',
          subtitle: 'Короткие уроки с заданиями',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          onTap: () => context.go(AppRoutes.learning),
          child: total == 0
              ? Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Expanded(
                      child: Text(
                        'Учебные материалы появятся здесь. Начать можно в '
                        'разделе «Обучение».',
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LearningProgressBar(
                      completed: completed,
                      total: total,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
