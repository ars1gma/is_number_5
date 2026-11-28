# Data Contracts

Примеры иллюстративные. `EUR` и даты в примерах не утверждают окончательную валюту/дату проекта.

## Transaction

```json
{
  "id": 1,
  "amount": 125000,
  "currency": "EUR",
  "type": "EXPENSE",
  "category": "FOOD",
  "description": "Покупка продуктов",
  "transaction_date": "2026-10-12",
  "source": "TEST",
  "scenario_id": "student_basic"
}
```

Поля:
- `id`: ID, обязателен при чтении.
- `amount`: положительное целое число в минимальных единицах валюты.
- `currency`: код валюты.
- `type`: `INCOME` или `EXPENSE`.
- `category`: машинный код категории.
- `description`: краткое описание.
- `transaction_date`: `YYYY-MM-DD`.
- `source`: `TEST` или `USER`.
- `scenario_id`: идентификатор тестового сценария; для `USER` — `null`.

Категории доходов (предлагаемые коды): `MAIN_INCOME`, `GIFT`, `SIDE_JOB`, `SCHOLARSHIP`, `OTHER_INCOME`.
Категории расходов: `FOOD`, `TRANSPORT`, `ENTERTAINMENT`, `SHOPPING`, `EDUCATION`, `HEALTH`, `OTHER_EXPENSE`.

## Scenario
`scenario_id` идентифицирует конкретный набор учебных тестовых операций, а не профиль. Один профиль может иметь несколько сценариев. Предлагаемые ID:
- `student_basic`
- `student_extra_income`
- `young_specialist`
- `savings_challenge`

## Profile
```json
{
  "id": "local-user",
  "profile_type": "STUDENT"
}
```
Допустимые `profile_type`: `STUDENT`, `BEGINNER_SPECIALIST`, `BEGINNER_SAVER`.

## SavingsGoal
```json
{
  "id": "goal-001",
  "title": "Накопить на поездку",
  "target_amount": 80000,
  "current_amount": 20000,
  "currency": "EUR",
  "target_date": "2027-06-01",
  "status": "ACTIVE"
}
```
Статусы: `ACTIVE`, `COMPLETED`, `ARCHIVED`. Суммы — integer в минимальных единицах валюты. Способ пополнения цели ещё не утверждён.

## Insight card
```json
{
  "id": "insight-saving-001",
  "rule_code": "GOAL_BEHIND_SCHEDULE",
  "title": "Цель немного отстаёт от плана",
  "what_noticed": "Текущий прогресс ниже запланированного на эту дату.",
  "why_it_matters": "Если ничего не менять, для достижения цели может понадобиться больше времени.",
  "suggestion": "Можно пересмотреть срок или выбрать более комфортный размер регулярного пополнения.",
  "priority": 2
}
```
Карточка объясняет наблюдение, значимость и возможный следующий шаг; формулировки не должны выглядеть как профессиональный финансовый совет.

## Lesson progress
```json
{
  "lesson_id": "lesson-budget-basics",
  "best_score": 80,
  "completed": true,
  "attempt_count": 3,
  "last_completed_at": "2026-11-28T12:00:00Z"
}
```
`best_score` показан условно в процентах. Нужно утвердить шкалу и порог завершения.

## Lesson result view model
```json
{
  "lesson_id": "lesson-budget-basics",
  "score": 80,
  "questions": [
    {
      "question_id": "q1",
      "selected_option_ids": ["q1-b"],
      "correct_option_ids": ["q1-b"],
      "is_correct": true,
      "explanation": "План помогает заранее распределить доступные деньги."
    }
  ]
}
```
Это модель экрана результата, не обязательная постоянная запись БД. Массивы поддерживают вопросы с несколькими правильными ответами.

## Dashboard summary
```json
{
  "active_goals_count": 2,
  "completed_lessons_count": 4,
  "total_lessons_count": 12,
  "current_insight": null,
  "has_insufficient_insight_data": false
}
```
Это предлагаемая агрегированная модель представления, её поля можно уточнить при разработке UI.

## Границы контрактов
- UI не передаёт `USER`-операции в анализатор.
- Анализатор получает только `TEST`-операции и цели.
- Прогресс обучения не передаётся анализатору.
- Внешний API пока не утверждён; контракты применимы и к внутренним границам модулей.
