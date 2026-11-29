import 'package:finance_assistant/core/constants/profile_type.dart';
import 'package:finance_assistant/core/constants/transaction_category.dart';
import 'package:finance_assistant/core/constants/transaction_type.dart';
import 'package:finance_assistant/core/utils/currency.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/savings_goal.dart';
import 'package:finance_assistant/core/database/models/transaction.dart';
import 'package:finance_assistant/core/database/repositories/profile_repository.dart';
import 'package:finance_assistant/core/database/repositories/savings_goal_repository.dart';
import 'package:finance_assistant/core/database/repositories/transaction_repository.dart';
import 'package:finance_assistant/core/insights/insight_service.dart';
import 'package:flutter_test/flutter_test.dart';
// sqflite экспортирует собственный класс Transaction (транзакция базы данных).
// Он не нужен в тестах, а имя пересекается с моделью операции.
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  setUpAll(() {
    // sqflite работает только на устройстве, поэтому в тестах используется
    // ffi-реализация: та же схема, но база в памяти.
    sqfliteFfiInit();
  });

  late Database db;
  late ProfileRepository profiles;
  late TransactionRepository transactions;
  late SavingsGoalRepository goals;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          for (final statement in AppDatabase.createStatements) {
            await db.execute(statement);
          }
        },
      ),
    );
    profiles = ProfileRepository(db);
    transactions = TransactionRepository(db);
    goals = SavingsGoalRepository(db);
  });

  tearDown(() async => db.close());

  group('Схема базы данных', () {
    test('создаёт все таблицы приложения', () async {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = rows.map((row) => row['name'] as String).toSet();

      expect(
        names,
        containsAll([
          'profiles',
          'transactions',
          'savings_goals',
          'courses',
          'modules',
          'lessons',
          'questions',
          'answer_options',
          'lesson_progress',
          'achievements',
          'user_achievements',
          'insight_templates',
          'insight_history',
        ]),
      );
    });

    test('хранит сумму операции целым числом', () async {
      final columns = await db.rawQuery('PRAGMA table_info(transactions)');
      final amount = columns.firstWhere((c) => c['name'] == 'amount');
      expect(amount['type'], 'INTEGER');
    });

    test('все денежные поля объявлены INTEGER, а не REAL', () async {
      // float для денег недопустим: даёт ошибки округления.
      const moneyColumns = <String, List<String>>{
        'transactions': ['amount'],
        'savings_goals': ['target_amount', 'current_amount'],
      };

      for (final entry in moneyColumns.entries) {
        final columns = await db.rawQuery('PRAGMA table_info(${entry.key})');
        for (final name in entry.value) {
          final column = columns.firstWhere((c) => c['name'] == name);
          expect(
            column['type'],
            'INTEGER',
            reason: '${entry.key}.$name должен быть INTEGER',
          );
        }
      }
    });

    test('версия схемы и число таблиц совпадают с ожиданием', () async {
      final version = await db.getVersion();
      expect(version, AppDatabase.schemaVersion);

      // Каждая инструкция создаёт объект: таблицу или индекс.
      final objects = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%'",
      );
      expect(objects.length, AppDatabase.createStatements.length);
    });

    test('существующая база открывается повторно без потери данных', () async {
      final path =
          '${await databaseFactoryFfi.getDatabasesPath()}/version_test.db';
      await databaseFactoryFfi.deleteDatabase(path);

      Future<Database> open() => databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: AppDatabase.schemaVersion,
          onCreate: (db, version) async {
            for (final statement in AppDatabase.createStatements) {
              await db.execute(statement);
            }
          },
          onUpgrade: AppDatabase.migrate,
        ),
      );

      final first = await open();
      await ProfileRepository(first).ensureLocalProfile();
      await first.close();

      // Повторное открытие той же версии: версия не меняется, данные на месте.
      final second = await open();
      expect(await second.getVersion(), AppDatabase.schemaVersion);
      expect(await ProfileRepository(second).getLocalProfile(), isNotNull);
      await second.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });
  });

  group('ProfileRepository', () {
    test('создаёт локальный профиль один раз', () async {
      final first = await profiles.ensureLocalProfile();
      final second = await profiles.ensureLocalProfile();
      expect(first.id, second.id);
      expect(first.onboardingCompleted, isFalse);

      final count = await db.query('profiles');
      expect(count.length, 1);
    });

    test('сохраняет профиль и факт онбординга', () async {
      await profiles.ensureLocalProfile();
      await profiles.updateProfileType(ProfileType.beginnerSaver);
      await profiles.completeOnboarding();

      final stored = await profiles.getLocalProfile();
      expect(stored?.profileType, ProfileType.beginnerSaver);
      expect(stored?.onboardingCompleted, isTrue);
    });

    test('восстанавливает профиль из базы', () async {
      await profiles.ensureLocalProfile();
      await profiles.updateProfileType(ProfileType.beginnerSpecialist);

      final reloaded = await ProfileRepository(db).getLocalProfile();
      expect(reloaded?.profileType, ProfileType.beginnerSpecialist);
    });
  });

  group('TransactionRepository: разделение TEST и USER', () {
    Future<void> seed() async {
      await transactions.insertTestTransactions([
        Transaction(
          amountMinor: 50000,
          currency: Currency.code,
          type: TransactionType.expense,
          category: TransactionCategory.food,
          description: 'Учебная покупка продуктов',
          transactionDate: DateTime(2026, 10, 1),
          source: TransactionSource.test,
          scenarioId: 'student_basic',
        ),
      ]);
      await transactions.createUserTransaction(
        Transaction(
          amountMinor: 12345,
          currency: Currency.code,
          type: TransactionType.expense,
          category: TransactionCategory.entertainment,
          description: 'Моя покупка',
          transactionDate: DateTime(2026, 10, 2),
          source: TransactionSource.user,
        ),
      );
    }

    test('возвращает только учебные операции для анализа', () async {
      await seed();
      final test = await transactions.getTestTransactions();
      expect(test.length, 1);
      expect(test.single.description, 'Учебная покупка продуктов');
      expect(test.single.isTestOperation, isTrue);
    });

    test('возвращает только операции пользователя для личного учёта', () async {
      await seed();
      final user = await transactions.getUserTransactions();
      expect(user.length, 1);
      expect(user.single.description, 'Моя покупка');
      expect(user.single.isUserOperation, isTrue);
    });

    test('принудительно ставит source=USER при создании', () async {
      await transactions.createUserTransaction(
        Transaction(
          amountMinor: 100,
          currency: Currency.code,
          type: TransactionType.income,
          category: TransactionCategory.gift,
          description: 'Подарок',
          transactionDate: DateTime(2026, 10, 3),
          // Намеренно передаём неверный источник: репозиторий обязан
          // перезаписать его, иначе операция попадёт в анализ.
          source: TransactionSource.test,
          scenarioId: 'student_basic',
        ),
      );

      final user = await transactions.getUserTransactions();
      expect(user.single.source, TransactionSource.user);
      expect(user.single.scenarioId, isNull);

      final test = await transactions.getTestTransactions();
      expect(test, isEmpty);
    });

    test('не создаёт дубликаты учебных операций при повторной загрузке', () async {
      final operation = Transaction(
        amountMinor: 50000,
        currency: Currency.code,
        type: TransactionType.expense,
        category: TransactionCategory.food,
        description: 'Учебная покупка продуктов',
        transactionDate: DateTime(2026, 10, 1),
        source: TransactionSource.test,
        scenarioId: 'student_basic',
      );

      final first = await transactions.insertTestTransactions([operation]);
      final second = await transactions.insertTestTransactions([operation]);

      expect(first, 1);
      expect(second, 0);
      expect((await transactions.getTestTransactions()).length, 1);
    });

    test('не удаляет учебные операции при очистке данных пользователя', () async {
      await seed();
      await transactions.deleteAllUserTransactions();

      expect(await transactions.getUserTransactions(), isEmpty);
      expect((await transactions.getTestTransactions()).length, 1);
    });

    test('не позволяет изменить учебную операцию', () async {
      await seed();
      final testOperation = (await transactions.getTestTransactions()).single;

      final updated = await transactions.updateUserTransaction(
        testOperation.copyWith(description: 'Изменено'),
      );

      expect(updated, 0);
      final stored = (await transactions.getTestTransactions()).single;
      expect(stored.description, 'Учебная покупка продуктов');
    });

    test('getAllOperations отдаёт оба источника для показа', () async {
      await seed();
      final all = await transactions.getAllOperations();

      // На экране «Финансы» источники показываются вместе: учебная и своя.
      expect(all.length, 2);
      expect(all.where((o) => o.isTestOperation).length, 1);
      expect(all.where((o) => o.isUserOperation).length, 1);
    });

    test('getAllOperations не смешивает источники в данных', () async {
      await seed();

      // Смешивание допустимо только для показа: методы анализа по-прежнему
      // разделяют источники.
      expect((await transactions.getTestTransactions()).length, 1);
      expect((await transactions.getUserTransactions()).length, 1);
    });

    test('редактирует операцию пользователя', () async {
      await seed();
      final user = (await transactions.getUserTransactions()).single;

      final updated = await transactions.updateUserTransaction(
        user.copyWith(amountMinor: 99900, description: 'Изменённая покупка'),
      );

      expect(updated, 1);
      final stored = (await transactions.getUserTransactions()).single;
      expect(stored.amountMinor, 99900);
      expect(stored.description, 'Изменённая покупка');
      expect(stored.source, TransactionSource.user);
    });

    test('сохраняет дату при редактировании операции', () async {
      await seed();
      final user = (await transactions.getUserTransactions()).single;

      // Дату меняем на другую и проверяем, что она не сдвинулась.
      await transactions.updateUserTransaction(
        user.copyWith(transactionDate: DateTime(2026, 9, 3)),
      );

      final stored = (await transactions.getUserTransactions()).single;
      expect(stored.transactionDate.year, 2026);
      expect(stored.transactionDate.month, 9);
      expect(stored.transactionDate.day, 3);
    });
  });

  group('SavingsGoalRepository', () {
    test('сохраняет и читает цель', () async {
      final id = await goals.create(
        SavingsGoal(
          title: 'Поездка',
          targetAmountMinor: 80000,
          currentAmountMinor: 20000,
          currency: Currency.code,
          targetDate: DateTime(2027, 6, 1),
        ),
      );

      final stored = await goals.getById(id);
      expect(stored, isNotNull);
      expect(stored!.title, 'Поездка');
      expect(stored.progress.percent, 25);
      expect(stored.targetDate, DateTime(2027, 6, 1));
    });

    test('поддерживает несколько целей одновременно', () async {
      await goals.create(
        SavingsGoal(
          title: 'Первая',
          targetAmountMinor: 10000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );
      await goals.create(
        SavingsGoal(
          title: 'Вторая',
          targetAmountMinor: 20000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );

      expect((await goals.getAll()).length, 2);
      expect(await goals.countActive(), 2);
    });

    test('помечает цель достигнутой при полной сумме', () async {
      final id = await goals.create(
        SavingsGoal(
          title: 'Резерв',
          targetAmountMinor: 10000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );

      await goals.updateCurrentAmount(id, 10000);
      final stored = await goals.getById(id);
      expect(stored?.status, SavingsGoalStatus.completed);
      expect(stored?.progress.percent, 100);
    });

    test('обновляет и удаляет цель', () async {
      final id = await goals.create(
        SavingsGoal(
          title: 'Цель',
          targetAmountMinor: 10000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );
      final goal = (await goals.getById(id))!;

      await goals.update(goal.copyWith(title: 'Новая цель'));
      expect((await goals.getById(id))?.title, 'Новая цель');

      await goals.delete(id);
      expect(await goals.getById(id), isNull);
    });

    test('пересчитывает статус при сохранении цели из формы', () async {
      final id = await goals.create(
        SavingsGoal(
          title: 'Резерв',
          targetAmountMinor: 10000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );

      // Форма сохранения вызывает update() с полной моделью, а не
      // updateCurrentAmount(). Статус при этом обязан пересчитаться так же,
      // иначе цель с накопленной суммой, равной целевой, остаётся ACTIVE.
      final goal = (await goals.getById(id))!;
      await goals.update(goal.copyWith(currentAmountMinor: 10000));

      final saved = (await goals.getById(id))!;
      expect(saved.progress.percent, 100);
      expect(
        saved.status,
        SavingsGoalStatus.completed,
        reason:
            'цель накоплена полностью, но статус остался ${saved.status.code}',
      );
    });

    test('переживает перезапуск приложения', () async {
      final path =
          '${await databaseFactoryFfi.getDatabasesPath()}/restart_test.db';
      await databaseFactoryFfi.deleteDatabase(path);

      Future<Database> openDatabase() => databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: AppDatabase.schemaVersion,
          onCreate: (db, version) async {
            for (final statement in AppDatabase.createStatements) {
              await db.execute(statement);
            }
          },
        ),
      );

      // Первый запуск: создаём цель и закрываем базу.
      final first = await openDatabase();
      await SavingsGoalRepository(first).create(
        SavingsGoal(
          title: 'Поездка',
          targetAmountMinor: 80000,
          currentAmountMinor: 20000,
          currency: Currency.code,
          targetDate: DateTime(2027, 6, 1),
        ),
      );
      await first.close();

      // Второй запуск: цель должна остаться на месте.
      final second = await openDatabase();
      final restored = await SavingsGoalRepository(second).getAll();
      await second.close();
      await databaseFactoryFfi.deleteDatabase(path);

      expect(restored.length, 1);
      expect(restored.single.title, 'Поездка');
      expect(restored.single.targetAmountMinor, 80000);
      expect(restored.single.progress.percent, 25);
      expect(restored.single.targetDate, DateTime(2027, 6, 1));
    });

    test('не сохраняет цель с нулевой суммой', () async {
      // Ограничение CHECK в схеме защищает от деления на ноль в прогрессе.
      expect(
        () => goals.create(
          SavingsGoal(
            title: 'Некорректная',
            targetAmountMinor: 0,
            currentAmountMinor: 0,
            currency: Currency.code,
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('InsightService: подсказки зависят только от профиля', () {
    test('возвращает подсказку для каждого профиля', () async {
      final service = InsightService(db);
      for (final profile in ProfileType.values) {
        final insight = await service.selectFor(profile);
        expect(insight, isNotNull, reason: 'нет подсказки для ${profile.code}');
        expect(insight!.profileType, profile);
      }
    });

    test('не меняет подсказку из-за операций', () async {
      final service = InsightService(db);
      final before = await service.selectFor(ProfileType.student);

      // Операции — и свои, и учебные — на подсказку влиять не должны:
      // подсказка не строится на реальных операциях клиента.
      await transactions.createUserTransaction(
        Transaction(
          amountMinor: 999999,
          currency: Currency.code,
          type: TransactionType.expense,
          category: TransactionCategory.shopping,
          description: 'Крупная покупка',
          transactionDate: DateTime(2026, 10, 5),
          source: TransactionSource.user,
        ),
      );
      await transactions.insertTestTransactions([
        Transaction(
          amountMinor: 123456,
          currency: Currency.code,
          type: TransactionType.income,
          category: TransactionCategory.sideJob,
          description: 'Учебная подработка',
          transactionDate: DateTime(2026, 10, 6),
          source: TransactionSource.test,
          scenarioId: 'student_basic',
        ),
      ]);

      final goalList = await goals.getActive();
      final after = await service.selectFor(
        ProfileType.student,
        goals: goalList,
      );
      expect(after!.code, before!.code);
    });

    test('подсказка по цели появляется, когда цель отстаёт от срока', () async {
      // Цель с далёким сроком и небольшим прогрессом: срабатывает правило
      // отставания, и подсказка приходит из правил по целям, а не из каталога.
      await goals.create(
        SavingsGoal(
          title: 'Поездка',
          targetAmountMinor: 1000000,
          currentAmountMinor: 10000,
          currency: Currency.code,
          targetDate: DateTime(2027, 6, 1),
        ),
      );

      final service = InsightService(db);
      final insight = await service.selectFor(
        ProfileType.student,
        goals: await goals.getActive(),
        now: DateTime(2026, 11, 29),
      );

      expect(insight!.code, 'GOAL_BEHIND_SCHEDULE');
      // Объяснимость: в подсказке есть наблюдение, значимость и шаг.
      expect(insight.whatNoticed, contains('Поездка'));
      expect(insight.whyItMatters, isNotEmpty);
      expect(insight.suggestion, isNotEmpty);
    });

    test('достигнутая цель тоже даёт подсказку, а не общую', () async {
      // Регрессия: на Главную передаются все неархивные цели, а не только
      // активные. Иначе выполненная цель получает статус COMPLETED, выпадает
      // из активных, и правило «цель достигнута» не срабатывает никогда.
      final id = await goals.create(
        SavingsGoal(
          title: 'Резерв',
          targetAmountMinor: 100000,
          currentAmountMinor: 0,
          currency: Currency.code,
        ),
      );
      await goals.updateCurrentAmount(id, 100000);

      final service = InsightService(db);
      final insight = await service.selectFor(
        ProfileType.student,
        goals: await goals.getAll(),
      );

      expect(insight!.code, 'GOAL_REACHED');
      expect(insight.whatNoticed, contains('Резерв'));
    });

    test('архивная цель подсказку не даёт', () async {
      final id = await goals.create(
        SavingsGoal(
          title: 'Старая цель',
          targetAmountMinor: 100000,
          currentAmountMinor: 100000,
          currency: Currency.code,
          status: SavingsGoalStatus.archived,
        ),
      );

      final service = InsightService(db);
      final insight = await service.selectFor(
        ProfileType.student,
        goals: await goals.getAll(),
      );

      expect(insight!.code, isNot('GOAL_REACHED'));
      expect(id, isNotNull);
    });

    test('записывает историю показа', () async {
      final service = InsightService(db);
      final insight = (await service.selectFor(ProfileType.beginnerSaver))!;

      await service.recordShown(insight);

      final lastShown = await service.lastShownAt(insight.code);
      expect(lastShown, isNotNull);
    });

    test('не повторяет недавно показанную подсказку', () async {
      final service = InsightService(db, cooldown: const Duration(days: 3));
      final first = (await service.selectFor(ProfileType.beginnerSaver))!;
      await service.recordShown(first);

      final second = await service.selectFor(ProfileType.beginnerSaver);
      expect(second!.code, isNot(first.code));
    });

    test('возвращает показанную подсказку, если альтернатив нет', () async {
      // Для профиля студента каталог не пуст, поэтому проверяем поведение
      // на кулдауне: показываем все подсказки и убеждаемся, что ответ есть.
      final service = InsightService(db);
      final insights = <String>{};
      for (var i = 0; i < 6; i++) {
        final insight = await service.selectFor(ProfileType.student);
        expect(insight, isNotNull);
        insights.add(insight!.code);
        await service.recordShown(insight);
      }
      expect(insights.length, greaterThan(1));
    });
  });
}
