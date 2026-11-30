import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/app/theme/app_theme.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/learning/screens/lesson_play_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Проверки вёрстки с настоящей темой приложения.
///
/// Тема задаёт кнопкам минимальную высоту через `Size.fromHeight(...)`, а это
/// `Size(double.infinity, h)`: кнопка требует бесконечную ширину. В контейнере
/// с ограниченной шириной это безобидно, но в `Row` (там ширина не ограничена)
/// layout падает и экран остаётся пустым. Обычные виджет-тесты этого не видят,
/// потому что запускаются без темы приложения — поэтому здесь тема настоящая.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  Future<AppState> readyState(WidgetTester tester) async {
    final state = AppState(
      database: AppDatabase(
        factoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      ),
      contentSource: const InMemoryLearningContentSource(_course),
    );
    await tester.runAsync(state.initialize);
    addTearDown(state.dispose);
    return state;
  }

  testWidgets('кнопки в Row не ломают вёрстку', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  AppSecondaryButton(
                    label: 'Назад',
                    expand: false,
                    onPressed: () {},
                  ),
                  const Spacer(),
                  AppPrimaryButton(
                    label: 'Завершить',
                    expand: false,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Назад'), findsOneWidget);
    expect(find.text('Завершить'), findsOneWidget);
  });

  testWidgets('экран урока рисуется с темой приложения', (tester) async {
    final state = await readyState(tester);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LessonPlayScreen(lessonSlug: 'lesson-a'),
        ),
      ),
    );
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Что такое бюджет?'), findsOneWidget);
    expect(find.text('План доходов и расходов'), findsOneWidget);
    expect(find.text('Завершить'), findsOneWidget);
  });

  testWidgets('диалог с кнопками рисуется с темой приложения', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Удалить?'),
                  content: const Text('Проверка вёрстки диалога.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Отмена'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Удалить'),
                    ),
                  ],
                ),
              ),
              child: const Text('Открыть'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Отмена'), findsOneWidget);
    expect(find.text('Удалить'), findsOneWidget);
  });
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

const CourseContent _course = CourseContent(
  slug: 'course-test',
  title: 'Учебный курс',
  description: 'Курс для проверки вёрстки урока',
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
          questions: <QuestionContent>[
            QuestionContent(
              id: 'lesson-a-q-1',
              questionText: 'Что такое бюджет?',
              questionType: QuestionType.single,
              orderIndex: 0,
              explanation: 'Бюджет — это план доходов и расходов.',
              options: <AnswerOption>[
                AnswerOption(
                  id: 'lesson-a-q-1-o-1',
                  optionText: 'План доходов и расходов',
                  isCorrect: true,
                  orderIndex: 0,
                ),
                AnswerOption(
                  id: 'lesson-a-q-1-o-2',
                  optionText: 'Список покупок',
                  isCorrect: false,
                  orderIndex: 1,
                ),
                AnswerOption(
                  id: 'lesson-a-q-1-o-3',
                  optionText: 'Привычка не записывать траты',
                  isCorrect: false,
                  orderIndex: 2,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
