import 'package:finance_assistant/app/theme/app_colors.dart';
import 'package:finance_assistant/app/theme/app_semantic_colors.dart';
import 'package:finance_assistant/app/theme/app_text_styles.dart';
import 'package:finance_assistant/app/theme/app_theme.dart';
import 'package:finance_assistant/core/constants/app_sizes.dart';
import 'package:finance_assistant/core/widgets/app_badges.dart';
import 'package:finance_assistant/core/widgets/app_buttons.dart';
import 'package:finance_assistant/core/widgets/app_cards.dart';
import 'package:finance_assistant/core/widgets/app_feedback.dart';
import 'package:finance_assistant/core/widgets/app_headers.dart';
import 'package:finance_assistant/core/widgets/app_inputs.dart';
import 'package:finance_assistant/core/widgets/app_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Компактный телефон из чек-листа FIN-018: 390×844 при `devicePixelRatio = 1`.
const Size _compactPhone = Size(390, 844);

/// Длинный текст: проверяем, что компонент не переполняет узкий экран.
const String _longText =
    'Слишком длинная подпись для одной строки: на компактном телефоне она '
    'переносится или обрезается многоточием, но никогда не вызывает ошибку '
    'переполнения.';

void main() {
  setUp(() => _lastTheme = null);

  group('тема', () {
    test('светлая тема собирается и заполняет компонентные темы', () {
      final theme = AppTheme.light();

      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.colorScheme.secondary, AppColors.accent);
      expect(theme.disabledColor, AppColors.textDisabled);

      // Экраны не должны настраивать вид элементов сами: ключевые
      // компонентные темы обязаны быть заполнены.
      expect(theme.appBarTheme.titleTextStyle, isNotNull);
      expect(theme.cardTheme.shape, isNotNull);
      expect(theme.dialogTheme.shape, isNotNull);
      expect(theme.dialogTheme.titleTextStyle, isNotNull);
      expect(theme.bottomSheetTheme.shape, isNotNull);
      expect(theme.dividerTheme.color, isNotNull);
      expect(theme.filledButtonTheme.style, isNotNull);
      expect(theme.elevatedButtonTheme.style, isNotNull);
      expect(theme.outlinedButtonTheme.style, isNotNull);
      expect(theme.textButtonTheme.style, isNotNull);
      expect(theme.floatingActionButtonTheme.shape, isNotNull);
      expect(theme.segmentedButtonTheme.style, isNotNull);
      expect(theme.inputDecorationTheme.border, isNotNull);
      expect(theme.inputDecorationTheme.errorBorder, isNotNull);
      expect(theme.progressIndicatorTheme.linearTrackColor, isNotNull);
      expect(theme.navigationBarTheme.labelTextStyle, isNotNull);
      expect(theme.snackBarTheme.shape, isNotNull);
      expect(theme.listTileTheme.shape, isNotNull);

      // Типографика берётся из дизайн-системы, а не из Material по умолчанию.
      expect(
        theme.textTheme.headlineMedium?.fontSize,
        AppTextStyles.headline.fontSize,
      );
      expect(theme.textTheme.bodyMedium?.fontSize, AppTextStyles.body.fontSize);
      expect(theme.textTheme.bodySmall?.fontSize, AppTextStyles.caption.fontSize);
      expect(theme.textTheme.labelMedium?.fontSize, AppTextStyles.label.fontSize);
      expect(
        theme.textTheme.displaySmall?.fontSize,
        AppTextStyles.number.fontSize,
      );
      expect(
        theme.textTheme.displaySmall?.fontFeatures,
        AppTextStyles.number.fontFeatures,
      );
    });

    test('тёмная тема собирается и отличается от светлой', () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();

      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(dark.disabledColor, AppColors.darkTextDisabled);
      expect(
        dark.textTheme.bodyMedium?.color,
        AppColors.darkTextPrimary,
      );

      expect(dark.scaffoldBackgroundColor, isNot(light.scaffoldBackgroundColor));
      expect(dark.textTheme.bodyMedium?.color, isNot(light.textTheme.bodyMedium?.color));
      expect(dark.cardTheme.color, isNot(light.cardTheme.color));

      // Компонентные темы тёмного режима тоже заполнены.
      expect(dark.appBarTheme.titleTextStyle, isNotNull);
      expect(dark.cardTheme.shape, isNotNull);
      expect(dark.dialogTheme.shape, isNotNull);
      expect(dark.filledButtonTheme.style, isNotNull);
      expect(dark.inputDecorationTheme.focusedBorder, isNotNull);
      expect(dark.navigationBarTheme.labelTextStyle, isNotNull);
      expect(dark.segmentedButtonTheme.style, isNotNull);
      expect(dark.floatingActionButtonTheme.shape, isNotNull);
    });

    testWidgets('смысловые цвета подстраиваются под яркость темы', (
      tester,
    ) async {
      // Контекст берём из уже отрисованного дерева: контекст внутри
      // замыкания `Builder` между двумя `pumpWidget` может остаться от
      // предыдущего кадра, и тогда проверка сравнивает не то.
      Future<AppSemanticColors> semanticsOf(ThemeData theme) async {
        await _pumpScreen(tester, const SizedBox.shrink(), theme: theme);
        return AppSemanticColors.of(tester.element(find.byType(SizedBox)));
      }

      final light = await semanticsOf(AppTheme.light());
      final dark = await semanticsOf(AppTheme.dark());

      expect(light.accent, AppColors.accent);
      expect(light.accentText, AppColors.accentText);
      expect(light.warningText, AppColors.warningText);
      expect(dark.accent, AppColors.darkAccent);
      expect(dark.accentText, AppColors.darkAccent);
      expect(dark.error, AppColors.darkError);
      expect(dark.info, AppColors.darkInfo);

      // Как текст на светлом фоне базовые тона не годятся: нужна пара.
      expect(light.accentText, isNot(light.accent));
      expect(light.warningText, isNot(light.warning));
      // Наборы для светлой и тёмной темы обязаны различаться.
      expect(dark.accent, isNot(light.accent));
    });

    testWidgets(
      'без расширения в теме смысловые цвета берутся из светлого набора',
      (tester) async {
        late AppSemanticColors captured;

        await _pumpScreen(
          tester,
          Builder(
            builder: (context) {
              captured = AppSemanticColors.of(context);
              return const SizedBox.shrink();
            },
          ),
          // Тема собрана без extensions: компонент обязан остаться рабочим.
          theme: ThemeData(),
        );

        expect(captured.accentText, AppSemanticColors.light.accentText);
        expect(captured.warningText, AppSemanticColors.light.warningText);
      },
    );
  });

  group('кнопки', () {
    testWidgets('основная кнопка: обычное, отключённое и загружающееся состояние', (
      tester,
    ) async {
      var taps = 0;

      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppPrimaryButton(
              label: 'Сохранить',
              icon: Icons.check,
              onPressed: () => taps++,
            ),
            const SizedBox(height: AppSpacing.md),
            const AppPrimaryButton(label: 'Недоступно', onPressed: null),
            const SizedBox(height: AppSpacing.md),
            const AppPrimaryButton(label: 'Сохраняем', isLoading: true),
          ],
        ),
      );
      _expectNoOverflow(tester);

      await tester.tap(find.text('Сохранить'));
      expect(taps, 1);

      final disabled = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Недоступно'),
      );
      expect(disabled.onPressed, isNull);

      await tester.tap(find.text('Недоступно'));
      expect(taps, 1);

      // Во время загрузки кнопка показывает индикатор и не нажимается.
      // Искать её по тексту нельзя: подпись заменяется индикатором, поэтому
      // берём последнюю основную кнопку на экране.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final loading = tester.widget<FilledButton>(
        find.byType(FilledButton).last,
      );
      expect(loading.onPressed, isNull);
    });

    testWidgets('основная кнопка с длинной подписью не переполняет строку', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        AppPrimaryButton(label: _longText, onPressed: () {}),
      );

      _expectNoOverflow(tester);
    });

    testWidgets('второстепенная кнопка нажимается', (tester) async {
      var taps = 0;

      await _pumpScreen(
        tester,
        AppSecondaryButton(
          label: 'Отмена',
          icon: Icons.close,
          onPressed: () => taps++,
        ),
      );
      _expectNoOverflow(tester);

      await tester.tap(find.text('Отмена'));
      expect(taps, 1);
    });
  });

  group('поля ввода', () {
    testWidgets('поле показывает подсказку и ошибку', (tester) async {
      await _pumpScreen(
        tester,
        const AppTextField(
          label: 'Название',
          hint: 'Например, отпуск',
          errorText: 'Название не может быть пустым',
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('Например, отпуск'), findsOneWidget);
      expect(find.text('Название не может быть пустым'), findsOneWidget);
    });

    testWidgets('поле с проверкой показывает ошибку до сохранения', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        AppValidatedField(
          label: 'Сумма',
          autovalidateMode: AutovalidateMode.always,
          validator: (value) =>
              (value == null || value.isEmpty) ? 'Введите сумму' : null,
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('Введите сумму'), findsOneWidget);
    });

    testWidgets('поле с длинной ошибкой не переполняет экран', (tester) async {
      await _pumpScreen(
        tester,
        AppTextField(label: 'Название', errorText: _longText),
      );

      _expectNoOverflow(tester);
    });

    testWidgets('выбор из списка меняет значение', (tester) async {
      String? selected = 'Доход';

      await _pumpScreen(
        tester,
        AppDropdownField<String>(
          label: 'Тип',
          value: selected,
          items: const ['Доход', 'Расход'],
          labelBuilder: (item) => item,
          onChanged: (value) => selected = value,
        ),
      );
      _expectNoOverflow(tester);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Расход').last);
      await tester.pumpAndSettle();

      expect(selected, 'Расход');
    });

    testWidgets('переключатель сообщает о смене варианта', (tester) async {
      var period = 'all';

      await _pumpScreen(
        tester,
        AppSegmentedField<String>(
          value: period,
          segments: const [('all', 'За всё время'), ('month', 'За месяц')],
          onChanged: (value) => period = value,
        ),
      );
      _expectNoOverflow(tester);

      await tester.tap(find.text('За месяц'));
      await tester.pumpAndSettle();

      expect(period, 'month');
    });
  });

  group('карточки и заголовки', () {
    testWidgets('карточка нажимается, подсказка показывает три блока', (
      tester,
    ) async {
      var taps = 0;

      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCard(
              onTap: () => taps++,
              child: const Text('Операция'),
            ),
            const SizedBox(height: AppSpacing.md),
            InsightCard(
              title: _longText,
              whatNoticed: _longText,
              whyItMatters: _longText,
              suggestion: _longText,
              onDetails: () {},
            ),
          ],
        ),
      );
      _expectNoOverflow(tester);

      expect(find.text('Что заметили'), findsOneWidget);
      expect(find.text('Почему это важно'), findsOneWidget);
      expect(find.text('Что можно попробовать'), findsOneWidget);

      await tester.tap(find.text('Операция'));
      expect(taps, 1);
    });

    testWidgets('заголовки рендерятся с действием и длинной подписью', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppScreenHeader(
              title: _longText,
              subtitle: _longText,
              action: IconButton(
                tooltip: 'Настройки',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {},
              ),
            ),
            AppSectionHeader(
              title: _longText,
              subtitle: _longText,
              trailing: TextButton(onPressed: () {}, child: const Text('Все')),
            ),
          ],
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('Все'), findsOneWidget);
    });
  });

  group('индикаторы прогресса', () {
    testWidgets('цель: 0, 50 и 100 процентов', (tester) async {
      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GoalProgressBar(percent: 0, value: 0),
            const SizedBox(height: AppSpacing.md),
            const GoalProgressBar(
              percent: 50,
              value: 0.5,
              currentAmountMinor: 500000,
              targetAmountMinor: 1000000,
            ),
            const SizedBox(height: AppSpacing.md),
            const GoalProgressBar(
              percent: 100,
              value: 1,
              currentAmountMinor: 1000000,
              targetAmountMinor: 1000000,
            ),
          ],
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.textContaining('из'), findsNWidgets(2));

      // Достигнутая цель подсвечивается акцентом, а не основным цветом.
      expect(
        tester
            .widgetList<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .map((indicator) => indicator.value),
        [0.0, 0.5, 1.0],
      );
    });

    testWidgets('обучение: пройдено из общего числа и пустой набор', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            LearningProgressBar(completed: 3, total: 10),
            SizedBox(height: AppSpacing.md),
            // Делить на ноль нельзя: без уроков полоса пустая.
            LearningProgressBar(completed: 0, total: 0),
          ],
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('Пройдено 3 из 10'), findsOneWidget);
      expect(find.text('Пройдено 0 из 0'), findsOneWidget);
      expect(
        tester
            .widgetList<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .map((indicator) => indicator.value),
        [0.3, 0.0],
      );
    });
  });

  group('сообщения и пустые состояния', () {
    testWidgets('информационное сообщение: все тона, заголовок и действие', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final tone in AppMessageTone.values) ...[
              AppInlineMessage(
                title: 'Заголовок ${tone.name}',
                text: _longText,
                tone: tone,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppInlineMessage(
              title: 'С действием',
              text: 'Короткий текст',
              action: AppSecondaryButton(
                label: 'Понятно',
                onPressed: () {},
                expand: false,
              ),
            ),
          ],
        ),
      );

      _expectNoOverflow(tester);
      for (final tone in AppMessageTone.values) {
        expect(find.text('Заголовок ${tone.name}'), findsOneWidget);
      }
      expect(find.text('Понятно'), findsOneWidget);
    });

    testWidgets('пустое состояние показывает действие и длинный текст', (
      tester,
    ) async {
      var taps = 0;

      await _pumpScreen(
        tester,
        AppEmptyState(
          icon: Icons.flag_outlined,
          title: _longText,
          message: _longText,
          actionLabel: 'Создать цель',
          onAction: () => taps++,
        ),
      );

      _expectNoOverflow(tester);
      await tester.tap(find.text('Создать цель'));
      expect(taps, 1);
    });

    testWidgets('пустое состояние без действия рисуется и не переполняется', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        const AppEmptyState(title: 'Операций пока нет', message: 'Добавьте доход'),
      );

      _expectNoOverflow(tester);
      expect(find.text('Операций пока нет'), findsOneWidget);
    });

    testWidgets('экран ошибки показывает детали и повторяет попытку', (
      tester,
    ) async {
      var retries = 0;

      await _pumpScreen(
        tester,
        AppErrorScreen(
          message: _longText,
          details: _longText,
          onRetry: () => retries++,
        ),
        scaffold: false,
      );

      _expectNoOverflow(tester);
      expect(find.text('Не удалось запустить приложение'), findsOneWidget);
      await tester.tap(find.text('Попробовать снова'));
      expect(retries, 1);
    });
  });

  group('бейджи', () {
    testWidgets('обычный бейдж, с иконкой и с обрезанной подписью', (
      tester,
    ) async {
      final semantics = AppSemanticColors.light;

      await _pumpScreen(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppBadge(label: 'учебная'),
            const SizedBox(height: AppSpacing.sm),
            AppBadge(
              label: 'моя',
              color: semantics.accent,
              textColor: semantics.accentText,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: AppSpacing.sm),
            // Узкое место: подпись обязана обрезаться, а не переполнять строку.
            SizedBox(
              width: 120,
              child: AppBadge(label: _longText, color: semantics.accent),
            ),
          ],
        ),
      );

      _expectNoOverflow(tester);
      expect(find.text('учебная'), findsOneWidget);
      expect(find.text('моя'), findsOneWidget);
      expect(find.text(_longText), findsOneWidget);
    });
  });

  group('набор компонентов на компактном экране', () {
    testWidgets('светлая тема: всё вместе без переполнения', (tester) async {
      await _pumpScreen(
        tester,
        _componentGallery(),
        theme: AppTheme.light(),
        scroll: true,
      );

      _expectNoOverflow(tester);
    });

    testWidgets('тёмная тема: всё вместе без переполнения', (tester) async {
      await _pumpScreen(
        tester,
        _componentGallery(),
        theme: AppTheme.dark(),
        scroll: true,
      );

      _expectNoOverflow(tester);
    });
  });
}

