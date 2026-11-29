# Data Models

Это концептуальные модели, не финальный SQL DDL. Типы ID, индексы, миграции и точные ограничения будут выбраны после утверждения стека.

## Общие соглашения
- Деньги: integer в минимальных единицах валюты, не float.
- Даты: `DD-MM-YYYY`; моменты времени — ISO 8601 с часовым поясом/UTC.
- Enum хранить машинными кодами; подписи локализовать в UI.
- Формат ID пока не выбран.

## Profile
- `id`
- `profile_type`: `STUDENT | BEGINNER_SPECIALIST | BEGINNER_SAVER`
- `created_at`
- `updated_at`

Полноценная авторизация не является утверждённым требованием; возможно упрощение до локального профиля.

## Transaction
- `id`
- `amount` — положительное целое число в минимальных единицах валюты
- `currency` — код валюты (`RUB`)
- `type` — `INCOME | EXPENSE`
- `category`
- `description`
- `transaction_date`
- `source` — `TEST | USER`
- `scenario_id` — nullable; для тестового набора сценария, для `USER` null
- `created_at`

Инварианты: `amount > 0`; `source` обязателен; анализатор получает только `TEST`.

## SavingsGoal
- `id`, `user_id`, `title`
- `target_amount`, `current_amount` — integer в минимальных единицах валюты
- `currency`
- `target_date` — nullable date
- `status` — `ACTIVE | COMPLETED | ARCHIVED`
- `created_at`, `updated_at`

Нужно решить, как пользователь изменяет `current_amount`: вручную, через отдельные взносы или иным способом.

## Учебный контент
`Course`: `id`, `slug`, `title`, `description`, `order_index`, `is_published`.
`Module`: `id`, `course_id`, `slug`, `title`, `description`, `order_index`.
`Lesson`: `id`, `module_id`, `slug`, `title`, `description`, `theory`, `order_index`, `completion_threshold`.
`Question`: `id`, `lesson_id`, `question_text`, `question_type`, `order_index`, `explanation`.
`AnswerOption`: `id`, `question_id`, `option_text`, `is_correct`, `order_index`.

`slug` — стабильный внешний ключ контента: по нему сидер обновляет строки, не
создавая дубликатов, и по нему же прогресс остаётся привязан к уроку.

Источник контента — JSON-набор `assets/content/course_basics.json`. Сидер
переносит его в эти таблицы и удаляет то, чего в наборе больше нет. Формат и
правила — в `docs/CONTENT_GUIDE.md`.

Контент отделён от прогресса пользователя.

## LessonProgress
- `id`, `user_id`, `lesson_id`
- `best_score`
- `completed`
- `attempt_count`
- `last_completed_at`

Одна запись на `(user_id, lesson_id)`. `best_score` — проценты `0..100`, порог завершения — `completion_threshold` урока (по умолчанию `60`). Ответы текущей попытки держатся в памяти до экрана результата; для просмотра после перезапуска нужна отдельная модель последней попытки.

## Achievement / UserAchievement
`Achievement`: `id`, `code`, `title`, `description`, `icon_key`, условие разблокировки.
`UserAchievement`: `user_id`, `achievement_id`, `unlocked_at`.

Достижения визуальные, не влияют на подсказки.

## InsightTemplate
- `id`, `code`, `profile_type` (nullable)
- `situation_code`
- `title`, `what_noticed`, `why_it_matters`, `suggestion`
- `priority`, `is_active`

## InsightHistory
- `id`, `user_id`, `insight_template_id`, `rule_code`, `shown_at`
- `scenario_id` (nullable, если нужен для трассировки)

## Связи
- Profile/User 1:N Goals и Transactions.
- Course 1:N Modules; Module 1:N Lessons.
- Lesson 1:N Questions; Question 1:N AnswerOptions.
- User 1:N LessonProgress; уникальная пара user/lesson.
- User N:M Achievement через UserAchievement.
- InsightTemplate 1:N InsightHistory.

## Намеренно отсутствует
Банковские credentials, банковские подключения, история свободного чата и финансовый профиль на основе реальных транзакций.
