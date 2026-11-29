import 'package:finance_assistant/features/finance/screens/add_transaction_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('форма операции открывается и переключает тип без ошибки категорий', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AddTransactionScreen(initialTypeCode: 'income')),
    );

    final dropdown = find.byWidgetPredicate(
      (widget) => widget is DropdownButtonFormField,
    );

    expect(find.text('Новый доход'), findsOneWidget);
    expect(dropdown, findsOneWidget);

    await tester.tap(find.text('Расход'));
    await tester.pumpAndSettle();

    expect(find.text('Новый расход'), findsOneWidget);
    expect(dropdown, findsOneWidget);
  });
}
