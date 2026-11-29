import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/constants/transaction_category.dart';
import 'package:finance_assistant/core/constants/transaction_type.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/transaction.dart';
import 'package:finance_assistant/features/finance/screens/add_transaction_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

/// Даёт завершиться операциям SQLite вне fake-асинхронной зоны теста.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('форма открывается на редактирование и подставляет данные', (
    tester,
  ) async {
    final database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    final state = AppState(database: database);
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    final id = await tester.runAsync(
      () => state.transactions.createUserTransaction(
        Transaction(
          amountMinor: 123456,
          currency: 'RUB',
          type: TransactionType.expense,
          category: TransactionCategory.food,
          description: 'Продукты на неделю',
          transactionDate: DateTime(2026, 11, 20),
          source: TransactionSource.user,
        ),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(home: AddTransactionScreen(transactionId: id)),
      ),
    );
    await _settle(tester);

    // Заголовок и поля заполнены данными операции.
    expect(find.text('Изменить расход'), findsOneWidget);
    expect(find.text('Продукты на неделю'), findsOneWidget);
    expect(find.text('1234,56'), findsOneWidget);

    // Меняем сумму и сохраняем.
    await tester.enterText(find.byType(TextField).first, '2000');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await _settle(tester);

    final stored = await tester.runAsync(
      () => state.transactions.getUserTransactions(),
    );
    expect(stored!.length, 1, reason: 'редактирование создало вторую запись');
    expect(stored.single.amountMinor, 200000);
    expect(stored.single.description, 'Продукты на неделю');
    expect(stored.single.source, TransactionSource.user);
  });

  testWidgets('учебная операция не открывается на редактирование', (
    tester,
  ) async {
    final database = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    final state = AppState(database: database);
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);

    await tester.runAsync(
      () => state.transactions.insertTestTransactions([
        Transaction(
          amountMinor: 50000,
          currency: 'RUB',
          type: TransactionType.expense,
          category: TransactionCategory.food,
          description: 'Учебная покупка',
          transactionDate: DateTime(2026, 11, 1),
          source: TransactionSource.test,
          scenarioId: 'student_basic',
        ),
      ]),
    );
    final testOperation = await tester.runAsync(
      () => state.transactions.getTestTransactions(),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: AddTransactionScreen(transactionId: testOperation!.single.id),
        ),
      ),
    );
    await _settle(tester);

    expect(
      find.text('Операция не найдена или недоступна для изменения'),
      findsOneWidget,
    );
  });
}
