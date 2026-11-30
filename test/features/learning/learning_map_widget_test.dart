import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_repositories.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:finance_assistant/features/learning/screens/learning_map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class FakeContentRepository implements LearningContentRepository {
  FakeContentRepository(this.modules);

  final List<ModuleContent> modules;

  @override
  Future<List<ModuleContent>> getModules() async => modules;

  @override
  Future<LessonContent?> getLesson(String lessonSlug) async {
    for (final lesson in modules.expand((module) => module.lessons)) {
      if (lesson.slug == lessonSlug) return lesson;
    }
    return null;
  }

  @override
  Future<List<QuestionContent>> getQuestionsByLesson(String lessonSlug) async =>
      (await getLesson(lessonSlug))?.questions ?? const <QuestionContent>[];
}

class FakeProgressRepository implements LearningProgressRepository {
  @override
  Future<int> deleteAllProgress(String userId) async {
    final before = _items.length;
    _items.removeWhere(
      (key, _) => key.startsWith(_key(userId, '')),
    );
    return before - _items.length;
  }

  FakeProgressRepository([Map<String, LessonProgress>? items])
      : _items = <String, LessonProgress>{...?items};

  final Map<String, LessonProgress> _items;

  String _key(String userId, String lessonSlug) => '$userId:$lessonSlug';

  void addCompleted(String lessonSlug) {
    _items[_key(localUserId, lessonSlug)] = LessonProgress(
      userId: localUserId,
      lessonSlug: lessonSlug,
      bestScore: 100,
      completed: true,
      attemptCount: 1,
      lastCompletedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<LessonProgress?> getProgress(String userId, String lessonSlug) async =>
      _items[_key(userId, lessonSlug)];

  @override
  Future<List<LessonProgress>> getAllProgress(String userId) async => _items.values
      .where((item) => item.userId == userId)
      .toList(growable: false);

  @override
  Future<void> recordAttempt(
    String userId,
    String lessonSlug,
    int score,
  ) async {
    addCompleted(lessonSlug);
  }
}

LessonContent _lesson(String slug, String title) => LessonContent(
      slug: slug,
      title: title,
      description: 'Описание урока «$title»',
      theory: 'Краткая теория',
      orderIndex: 0,
      questions: const <QuestionContent>[],
    );

void main() {
  late AppState appState;
  late LearningContentRepository content;
  late LearningProgressRepository progress;

  setUp(() {
    appState = AppState();
    content = FakeContentRepository(<ModuleContent>[
      ModuleContent(
        slug: 'mod-test',
        title: 'Модуль один',
        description: 'Проверка карты',
        orderIndex: 0,
        lessons: <LessonContent>[
          _lesson('lesson-a', 'Первый'),
          _lesson('lesson-b', 'Второй'),
          _lesson('lesson-c', 'Третий'),
        ],
      ),
    ]);
    progress = FakeProgressRepository();
  });

  tearDown(() => appState.dispose());

  Widget buildApp() => ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/learning',
            routes: [
              GoRoute(
                path: '/learning',
                builder: (context, state) => LearningMapScreen(
                  contentRepository: content,
                  progressRepository: progress,
                ),
                routes: [
                  GoRoute(
                    path: 'lesson/:slug',
                    builder: (context, state) => Scaffold(
                      body: Center(
                        child: Text('Открыт ${state.pathParameters['slug']}'),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'theory',
                        builder: (context, state) => Scaffold(
                          body: Center(
                            child: Text(
                              'Теория ${state.pathParameters['slug']}',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  testWidgets('карта показывает два состояния и общий прогресс',
      (tester) async {
    (progress as FakeProgressRepository).addCompleted('lesson-a');
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Обучение'), findsOneWidget);
    expect(find.text('Карта обучения'), findsOneWidget);
    expect(find.text('Модуль один'), findsOneWidget);
    expect(find.text('Пройдено 1 из 3'), findsOneWidget);
    expect(find.text('Пройден'), findsOneWidget);
    expect(find.text('Не пройден'), findsNWidgets(2));
    expect(find.text('Закрыт'), findsNothing);
    expect(find.byIcon(Icons.lock_outlined), findsNothing);
  });

  testWidgets('все уроки открыты, включая последний', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Третий'));
    await tester.pumpAndSettle();

    // Урок начинается с теории, а не сразу с заданий.
    expect(find.text('Теория lesson-c'), findsOneWidget);
    expect(find.text('Открыт lesson-c'), findsNothing);
  });

  testWidgets('пустое состояние объясняет, что контент ещё не загружен',
      (tester) async {
    content = FakeContentRepository(const <ModuleContent>[]);
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Учебные материалы ещё не загружены'), findsOneWidget);
    expect(find.text('Пройдено 0 из 0'), findsNothing);
  });

  testWidgets('карта обновляется, когда прогресс изменился', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.text('Пройдено 0 из 3'), findsOneWidget);

    final fake = progress as FakeProgressRepository;
    fake.addCompleted('lesson-a');
    fake.addCompleted('lesson-b');
    appState.notifyListeners();
    await tester.pumpAndSettle();

    expect(find.text('Пройдено 2 из 3'), findsOneWidget);
    expect(find.text('Пройден'), findsNWidgets(2));
  });
}
