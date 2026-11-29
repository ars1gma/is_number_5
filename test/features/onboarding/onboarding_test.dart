import 'dart:io';

import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/app/router.dart';
import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/features/home/screens/home_screen.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/onboarding/screens/onboarding_screen.dart';
import 'package:finance_assistant/features/settings/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() => sqfliteFfiInit());

  const emptyCourse = CourseContent(
    slug: 'test',
    title: 'Тест',
    description: '',
    orderIndex: 0,
    modules: <ModuleContent>[],
  );

  AppState makeState({AppDatabase? database}) => AppState(
    database:
        database ??
        AppDatabase(
          factoryOverride: databaseFactoryFfi,
          databasePathOverride: inMemoryDatabasePath,
        ),
    contentSource: const InMemoryLearningContentSource(emptyCourse),
  );

  Widget buildApp(AppState state, {Widget? home}) =>
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: home != null
            ? MaterialApp(home: home)
            : MaterialApp.router(
                routerConfig: createRouter(refreshListenable: state),
              ),
      );

  testWidgets('онбординг показывается при первом запуске и требует выбора', (
    tester,
  ) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('FinBuddy'), findsOneWidget);
    expect(find.text('Данные не подключаются к банку'), findsOneWidget);
    expect(find.text(ProfileType.student.title), findsWidgets);

    // Варианты профилей лежат в прокручиваемом списке: нижние не построены,
    // пока до них не доскроллить.
    await tester.scrollUntilVisible(
      find.text(ProfileType.beginnerSaver.title),
      200,
    );
    await tester.pump();
    expect(find.text(ProfileType.beginnerSpecialist.title), findsWidgets);
    expect(find.text(ProfileType.beginnerSaver.title), findsWidgets);

    final start = find.widgetWithText(AppPrimaryButton, 'Начать');
    expect(tester.widget<AppPrimaryButton>(start).onPressed, isNull);

    await tester.tap(find.text(ProfileType.beginnerSaver.title).first);
    await tester.pump();
    expect(tester.widget<AppPrimaryButton>(start).onPressed, isNotNull);

    await tester.tap(find.text('Начать'));
    await _settle(tester);

    expect(find.text('FinBuddy'), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(state.profileType, ProfileType.beginnerSaver);
    expect(state.profile?.onboardingCompleted, isTrue);
  });

  testWidgets('после перезапуска профиль восстановлен и онбординг не показан', (
    tester,
  ) async {
    final path = p.join(
      Directory.systemTemp.path,
      'finbuddy_onboarding_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    final firstDatabase = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: path,
    );
    final first = makeState(database: firstDatabase);
    await tester.runAsync(first.initialize);
    await tester.runAsync(
      () => first.completeOnboarding(ProfileType.beginnerSpecialist),
    );
    await tester.runAsync(firstDatabase.close);

    final secondDatabase = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: path,
    );
    final second = makeState(database: secondDatabase);
    await tester.runAsync(second.initialize);
    addTearDown(second.dispose);
    addTearDown(() async {
      await tester.runAsync(secondDatabase.close);
      final file = File(path);
      if (await file.exists()) await file.delete();
    });

    expect(second.needsOnboarding, isFalse);
    expect(second.profileType, ProfileType.beginnerSpecialist);

    await tester.pumpWidget(buildApp(second));
    await _settle(tester);
    expect(find.text('FinBuddy'), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('онбординг возвращается после очистки пользовательских данных', (
    tester,
  ) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    await tester.runAsync(
      () => state.completeOnboarding(ProfileType.student),
    );
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.runAsync(state.clearUserData);
    await _settle(tester);

    expect(state.needsOnboarding, isTrue);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('FinBuddy'), findsOneWidget);
  });

  testWidgets('выбранный профиль подсвечен в настройках', (tester) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    await tester.runAsync(
      () => state.completeOnboarding(ProfileType.beginnerSaver),
    );
    addTearDown(state.dispose);

    await tester.pumpWidget(
      buildApp(state, home: const SettingsScreen()),
    );
    await _settle(tester);

    expect(find.text('Профиль'), findsOneWidget);
    final selected = find.byWidgetPredicate(
      (widget) => widget is AppCard && widget.borderColor != null,
    );
    expect(selected, findsOneWidget);
    expect(
      find.descendant(
        of: selected,
        matching: find.text(ProfileType.beginnerSaver.title),
      ),
      findsOneWidget,
    );
  });
}

/// SQLite работает вне fake-асинхронной зоны testWidgets, поэтому даём
/// операциям завершиться в реальной зоне и перестраиваем виджеты.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    // Время вперёд нужно и для анимации перехода между маршрутами.
    await tester.pump(const Duration(milliseconds: 50));
  }
}
