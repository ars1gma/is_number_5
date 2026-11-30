import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/constants/local_user.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/features/home/screens/home_screen.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  Widget buildApp(AppState state) => ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: HomeScreen()),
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
