import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/savings_goal.dart';
import 'package:finance_assistant/features/goals/screens/goal_form_screen.dart';
import 'package:finance_assistant/features/goals/screens/goals_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() => sqfliteFfiInit());
  testWidgets('форма цели блокирует пустое название и некорректные суммы', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GoalFormScreen()));

    await tester.tap(find.text('Создать цель'));
    await tester.pump();

    expect(find.text('Название не может быть пустым'), findsOneWidget);
    // Оба поля суммы пустые, поэтому ошибка показывается у каждого.
    expect(find.text('Введите сумму числом'), findsWidgets);

    // Порядок полей: название, описание, целевая сумма, уже накоплено.
    await tester.enterText(find.byType(TextField).at(3), '-1');
    await tester.pump();
    await tester.tap(find.text('Создать цель'));
    await tester.pump();

    expect(find.text('Введите сумму числом'), findsWidgets);
  });

  testWidgets('удаление цели убирает её из списка и показывает пустое состояние', (
    tester,
  ) async {
    final database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    final state = AppState(database: database);
    // AppState.initialize() содержит Future.delayed, который в fake-асинхронной
    // зоне testWidgets не завершится без runAsync.
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);
    final id = await tester.runAsync(
      () => state.goals.create(
        SavingsGoal(
          title: 'Цель на удаление',
          targetAmountMinor: 10000,
          currentAmountMinor: 0,
          currency: 'RUB',
        ),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: GoalsScreen()),
      ),
    );
    await _settle(tester);
    expect(find.text('Цель на удаление'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    expect(find.text('Удалить цель?'), findsOneWidget);

    await tester.tap(find.text('Удалить'));
    await _settle(tester);

    expect(await tester.runAsync(() => state.goals.getById(id!)), isNull);
    expect(find.text('Цель на удаление'), findsNothing);
    expect(find.text('Целей пока нет'), findsOneWidget);
  });
}

/// Даёт завершиться операциям SQLite (они идут вне fake-асинхронной зоны)
/// и перестраивает виджеты.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