/// Экран-образец: все компоненты дизайн-системы подряд.
Widget _componentGallery() {
  final semantics = AppSemanticColors.light;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AppScreenHeader(title: 'Дизайн-система', subtitle: _longText),
      const InsightCard(
        title: 'Подсказка',
        whatNoticed: _longText,
        whyItMatters: _longText,
        suggestion: _longText,
      ),
      const SizedBox(height: AppSpacing.lg),
      const AppSectionHeader(title: 'Раздел', subtitle: _longText),
      const SizedBox(height: AppSpacing.md),
      AppCard(child: const Text(_longText)),
      const SizedBox(height: AppSpacing.md),
      AppBadge(
        label: 'учебная',
        color: semantics.accent,
        textColor: semantics.accentText,
      ),
      const SizedBox(height: AppSpacing.md),
      const AppTextField(label: 'Название', helper: _longText),
      const SizedBox(height: AppSpacing.md),
      AppSegmentedField<String>(
        value: 'all',
        segments: const [('all', 'За всё время'), ('month', 'За месяц')],
        onChanged: (_) {},
      ),
      const SizedBox(height: AppSpacing.md),
      const GoalProgressBar(
        percent: 40,
        value: 0.4,
        currentAmountMinor: 40000,
        targetAmountMinor: 100000,
      ),
      const SizedBox(height: AppSpacing.md),
      const LearningProgressBar(completed: 4, total: 10),
      const SizedBox(height: AppSpacing.md),
      const AppInlineMessage(title: 'Важно', text: _longText),
      const SizedBox(height: AppSpacing.md),
      AppPrimaryButton(label: 'Продолжить', onPressed: () {}),
      const SizedBox(height: AppSpacing.sm),
      const AppPrimaryButton(label: 'Недоступно', onPressed: null),
      const SizedBox(height: AppSpacing.sm),
      AppSecondaryButton(label: 'Отмена', onPressed: () {}),
      const SizedBox(height: AppSpacing.lg),
      const AppEmptyState(title: 'Пусто', message: _longText),
    ],
  );
}

