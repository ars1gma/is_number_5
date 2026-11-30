import 'dart:io';

import 'package:finance_assistant/app/app_state.dart';
import 'package:finance_assistant/core/achievements/achievement_rules.dart';
import 'package:finance_assistant/core/constants/local_user.dart';
import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/constants/transaction_category.dart';
import 'package:finance_assistant/core/constants/transaction_type.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/savings_goal.dart';
import 'package:finance_assistant/core/database/models/transaction.dart';
import 'package:finance_assistant/core/database/models/user_profile.dart';
import 'package:finance_assistant/core/database/repositories/learning_content_repository.dart';
import 'package:finance_assistant/core/database/repositories/learning_progress_repository.dart';
import 'package:finance_assistant/core/database/repositories/profile_repository.dart';
import 'package:finance_assistant/core/database/repositories/savings_goal_repository.dart';
import 'package:finance_assistant/core/database/repositories/transaction_repository.dart';
import 'package:finance_assistant/core/database/seeders/learning_content_seeder.dart';
import 'package:finance_assistant/core/insights/insight_service.dart';
import 'package:finance_assistant/core/insights/insight_templates.dart';
import 'package:finance_assistant/core/constants/app_sizes.dart';
import 'package:finance_assistant/core/utils/currency.dart';
import 'package:finance_assistant/core/utils/goal_progress.dart';
import 'package:finance_assistant/core/utils/validators.dart';
import 'package:finance_assistant/features/learning/data/content_models.dart';
import 'package:finance_assistant/features/learning/data/learning_content_source.dart';
import 'package:finance_assistant/features/learning/data/progress_models.dart';
import 'package:finance_assistant/features/learning/session/lesson_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// sqflite экспортирует собственный класс Transaction (транзакция базы данных).
// Он пересекается с моделью операции приложения, поэтому скрывается.
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

