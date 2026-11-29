# Дизайн-система

Справочник по визуальному стилю приложения. Цель — чтобы четыре человека не
расходились в цветах, отступах и размерах, а новые экраны собирались из готовых
компонентов.

Правило простое: **если значения нет в этом справочнике, его не следует
придумывать на экране.** Сначала добавь токен или компонент сюда.

## Где что лежит

| Файл | Что содержит |
|---|---|
| `lib/app/theme/app_colors.dart` | палитра `AppColors`, прозрачности `AppOpacity` |
| `lib/app/theme/app_semantic_colors.dart` | смысловые цвета `AppSemanticColors`, зависят от яркости темы |
| `lib/app/theme/app_text_styles.dart` | текстовые стили `AppTextStyles` |
| `lib/app/theme/app_theme.dart` | сборка светлой и тёмной темы `AppTheme` |
| `lib/core/constants/app_sizes.dart` | отступы `AppSpacing`, размеры `AppIconSize` и `AppControlSize`, радиусы `AppRadius`, ограничения `AppLimits` |
| `lib/core/widgets/` | общие компоненты |

## Цвета

### Когда брать что

- **Основной цвет** — `theme.colorScheme.primary`. Главное действие, активный
  раздел, акцентная карточка.
- **Зелёный** — прогресс, выполненные задания, достижения. Это
  `theme.colorScheme.secondary`.
- **Красный** — ошибка, расход. Это `theme.colorScheme.error`.
- **Смысловые цвета** — успех, предупреждение, подсказка. Их нет в
  `ColorScheme`, поэтому они живут в расширении темы:

```dart
final semantics = AppSemanticColors.of(context);
```

### Пара «заливка + текст»

У зелёного и жёлтого есть два тона. Базовый тон рассчитан на заливку, иконку и
линию; как текст на светлом фоне он даёт контраст меньше 4.5:1. Для текста
бери парный тон:

| Заливка | Текст | Где |
|---|---|---|
| `semantics.accent` | `semantics.accentText` | подпись на зелёной плашке |
| `semantics.warning` | `semantics.warningText` | текст предупреждения |
| `semantics.error` | `semantics.error` | ошибка: пары нет, контраст проходит |
| `semantics.info` | `semantics.info` | подсказка: пары нет, контраст проходит |

Расширение само подставляет светлый или тёмный набор по яркости темы. Если
тему собрали без расширения (например, в тесте виджета), вернётся светлый
набор — интерфейс не сломается.

### Прозрачности

Не пиши `withValues(alpha: 0.1)` числом. Используй `AppOpacity`:

| Константа | Значение | Где |
|---|---|---|
| `AppOpacity.selected` | 0.06 | подложка выбранного элемента |
| `AppOpacity.message` | 0.08 | фон информационного сообщения |
| `AppOpacity.tint` | 0.12 | подложка бейджа, дорожка прогресса |
| `AppOpacity.navigation` | 0.14 | индикатор активного раздела |
| `AppOpacity.outline` | 0.20 | рамка акцентной карточки |

## Текстовые стили

Бери стили из `theme.textTheme`, а не задавай размер вручную:

| Стиль темы | Назначение |
|---|---|
| `headlineMedium` | заголовок экрана |
| `titleMedium` | заголовок карточки или секции |
| `titleSmall` | подзаголовок, акцентная подпись |
| `bodyLarge` / `bodyMedium` | обычный текст |
| `bodySmall` | пояснения, подписи под полями |
| `labelLarge` | подпись на кнопке |
| `labelSmall` | мелкая пометка (бейдж) |
| `displaySmall` | крупное число: сумма, процент |

`AppTextStyles` — исходные определения; напрямую их применять не нужно, тема
уже разложила их по ролям с правильным цветом.

## Отступы, размеры, радиусы

```dart
AppSpacing.xxs  //  2 — внутри плотной плашки
AppSpacing.xs   //  4 — между иконкой и подписью
AppSpacing.sm   //  8 — внутри плотных элементов
AppSpacing.md   // 16 — между связанными элементами
AppSpacing.lg   // 24 — между смысловыми блоками
AppSpacing.xl   // 32 — между крупными разделами
AppSpacing.screenHorizontal // 16 — поля содержимого экрана
```

