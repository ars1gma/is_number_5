import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/transaction_type.dart';
import '../../../core/database/models/transaction.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';

/// Итоги по операциям пользователя.
class _FinanceTotals {
  const _FinanceTotals({
    required this.incomeMinor,
    required this.expenseMinor,
    required this.operations,
  });

  final int incomeMinor;
  final int expenseMinor;
  final List<Transaction> operations;

  int get balanceMinor => incomeMinor - expenseMinor;
}

/// Раздел «Финансы»: личный учёт доходов и расходов.
///
/// Здесь показываются только операции пользователя (`source=USER`). Учебные
/// операции доступны в отдельной вкладке: они не смешиваются с личными.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => FinanceScreenState();
}

class FinanceScreenState extends State<FinanceScreen> {
  Future<_FinanceTotals>? _userFuture;
  Future<List<Transaction>>? _testFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _loadUser();
    _testFuture = _loadTest();
  }

  Future<_FinanceTotals> _loadUser() async {
    final operations = await context
        .read<AppState>()
        .transactions
        .getUserTransactions();

    int income = 0;
    int expense = 0;
    for (final operation in operations) {
      if (operation.type == TransactionType.income) {
        income += operation.amountMinor;
      } else {
        expense += operation.amountMinor;
      }
    }
    return _FinanceTotals(
      incomeMinor: income,
      expenseMinor: expense,
      operations: operations,
    );
  }

  Future<List<Transaction>> _loadTest() =>
      context.read<AppState>().transactions.getTestTransactions();

  /// Перезагружает операции. Вызывается после добавления или изменения.
  Future<void> reload() async {
    setState(() {
      _userFuture = _loadUser();
      _testFuture = _loadTest();
    });
    await _userFuture;
  }

  Future<void> _openAddForm(TransactionType type) async {
    await context.push(AppRoutes.addTransaction(type.code.toLowerCase()));
    if (mounted) await reload();
  }

  Future<void> _confirmDelete(Transaction operation) async {
    final id = operation.id;
    if (id == null) return;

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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Финансы'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Мои операции'),
              Tab(text: 'Учебные'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _UserOperationsTab(
              future: _userFuture,
              onReload: reload,
              onAdd: _openAddForm,
              onDelete: _confirmDelete,
            ),
            _TestOperationsTab(future: _testFuture),
          ],
        ),
      ),
    );
  }
}

/// Вкладка личных операций пользователя.
class _UserOperationsTab extends StatelessWidget {
  const _UserOperationsTab({
    required this.future,
    required this.onReload,
    required this.onAdd,
    required this.onDelete,
  });

  final Future<_FinanceTotals>? future;
  final Future<void> Function() onReload;
  final Future<void> Function(TransactionType type) onAdd;
  final Future<void> Function(Transaction operation) onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FutureBuilder<_FinanceTotals>(
      future: future,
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

        final data = snapshot.data!;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _TotalCard(
                          label: 'Доходы',
                          amountMinor: data.incomeMinor,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _TotalCard(
                          label: 'Расходы',
                          amountMinor: data.expenseMinor,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Итого за всё время',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        Text(
                          Money.formatMinor(data.balanceMinor, withSign: true),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: data.balanceMinor >= 0
                                ? theme.colorScheme.secondary
                                : theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => onAdd(TransactionType.income),
                          icon: const Icon(Icons.add),
                          label: const Text('Доход'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => onAdd(TransactionType.expense),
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
              child: data.operations.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Операций пока нет',
                      message:
                          'Добавьте доход или расход, чтобы видеть свои '
                          'финансы. Эти записи нужны только для личного учёта.',
                    )
                  : RefreshIndicator(
                      onRefresh: onReload,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          0,
                          AppSpacing.screenHorizontal,
                          AppSpacing.lg,
                        ),
                        itemCount: data.operations.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final operation = data.operations[index];
                          return _OperationTile(
                            operation: operation,
                            onDelete: () => onDelete(operation),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Вкладка учебных операций.
///
/// Это подготовленный набор для отработки навыков. Он не влияет на личный
/// учёт и не смешивается с операциями пользователя.
class _TestOperationsTab extends StatelessWidget {
  const _TestOperationsTab({required this.future});

  final Future<List<Transaction>>? future;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FutureBuilder<List<Transaction>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final operations = snapshot.data ?? const <Transaction>[];
        if (operations.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              const AppInlineMessage(
                title: 'Учебные операции ещё не загружены',
                text:
                    'Это примеры операций для тренировки. Они помечаются '
                    'источником TEST и никогда не смешиваются с вашими '
                    'записями.',
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Личные операции остаются отдельно: то, что вы вводите сами, '
                'имеет источник USER и не используется в подсказках.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          itemCount: operations.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) =>
              _OperationTile(operation: operations[index]),
        );
      },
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

/// Строка операции.
class _OperationTile extends StatelessWidget {
  const _OperationTile({required this.operation, this.onDelete});

  final Transaction operation;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = operation.type == TransactionType.income;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isIncome ? theme.colorScheme.secondary : theme.colorScheme.error)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              size: 20,
              color: isIncome
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.error,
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
                const SizedBox(height: 2),
                Text(
                  '${operation.category.title} · '
                  '${_formatDate(operation.transactionDate)}'
                  '${operation.isTestOperation ? ' · учебная' : ''}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '−'}'
            '${Money.formatWithCurrency(operation.amountMinor, operation.currency)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: isIncome
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.error,
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Удалить',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20),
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
