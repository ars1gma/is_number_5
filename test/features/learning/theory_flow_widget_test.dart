import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/learning/screens/theory_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Урок начинается с теории: экран теории был объявлен в маршрутах, но
/// недостижим, поэтому задания показывались сразу, без объяснения.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  testWidgets('теория ведёт к заданиям, возврат идёт к карте', (tester) async {
    final state = AppState(
      database: AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      ),
      contentSource: const InMemoryLearningContentSource(_course),
    );
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    final router = GoRouter(
      initialLocation: '/learning',
      routes: [
        GoRoute(
          path: '/learning',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Карта обучения'))),
          routes: [
            GoRoute(
              path: 'lesson/:slug',
              builder: (context, state) =>
                  const Scaffold(body: Center(child: Text('Задания урока'))),
              routes: [
                GoRoute(
                  path: 'theory',
                  builder: (context, state) => TheoryScreen(
                    lessonSlug: state.pathParameters['slug'] ?? '',
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await _settle(tester);

    router.push('/learning/lesson/lesson-a/theory');
    await _settle(tester);

    // Текст теории виден до заданий.
    expect(find.text('Что такое бюджет'), findsOneWidget);
    expect(find.textContaining('Бюджет — это план доходов'), findsOneWidget);
    expect(find.text('Задания урока'), findsNothing);

    await tester.tap(find.text('К заданиям'));
    await tester.pumpAndSettle();

    expect(find.text('Задания урока'), findsOneWidget);

    // Теория заменена в стеке: возврат ведёт к карте, а не назад к теории.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Карта обучения'), findsOneWidget);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

const CourseContent _course = CourseContent(
  slug: 'course-test',
  title: 'Учебный курс',
  description: 'Курс для проверки теории',
  orderIndex: 0,
  modules: <ModuleContent>[
    ModuleContent(
      slug: 'module-test',
      title: 'Модуль',
      description: 'Модуль для проверки',
      orderIndex: 0,
      lessons: <LessonContent>[
        LessonContent(
          slug: 'lesson-a',
          title: 'Что такое бюджет',
          description: 'Описание урока',
          theory: 'Бюджет — это план доходов и расходов на месяц.',
          orderIndex: 0,
          questions: <QuestionContent>[],
        ),
      ],
    ),
  ],
);
