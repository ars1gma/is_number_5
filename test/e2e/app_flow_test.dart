import 'package:finance_assistant/app/app.dart';
import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ждёт появления виджета.
///
/// Важно: база данных через `sqflite_common_ffi` не открывается в фейковом
/// времени виджет-теста, поэтому между кадрами даём поработать реальному
/// времени через [WidgetTester.runAsync].
Future<bool> waitFor(WidgetTester tester, Finder finder,
    {int frames = 60}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 30));
    if (finder.evaluate().isNotEmpty) return true;
  }
  return false;
}

Future<void> openTab(WidgetTester tester, String label) async {
  final tab = find.text(label).last;
  if (tab.evaluate().isNotEmpty) {
    await tester.tap(tab, warnIfMissed: false);
    await tester.pump();
    await waitFor(tester, find.byType(NavigationBar));
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('онбординг, четыре раздела и форма цели', (tester) async {
    final db = AppDatabase(
      factoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await tester.pumpWidget(FinanceAssistantApp(database: db));

    // 1. Онбординг показывается при первом запуске.
    expect(await waitFor(tester, find.text('Выберите профиль')), isTrue,
        reason: 'онбординг не показался');
    final context = tester.element(find.byType(MaterialApp).first);
    final state = Provider.of<AppState>(context, listen: false);
    expect(state.status, AppStatus.ready,
        reason: 'приложение не вышло из загрузки');

    // 2. Кнопка «Начать» недоступна, пока профиль не выбран.
    final startBefore = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Начать'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(startBefore.onPressed, isNull,
        reason: 'кнопка доступна без выбранного профиля');

    // 3. Выбираем профиль и завершаем онбординг.
    await tester.ensureVisible(find.text('Студент'));
    await tester.pump();
    await tester.tap(find.text('Студент'));
    await tester.pump();
    await tester.tap(find.text('Начать'));

    expect(await waitFor(tester, find.text('Сегодня')), isTrue,
        reason: 'после онбординга не открылась Главная');
    expect(state.profile?.onboardingCompleted, isTrue,
        reason: 'факт онбординга не сохранился');

    // 4. Все четыре раздела доступны через нижнюю навигацию.
    for (final label in ['Цели', 'Обучение', 'Финансы']) {
      await openTab(tester, label);
      expect(find.byType(NavigationBar), findsOneWidget,
          reason: 'нет навигации после перехода в «$label»');
    }
    await openTab(tester, 'Цели');
    expect(await waitFor(tester, find.text('Целей пока нет')), isTrue,
        reason: 'нет пустого состояния целей');

    // 5. Форма цели открывается и показывает суммы в рублях.
    await tester.tap(find.text('Создать цель'));
    expect(await waitFor(tester, find.text('Новая цель')), isTrue,
        reason: 'форма создания цели не открылась');
    expect(find.textContaining('₽'), findsWidgets,
        reason: 'в форме цели нет рубля');

    // 6. Возврат и переход в раздел финансов.
    await tester.pageBack();
    await tester.pump();
    await openTab(tester, 'Финансы');
    expect(await waitFor(tester, find.text('Мои операции')), isTrue,
        reason: 'раздел «Финансы» не открылся');
    expect(await waitFor(tester, find.text('Операций пока нет')), isTrue,
        reason: 'нет пустого состояния операций');
  });
}
