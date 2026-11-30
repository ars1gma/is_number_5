import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/constants/local_user.dart';
import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/savings_goal.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/settings/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() => sqfliteFfiInit());

  /// Небольшой курс: после очистки данных проверяем, что он остался в базе.
  const course = CourseContent(
    slug: 'settings-test-course',
    title: 'Учебный курс',
    description: 'Курс для проверки настроек',
    orderIndex: 0,
    modules: <ModuleContent>[
      ModuleContent(
        slug: 'settings-test-module',
        title: 'Модуль',
        description: 'Модуль для проверки',
        orderIndex: 0,
        lessons: <LessonContent>[
          LessonContent(
            slug: 'settings-test-lesson',
            title: 'Урок',
            description: 'Описание урока',
            theory: 'Краткая теория',
            orderIndex: 0,
            questions: <QuestionContent>[],
          ),
        ],
      ),
    ],
  );

  Future<AppState> readyState(WidgetTester tester) async {
    final state = AppState(
      database: AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      ),
      contentSource: const InMemoryLearningContentSource(course),
    );
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);
    return state;
  }

  Widget buildApp(AppState state) => ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: SettingsScreen()),
      );

  /// Создаёт пользовательские данные, которые должны исчезнуть после очистки.
  Future<void> prepareUserData(AppState state) async {
    await state.completeOnboarding(ProfileType.beginnerSaver);
    await state.goals.create(
      const SavingsGoal(
        title: 'Цель пользователя',
        targetAmountMinor: 10000,
        currentAmountMinor: 0,
        currency: 'RUB',
      ),
    );
    await state.learningProgress.recordAttempt(
      localUserId,
      'settings-test-lesson',
      100,
    );
  }

  Finder selectedProfile() => find.byWidgetPredicate(
        (widget) => widget is AppCard && widget.borderColor != null,
      );

  testWidgets('настройки показывают профиль и информацию о приложении',
      (tester) async {
    final state = await readyState(tester);
    await tester.runAsync(
      () => state.completeOnboarding(ProfileType.beginnerSaver),
    );

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    expect(find.text('Профиль'), findsOneWidget);
    expect(selectedProfile(), findsOneWidget);
    expect(
      find.descendant(
        of: selectedProfile(),
        matching: find.text(ProfileType.beginnerSaver.title),
      ),
      findsOneWidget,
    );

    // Разделы ниже первого экрана ListView строятся только после прокрутки.
    await tester.scrollUntilVisible(find.text('Данные'), 200);
    await tester.pump();
    expect(find.text('Данные'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('О приложении'), 200);
    await tester.pump();
    expect(find.text('О приложении'), findsOneWidget);
    expect(find.text('Финансовый помощник'), findsOneWidget);
    expect(find.text('Версия 1.0.0 (MVP)'), findsOneWidget);
  });

  testWidgets('смена профиля обновляет состояние и подсветку', (tester) async {
    final state = await readyState(tester);
    await tester.runAsync(
      () => state.completeOnboarding(ProfileType.student),
    );

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    await tester.ensureVisible(find.text(ProfileType.beginnerSaver.title));
    await tester.pump();
    await tester.tap(find.text(ProfileType.beginnerSaver.title));
    await _settle(tester);

    expect(state.profileType, ProfileType.beginnerSaver);
    expect(find.textContaining('Профиль изменён'), findsOneWidget);
    expect(
      find.descendant(
        of: selectedProfile(),
        matching: find.text(ProfileType.beginnerSaver.title),
      ),
      findsOneWidget,
    );
  });

  testWidgets('отмена удаления сохраняет пользовательские данные',
      (tester) async {
    final state = await readyState(tester);
    await tester.runAsync(() => prepareUserData(state));

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    await tester.ensureVisible(find.text('Удалить пользовательские данные'));
    await tester.pump();
    await tester.tap(find.text('Удалить пользовательские данные'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Удалить пользовательские данные?'), findsOneWidget);
    expect(find.textContaining('Будут удалены ваши операции'), findsOneWidget);
    expect(find.textContaining('прогресс уроков'), findsOneWidget);
    expect(find.textContaining('системный учебный контент не удаляется'),
        findsOneWidget);

    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    final goals = await tester.runAsync(state.goals.getAll);
    final progress = await tester.runAsync(
      () => state.learningProgress.getAllProgress(localUserId),
    );
    expect(goals, hasLength(1));
    expect(progress, hasLength(1));
    expect(state.needsOnboarding, isFalse);
  });

  testWidgets('подтверждение удаляет данные, но сохраняет учебный контент',
      (tester) async {
    final state = await readyState(tester);
    await tester.runAsync(() => prepareUserData(state));

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    await tester.ensureVisible(find.text('Удалить пользовательские данные'));
    await tester.pump();
    await tester.tap(find.text('Удалить пользовательские данные'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    await _settle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    final goals = await tester.runAsync(state.goals.getAll);
    final progress = await tester.runAsync(
      () => state.learningProgress.getAllProgress(localUserId),
    );
    expect(goals, isEmpty);
    expect(progress, isEmpty);
    expect(state.needsOnboarding, isTrue);
    expect(state.profileType, defaultProfileType);

    final modules = await tester.runAsync(state.learningContent.getModules);
    expect(modules, isNotNull);
    expect(modules!, hasLength(1));
    expect(
      modules.single.lessons.map((lesson) => lesson.slug),
      contains('settings-test-lesson'),
    );
  });

  testWidgets('настройки не переполняют экран 390×844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = await readyState(tester);
    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// SQLite работает вне fake-асинхронной зоны testWidgets, поэтому даём
/// операциям завершиться в реальной зоне и перестраиваем виджеты.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
