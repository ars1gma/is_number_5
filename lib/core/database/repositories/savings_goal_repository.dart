import 'package:sqflite/sqflite.dart';

import '../models/savings_goal.dart';

/// Доступ к целям накопления.
class SavingsGoalRepository {
  SavingsGoalRepository(this._db);

  final Database _db;

  /// Цели в порядке: сначала активные, затем по дате создания.
  Future<List<SavingsGoal>> getAll({
    bool includeArchived = false,
  }) async {
    final rows = await _db.query(
      'savings_goals',
      where: includeArchived ? null : 'status != ?',
      whereArgs: includeArchived ? null : [SavingsGoalStatus.archived.code],
      orderBy: 'status ASC, created_at DESC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  /// Только активные цели.
  Future<List<SavingsGoal>> getActive() async {
    final rows = await _db.query(
      'savings_goals',
      where: 'status = ?',
      whereArgs: [SavingsGoalStatus.active.code],
      orderBy: 'created_at DESC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  Future<SavingsGoal?> getById(int id) async {
    final rows = await _db.query(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SavingsGoal.fromMap(rows.first);
  }

  SavingsGoal _normalize(SavingsGoal goal) {
    if (goal.status == SavingsGoalStatus.archived) return goal;
    final reached = goal.targetAmountMinor > 0 &&
        goal.currentAmountMinor >= goal.targetAmountMinor;
    return goal.copyWith(
      status: reached ? SavingsGoalStatus.completed : SavingsGoalStatus.active,
    );
  }

  /// Создаёт цель и возвращает её идентификатор.
  Future<int> create(SavingsGoal goal) async {
    final normalized = _normalize(
      goal.copyWith(createdAt: goal.createdAt ?? DateTime.now()),
    );
    final row = normalized.copyWith(updatedAt: DateTime.now()).toMap();
    row.remove('id');
    return _db.insert('savings_goals', row);
  }

  /// Обновляет цель. Возвращает число изменённых строк.
  ///
  /// Статус пересчитывается по суммам: любая неархивная цель становится
  /// `COMPLETED` при достижении суммы и `ACTIVE`, если сумма ещё не набрана.
  /// `ARCHIVED` сохраняется как решение пользователя.
  Future<int> update(SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) return 0;

    final existing = await getById(id);
    if (existing == null) return 0;

    final normalized = _normalize(
      goal.copyWith(
        // Время создания — неизменяемое поле записи.
        createdAt: existing.createdAt ?? goal.createdAt,
      ),
    );
    final row = normalized.copyWith(updatedAt: DateTime.now()).toMap();
    row.remove('id');
    return _db.update('savings_goals', row, where: 'id = ?', whereArgs: [id]);
  }

  /// Меняет накопленную сумму и, при достижении цели, её статус.
  ///
  /// Архивные цели не переоткрываются автоматически: сумма обновляется, но
  /// статус `ARCHIVED` сохраняется.
  Future<int> updateCurrentAmount(int id, int currentAmountMinor) async {
    final goal = await getById(id);
    if (goal == null) return 0;

    final updated = goal.copyWith(currentAmountMinor: currentAmountMinor);
    return update(updated);
  }

  Future<int> delete(int id) =>
      _db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);

  /// Удаляет все цели. Используется при очистке пользовательских данных.
  Future<int> deleteAll() => _db.delete('savings_goals');

  /// Сколько активных целей.
  Future<int> countActive() async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) AS c FROM savings_goals WHERE status = ?',
      [SavingsGoalStatus.active.code],
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