/// FIN-017: сквозная проверка хранилища и бизнес-логики без виджетов.
///
/// Каждый тест работает со своей базой в памяти; файловая база используется
/// только в группе проверки сохранения данных между запусками.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  late AppDatabase database;
  late Database db;
  late ProfileRepository profiles;
  late TransactionRepository transactions;
  late SavingsGoalRepository goals;
  late InsightService insights;

  AppDatabase inMemoryDatabase() => AppDatabase(
    factoryOverride: databaseFactoryFfi,
    databasePathOverride: inMemoryDatabasePath,
  );

  setUp(() async {
    database = inMemoryDatabase();
    db = await database.open();
    profiles = ProfileRepository(db);
    transactions = TransactionRepository(db);
    goals = SavingsGoalRepository(db);
    insights = InsightService(db);
  });

  tearDown(() async => database.close());

  // ---------------------------------------------------------------------
  // Общие помощники.
  // ---------------------------------------------------------------------

  Transaction userTransaction({
    int amountMinor = 12345,
    String description = 'Моя покупка',
    DateTime? transactionDate,
    TransactionSource source = TransactionSource.user,
    String? scenarioId,
  }) => Transaction(
    amountMinor: amountMinor,
    currency: Currency.code,
    type: TransactionType.expense,
    category: TransactionCategory.food,
    description: description,
    transactionDate: transactionDate ?? DateTime(2026, 10, 2),
    source: source,
    scenarioId: scenarioId,
  );

  Transaction testTransaction({
    int amountMinor = 50000,
    String description = 'Учебная покупка',
    DateTime? transactionDate,
  }) => Transaction(
    amountMinor: amountMinor,
    currency: Currency.code,
    type: TransactionType.expense,
    category: TransactionCategory.food,
    description: description,
    transactionDate: transactionDate ?? DateTime(2026, 10, 1),
    source: TransactionSource.test,
    scenarioId: 'fin017_scenario',
  );

  SavingsGoal goal({
    String title = 'Поездка',
    int targetAmountMinor = 100000,
    int currentAmountMinor = 20000,
    DateTime? targetDate,
    SavingsGoalStatus status = SavingsGoalStatus.active,
  }) => SavingsGoal(
    title: title,
    targetAmountMinor: targetAmountMinor,
    currentAmountMinor: currentAmountMinor,
    currency: Currency.code,
    targetDate: targetDate,
    status: status,
  );

  Future<String> tableSql(String table) async {
    final rows = await db.rawQuery(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
      [table],
    );
    return rows.first['sql']! as String;
  }

  Future<List<Object?>> columnNames(String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.map((row) => row['name']).toList();
  }

  const String lessonSlug = 'fin017-lesson';

  QuestionContent question(int index) {
    final id = questionId(lessonSlug, index);
    return QuestionContent(
      id: id,
      questionText: 'Вопрос ${index + 1}',
      questionType: QuestionType.single,
      orderIndex: index,
      explanation: 'Пояснение ${index + 1}',
      options: <AnswerOption>[
        AnswerOption(
          id: optionId(id, 0),
          optionText: 'Верный ответ',
          isCorrect: true,
          orderIndex: 0,
        ),
        AnswerOption(
          id: optionId(id, 1),
          optionText: 'Неверный ответ',
          isCorrect: false,
          orderIndex: 1,
        ),
        AnswerOption(
          id: optionId(id, 2),
          optionText: 'Тоже неверный',
          isCorrect: false,
          orderIndex: 2,
        ),
      ],
    );
  }

  CourseContent testCourse() => CourseContent(
    slug: 'fin017-course',
    title: 'Учебный курс FIN-017',
    description: 'Контент для проверки хранения и прохождения.',
    orderIndex: 0,
    modules: <ModuleContent>[
      ModuleContent(
        slug: 'fin017-module',
        title: 'Модуль',
        description: 'Один модуль с уроком.',
        orderIndex: 0,
        lessons: <LessonContent>[
          LessonContent(
            slug: lessonSlug,
            title: 'Урок',
            description: 'Урок с двумя вопросами.',
            theory: 'Короткая теория.',
            orderIndex: 0,
            questions: <QuestionContent>[question(0), question(1)],
          ),
        ],
      ),
    ],
  );

  Future<void> seedCourse(Database target) =>
      LearningContentSeeder(target).seed(testCourse());

  /// Приложение с initialized-состоянием на отдельной базе в памяти.
  Future<({AppState state, Database db})> initializedState() async {
    await database.close();
    final stateDatabase = inMemoryDatabase();
    final state = AppState(
      database: stateDatabase,
      contentSource: InMemoryLearningContentSource(testCourse()),
    );
    await state.initialize();
    addTearDown(state.dispose);
    return (state: state, db: await stateDatabase.open());
  }

  // =====================================================================
  // FIN-005: профиль и онбординг.
  // =====================================================================
  group('FIN-005: профиль и онбординг', () {
    test('профиль создаётся один раз и начинается без онбординга', () async {
      expect(await profiles.getLocalProfile(), isNull);

      final first = await profiles.ensureLocalProfile();
      final second = await profiles.ensureLocalProfile();

      expect(first.id, UserProfile.localId);
      expect(first.profileType, ProfileType.student);
      expect(first.onboardingCompleted, isFalse);
      expect(second.id, first.id);
      expect((await db.query('profiles')).length, 1);
    });

    test('выбор профиля и завершение онбординга сохраняются', () async {
      await profiles.ensureLocalProfile();
      await profiles.updateProfileType(ProfileType.beginnerSaver);
      await profiles.completeOnboarding();

      final saved = await profiles.getLocalProfile();
      expect(saved?.profileType, ProfileType.beginnerSaver);
      expect(saved?.onboardingCompleted, isTrue);
      expect(
        (await ProfileRepository(db).getLocalProfile())?.onboardingCompleted,
        isTrue,
        reason: 'профиль читается fresh-репозиторием из базы',
      );
    });

    test('AppState после initialize готов и требует онбординг', () async {
      final app = await initializedState();

      expect(app.state.status, AppStatus.ready);
      expect(app.state.isReady, isTrue);
      expect(app.state.startupError, isNull);
      expect(app.state.profileType, ProfileType.student);
      expect(app.state.needsOnboarding, isTrue);
      expect(app.state.profile?.onboardingCompleted, isFalse);
    });

    test('AppState.completeOnboarding убирает требование онбординга', () async {
      final app = await initializedState();
      await app.state.completeOnboarding(ProfileType.beginnerSpecialist);

      expect(app.state.profileType, ProfileType.beginnerSpecialist);
      expect(app.state.needsOnboarding, isFalse);
      expect(
        (await ProfileRepository(app.db).getLocalProfile())?.profileType,
        ProfileType.beginnerSpecialist,
      );
    });

    test('смена профиля из настроек не сбрасывает онбординг', () async {
      final app = await initializedState();
      await app.state.completeOnboarding(ProfileType.beginnerSaver);
      await app.state.changeProfileType(ProfileType.student);

      expect(app.state.profileType, ProfileType.student);
      expect(app.state.needsOnboarding, isFalse);
    });

    test('удаление профиля возвращает приложение к первому запуску', () async {
      await profiles.ensureLocalProfile(type: ProfileType.beginnerSaver);
      await profiles.completeOnboarding();

      await profiles.deleteAll();
      final recreated = await profiles.ensureLocalProfile();

      expect(recreated.profileType, ProfileType.student);
      expect(recreated.onboardingCompleted, isFalse);
    });
  });

  // =====================================================================
  // FIN-006: операции, валидация и разделение источников.
  // =====================================================================
  group('FIN-006: финансы, валидация и источник операции', () {
    test('схема операций описывает сумму, тип, дату и источник', () async {
      final sql = await tableSql('transactions');

      expect(sql, contains('amount INTEGER NOT NULL CHECK (amount > 0)'));
      expect(
        sql,
        contains("type TEXT NOT NULL CHECK (type IN ('INCOME', 'EXPENSE'))"),
      );
      expect(sql, contains('transaction_date TEXT NOT NULL'));
      expect(
        sql,
        contains("source TEXT NOT NULL CHECK (source IN ('TEST', 'USER'))"),
      );
      expect(await columnNames('transactions'), containsAll(<String>[
        'amount',
        'currency',
        'type',
        'category',
        'description',
        'transaction_date',
        'source',
        'scenario_id',
        'created_at',
      ]));
    });

    test('CHECK-ограничения схемы отклоняют некорректные операции', () async {
      final row = userTransaction().toMap()..remove('id');

      expect(
        () => db.insert('transactions', <String, Object?>{...row, 'amount': 0}),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => db.insert('transactions', <String, Object?>{
          ...row,
          'type': 'GIFT_CARD',
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => db.insert('transactions', <String, Object?>{
          ...row,
          'source': 'BANK',
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => db.insert('transactions', <String, Object?>{
          ...row,
          'transaction_date': null,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('валидаторы отклоняют нулевые и будущие значения', () async {
      // Проверки ввода работают до записи в базу и защищают CHECK-поля.
      expect(Validators.amountText('0'), isNotNull);
      expect(Validators.amountText('-1'), isNotNull);
      expect(Validators.amountText(''), isNotNull);
      expect(Validators.amountText('10.50'), isNull);
      expect(
        Validators.amountMinor(AppLimits.maxAmountMinor + 1),
        isNotNull,
      );
      expect(
        Validators.transactionDate(DateTime(2026, 10, 3),
            now: DateTime(2026, 10, 2)),
        isNotNull,
      );
      expect(
        Validators.transactionDate(DateTime(2026, 10, 1),
            now: DateTime(2026, 10, 2)),
        isNull,
      );
      expect(Validators.targetDate(null), isNull);
      expect(
        Validators.targetDate(DateTime(2026, 9, 1),
            now: DateTime(2026, 10, 2)),
        isNotNull,
      );
    });

    test('создание пользовательской операции принудительно ставит USER',
        () async {
      await transactions.createUserTransaction(
        userTransaction(
          description: 'Попытка записать как учебную',
          source: TransactionSource.test,
          scenarioId: 'fin017_scenario',
        ),
      );

      final saved = (await transactions.getUserTransactions()).single;
      expect(saved.source, TransactionSource.user);
      expect(saved.isUserOperation, isTrue);
      expect(saved.scenarioId, isNull);
      expect(await transactions.getTestTransactions(), isEmpty);
    });

    test('TEST и USER разделены в выборках, но вместе видны на экране',
        () async {
      await transactions.insertTestTransactions([testTransaction()]);
      await transactions.createUserTransaction(userTransaction());

      final test = await transactions.getTestTransactions();
      final user = await transactions.getUserTransactions();
      final all = await transactions.getAllOperations();

      expect(test.single.isTestOperation, isTrue);
      expect(user.single.isUserOperation, isTrue);
      expect(all, hasLength(2));
      expect(all.first.description, 'Моя покупка', reason: 'сначала новые');
      expect(test.single.description, 'Учебная покупка');
    });

    test('учебные операции фильтруются по сценарийному идентификатору',
        () async {
      await transactions.insertTestTransactions([
        testTransaction(description: 'Сценарий А'),
      ]);
      await transactions.createUserTransaction(
        userTransaction(description: 'Моя покупка', scenarioId: 'fin017_scenario'),
      );

      final byScenario =
          await transactions.getTestTransactions(scenarioId: 'fin017_scenario');
      expect(byScenario, hasLength(1));
      expect(byScenario.single.description, 'Сценарий А');
    });

    test('редактирование пользовательской операции сохраняет дату и источник',
        () async {
      final id = await transactions.createUserTransaction(userTransaction());
      final saved = (await transactions.getUserTransactions()).single;

      final updated = await transactions.updateUserTransaction(
        saved.copyWith(
          id: id,
          amountMinor: 99900,
          description: 'Изменённая покупка',
          transactionDate: DateTime(2026, 9, 3),
        ),
      );

      expect(updated, 1);
      final after = (await transactions.getUserTransactions()).single;
      expect(after.amountMinor, 99900);
      expect(after.description, 'Изменённая покупка');
      expect(after.source, TransactionSource.user);
      expect(after.transactionDate, DateTime(2026, 9, 3));
    });

    test('редактирование и удаление не затрагивают учебные операции', () async {
      await transactions.insertTestTransactions([testTransaction()]);
      final test = (await transactions.getTestTransactions()).single;

      expect(
        await transactions.updateUserTransaction(
          test.copyWith(description: 'Подмена сценария'),
        ),
        0,
      );
      expect(await transactions.deleteUserTransaction(test.id!), 0);
      expect((await transactions.getTestTransactions()).single.description,
          'Учебная покупка');
    });

    test('удаление пользовательских операций оставляет учебные', () async {
      await transactions.insertTestTransactions([testTransaction()]);
      await transactions.createUserTransaction(userTransaction());

      expect(await transactions.deleteAllUserTransactions(), 1);
      expect(await transactions.getUserTransactions(), isEmpty);
      expect(await transactions.getTestTransactions(), hasLength(1));
    });

    test('повторная загрузка учебных операций не создаёт дубликаты', () async {
      final operation = testTransaction();

      expect(await transactions.insertTestTransactions([operation]), 1);
      expect(await transactions.insertTestTransactions([operation]), 0);
      expect(await transactions.getTestTransactions(), hasLength(1));
    });

    test('индексы источников и дат присутствуют в схеме', () async {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );
      final names = rows.map((row) => row['name'] as String).toSet();

      expect(
        names,
        containsAll(<String>[
          'idx_transactions_source',
          'idx_transactions_date',
          'idx_goals_status',
          'idx_lesson_progress_user',
        ]),
      );
    });
  });

  // =====================================================================
  // FIN-007 / FIN-008: цели накопления и прогресс.
  // =====================================================================
  group('FIN-007/008: цели и прогресс', () {
    test('цель сохраняется и читается с рассчитанным прогрессом', () async {
      final id = await goals.create(
        goal(targetAmountMinor: 80000, currentAmountMinor: 20000),
      );
      final saved = await goals.getById(id);

      expect(saved, isNotNull);
      expect(saved!.title, 'Поездка');
      expect(saved.targetAmountMinor, 80000);
      expect(saved.targetDate, isNull);
      expect(saved.progress.percent, 25);
    });

    test('несколько целей учитываются в getAll и countActive', () async {
      await goals.create(goal(title: 'Первая'));
      await goals.create(goal(title: 'Вторая', targetAmountMinor: 200000));
      await goals.create(
        goal(title: 'Архивная', status: SavingsGoalStatus.archived),
      );

      expect(await goals.countActive(), 2);
      expect(await goals.getActive(), hasLength(2));
      expect(await goals.getAll(), hasLength(2));
      expect(await goals.getAll(includeArchived: true), hasLength(3));
    });

    test('достижение цели пересчитывает статус при обновлении суммы', () async {
      final id = await goals.create(
        goal(targetAmountMinor: 100000, currentAmountMinor: 0),
      );
      await goals.updateCurrentAmount(id, 100000);

      final saved = (await goals.getById(id))!;
      expect(saved.status, SavingsGoalStatus.completed);
      expect(saved.progress.percent, 100);
      expect(await goals.countActive(), 0);
    });

    test('обновление цели из формы тоже пересчитывает статус', () async {
      final id = await goals.create(
        goal(targetAmountMinor: 100000, currentAmountMinor: 0),
      );
      final saved = (await goals.getById(id))!;
      await goals.update(saved.copyWith(currentAmountMinor: 95000));

      expect((await goals.getById(id))!.status, SavingsGoalStatus.active);
      await goals.update(saved.copyWith(currentAmountMinor: 100000));
      expect((await goals.getById(id))!.status, SavingsGoalStatus.completed);
    });

    test('удаление цели и очистка целей не трогают операции', () async {
      await transactions.insertTestTransactions([testTransaction()]);
      final id = await goals.create(goal());
      await goals.create(goal(title: 'Вторая'));

      expect(await goals.delete(id), 1);
      expect(await goals.getById(id), isNull);
      expect(await goals.deleteAll(), 1);
      expect(await goals.getAll(), isEmpty);
      expect(await transactions.getTestTransactions(), hasLength(1));
    });

    test('GoalProgress ограничивает долю и процент диапазоном 0..100', () {
      expect(const GoalProgress(
        targetAmountMinor: 200,
        currentAmountMinor: 50,
      ).percent, 25);
      expect(const GoalProgress(
        targetAmountMinor: 200,
        currentAmountMinor: 300,
      ).ratio, 1.0);
      expect(const GoalProgress(
        targetAmountMinor: 200,
        currentAmountMinor: 300,
      ).percent, 100);
      expect(const GoalProgress(
        targetAmountMinor: 200,
        currentAmountMinor: 300,
      ).remainingAmountMinor, 0);
      expect(const GoalProgress(
        targetAmountMinor: 200,
        currentAmountMinor: 300,
      ).isReached, isTrue);
    });

    test('GoalProgress защищает от нулевой и отрицательной цели', () {
      const zero = GoalProgress(
        targetAmountMinor: 0,
        currentAmountMinor: 100,
      );
      const negative = GoalProgress(
        targetAmountMinor: -10,
        currentAmountMinor: 10,
      );

      expect(zero.ratio, 0.0);
      expect(zero.percent, 0);
      expect(negative.ratio, 0.0);
      expect(negative.indicatorValue, inClosedOpenRange(0.0, 1.0));
    });

    test('схема целей запрещает некорректные суммы и статусы', () async {
      final sql = await tableSql('savings_goals');
      expect(sql, contains('target_amount INTEGER NOT NULL CHECK'));
      expect(sql, contains('current_amount INTEGER NOT NULL DEFAULT 0 CHECK'));
      expect(
        sql,
        contains("CHECK (status IN ('ACTIVE', 'COMPLETED', 'ARCHIVED'))"),
      );

      expect(
        () => goals.create(goal(targetAmountMinor: 0, currentAmountMinor: 0)),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  // =====================================================================
  // FIN-009 / FIN-010: подсказки и их изоляция от операций.
  // =====================================================================
  group('FIN-009/010: подсказки', () {
    test('для каждого профиля есть объяснимая подсказка', () async {
      for (final profile in ProfileType.values) {
        final insight = await insights.selectFor(profile);
        expect(insight, isNotNull, reason: profile.code);
        expect(insight!.profileType, profile);
        expect(insight.title, isNotEmpty);
        expect(insight.whatNoticed, isNotEmpty);
        expect(insight.whyItMatters, isNotEmpty);
        expect(insight.suggestion, isNotEmpty);
      }
    });

    test('подсказка не зависит ни от USER, ни от TEST операций', () async {
      final before = await insights.selectFor(ProfileType.student);
      await transactions.createUserTransaction(
        userTransaction(amountMinor: 999999, description: 'Крупная покупка'),
      );
      await transactions.insertTestTransactions([
        testTransaction(amountMinor: 123456, description: 'Учебный доход'),
      ]);

      final after = await insights.selectFor(
        ProfileType.student,
        goals: await goals.getAll(),
      );
      expect(after!.code, before!.code);
      expect(after.code, isNot(contains('TRANSACTION')));
    });

    test('каталог подсказок содержит только профильные правила', () {
      for (final insight in InsightCatalog.all) {
        expect(insight.profileType, isA<ProfileType>());
        expect(
          insight.code,
          matches(RegExp(r'^(STUDENT|SPECIALIST|SAVER|GOAL)_')),
          reason: insight.code,
        );
      }
      expect(InsightCatalog.forProfile(ProfileType.student), isNotEmpty);
      expect(InsightCatalog.fallback.code, 'GENERAL_BUDGET_BASICS');
    });

    test('правило отставания цели работает с заданным моментом времени',
        () async {
      final now = DateTime(2026, 11, 30);
      await goals.create(
        goal(
          title: 'Поездка',
          targetAmountMinor: 1000000,
          currentAmountMinor: 10000,
          targetDate: now.add(const Duration(days: 60)),
        ),
      );

      final insight = await insights.selectFor(
        ProfileType.student,
        goals: await goals.getAll(),
        now: now,
      );
      expect(insight!.code, 'GOAL_BEHIND_SCHEDULE');
      expect(insight.whatNoticed, contains('Поездка'));
    });

    test('почти достигнутая и достигнутая цели дают свои подсказки', () async {
      final now = DateTime(2026, 11, 30);
      final almostId = await goals.create(
        goal(title: 'Почти', targetAmountMinor: 10000, currentAmountMinor: 8500),
      );
      final almost = await insights.selectFor(
        ProfileType.beginnerSaver,
        goals: await goals.getAll(),
        now: now,
      );
      expect(almost!.code, 'GOAL_ALMOST_THERE');

      await goals.updateCurrentAmount(almostId, 10000);
      final reached = await insights.selectFor(
        ProfileType.beginnerSaver,
        goals: await goals.getAll(),
        now: now,
      );
      expect(reached!.code, 'GOAL_REACHED');
      expect(reached.whatNoticed, contains('Почти'));
    });

    test('история показов уважает кулдаун и очищается при сбросе', () async {
      final service = InsightService(db, cooldown: const Duration(days: 3));
      final now = DateTime(2026, 11, 30);
      final first = (await service.selectFor(
        ProfileType.beginnerSaver,
        now: now,
      ))!;
      await service.recordShown(first, now: now);

      final second = await service.selectFor(
        ProfileType.beginnerSaver,
        now: now.add(const Duration(hours: 1)),
      );
      expect(second!.code, isNot(first.code));
      expect(await service.lastShownAt(first.code), now);

      await service.deleteHistory();
      expect(
        await service.lastShownAt(first.code),
        isNull,
      );
      expect(
        (await service.selectFor(
          ProfileType.beginnerSaver,
          now: now.add(const Duration(hours: 1)),
        ))!.code,
        first.code,
      );
    });

    test('история показов разделена между пользователями', () async {
      final service = InsightService(db);
      final first = (await service.selectFor(ProfileType.student))!;
      await service.recordShown(first, userId: 'another-user');

      expect(await service.lastShownAt(first.code), isNull);
      expect(await service.lastShownAt(first.code, userId: 'another-user'),
          isNotNull);
      expect((await service.selectFor(ProfileType.student))!.code, first.code);
    });
  });

  // =====================================================================
  // FIN-014 / FIN-015: учебный контент и прогресс.
  // =====================================================================
  group('FIN-014/015: обучение', () {
    test('сидер переносит контент в базу без дубликатов', () async {
      await seedCourse(db);
      await seedCourse(db);

      expect((await db.query('courses')).length, 1);
      expect((await db.query('modules')).length, 1);
      expect((await db.query('lessons')).length, 1);
      expect((await db.query('questions')).length, 2);
      expect((await db.query('answer_options')).length, 6);
    });

    test('репозиторий контента возвращает урок с вопросами и ответами',
        () async {
      await seedCourse(db);
      final lesson = await SqliteLearningContentRepository(db)
          .getLesson(lessonSlug);

      expect(lesson, isNotNull);
      expect(lesson!.theory, 'Короткая теория.');
      expect(lesson.completionThreshold, 60);
      expect(lesson.questions, hasLength(2));
      expect(lesson.questions.first.id, questionId(lessonSlug, 0));
      expect(
        lesson.questions.first.options.first.id,
        optionId(questionId(lessonSlug, 0), 0),
      );
      expect(
        (await SqliteLearningContentRepository(db).getModules()).single.lessons,
        hasLength(1),
      );
    });

    test('LessonSession не пропускает вперёд без ответа и считает результат',
        () async {
      await seedCourse(db);
      final lesson = (await SqliteLearningContentRepository(db)
          .getLesson(lessonSlug))!;
      final session = LessonSession(
        lessonId: lesson.slug,
        lessonTitle: lesson.title,
        theory: lesson.theory,
        questions: lesson.questions,
      );

      expect(session.currentIndex, 0);
      expect(session.totalQuestions, 2);
      expect(session.canAdvance, isFalse);
      expect(session.canFinish, isFalse);
      expect(session.progressLabel, 'Вопрос 1 из 2');

      final first = session.currentQuestion;
      session.selectOption(first.id, first.options.last.id);
      expect(session.canAdvance, isTrue);
      session.next();
      expect(session.canGoBack, isTrue);
      session.back();
      session.selectOption(first.id, first.correctOptionIds.single);
      session.next();

      final second = session.currentQuestion;
      session.selectOption(second.id, second.correctOptionIds.single);
      expect(session.canFinish, isTrue);

      final result = session.finish();
      expect(session.isFinished, isTrue);
      expect(result.score, 100);
      expect(result.correctCount, 2);
      expect(result.total, 2);
      expect(result.passed, isTrue);
    });

    test('прогресс сохраняет лучший результат, попытки и дату прохождения',
        () async {
      await seedCourse(db);
      final progress = SqliteLearningProgressRepository(db);

      await progress.recordAttempt(localUserId, lessonSlug, 80);
      final first = (await progress.getProgress(localUserId, lessonSlug))!;
      expect(first.bestScore, 80);
      expect(first.completed, isTrue);
      expect(first.attemptCount, 1);
      expect(first.lastCompletedAt, isNotNull);
      expect(first.lastCompletedAt!.isUtc, isTrue);

      await progress.recordAttempt(localUserId, lessonSlug, 20);
      final second = (await progress.getProgress(localUserId, lessonSlug))!;
      expect(second.bestScore, 80);
      expect(second.completed, isTrue);
      expect(second.attemptCount, 2);
      expect(second.lastCompletedAt, first.lastCompletedAt);

      final raw = (await db.query('lesson_progress')).single;
      expect(raw.containsKey('answers'), isFalse);
      expect(raw.containsKey('selections'), isFalse);
    });

    test('неудачная попытка ниже порога не отмечает урок как пройденный',
        () async {
      await seedCourse(db);
      final progress = SqliteLearningProgressRepository(db);
      await progress.recordAttempt(localUserId, lessonSlug, 59);

      final saved = (await progress.getProgress(localUserId, lessonSlug))!;
      expect(saved.bestScore, 59);
      expect(saved.completed, isFalse);
      expect(saved.lastCompletedAt, isNull);

      await progress.recordAttempt(localUserId, lessonSlug, 60);
      expect((await progress.getProgress(localUserId, lessonSlug))!.completed,
          isTrue);
    });

    test('удаление прогресса не удаляет учебный контент', () async {
      await seedCourse(db);
      final progress = SqliteLearningProgressRepository(db);
      await progress.recordAttempt(localUserId, lessonSlug, 90);

      expect(await progress.deleteAllProgress(localUserId), 1);
      expect(await progress.getAllProgress(localUserId), isEmpty);
      expect(
        await SqliteLearningContentRepository(db).getLesson(lessonSlug),
        isNotNull,
      );
    });

    test('повторный сид не стирает сохранённый прогресс', () async {
      await seedCourse(db);
      final progress = SqliteLearningProgressRepository(db);
      await progress.recordAttempt(localUserId, lessonSlug, 75);

      await seedCourse(db);
      final saved = (await progress.getProgress(localUserId, lessonSlug))!;
      expect(saved.bestScore, 75);
      expect(saved.attemptCount, 1);
    });
  });

  // =====================================================================
  // FIN-016: настройки и очистка пользовательских данных.
  // =====================================================================
  group('FIN-016: настройки и сброс', () {
    Future<void> fillUserData(AppState app, Database stateDb) async {
      await app.profiles.ensureLocalProfile(type: ProfileType.beginnerSaver);
      await app.profiles.completeOnboarding();
      await app.transactions.createUserTransaction(userTransaction());
      await app.transactions.insertTestTransactions([testTransaction()]);
      await app.goals.create(goal());
      await seedCourse(stateDb);
      await app.learningProgress.recordAttempt(localUserId, lessonSlug, 90);
      await app.achievements.syncCatalog();
      expect(await app.achievements.unlock(AchievementCatalog.firstLesson),
          isTrue);
      await app.insights.recordShown(
        (await app.insights.selectFor(ProfileType.student))!,
      );
    }

    test('сброс удаляет пользовательские операции, цели и профиль', () async {
      final app = await initializedState();
      await fillUserData(app.state, app.db);

      await app.state.clearUserData();

      expect(await app.state.transactions.getUserTransactions(), isEmpty);
      expect(await app.state.goals.getAll(), isEmpty);
      expect(app.state.profile?.profileType, ProfileType.student);
      expect(app.state.profile?.onboardingCompleted, isFalse);
      expect(app.state.needsOnboarding, isTrue);
    });

    test('сброс сохраняет учебные операции, контент и каталог достижений',
        () async {
      final app = await initializedState();
      await fillUserData(app.state, app.db);

      await app.state.clearUserData();

      expect(await app.state.transactions.getTestTransactions(), hasLength(1));
      expect(
        await SqliteLearningContentRepository(app.db).getLesson(lessonSlug),
        isNotNull,
      );
      expect((await app.db.query('achievements')).isNotEmpty, isTrue);
      expect(await app.state.achievements.countUnlocked(), 0);
      expect(await app.state.learningProgress.getAllProgress(localUserId),
          isEmpty);
      expect((await app.db.query('insight_history')).isEmpty, isTrue);
    });

    test('после сброса подсказки снова выбираются без кулдауна', () async {
      final app = await initializedState();
      await fillUserData(app.state, app.db);
      final before = (await app.state.insights.selectFor(
        ProfileType.student,
      ))!;

      // Пока история есть, приоритетная подсказка не повторяется.
      expect(before.code,
          isNot(InsightCatalog.forProfile(ProfileType.student).first.code));

      await app.state.clearUserData();
      final after = await app.state.insights.selectFor(ProfileType.student);

      expect(after, isNotNull);
      expect(after!.code,
          InsightCatalog.forProfile(ProfileType.student).first.code);
      expect(await app.state.insights.lastShownAt(after.code), isNull);
    });
  });

  // =====================================================================
  // Сохранение между запусками и поддержка Windows.
  // =====================================================================
  group('Сохранение и поддержка Windows', () {
    test('данные переживают закрытие и повторное открытие файловой базы',
        () async {
      await database.close();
      final root = Directory(p.join(Directory.systemTemp.path, 'opencode'));
      if (!root.existsSync()) root.createSync(recursive: true);
      final dir = root.createTempSync('fin017_');
      final path = p.join(dir.path, AppDatabase.databaseFileName);

      try {
        var first = inMemoryDatabase();
        // Файловая база с тем же API, но с путём на диске.
        first = AppDatabase(
          factoryOverride: databaseFactoryFfi,
          databasePathOverride: path,
        );
        var firstDb = await first.open();
        await ProfileRepository(firstDb).ensureLocalProfile(
          type: ProfileType.beginnerSaver,
        );
        await ProfileRepository(firstDb).completeOnboarding();
        await TransactionRepository(firstDb)
            .createUserTransaction(userTransaction());
        await TransactionRepository(firstDb)
            .insertTestTransactions([testTransaction()]);
        await SavingsGoalRepository(firstDb).create(
          goal(targetDate: DateTime(2027, 6, 1)),
        );
        await seedCourse(firstDb);
        await SqliteLearningProgressRepository(firstDb)
            .recordAttempt(localUserId, lessonSlug, 85);
        await first.close();

        // Открываем заново: соединение закрыто, файл остался на диске.
        final second = AppDatabase(
          factoryOverride: databaseFactoryFfi,
          databasePathOverride: path,
        );
        database = second;
        db = await second.open();

        expect(await db.getVersion(), AppDatabase.schemaVersion);
        final profile = await ProfileRepository(db).getLocalProfile();
        expect(profile?.profileType, ProfileType.beginnerSaver);
        expect(profile?.onboardingCompleted, isTrue);
        expect(await TransactionRepository(db).getUserTransactions(),
            hasLength(1));
        expect(await TransactionRepository(db).getTestTransactions(),
            hasLength(1));
        final restoredGoal = (await SavingsGoalRepository(db).getAll()).single;
        expect(restoredGoal.title, 'Поездка');
        expect(restoredGoal.targetDate, DateTime(2027, 6, 1));
        final progress = await SqliteLearningProgressRepository(db)
            .getProgress(localUserId, lessonSlug);
        expect(progress?.bestScore, 85);
        expect(progress?.completed, isTrue);
        expect(
          await SqliteLearningContentRepository(db).getLesson(lessonSlug),
          isNotNull,
        );
      } finally {
        await database.close();
        for (final suffix in <String>['', '-wal', '-shm']) {
          final file = File('$path$suffix');
          if (file.existsSync()) await file.delete();
        }
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      }
    });

    test('pubspec объявляет sqflite_common_ffi в runtime-зависимостях', () {
      final lines = File('pubspec.yaml')
          .readAsStringSync()
          .split(RegExp(r'\r?\n'));
      final dependencies = lines.indexWhere((line) => line.trim() == 'dependencies:');
      final devDependencies =
          lines.indexWhere((line) => line.trim() == 'dev_dependencies:');

      expect(dependencies, greaterThanOrEqualTo(0));
      expect(devDependencies, greaterThan(dependencies));
      final runtime = lines.sublist(dependencies + 1, devDependencies).join('\n');
      expect(
        runtime,
        contains('sqflite_common_ffi:'),
        reason: 'ffi-драйвер нужен приложению на Windows, а не только тестам',
      );
    });

    test('main.dart инициализирует ffi-драйвер для Windows', () {
      final source = File('lib/main.dart').readAsStringSync();

      expect(source, contains("import 'dart:io';"));
      expect(source, contains('Platform.isWindows'));
      expect(source, contains('sqfliteFfiInit()'));
      expect(source, contains('databaseFactory = databaseFactoryFfi'));
    });

    test('ffi-фабрика работает на хосте без эмулятора', () async {
      expect(databaseFactoryFfi, isNotNull);
      expect(await db.getVersion(), AppDatabase.schemaVersion);
      expect(await db.rawQuery('PRAGMA foreign_keys'), isNotEmpty);
    });
  });
}
