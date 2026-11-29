import 'dart:io';

import 'package:finance_assistant/app/app.dart';
import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/app/router.dart';
import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/core/widgets/app_feedback.dart';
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

/// Название приложения в интерфейсе. Держим в одном месте: если продукт
/// решит переименовать приложение, правится одна строка в тестах.
const appTitle = 'Финансовый помощник';

/// Подсказка рядом с неактивной кнопкой «Начать».
const startHint = 'Выберите профиль, чтобы продолжить';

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
    expect(find.text(appTitle), findsOneWidget);
    // Пользователю сразу объясняют учебный характер подсказок.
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
    await _waitFor(
      tester,
      () => find.byType(HomeScreen).evaluate().isNotEmpty,
      reason: 'переход на Главную после выбора профиля',
    );
    await _settle(tester);

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(state.profileType, ProfileType.beginnerSaver);
    expect(state.profile?.onboardingCompleted, isTrue);
  });

  testWidgets('кнопка «Начать» отключена и объясняет, чего не хватает', (
    tester,
  ) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    final start = find.widgetWithText(AppPrimaryButton, 'Начать');
    expect(start, findsOneWidget);

    // Пока профиль не выбран, кнопка недоступна...
    expect(tester.widget<AppPrimaryButton>(start).onPressed, isNull);
    final disabled = tester.widget<FilledButton>(
      find.descendant(of: start, matching: find.byType(FilledButton)),
    );
    expect(disabled.onPressed, isNull);
    // ...и рядом есть подсказка, которая объясняет причину.
    expect(find.text(startHint), findsOneWidget);

    // Первый вариант профиля может быть перекрыт нижней панелью с кнопкой:
    // прокручиваем список, чтобы нажатие дошло.
    final studentCard = find
        .ancestor(
          of: find.text(ProfileType.student.title),
          matching: find.byType(AppCard),
        )
        .first;
    await tester.ensureVisible(studentCard);
    await tester.pump();
    await tester.tap(studentCard);
    await tester.pump();

    expect(tester.widget<AppPrimaryButton>(start).onPressed, isNotNull);
    expect(find.text(startHint), findsNothing);
  });

  testWidgets('онбординг объясняет учебный характер подсказок и заданий', (
    tester,
  ) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);

    expect(find.byType(AppInlineMessage), findsOneWidget);
    expect(find.text('Данные не подключаются к банку'), findsOneWidget);
    expect(
      find.textContaining('Приложение не подключается к банковскому счёту'),
      findsOneWidget,
    );
    expect(find.textContaining('на учебных примерах'), findsOneWidget);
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
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('онбординг возвращается после очистки пользовательских данных', (
    tester,
  ) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    await tester.runAsync(() => state.completeOnboarding(ProfileType.student));
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state));
    await _settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.runAsync(state.clearUserData);
    await _waitFor(
      tester,
      () => find.byType(OnboardingScreen).evaluate().isNotEmpty,
      reason: 'возврат онбординга после очистки данных',
    );
    await _settle(tester);

    expect(state.needsOnboarding, isTrue);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text(appTitle), findsOneWidget);
  });

  testWidgets('выбранный профиль подсвечен в настройках', (tester) async {
    final state = makeState();
    await tester.runAsync(state.initialize);
    await tester.runAsync(
      () => state.completeOnboarding(ProfileType.beginnerSaver),
    );
    addTearDown(state.dispose);

    await tester.pumpWidget(buildApp(state, home: const SettingsScreen()));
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

  testWidgets('роутер не сбрасывает экран при изменении профиля в настройках', (
    tester,
  ) async {
    // Проверяем настоящий баг: если `createRouter()` вызывается в `build()`,
    // каждое уведомление AppState создаёт новый роутер и возвращает
    // пользователя на Главную. Роутер должен создаваться один раз.
    final path = p.join(
      Directory.systemTemp.path,
      'finbuddy_router_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    final database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: path,
    );
    addTearDown(() async {
      await tester.runAsync(database.close);
      final file = File(path);
      if (await file.exists()) await file.delete();
    });

    await tester.pumpWidget(FinanceAssistantApp(database: database));
    await _waitFor(
      tester,
      () => find.byType(OnboardingScreen).evaluate().isNotEmpty,
      reason: 'показ онбординга при первом запуске',
    );
    await _settle(tester);

    // Онбординг: выбираем профиль и завершаем его. С реальной темой первый
    // вариант профиля не помещается на экран, поэтому сначала прокручиваем.
    await tester.scrollUntilVisible(find.text(ProfileType.student.title), 100);
    await tester.pump();
    final studentCard = find
        .ancestor(
          of: find.text(ProfileType.student.title),
          matching: find.byType(AppCard),
        )
        .first;
    await tester.ensureVisible(studentCard);
    await tester.pump();
    await tester.tap(studentCard);
    await tester.pump();
    await tester.tap(find.text('Начать'));
    await _waitFor(
      tester,
      () => find.byType(HomeScreen).evaluate().isNotEmpty,
      reason: 'переход на Главную',
    );
    await _settle(tester);
    expect(find.byType(OnboardingScreen), findsNothing);

    // Открываем настройки из Главной.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await _waitFor(
      tester,
      () => find.byType(SettingsScreen).evaluate().isNotEmpty,
      reason: 'открытие настроек',
    );
    await _settle(tester);

    // Смена профиля уведомляет AppState — экран настроек должен остаться.
    await tester.ensureVisible(find.text(ProfileType.beginnerSaver.title));
    await tester.pump();
    await tester.tap(find.text(ProfileType.beginnerSaver.title));
    await _waitFor(
      tester,
      () => find.textContaining('Профиль изменён').evaluate().isNotEmpty,
      reason: 'смена профиля в настройках',
    );
    await _settle(tester);

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
}

/// SQLite работает вне fake-асинхронной зоны testWidgets, поэтому даём
/// операциям завершиться в реальной зоне и перестраиваем виджеты.
Future<void> _settle(WidgetTester tester, {int cycles = 8}) async {
  for (var i = 0; i < cycles; i++) {
    await _step(tester);
  }
  // Переход между маршрутами: один большой шаг доводит анимацию до конца,
  // чтобы следующий кадр принимал нажатия.
  await tester.pump(const Duration(milliseconds: 400));
}

/// Ждёт, пока условие на дереве виджетов станет истинным.
///
/// База данных и переходы роутера завершаются вне fake-асинхронной зоны,
/// поэтому одного pump недостаточно: продвигаем и реальное, и тестовое время.
Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  required String reason,
}) async {
  for (var i = 0; i < 40; i++) {
    if (condition()) return;
    await _step(tester);
  }
  fail('Не дождались: $reason');
}

Future<void> _step(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  // Время вперёд нужно и для анимации перехода между маршрутами.
  await tester.pump(const Duration(milliseconds: 50));
}
