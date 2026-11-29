import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_feedback.dart';
import '../data/content_models.dart';
import '../data/learning_repositories.dart';
import '../data/progress_models.dart';
import '../session/lesson_result.dart';
import '../session/lesson_session.dart';

/// Экран прохождения урока.
///
/// Вопросы приходят из репозитория контента, ответы живут только в сессии.
/// В MVP у вопроса ровно один верный ответ, поэтому показываем только
/// один выбор. Без ответа переход к следующему вопросу и завершение
/// заблокированы.
class LessonPlayScreen extends StatefulWidget {
  const LessonPlayScreen({
    super.key,
    required this.lessonSlug,
    this.contentRepository,
    this.progressRepository,
  });

  final String lessonSlug;

  /// Подмена репозиториев в тестах. В приложении берутся из [AppState].
  final LearningContentRepository? contentRepository;
  final LearningProgressRepository? progressRepository;

  @override
  State<LessonPlayScreen> createState() => _LessonPlayScreenState();
}

class _LessonPlayScreenState extends State<LessonPlayScreen> {
  late Future<LessonContent?> _lessonFuture;
  LessonSession? _session;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lessonFuture = _loadLesson();
  }

  Future<LessonContent?> _loadLesson() =>
      (widget.contentRepository ?? context.read<AppState>().learningContent)
          .getLesson(widget.lessonSlug);

  void _retry() {
    setState(() {
      _session = null;
      _lessonFuture = _loadLesson();
    });
  }

  Future<void> _finish(BuildContext context, LessonResult result) async {
    if (_saving) return;
    setState(() => _saving = true);
    final appState = context.read<AppState>();
    final repository = widget.progressRepository ?? appState.learningProgress;
    try {
      await repository.recordAttempt(localUserId, widget.lessonSlug, result.score);
      // Карта слушает состояние приложения и перечитает прогресс.
      appState.notifyLearningChanged();
      if (!context.mounted) return;
      context.go(AppRoutes.lessonResult(widget.lessonSlug), extra: result);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить результат')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LessonContent?>(
      future: _lessonFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Урок')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppInlineMessage(
                  title: 'Не удалось загрузить урок',
                  text: '${snapshot.error}',
                  tone: AppMessageTone.error,
                  action: AppSecondaryButton(
                    label: 'Повторить',
                    onPressed: _retry,
                    expand: false,
                  ),
                ),
              ),
            ),
          );
        }
        final lesson = snapshot.data;
        if (lesson == null || lesson.questions.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Урок')),
            body: const AppEmptyState(
              title: 'Урок пока недоступен',
              message: 'В этом уроке нет заданий. Вернись к карте обучения.',
            ),
          );
        }

        _session ??= LessonSession(
          lessonId: lesson.slug,
          lessonTitle: lesson.title,
          theory: lesson.theory,
          questions: lesson.questions,
        );
        return _QuestionView(
          session: _session!,
          saving: _saving,
          onFinish: _finish,
        );
      },
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.session,
    required this.saving,
    required this.onFinish,
  });

  final LessonSession session;
  final bool saving;
  final Future<void> Function(BuildContext context, LessonResult result)
      onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final question = session.currentQuestion;
        final isLast = session.currentIndex == session.totalQuestions - 1;
        final canContinue = isLast ? session.canFinish : session.canAdvance;

        return Scaffold(
          appBar: AppBar(
            title: Text(session.lessonTitle),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    Text(session.progressLabel),
                    const SizedBox(height: AppSpacing.xs),
                    LinearProgressIndicator(
                      value: (session.currentIndex + 1) /
                          (session.totalQuestions == 0
                              ? 1
                              : session.totalQuestions),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Теория', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(session.theory, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(question.questionText, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Выбери один вариант',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              RadioGroup<String>(
                groupValue: session.selectedOptionId(question.id),
                onChanged: (value) {
                  if (value != null) {
                    session.selectOption(question.id, value);
                  }
                },
                child: Column(
                  children: [
                    for (final option in question.options)
                      RadioListTile<String>(
                        key: Key('option-${option.id}'),
                        title: Text(option.optionText),
                        value: option.id,
                      ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: Row(
                children: [
                  if (session.canGoBack)
                    AppSecondaryButton(
                      label: 'Назад',
                      expand: false,
                      onPressed: session.back,
                    ),
                  const Spacer(),
                  AppPrimaryButton(
                    label: isLast ? 'Завершить' : 'Далее',
                    expand: false,
                    isLoading: saving,
                    onPressed: canContinue
                        ? () {
                            if (isLast) {
                              onFinish(context, session.finish());
                            } else {
                              session.next();
                            }
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
