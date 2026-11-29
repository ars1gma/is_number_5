import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/profile_type.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';

/// Экран первого запуска: знакомство и выбор профиля.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  ProfileType? _selected;
  bool _saving = false;

  Future<void> _finish() async {
    final type = _selected;
    if (type == null || _saving) return;

    setState(() => _saving = true);
    await context.read<AppState>().completeOnboarding(type);
    // После сохранения профиля router сам перенаправит на Главную, поэтому
    // здесь достаточно снять флаг загрузки.
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  Icon(
                    Icons.savings_outlined,
                    size: AppIconSize.lg,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Финансовый помощник',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Учимся планировать бюджет, копить на цели и безопасно '
                    'пользоваться финансовыми продуктами — на учебных примерах.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AppInlineMessage(
                    title: 'Данные не подключаются к банку',
                    text:
                        'Подсказки и задания учебные. Приложение не подключается '
                        'к банковскому счёту, не анализирует реальные операции '
                        'и не рекомендует конкретные бумаги или кредитные '
                        'продукты.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Выберите профиль', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'От профиля зависит, какие подсказки вам показывать. '
                    'Профиль можно изменить позже в настройках.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final type in ProfileType.values) ...[
                    _ProfileOption(
                      type: type,
                      selected: _selected == type,
                      onTap: () => setState(() => _selected = type),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Неактивная кнопка сама по себе не объясняет причину:
                  // подсказываем, что нужно сделать, пока профиль не выбран.
                  if (_selected == null) ...[
                    Text(
                      'Выберите профиль, чтобы продолжить',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AppPrimaryButton(
                    label: 'Начать',
                    onPressed: _selected == null ? null : _finish,
                    isLoading: _saving,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ProfileType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      borderColor: selected ? theme.colorScheme.primary : null,
      backgroundColor: selected
          ? theme.colorScheme.primary.withValues(alpha: AppOpacity.selected)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: selected
                ? theme.colorScheme.primary
                : theme.disabledColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(type.title, style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(type.description, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
