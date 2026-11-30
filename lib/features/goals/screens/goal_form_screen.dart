import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/default_currency.dart';
import '../../../core/utils/currency.dart';
import '../../../core/database/models/savings_goal.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_inputs.dart';

/// Экран создания и редактирования цели.
///
/// Один экран обслуживает оба сценария: если передан [goalId], поля
/// заполняются существующей целью.
class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({super.key, this.goalId});

  final int? goalId;

  bool get isEditing => goalId != null;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetController = TextEditingController();
  final _currentController = TextEditingController();

  DateTime? _targetDate;
  DateTime? _initialTargetDate;
  bool _loading = true;
  bool _saving = false;
  String? _currency = defaultCurrency;
  String? _loadError;
  SavingsGoal? _existingGoal;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    final id = widget.goalId;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final goal = await context.read<AppState>().goals.getById(id);
      if (!mounted) return;
      if (goal == null) {
        setState(() {
          _loadError = 'Цель не найдена';
          _loading = false;
        });
        return;
      }
      _titleController.text = goal.title;
      _descriptionController.text = goal.description;
      _targetController.text = Money.toEditableString(goal.targetAmountMinor);
      _currentController.text = Money.toEditableString(
        goal.currentAmountMinor,
      );
      _targetDate = goal.targetDate;
      _initialTargetDate = goal.targetDate;
      _currency = goal.currency;
      _existingGoal = goal;
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Не удалось загрузить цель: $error';
        _loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = now;
    final lastDate = now.add(const Duration(days: 365 * 30));
    final rawInitial = _targetDate ?? now.add(const Duration(days: 90));
    final initialDate = rawInitial.isBefore(firstDate)
        ? firstDate
        : rawInitial.isAfter(lastDate)
            ? lastDate
            : rawInitial;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Срок достижения цели',
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_saving) return;

    final targetDateChanged = _targetDate != _initialTargetDate;
    final targetError =
        targetDateChanged ? Validators.targetDate(_targetDate) : null;
    if (targetError != null) {
      _showMessage(targetError);
      return;
    }

    setState(() => _saving = true);

    final state = context.read<AppState>();
    final existing = _existingGoal;
    final goal = SavingsGoal(
      id: widget.goalId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      targetAmountMinor: Money.parseToMinor(_targetController.text)!,
      currentAmountMinor:
          Money.parseToMinor(_currentController.text.isEmpty
              ? '0'
              : _currentController.text) ??
          0,
      currency: _currency ?? defaultCurrency,
      targetDate: _targetDate,
      status: existing?.status ?? SavingsGoalStatus.active,
      createdAt: existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (widget.isEditing) {
        await state.goals.update(goal);
      } else {
        await state.goals.create(goal);
      }
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage('Не удалось сохранить цель: $error');
      }
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Изменить цель' : 'Новая цель'),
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
                  AppValidatedField(
                    label: 'Название',
                    controller: _titleController,
                    hint: 'Например, накопить на поездку',
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                    validator: (value) => Validators.title(value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Описание (необязательно)',
                    controller: _descriptionController,
                    maxLines: 3,
                    maxLength: 120,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppValidatedField(
                    label: 'Целевая сумма',
                    controller: _targetController,
                    hint: '800.00',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    prefixIcon: Icons.flag_outlined,
                    suffixText: Currency.symbol,
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      final parsed = Money.parseToMinor(value);
                      if (parsed == null) return 'Введите сумму числом';
                      return Validators.amountMinor(parsed);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppValidatedField(
                    label: 'Уже накоплено',
                    controller: _currentController,
                    hint: '0',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    prefixIcon: Icons.savings_outlined,
                    suffixText: Currency.symbol,
                    helper: 'Сумму можно изменить позже',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final parsed = Money.parseToMinor(value);
                      if (parsed == null) return 'Введите сумму числом';
                      if (parsed < 0) {
                        return 'Сумма не может быть отрицательной';
                      }
                      if (parsed > AppLimits.maxAmountMinor) {
                        return 'Слишком большая сумма';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DateField(
                    label: 'Срок достижения (необязательно)',
                    value: _targetDate,
                    onPick: _pickDate,
                    onClear: () => setState(() => _targetDate = null),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: widget.isEditing
                        ? 'Сохранить изменения'
                        : 'Создать цель',
                    onPressed: _save,
                    isLoading: _saving,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSecondaryButton(
                    label: 'Отмена',
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Прогресс считается автоматически: накопленная сумма '
                    'делится на целевую.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}

/// Поле выбора даты с кнопкой очистки.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.event_outlined),
          suffixIcon: value == null
              ? null
              : IconButton(
                  tooltip: 'Очистить',
                  icon: const Icon(Icons.close),
                  onPressed: onClear,
                ),
        ),
        child: Text(
          value == null
              ? 'Не указан'
              : '${value!.day.toString().padLeft(2, '0')}.'
                    '${value!.month.toString().padLeft(2, '0')}.'
                    '${value!.year}',
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}
