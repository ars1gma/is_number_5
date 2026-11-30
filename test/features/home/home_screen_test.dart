import 'dart:io';

import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/app/router.dart';
import 'package:finance_assistant/core/constants/local_user.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/insights/insight_templates.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/features/home/screens/home_screen.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() => sqfliteFfiInit());

  LessonContent lesson(String slug, String title) => LessonContent(
        slug: slug,
        title: title,
        description: 'Описание урока',
        theory: 'Краткая теория',
        orderIndex: 0,
        questions: const <QuestionContent>[],
      );

  CourseContent course({List<LessonContent>? lessons}) => CourseContent(
        slug: 'course-test',
        title: 'Учебный курс',
        description: 'Курс для проверки главного экрана',
        orderIndex: 0,
        modules: <ModuleContent>[
          ModuleContent(
            slug: 'module-test',
            title: 'Модуль',
            description: 'Модуль для проверки',
            orderIndex: 0,
            lessons: lessons ?? <LessonContent>[
              lesson('lesson-a', 'Первый урок'),
              lesson('lesson-b', 'Второй урок'),
            ],
          ),
        ],
      );

  Future<AppState> readyState(WidgetTester tester, CourseContent content) async {
    final state = AppState(
      database: AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      ),
      contentSource: InMemoryLearningContentSource(content),
    );
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);
    return state;
  }

  GoRouter createRouter({Insight? insightOverride}) => GoRouter(
        initialLocation: AppRoutes.home,
        routes: <GoRoute>[
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) =>
                HomeScreen(insightOverride: insightOverride),
          ),
          GoRoute(
            path: AppRoutes.goals,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Раздел целей')),
            ),
          ),
          GoRoute(
            path: AppRoutes.learning,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Раздел обучения')),
            ),
          ),
          GoRoute(
            path: AppRoutes.finance,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Раздел финансов')),
            ),
          ),
        ],
      );

  Widget buildApp(AppState state, {GoRouter? router, Insight? insightOverride}) =>
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp.router(
          routerConfig: router ?? createRouter(insightOverride: insightOverride),
        ),
      );

  testWidgets('сводка показывает реальный прогресс без всплывающего окна',
      (tester) async {
    final state = await readyState(tester, course());
    await tester.runAsync(
      () => state.learningProgress.recordAttempt(localUserId, 'lesson-a', 80),
    );

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);
    await _scrollToLearning(tester);

    expect(find.text('Пройдено 1 из 2'), findsOneWidget);
    expect(find.byType(InsightCard), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Поставьте первую цель'), findsOneWidget);
  });

  testWidgets('пустой контент даёт понятное сообщение, а не 0 из 0',
      (tester) async {
    final state = await readyState(
      tester,
      course(lessons: const <LessonContent>[]),
    );

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);
    await _scrollToLearning(tester);

    expect(
      find.textContaining('Учебные материалы появятся здесь'),
      findsOneWidget,
    );
    expect(find.textContaining('Пройдено 0 из 0'), findsNothing);
  });

  testWidgets('сводка обновляется после прохождения урока', (tester) async {
    final state = await readyState(tester, course());

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);
    await _scrollToLearning(tester);
    expect(find.text('Пройдено 0 из 2'), findsOneWidget);

    await tester.runAsync(
      () => state.learningProgress.recordAttempt(localUserId, 'lesson-b', 100),
    );
    state.notifyLearningChanged();
    await _settle(tester);
    await _scrollToLearning(tester);

    expect(find.text('Пройдено 1 из 2'), findsOneWidget);
  });

  testWidgets('резервная подсказка показывается отдельным сообщением',
      (tester) async {
    final state = await readyState(tester, course());

    await tester.pumpWidget(
      buildApp(state, insightOverride: InsightCatalog.fallback),
    );
    await _settle(tester);

    expect(find.text('Подсказка пока общая'), findsOneWidget);
    expect(find.byType(InsightCard), findsNothing);
    expect(
      find.widgetWithText(AppSecondaryButton, 'Открыть финансы'),
      findsOneWidget,
    );
  });

  testWidgets('переходы к целям, обучению и финансам работают', (tester) async {
    final state = await readyState(tester, course());
    final router = createRouter();

    await tester.pumpWidget(buildApp(state, router: router));
    await _settle(tester);

    await tester.tap(find.textContaining('Поставьте первую цель'));
    await tester.pumpAndSettle();
    expect(find.text('Раздел целей'), findsOneWidget);

    router.go(AppRoutes.home);
    await _settle(tester);
    await _scrollToLearning(tester);
    await tester.tap(find.text('Пройдено 0 из 2'));
    await tester.pumpAndSettle();
    expect(find.text('Раздел обучения'), findsOneWidget);

    router.go(AppRoutes.home);
    await _settle(tester);
    await _scrollToLearning(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Посмотреть операции и добавить свои'));
    await tester.pumpAndSettle();
    expect(find.text('Раздел финансов'), findsOneWidget);
  });

  testWidgets('подсказка не меняется от уведомлений и пишется в историю один раз',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('home_screen_test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final databasePath = p.join(directory.path, 'test.db');

    final state = AppState(
      database: AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: databasePath,
      ),
      contentSource: InMemoryLearningContentSource(course()),
    );
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    final shownFirst = tester.widget<InsightCard>(find.byType(InsightCard)).title;

    // Уведомления приходят от целей, операций и прогресса обучения. Раньше
    // каждое из них выбирало новую подсказку и дописывало её в историю.
    for (var i = 0; i < 3; i++) {
      state.notifyLearningChanged();
      await _settle(tester);
    }

    expect(
      tester.widget<InsightCard>(find.byType(InsightCard)).title,
      shownFirst,
      reason: 'подсказка не должна меняться сама по себе',
    );

    final reader = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: databasePath,
    );
    final rows = await tester.runAsync(() async {
      final db = await reader.open();
      final history = await db.query('insight_history');
      await reader.close();
      return history;
    });
    expect(
      rows!.length,
      1,
      reason: 'показ фиксируется один раз, а не на каждое уведомление',
    );
  });

  testWidgets('главная не переполняет экран 390×844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = await readyState(tester, course());
    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Сводка обучения находится ниже первого экрана, поэтому её нужно
/// прокрутить: ListView строит только видимые элементы.
Future<void> _scrollToLearning(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).first, const Offset(0, -600));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Даёт завершиться операциям SQLite и перестраивает виджеты.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
