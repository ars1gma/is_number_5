import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/local_user.dart';
import '../../../core/constants/profile_type.dart';
import '../../../core/database/models/savings_goal.dart';
import '../../../core/insights/insight_templates.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_headers.dart';
import '../../../core/widgets/app_progress.dart';

/// Данные для главного экрана.
class _HomeData {
  const _HomeData({
    required this.insight,
    required this.isFallbackInsight,
    required this.goals,
    required this.completedLessons,
    required this.totalLessons,
  });

  final Insight insight;

  /// Резервная подсказка показывается отдельным сообщением: это не подсказка
  /// под конкретный профиль, а общий совет.
  final bool isFallbackInsight;
  final List<SavingsGoal> goals;
  final int completedLessons;
  final int totalLessons;
}

/// Главный экран: подсказка дня и краткая сводка прогресса.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.insightOverride});

  /// Подмена подсказки в тестах и для проверки пустого состояния.
  /// В приложении подсказку выбирает [InsightService] через [AppState].
  final Insight? insightOverride;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppState _appState;
  Future<_HomeData>? _future;

  /// Выбранная подсказка держится, пока экран жив, и меняется только по
  /// явному обновлению или при смене профиля. Иначе каждое уведомление
  /// [AppState] выбирало бы новую подсказку: текст менялся бы на глазах у
  /// ученика, а `insight_history` заполнялась бы показами, которых не было.
  Insight? _insight;
  ProfileType? _insightProfile;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    // Сводки должны обновляться и после прохождения урока, и если экран
    // сохранился в стеке вкладки: возвращаться к Главной и тянуть вручную
    // обновление не требуется.
    _appState.addListener(_reloadFromState);
    _future = _load();
  }

  @override
  void dispose() {
    _appState.removeListener(_reloadFromState);
    super.dispose();
  }

  Future<_HomeData> _load({bool refreshInsight = false}) async {
    final state = _appState;

    // Цели нужны и для сводки, и для правил подсказки. Берём все неархивные,
    // а не только активные: иначе правило «цель достигнута» не сработает
    // никогда — выполненная цель получает статус COMPLETED и из активных
    // выпадает.
    final goals = await state.goals.getAll();
    final insight = await _resolveInsight(goals, refresh: refreshInsight);

    // Сводка обучения строится по тем же репозиториям, что и карта уроков.
    // UI не знает про SQL: данные приходят через интерфейсы из AppState.
    final modules = await state.learningContent.getModules();
    final lessons = modules.expand((module) => module.lessons).toList();
    final slugs = lessons.map((lesson) => lesson.slug).toSet();
    final records = await state.learningProgress.getAllProgress(localUserId);
    final totalLessons = lessons.length;
    // В знаменателе и числителе — только уроки текущего набора: устаревшая
    // запись об удалённом уроке не должна завышать прогресс.
    final completedLessons = records
        .where((item) => item.completed && slugs.contains(item.lessonSlug))
        .length;

    return _HomeData(
      insight: insight,
      isFallbackInsight: insight.code == InsightCatalog.fallback.code,
      goals: goals,
      completedLessons: completedLessons,
      totalLessons: totalLessons,
    );
  }

  /// Возвращает подсказку и фиксирует показ ровно один раз.
  ///
  /// Новый выбор происходит при первом построении, по явному обновлению
  /// (`refresh`) и при смене профиля. Подменённая подсказка из тестов в
  /// историю не пишется.
  Future<Insight> _resolveInsight(
    List<SavingsGoal> goals, {
    required bool refresh,
  }) async {
    final override = widget.insightOverride;
    if (override != null) return override;

    final profileType = _appState.profileType;
    final cached = _insight;
    if (!refresh && cached != null && _insightProfile == profileType) {
      return cached;
    }

    final selected = await _appState.insights
            .selectFor(profileType, goals: goals) ??
        InsightCatalog.fallback;
    // Показ фиксируем сразу: история нужна, чтобы не повторять одну и ту же
    // подсказку каждый день.
    await _appState.insights.recordShown(selected);
    _insight = selected;
    _insightProfile = profileType;
    return selected;
  }

  Future<void> _reload() async {
    // Работу запускаем до setState: если вернуть Future прямо из замыкания,
    // Flutter сообщает об ошибке «setState() callback argument returned a
    // Future». Явное обновление — единственный жест, который меняет подсказку.
    final future = _load(refreshInsight: true);
    setState(() {
      _future = future;
    });
    await future;
  }

  /// Перечитывает сводки, когда состояние приложения изменилось.
  /// Ошибки остаются в [FutureBuilder], поэтому Future здесь не ожидается.
  void _reloadFromState() {
    if (!mounted) return;
    final future = _load();
    setState(() {
      _future = future;
    });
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
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: AppScreenHeader(
                        title: 'Привет! 🌿',
                        subtitle: 'Давай управлять деньгами вместе',
                      ),
                    ),
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: isDark
                          ? AppColors.darkSurfaceMuted
                          : AppColors.primaryLight,
                      child: const Text('🐱', style: TextStyle(fontSize: 27)),
                    ),
                  ],
                ),
                if (data.isFallbackInsight)
                  AppInlineMessage(
                    title: 'Подсказка пока общая',
                    text: data.insight.suggestion,
                    action: AppSecondaryButton(
                      label: 'Открыть финансы',
                      expand: false,
                      onPressed: () => context.go(AppRoutes.finance),
                    ),
                  )
                else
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
                const SizedBox(height: AppSpacing.lg),
                const _FinanceShortcut(),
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
            title: 'Твоя цель 🎯',
            subtitle: 'Пока ни одной цели',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            onTap: () => context.go(AppRoutes.goals),
            child: const Row(
              children: [
                Text('🎯', style: TextStyle(fontSize: 28)),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Поставьте первую цель: например, накопить на поездку '
                    'или на резерв.',
                  ),
                ),
                Icon(Icons.chevron_right),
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
          title: 'Твоя цель 🎯',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Учись с Финни',
          subtitle: 'Короткие уроки с заданиями',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          backgroundColor: isDark
              ? AppColors.darkSurfaceMuted
              : AppColors.lavender,
          onTap: () => context.go(AppRoutes.learning),
          child: total == 0
              ? const Row(
                  children: [
                    Text('📚', style: TextStyle(fontSize: 34)),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Учебные материалы появятся здесь. Начать можно в '
                        'разделе «Обучение».',
                      ),
                    ),
                    Icon(Icons.chevron_right),
                  ],
                )
              : Row(
                  children: [
                    const Text('📚', style: TextStyle(fontSize: 34)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: LearningProgressBar(
                        completed: completed,
                        total: total,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Короткий вход в раздел финансов с Главной.
class _FinanceShortcut extends StatelessWidget {
  const _FinanceShortcut();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Мои финансы',
          subtitle: 'Доходы и расходы в одном месте',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          backgroundColor: isDark
              ? AppColors.darkSurfaceMuted
              : AppColors.primaryLight,
          onTap: () => context.go(AppRoutes.finance),
          child: const Row(
            children: [
              Text('💰', style: TextStyle(fontSize: 32)),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text('Посмотреть операции и добавить свои'),
              ),
              Icon(Icons.chevron_right),
            ],
          ),
        ),
      ],
    );
  }
}
