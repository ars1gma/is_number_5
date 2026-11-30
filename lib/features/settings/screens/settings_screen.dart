import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/profile_type.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_headers.dart';

/// Настройки приложения: профиль, сведения о приложении и очистка данных.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<void> _changeProfile(ProfileType type) async {
    setState(() => _busy = true);
    try {
      await context.read<AppState>().changeProfileType(type);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Профиль изменён: ${type.title}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось изменить профиль: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить пользовательские данные?'),
        content: const Text(
          'Будут удалены ваши операции, цели, выбранный профиль, прогресс '
          'уроков, достижения и история подсказок. Онбординг придётся пройти '
          'заново.\n\n'
          'Курсы, модули, уроки и задания останутся доступными: системный '
          'учебный контент не удаляется. Учебные (TEST) операции тоже '
          'остаются.',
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

    setState(() => _busy = true);
    try {
      await context.read<AppState>().clearUserData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Пользовательские данные удалены')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось удалить данные: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();
    final current = state.profileType;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          const AppSectionHeader(
            title: 'Профиль',
            subtitle: 'От профиля зависят подсказки',
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final type in ProfileType.values) ...[
            AppCard(
              onTap: _busy ? null : () => _changeProfile(type),
              borderColor: type == current
                  ? theme.colorScheme.primary
                  : null,
              backgroundColor: type == current
                  ? theme.colorScheme.primary.withValues(
                      alpha: AppOpacity.selected,
                    )
                  : null,
              child: Row(
                children: [
                  Icon(
                    type == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: type == current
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
                        Text(
                          type.description,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.md),
          const AppSectionHeader(title: 'Данные'),
          const SizedBox(height: AppSpacing.sm),
          const AppInlineMessage(
            title: 'Как хранятся данные',
            text:
                'Всё хранится локально на устройстве. Приложение не '
                'подключается к банку и не передаёт операции наружу.',
          ),
          const SizedBox(height: AppSpacing.md),
          AppSecondaryButton(
            label: 'Удалить пользовательские данные',
            icon: Icons.delete_outline,
            onPressed: _busy ? null : _confirmClear,
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppSectionHeader(title: 'О приложении'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Финансовый помощник',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('Версия 1.0.0 (MVP)', style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Учебные подсказки и задания по финансовой грамотности. '
                  'Приложение не даёт инвестиционных рекомендаций и не '
                  'советует конкретные кредитные продукты.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
