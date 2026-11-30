import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/default_currency.dart';
import '../../../core/utils/currency.dart';
import '../../../core/constants/transaction_category.dart';
import '../../../core/constants/transaction_type.dart';
import '../../../core/database/models/transaction.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_inputs.dart';

/// Экран добавления дохода или расхода.
///
/// Операция всегда сохраняется с источником `USER`: она нужна для личного
/// учёта и не попадает в финансовые подсказки.
class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.initialTypeCode = 'expense',
    this.transactionId,
  });

  /// `income` или `expense`, полученные из адреса. Используется при создании.
  final String initialTypeCode;

  /// Если задан, экран открывается на редактирование существующей операции.
  final int? transactionId;

  bool get isEditing => transactionId != null;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  late TransactionType _type;
  TransactionCategory? _category;
  DateTime _date = DateTime.now();
  bool _saving = false;
  bool _loading = false;
  String? _loadError;

  /// Операция, которую редактируем. Нужна, чтобы сохранить её идентификатор.
  Transaction? _editing;

  @override
  void initState() {
    super.initState();
    _type = widget.initialTypeCode.toUpperCase() == TransactionType.income.code
        ? TransactionType.income
        : TransactionType.expense;
    _category = TransactionCategory.forType(_type).first;
    if (widget.isEditing) {
      _loading = true;
      _loadOperation();
    }
  }

  /// Подставляет данные операции в форму.
  Future<void> _loadOperation() async {
    try {
      final operation = await context
          .read<AppState>()
          .transactions
          .getById(widget.transactionId!);

      if (!mounted) return;

      // Редактировать можно только свои операции: учебные сценарии должны
      // оставаться неизменными.
      if (operation == null || !operation.isUserOperation) {
        setState(() {
          _loading = false;
          _loadError = 'Операция не найдена или недоступна для изменения';
        });
        return;
      }

      setState(() {
        _editing = operation;
        _type = operation.type;
        _category = operation.category;
        _date = operation.transactionDate;
        _amountController.text = Money.toEditableString(operation.amountMinor);
        _descriptionController.text = operation.description;
        _loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Не удалось загрузить операцию: $error';
        });
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _changeType(TransactionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      // Категория относится к конкретному типу, поэтому выбираем первую
      // подходящую, чтобы не сохранить несовместимую пару.
      _category = TransactionCategory.forType(type).first;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = now.subtract(const Duration(days: 365 * 5));
    final lastDate = now;
    final initialDate = _date.isBefore(firstDate)
        ? firstDate
        : _date.isAfter(lastDate)
            ? lastDate
            : _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Дата операции',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_saving) return;

    final dateError = Validators.transactionDate(_date);
    if (dateError != null) {
      _showMessage(dateError);
      return;
    }

    final category = _category;
    if (category == null) return;

    setState(() => _saving = true);

    final operation = Transaction(
      // При изменении сохраняем исходный идентификатор, иначе репозиторий
      // вставит новую запись вместо обновления.
      id: _editing?.id,
      amountMinor: Money.parseToMinor(_amountController.text)!,
      currency: defaultCurrency,
      type: _type,
      category: category,
      description: _descriptionController.text.trim().isEmpty
          ? category.title
          : _descriptionController.text.trim(),
      transactionDate: _date,
      source: TransactionSource.user,
      createdAt: _editing?.createdAt,
    );

    try {
      final repository = context.read<AppState>().transactions;
      if (widget.isEditing) {
        await repository.updateUserTransaction(operation);
      } else {
        await repository.createUserTransaction(operation);
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage('Не удалось сохранить операцию: $error');
      }
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = _type == TransactionType.income;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing
              ? (isIncome ? 'Изменить доход' : 'Изменить расход')
              : (isIncome ? 'Новый доход' : 'Новый расход'),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(_loadError!, textAlign: TextAlign.center),
              ),
            )
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('Доход'),
                  icon: Icon(Icons.arrow_downward),
                ),
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('Расход'),
                  icon: Icon(Icons.arrow_upward),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) => _changeType(selection.first),
            ),
            const SizedBox(height: AppSpacing.md),
            AppValidatedField(
              label: 'Сумма',
              controller: _amountController,
              hint: '0.00',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              suffixText: Currency.symbol,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final parsed = Money.parseToMinor(value);
                if (parsed == null) return 'Введите сумму числом';
                return Validators.amountMinor(parsed);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppDropdownField<TransactionCategory>(
              label: 'Категория',
              value: _category,
              items: TransactionCategory.forType(_type),
              labelBuilder: (category) => category.title,
              onChanged: (category) => setState(() => _category = category),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Описание (необязательно)',
              controller: _descriptionController,
              hint: 'Например, продукты на неделю',
              maxLength: 120,
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Дата операции',
                  prefixIcon: Icon(Icons.event_outlined),
                ),
                child: Text(
                  '${_date.day.toString().padLeft(2, '0')}.'
                  '${_date.month.toString().padLeft(2, '0')}.${_date.year}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: 'Сохранить',
              onPressed: _save,
              isLoading: _saving,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSecondaryButton(
              label: 'Отмена',
              onPressed: () => context.pop(),
            ),
            const SizedBox(height: AppSpacing.md),
            const _UserSourceNote(),
          ],
        ),
      ),
    );
  }
}

/// Пояснение, куда попадает операция.
class _UserSourceNote extends StatelessWidget {
  const _UserSourceNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text(
      'Эта запись сохраняется как ваша личная операция и видна только в '
      'разделе «Финансы». Она не используется в подсказках.',
      style: theme.textTheme.bodySmall,
    );
  }
}
