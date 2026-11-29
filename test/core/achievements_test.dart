import 'package:finance_assistant/core/achievements/achievement_rules.dart';
import 'package:finance_assistant/core/constants/local_user.dart';
import 'package:finance_assistant/core/database/app_database.dart';
import 'package:finance_assistant/core/database/models/user_profile.dart';
import 'package:finance_assistant/core/database/repositories/achievements_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late AchievementsRepository achievements;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.schemaVersion,
        onCreate: (db, version) async {
          for (final statement in AppDatabase.createStatements) {
            await db.execute(statement);
          }
        },
      ),
    );
    achievements = AchievementsRepository(db);
  });

  tearDown(() async => db.close());

  group('Идентификатор пользователя', () {
    test('один на профиль и на достижения', () {
      // Расхождение идентификаторов ломает связь прогресса и достижений:
      // урок отмечен пройденным для одного пользователя, достижение
      // считается для другого.
      expect(localUserId, UserProfile.localId);
    });

    test('записи достижений сохраняются с этим идентификатором', () async {
      await achievements.syncCatalog();
      await achievements.unlock(AchievementCatalog.firstLesson);

      final rows = await db.query('user_achievements', columns: ['user_id']);
      expect(rows.single['user_id'], localUserId);
    });
  });

  group('Каталог достижений', () {
    test('записывается в базу вместе с кодом правила', () async {
      await achievements.syncCatalog();

      final rows = await db.query('achievements');
      expect(rows.length, AchievementCatalog.all.length);

      final conditions = rows
          .map((row) => row['unlock_condition']! as String)
          .toSet();
      // В базе лежит код правила, а не текст условия.
      expect(
        conditions,
        containsAll(AchievementRule.values.map((rule) => rule.code)),
      );
    });

    test('повторная запись не создаёт дубликаты', () async {
      await achievements.syncCatalog();
      await achievements.syncCatalog();

      final rows = await db.query('achievements');
      expect(rows.length, AchievementCatalog.all.length);
    });

    test('повторная запись не сбрасывает разблокировки', () async {
      await achievements.syncCatalog();
      await achievements.unlock(AchievementCatalog.firstLesson);

      await achievements.syncCatalog();

      expect(await achievements.countUnlocked(), 1);
    });
  });

  group('Разблокировка', () {
    test('первый вызов возвращает true, повторный — false', () async {
      await achievements.syncCatalog();

      expect(await achievements.unlock(AchievementCatalog.firstLesson), isTrue);
      expect(await achievements.unlock(AchievementCatalog.firstLesson), isFalse);
      expect(await achievements.countUnlocked(), 1);
    });

    test('статусы показывают, что разблокировано', () async {
      await achievements.syncCatalog();
      await achievements.unlock(AchievementCatalog.perfectLesson);

      final statuses = await achievements.getStatuses();
      expect(statuses.length, AchievementCatalog.all.length);

      final perfect = statuses.firstWhere(
        (status) => status.achievement.code == 'PERFECT_LESSON',
      );
      expect(perfect.unlocked, isTrue);
      expect(perfect.unlockedAt, isNotNull);

      final first = statuses.firstWhere(
        (status) => status.achievement.code == 'FIRST_LESSON',
      );
      expect(first.unlocked, isFalse);
      expect(first.unlockedAt, isNull);
    });

    test('порядок статусов совпадает с каталогом', () async {
      await achievements.syncCatalog();
      final statuses = await achievements.getStatuses();
      expect(
        statuses.map((s) => s.achievement.code).toList(),
        AchievementCatalog.all.map((a) => a.code).toList(),
      );
    });

    test('разблокировка неизвестного достижения не падает', () async {
      // Каталог намеренно не записан: достижения в базе нет.
      const unknown = Achievement(
        code: 'UNKNOWN',
        title: 'Нет такого',
        description: '',
        iconKey: 'x',
        rule: AchievementRule.firstLesson,
      );
      expect(await achievements.unlock(unknown), isFalse);
    });
  });

  group('Очистка данных', () {
    test('удаляет разблокировки, но оставляет каталог', () async {
      await achievements.syncCatalog();
      await achievements.unlock(AchievementCatalog.firstLesson);
      await achievements.unlock(AchievementCatalog.allLessons);

      final removed = await achievements.deleteUserUnlocks();

      expect(removed, 2);
      expect(await achievements.countUnlocked(), 0);
      // Каталог достижений — системные данные, он не удаляется.
      expect((await db.query('achievements')).length,
          AchievementCatalog.all.length);
    });
  });
}