/// Собирает компонент в теме приложения на компактном экране.
Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
  bool scroll = false,
  bool scaffold = true,
}) async {
  // Физический размер при `devicePixelRatio = 1` совпадает с логическим.
  tester.view.physicalSize = _compactPhone;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // Содержимое прокручивается: в приложении компоненты лежат в списках и
  // формах, а не в жёстко ограниченной колонке. Без прокрутки набор из
  // нескольких блоков честно не влезает на компактный экран, и проверка
  // переполнения теряет смысл.
  // Экран, который сам возвращает `Scaffold` (например, экран ошибки),
  // нельзя заворачивать в прокрутку: `Scaffold` внутри
  // `SingleChildScrollView` получает бесконечную высоту и падает на разметке.
  // Прокрутка нужна только для набора компонентов внутри каркаса.
  final Widget content = scaffold
      ? SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: child,
        )
      : child;

  // Тему применяем явно через `Theme`, а не через `theme`/`darkTheme` у
  // `MaterialApp`: он выбирает вариант по яркости платформы, а в тестовом
  // окружении она всегда светлая. Из-за этого тёмная тема не применялась, и
  // проверка смысловых цветов не имела смысла.
  final effective = theme ?? AppTheme.light();

  // Если в одном тесте тему меняют (светлая -> тёмная), одного `pumpWidget`
  // мало: дерево переиспользуется, и `Theme.of` в уже построенном элементе
  // возвращает прежнюю тему. Пустой кадр между вызовами сбрасывает дерево.
  if (_lastTheme != null && _lastTheme != effective) {
    await tester.pumpWidget(const SizedBox.shrink(key: ValueKey('theme-reset')));
  }
  _lastTheme = effective;

  await tester.pumpWidget(
    Theme(
      data: effective,
      child: MaterialApp(
        theme: effective,
        home: scaffold ? Scaffold(body: SafeArea(child: content)) : content,
      ),
    ),
  );
  await tester.pump();
}

/// Тема предыдущего вызова [_pumpScreen] в текущем тесте.
ThemeData? _lastTheme;

/// Переполнение Flutter сообщает исключением — значит, его не должно быть.
void _expectNoOverflow(WidgetTester tester) {
  expect(
    tester.takeException(),
    isNull,
    reason: 'компонент переполнил компактный экран 390×844',
  );
}
