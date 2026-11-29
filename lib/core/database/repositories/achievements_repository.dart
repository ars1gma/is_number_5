import 'package:sqflite/sqflite.dart' hide Transaction;

import '../../achievements/achievement_rules.dart';
import '../../constants/local_user.dart';

/// Достижение вместе с признаком разблокировки для конкретного пользователя.
class AchievementStatus {
  const AchievementStatus({
    required this.achievement,
    required this.unlocked,
    this.unlockedAt,
  });

  final Achievement achievement;
  final bool unlocked;
  final DateTime? unlockedAt;
}

/// Доступ к достижениям и их разблокировке.
///
/// Условия разблокировки заданы кодом правила ([AchievementRule]), а не
/// текстом: правило проверяется кодом приложения.
class AchievementsRepository {
  AchievementsRepository(this._db);

  final Database _db;

  /// Записывает каталог достижений в базу.
  ///
  /// Идемпотентно: названия и описания обновляются, дубликаты не создаются, а
  /// уже разблокированные достижения сохраняются.
  ///
  /// Важно: здесь нельзя использовать `ConflictAlgorithm.replace`. Он удаляет
  /// существующую строку и вставляет новую, а `user_achievements` ссылается на
  /// `achievements.id` с каскадом — разблокировки пользователя стёрлись бы при
  /// каждом запуске приложения.
  Future<void> syncCatalog() async {
    for (final achievement in AchievementCatalog.all) {
      final existing = await _db.query(
        'achievements',
        columns: ['id'],
        where: 'code = ?',
        whereArgs: [achievement.code],
        limit: 1,
      );

      final values = <String, Object?>{
        'code': achievement.code,
        'title': achievement.title,
        'description': achievement.description,
        'icon_key': achievement.iconKey,
        'unlock_condition': achievement.rule.code,
      };

      if (existing.isEmpty) {
        await _db.insert('achievements', values);
      } else {
        await _db.update(
          'achievements',
          values,
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    }
  }

  /// Идентификаторы достижений в базе по коду.
  Future<Map<String, int>> _idsByCode() async {
    final rows = await _db.query('achievements', columns: ['id', 'code']);
    return {
      for (final row in rows) row['code']! as String: row['id']! as int,
    };
  }

  /// Разблокирует достижение. Повторный вызов ничего не меняет.
  ///
  /// Возвращает `true`, если достижение разблокировано впервые: это позволяет
  /// показать пользователю сообщение только один раз.
  Future<bool> unlock(
    Achievement achievement, {
    String userId = localUserId,
    DateTime? now,
  }) async {
    final ids = await _idsByCode();
    final achievementId = ids[achievement.code];
    if (achievementId == null) return false;

    final inserted = await _db.insert('user_achievements', {
      'user_id': userId,
      'achievement_id': achievementId,
      'unlocked_at': (now ?? DateTime.now()).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    return inserted != 0;
  }

  /// Все достижения каталога с признаком разблокировки.
  ///
  /// Порядок — как в каталоге, чтобы интерфейс не зависел от порядка в базе.
  Future<List<AchievementStatus>> getStatuses({
    String userId = localUserId,
  }) async {
    final rows = await _db.rawQuery(
      '''
SELECT a.code AS code, ua.unlocked_at AS unlocked_at
FROM achievements AS a
LEFT JOIN user_achievements AS ua
  ON ua.achievement_id = a.id AND ua.user_id = ?
''',
      [userId],
    );

    // LEFT JOIN даёт строку и для неразблокированного достижения, поэтому
    // признак разблокировки — непустая дата, а не наличие строки.
    final unlockedAt = <String, String>{
      for (final row in rows)
        if (row['unlocked_at'] != null)
          row['code']! as String: row['unlocked_at']! as String,
    };

    return [
      for (final achievement in AchievementCatalog.all)
        AchievementStatus(
          achievement: achievement,
          unlocked: unlockedAt.containsKey(achievement.code),
          unlockedAt: unlockedAt[achievement.code] == null
              ? null
              : DateTime.tryParse(unlockedAt[achievement.code]!),
        ),
    ];
  }

  /// Только разблокированные достижения.
  Future<List<AchievementStatus>> getUnlocked({
    String userId = localUserId,
  }) async {
    final all = await getStatuses(userId: userId);
    return all.where((status) => status.unlocked).toList();
  }

  /// Сколько достижений разблокировано.
  Future<int> countUnlocked({String userId = localUserId}) async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) AS c FROM user_achievements WHERE user_id = ?',
      [userId],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  /// Удаляет разблокировки пользователя, не затрагивая каталог.
  ///
  /// Нужно при очистке пользовательских данных в настройках: сами достижения
  /// и учебный контент остаются на месте.
  Future<int> deleteUserUnlocks({String userId = localUserId}) => _db.delete(
    'user_achievements',
    where: 'user_id = ?',
    whereArgs: [userId],
  );
}
