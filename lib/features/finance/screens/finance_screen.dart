import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/transaction_type.dart';
import '../../../core/database/models/transaction.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_inputs.dart';
import '../finance_summary.dart';

/// Раздел «Финансы»: личный учёт доходов и расходов.
///
/// Учебные (`TEST`) и свои (`USER`) операции показываются **вместе** — так
/// проще проверять интерфейс. Смешивание происходит только на экране: в базе
/// источники остаются раздельными, и анализатор подсказок по-прежнему получает
/// только `TEST`. Источник помечен у каждой строки.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => FinanceScreenState();
}

class FinanceScreenState extends State<FinanceScreen> {
  Future<List<Transaction>>? _future;
  FinancePeriod _period = FinancePeriod.all;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Transaction>> _load() =>
      context.read<AppState>().transactions.getAllOperations();

  /// Перезагружает операции. Вызывается после добавления или изменения.
  Future<void> reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    await future;
  }

  Future<void> _openAddForm(TransactionType type) async {
    await context.push(AppRoutes.addTransaction(type.code.toLowerCase()));
    if (mounted) await reload();
  }

  Future<void> _openEditForm(Transaction operation) async {
    final id = operation.id;
    if (id == null || !operation.isUserOperation) return;
    await context.push(AppRoutes.editTransaction(id));
    if (mounted) await reload();
  }

  Future<void> _confirmDelete(Transaction operation) async {
    final id = operation.id;
    if (id == null || !operation.isUserOperation) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить операцию?'),
        content: Text(
          '${operation.description} на '
          '${Money.formatWithCurrency(operation.amountMinor, operation.currency)}',
        ),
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
    await context.read<AppState>().transactions.deleteUserTransaction(id);
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Финансы')),
      body: FutureBuilder<List<Transaction>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text('Не удалось загрузить операции: ${snapshot.error}'),
              ),
            );
          }

          final summary = FinanceSummary.from(
            snapshot.data ?? const <Transaction>[],
            period: _period,
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: Column(
                  children: [
                    AppSegmentedField<FinancePeriod>(
                      value: _period,
                      segments: [
                        for (final period in FinancePeriod.values)
                          (period, period.title),
                      ],
                      onChanged: (period) => setState(() => _period = period),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _TotalCard(
                            label: 'Доходы',
                            amountMinor: summary.incomeMinor,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _TotalCard(
                            label: 'Расходы',
                            amountMinor: summary.expenseMinor,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _BalanceCard(
                      summary: summary,
                      now: DateTime.now(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openAddForm(TransactionType.income),
                            icon: const Icon(Icons.add),
                            label: const Text('Доход'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () =>
                                _openAddForm(TransactionType.expense),
                            icon: const Icon(Icons.remove),
                            label: const Text('Расход'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: summary.operations.isEmpty
                    ? AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: _period == FinancePeriod.month
                            ? 'За этот месяц операций нет'
                            : 'Операций пока нет',
                        message: _period == FinancePeriod.month
                            ? 'Переключите период на «За всё время» или '
                                  'добавьте новую операцию.'
                            : 'Добавьте доход или расход, чтобы видеть свои '
                                  'финансы. Записи нужны только для личного '
                                  'учёта.',
                      )
                    : RefreshIndicator(
                        onRefresh: reload,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            0,
                            AppSpacing.screenHorizontal,
                            AppSpacing.lg,
                          ),
                          itemCount: summary.operations.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final operation = summary.operations[index];
                            return _OperationTile(
                              operation: operation,
                              onEdit: operation.isUserOperation
                                  ? () => _openEditForm(operation)
                                  : null,
                              onDelete: operation.isUserOperation
                                  ? () => _confirmDelete(operation)
                                  : null,
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Карточка с итоговой суммой.
class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.label,
    required this.amountMinor,
    required this.color,
  });

  final String label;
  final int amountMinor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            Money.formatMinor(amountMinor),
            style: theme.textTheme.titleSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Карточка с разницей доходов и расходов за период.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.summary, required this.now});

  final FinanceSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final positive = summary.balanceMinor >= 0;
    final periodLabel = summary.period == FinancePeriod.month
        ? 'Итого за ${FinanceSummary.monthTitle(now)}'
        : 'Итого за всё время';

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(periodLabel, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${summary.operations.length} '
                  '${_operationWord(summary.operations.length)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            Money.formatMinor(summary.balanceMinor, withSign: true),
            style: theme.textTheme.titleSmall?.copyWith(
              color: positive
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }

  /// Склонение слова «операция» по числу.
  static String _operationWord(int count) {
    final mod100 = count % 100;
    final mod10 = count % 10;
    if (mod100 > 10 && mod100 < 20) return 'операций';
    if (mod10 == 1) return 'операция';
    if (mod10 >= 2 && mod10 <= 4) return 'операции';
    return 'операций';
  }
}

/// Строка операции.
///
/// Учебные операции помечены словом «учебная»: пользователь должен понимать,
/// какие записи он вносил сам, а какие пришли из учебного сценария.
class _OperationTile extends StatelessWidget {
  const _OperationTile({
    required this.operation,
    this.onEdit,
    this.onDelete,
  });

  final Transaction operation;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = operation.type == TransactionType.income;
    final accent = isIncome
        ? theme.colorScheme.secondary
        : theme.colorScheme.error;

    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: AppControlSize.leadingBox,
            height: AppControlSize.leadingBox,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: AppOpacity.tint),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              size: AppIconSize.md,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  operation.description.isEmpty
                      ? operation.category.title
                      : operation.description,
                  style: theme.textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    _SourceBadge(isTest: operation.isTestOperation),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        '${operation.category.title} · '
                        '${_formatDate(operation.transactionDate)}',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${isIncome ? '+' : '−'}'
            '${Money.formatWithCurrency(operation.amountMinor, operation.currency)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Удалить',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: AppIconSize.md),
            ),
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

/// Пометка источника операции.
class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.isTest});

  final bool isTest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isTest
        ? theme.colorScheme.primary
        : theme.colorScheme.secondary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: AppOpacity.tint),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        isTest ? 'учебная' : 'моя',
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