```dart
AppIconSize.sm  // 16 — иконка в строке текста
AppIconSize.md  // 20 — иконка в кнопке, сообщении, бейдже
AppIconSize.lg  // 56 — иллюстрация пустого состояния
```

```dart
AppControlSize.buttonHeight  // 52 — минимальная высота кнопки
AppControlSize.leadingBox    // 40 — квадрат под иконку в строке списка
AppControlSize.navigationBar // 68 — высота нижней навигации
AppControlSize.progressBar   //  8 — толщина полосы прогресса
```

```dart
AppRadius.sm   //  8
AppRadius.md   // 12 — карточки, кнопки, поля
AppRadius.lg   // 20
AppRadius.pill // 999 — плашки и круглые индикаторы
```

Высота кнопки 52 выбрана не случайно: минимальная удобная тач-цель — 44, а на
телефоне кнопку нажимают большим пальцем.

## Компоненты

### Кнопки

```dart
AppPrimaryButton(label: 'Сохранить', onPressed: save);          // основное действие
AppPrimaryButton(label: 'Сохраняем', isLoading: true);          // идёт операция
AppPrimaryButton(label: 'Недоступно', onPressed: null);         // заблокирована
AppSecondaryButton(label: 'Отмена', onPressed: close);          // второстепенное
```

Кнопка на всю ширину по умолчанию; `expand: false` — по содержимому.
Во время загрузки подпись заменяется индикатором, нажатие блокируется.

### Карточки

```dart
AppCard(child: ...);                       // обычная карточка
AppCard(onTap: open, child: ...);          // нажимаемая
AppCard(borderColor: c, backgroundColor: bg, child: ...);
InsightCard(                               // подсказка: три обязательных блока
  title: ...,
  whatNoticed: ..., whyItMatters: ..., suggestion: ...,
  onDetails: ...,
);
```

### Поля ввода

```dart
AppTextField(label: 'Описание', controller: c);                 // без проверки
AppValidatedField(                                              // с проверкой в Form
  label: 'Сумма', controller: c, validator: (v) => ...,
);
AppDropdownField<T>(label: 'Категория', value: v, items: ...);
AppSegmentedField<T>(value: v, segments: [...], onChanged: ...);
```

### Заголовки

```dart
AppScreenHeader(title: 'Финансы', subtitle: ..., action: ...);
AppSectionHeader(title: 'Цели', subtitle: ..., trailing: ...);
```

### Индикаторы прогресса

```dart
GoalProgressBar(
  percent: 50, value: 0.5,
  currentAmountMinor: ..., targetAmountMinor: ...,
);
LearningProgressBar(completed: 3, total: 10);
```

### Сообщения и состояния

```dart
AppInlineMessage(text: ..., tone: AppMessageTone.info);   // внутри экрана
AppEmptyState(                                            // раздел пуст
  icon: ..., title: ..., message: ..., actionLabel: ..., onAction: ...,
);
AppErrorScreen(message: ..., details: ..., onRetry: ...); // запуск не удался
```

Тона сообщения: `info`, `success`, `warning`, `error`.

### Пометки

```dart
final semantics = AppSemanticColors.of(context);
AppBadge(label: 'учебная', color: semantics.accent, textColor: semantics.accentText);
```

Плашка занимает одну строку: длинная подпись обрезается, высота строки списка
не меняется.

## Правила

1. **Не задавай цвета числом.** Бери из темы или `AppSemanticColors`.
2. **Не задавай отступы числом.** Бери из `AppSpacing`.
3. **Не создавай новый компонент**, если подходит существующий. Если чего-то
   не хватает — добавь компонент в `lib/core/widgets/` и опиши здесь.
4. **Длинный текст.** Заголовки и подписи должны переноситься или обрезаться,
   но не вызывать ошибку переполнения. Это проверяется тестами.
5. **Светлая и тёмная тема.** Любой новый цвет обязан читаться в обеих темах.
   Проверяй через `AppSemanticColors`, а не через палитру напрямую.

## Тесты

`test/core/design_system_test.dart` проверяет, что каждый компонент
рендерится, что состояния (отключённая кнопка, поле с ошибкой, пустое
состояние) работают, что смысловые цвета подстраиваются под яркость темы и
что **ни один компонент не переполняет компактный экран 390×844**.

Если добавляешь компонент — добавь на него тест в этот файл.
