import 'package:sqflite/sqflite.dart';

import '../constants/profile_type.dart';
import '../database/models/savings_goal.dart';
import '../database/models/user_profile.dart';
import 'goal_insight_rules.dart';
import 'insight_templates.dart';

/// Выбор подсказки и запись истории показов.
///
/// Источники подсказки — цели накопления и профиль пользователя. Операции
/// клиента (и `USER`, и `TEST`) в выбор не попадают: подсказка не должна
/// строиться на реальных операциях.
///
/// Сначала проверяются правила по целям: отставание от срока, почти
/// достигнутая цель, достигнутая цель. Если ни одно не сработало, берётся
/// подготовленная подсказка по профилю.
///
/// История нужна для двух вещей: не показывать одну и ту же подсказку каждый
/// день и уметь объяснить, почему она была показана.
class InsightService {
  InsightService(this._db, {this.cooldown = const Duration(days: 3)});

  final Database _db;

  /// Сколько времени подсказка не повторяется, если есть альтернативы.
  final Duration cooldown;

  /// Подсказка по целям и профилю с учётом недавних показов.
  ///
  /// Возвращает `null`, только если нет ни сработавших правил, ни каталога.
  Future<Insight?> selectFor(
    ProfileType profileType, {
    List<SavingsGoal> goals = const [],
    String userId = UserProfile.localId,
    DateTime? now,
  }) async {
    final moment = now ?? DateTime.now();
    final recentlyShown = await _recentRuleCodes(
      userId: userId,
      since: moment.subtract(cooldown),
    );

    // 1. Правила по целям: они опираются на данные пользователя, поэтому
    //    важнее общей подсказки по профилю.
    final fromGoals = GoalInsightRules.evaluate(
      goals: goals,
      profileType: profileType,
      now: moment,
    ).where((insight) => !recentlyShown.contains(insight.code)).toList();

    if (fromGoals.isNotEmpty) return fromGoals.first;

    // 2. Подготовленные подсказки по профилю.
    final candidates = InsightCatalog.forProfile(profileType);
    final pool = candidates.isEmpty ? [InsightCatalog.fallback] : candidates;

    // Сначала подсказка, которую давно не показывали.
    for (final insight in pool) {
      if (!recentlyShown.contains(insight.code)) return insight;
    }
    // Все недавно показаны — показываем самую приоритетную.
    return pool.first;
  }

  /// Записывает факт показа подсказки.
  Future<void> recordShown(
    Insight insight, {
    String userId = UserProfile.localId,
    DateTime? now,
  }) async {
    await _db.insert('insight_history', {
      'user_id': userId,
      'insight_template_id': null,
      'rule_code': insight.code,
      'scenario_id': null,
      'shown_at': (now ?? DateTime.now()).toIso8601String(),
    });
  }

  /// Когда подсказка с таким кодом показывалась в последний раз.
  Future<DateTime?> lastShownAt(
    String ruleCode, {
    String userId = UserProfile.localId,
  }) async {
    final rows = await _db.query(
      'insight_history',
      columns: ['shown_at'],
      where: 'user_id = ? AND rule_code = ?',
      whereArgs: [userId, ruleCode],
      orderBy: 'shown_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['shown_at']! as String);
  }

  /// Коды подсказок, показанных после указанного момента.
  Future<Set<String>> _recentRuleCodes({
    required String userId,
    required DateTime since,
  }) async {
    final rows = await _db.query(
      'insight_history',
      columns: ['rule_code'],
      where: 'user_id = ? AND shown_at >= ?',
      whereArgs: [userId, since.toIso8601String()],
    );
    return rows.map((row) => row['rule_code']! as String).toSet();
  }

  /// Удаляет историю показов пользователя.
  ///
  /// После очистки частотное ограничение перестаёт действовать: подсказки
  /// можно показывать заново.
  Future<int> deleteHistory({String userId = UserProfile.localId}) =>
      _db.delete(
        'insight_history',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
}
