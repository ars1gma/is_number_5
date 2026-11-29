import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_repositories.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:finance_assistant/features/learning/screens/lesson_play_screen.dart';
import 'package:finance_assistant/features/learning/screens/lesson_result_screen.dart';
import 'package:finance_assistant/features/learning/session/lesson_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class _FakeContentRepository implements LearningContentRepository {
  _FakeContentRepository(this.lesson);

  final LessonContent lesson;

  @override
  Future<List<ModuleContent>> getModules() async => <ModuleContent>[];

  @override
  Future<LessonContent?> getLesson(String lessonSlug) async =>
      lessonSlug == lesson.slug ? lesson : null;

  @override
  Future<List<QuestionContent>> getQuestionsByLesson(String lessonSlug) async =>
      lesson.questions;
}

class _FakeProgressRepository implements LearningProgressRepository {
  final Map<String, int> attempts = <String, int>{};

  @override
  Future<int> deleteAllProgress(String userId) async {
    final removed = attempts.length;
    attempts.clear();
    return removed;
  }

  @override
  Future<LessonProgress?> getProgress(String userId, String lessonSlug) async =>
      null;

  @override
  Future<List<LessonProgress>> getAllProgress(String userId) async =>
      const <LessonProgress>[];

  @override
  Future<void> recordAttempt(
    String userId,
    String lessonSlug,
    int score,
  ) async {
    attempts[lessonSlug] = score;
  }
}

LessonContent _lesson() {
  final id = questionId('lesson-b', 0);
  return LessonContent(
    slug: 'lesson-b',
    title: 'Второй урок',
    description: 'Проверка прохождения',
    theory: 'Краткая теория урока',
    orderIndex: 0,
    questions: <QuestionContent>[
      QuestionContent(
        id: id,
        questionText: 'Какой вариант верный?',
        questionType: QuestionType.single,
        orderIndex: 0,
        explanation: 'Потому что это объяснение',
        options: <AnswerOption>[
          AnswerOption(
            id: optionId(id, 0),
            optionText: 'Верный',
            isCorrect: true,
            orderIndex: 0,
          ),
          AnswerOption(
            id: optionId(id, 1),
            optionText: 'Другой',
            isCorrect: false,
            orderIndex: 1,
          ),
        ],
      ),
    ],
  );
}

void main() {
  late AppState appState;
  late _FakeProgressRepository progress;

  setUp(() {
    appState = AppState();
    progress = _FakeProgressRepository();
  });

  tearDown(() => appState.dispose());

  Widget buildApp() {
    final content = _FakeContentRepository(_lesson());
    final router = GoRouter(
      initialLocation: '/learning/lesson/lesson-b',
      routes: [
        GoRoute(
          path: '/learning',
          builder: (context, state) => const Scaffold(body: Text('Карта')),
          routes: [
            GoRoute(
              path: 'lesson/:slug',
              builder: (context, state) => LessonPlayScreen(
                lessonSlug: state.pathParameters['slug'] ?? '',
                contentRepository: content,
                progressRepository: progress,
              ),
              routes: [
                GoRoute(
                  path: 'result',
                  builder: (context, state) {
                    final result = state.extra;
                    if (result is LessonResult) {
                      return LessonResultScreen(result: result);
                    }
                    return const Scaffold(body: Text('Нет результата'));
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp.router(routerConfig: router),
    );
  }

  testWidgets('теория на экране, без ответа завершение выключено',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Краткая теория урока'), findsOneWidget);
    expect(find.text('Вопрос 1 из 1'), findsOneWidget);
    expect(find.byIcon(Icons.check_box_outlined), findsNothing);

    final finish = find.widgetWithText(AppPrimaryButton, 'Завершить');
    expect(tester.widget<AppPrimaryButton>(finish).onPressed, isNull);

    await tester.tap(find.byKey(const Key('option-lesson-b-q-1-o-1')));
    await tester.pumpAndSettle();
    expect(tester.widget<AppPrimaryButton>(finish).onPressed, isNotNull);
  });

  testWidgets('верный ответ даёт 100% и разбор с объяснением', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('option-lesson-b-q-1-o-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Завершить'));
    await tester.pumpAndSettle();

    expect(find.byType(LessonResultScreen), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Урок пройден'), findsOneWidget);
    expect(find.textContaining('Твой ответ: Верный'), findsOneWidget);
    expect(find.textContaining('Правильный ответ: Верный'), findsOneWidget);
    expect(find.textContaining('Почему: Потому что это объяснение'),
        findsOneWidget);
    expect(progress.attempts['lesson-b'], 100);
  });

  testWidgets('неверный ответ показывает правильный вариант', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('option-lesson-b-q-1-o-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Завершить'));
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Урок не пройден'), findsOneWidget);
    expect(find.textContaining('Твой ответ: Другой'), findsOneWidget);
    expect(find.textContaining('Правильный ответ: Верный'), findsOneWidget);
    expect(progress.attempts['lesson-b'], 0);
  });

  testWidgets('кнопка «Пройти заново» возвращает к вопросам', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('option-lesson-b-q-1-o-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Завершить'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Пройти заново'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(LessonPlayScreen), findsOneWidget);
    expect(find.text('Вопрос 1 из 1'), findsOneWidget);
  });
}
