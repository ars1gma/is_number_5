import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/database/models/savings_goal.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_progress.dart';

/// Раздел «Цели»: список целей накопления и прогресс по каждой.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => GoalsScreenState();
}

class GoalsScreenState extends State<GoalsScreen> {
  Future<List<SavingsGoal>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<SavingsGoal>> _load() => context.read<AppState>().goals.getAll();

  /// Перезагружает список. Вызывается после создания или изменения цели.
  Future<void> reload() async {
    // Работу запускаем до setState: если вернуть Future прямо из замыкания,
    // Flutter сообщает об ошибке «setState() callback argument returned a
    // Future».
    final future = _load();
    setState(() {
      _future = future;
    });
    await future;
  }

  Future<void> _confirmDelete(SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить цель?'),
        content: Text('Цель «${goal.title}» будет удалена без возможности отмены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<AppState>().goals.delete(id);
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Цели')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push(AppRoutes.goalsNew);
          if (mounted) await reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Цель'),
      ),
      body: FutureBuilder<List<SavingsGoal>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text('Не удалось загрузить цели: ${snapshot.error}'),
              ),
            );
          }

          final goals = snapshot.data ?? const <SavingsGoal>[];
          if (goals.isEmpty) {
            return AppEmptyState(
              icon: Icons.flag_outlined,
              title: 'Целей пока нет',
              message:
                  'Цель помогает копить осознанно: видно, сколько уже '
                  'собрано и сколько осталось.',
              actionLabel: 'Создать цель',
              onAction: () async {
                await context.push(AppRoutes.goalsNew);
                if (mounted) await reload();
              },
            );
          }

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.screenHorizontal,
                AppSpacing.screenHorizontal,
                96,
              ),
              itemCount: goals.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final goal = goals[index];
                return _GoalCard(
                  goal: goal,
                  onEdit: () async {
                    final id = goal.id;
                    if (id == null) return;
                    await context.push(AppRoutes.goalEdit(id));
                    if (mounted) await reload();
                  },
                  onDelete: () => _confirmDelete(goal),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onEdit,
    required this.onDelete,
  });

  final SavingsGoal goal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = goal.progress;

    return AppCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, style: theme.textTheme.titleSmall),
                    if (goal.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        goal.description,
                        style: theme.textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Удалить',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GoalProgressBar(
            percent: progress.percent,
            value: progress.indicatorValue,
            currentAmountMinor: goal.currentAmountMinor,
            targetAmountMinor: goal.targetAmountMinor,
          ),
          if (goal.targetDate != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: AppIconSize.sm,
                  color: theme.textTheme.bodySmall?.color,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Срок: ${_formatDate(goal.targetDate!)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
          if (progress.isReached) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Цель достигнута',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (progress.remainingAmountMinor > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Осталось накопить '
              '${Money.formatWithCurrency(progress.remainingAmountMinor, goal.currency)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day.$month.${value.year}';
  }
}
