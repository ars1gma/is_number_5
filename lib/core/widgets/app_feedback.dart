import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_semantic_colors.dart';
import 'app_buttons.dart';

/// Тон сообщения, определяющий цвет и иконку.
enum AppMessageTone { info, success, warning, error }

/// Информационное сообщение внутри экрана.
///
/// Используется вместо всплывающих окон там, где текст нужно оставить
/// на экране: недостаток учебных данных, пояснение, предупреждение.
class AppInlineMessage extends StatelessWidget {
  const AppInlineMessage({
    super.key,
    required this.text,
    this.title,
    this.tone = AppMessageTone.info,
    this.action,
  });

  final String text;
  final String? title;
  final AppMessageTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics = AppSemanticColors.of(context);

    // Заливка берётся из базового тона, а иконка и заголовок — из тона,
    // который читается как текст: у жёлтого и зелёного они разные.
    final (fill, textColor, icon) = switch (tone) {
      AppMessageTone.info => (
        semantics.info,
        semantics.info,
        Icons.info_outline,
      ),
      AppMessageTone.success => (
        semantics.accent,
        semantics.accentText,
        Icons.check_circle_outline,
      ),
      AppMessageTone.warning => (
        semantics.warning,
        semantics.warningText,
        Icons.warning_amber,
      ),
      AppMessageTone.error => (
        semantics.error,
        semantics.error,
        Icons.error_outline,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: fill.withValues(alpha: AppOpacity.message),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: fill.withValues(alpha: AppOpacity.messageBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppIconSize.md, color: textColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(text, style: theme.textTheme.bodyMedium),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Пустое состояние раздела: объясняет, что здесь появится.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Пустое состояние может оказаться в узком месте — например, под
    // итогами на экране финансов. Прокрутка не даёт содержимому переполнить
    // выделенную высоту, а Center сохраняет центрирование, когда места
    // достаточно.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSize.lg, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Экран ошибки запуска.
///
/// Показывается, если база данных не открылась. Пользователь видит понятное
/// объяснение и может повторить попытку вместо падения приложения.
class AppErrorScreen extends StatelessWidget {
  const AppErrorScreen({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
  });

  final String message;
  final String? details;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: AppIconSize.lg,
                  color: AppSemanticColors.of(context).error,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Не удалось запустить приложение',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                if (details != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppInlineMessage(
                    text: details!,
                    tone: AppMessageTone.error,
                  ),
                ],
                if (onRetry != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppPrimaryButton(
                    label: 'Попробовать снова',
                    onPressed: onRetry,
                    icon: Icons.refresh,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
