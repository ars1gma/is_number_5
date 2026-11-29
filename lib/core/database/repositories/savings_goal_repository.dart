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

  /// Создаёт цель и возвращает её идентификатор.
  Future<int> create(SavingsGoal goal) async {
    final row = goal.toMap();
    row.remove('id');
    return _db.insert('savings_goals', row);
  }

  /// Обновляет цель. Возвращает число изменённых строк.
  ///
  /// Статус пересчитывается по суммам и здесь: цель сохраняют не только через
  /// [updateCurrentAmount], но и из формы цели. Иначе цель с накопленной
  /// суммой, равной целевой, осталась бы `ACTIVE`.
  ///
  /// Явно заданные `COMPLETED` и `ARCHIVED` сохраняются: архивирование —
  /// решение пользователя, а не следствие сумм.
  Future<int> update(SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) return 0;

    final normalized = goal.status == SavingsGoalStatus.active
        ? goal.copyWith(
            status: goal.currentAmountMinor >= goal.targetAmountMinor
                ? SavingsGoalStatus.completed
                : SavingsGoalStatus.active,
          )
        : goal;

    final row = normalized.copyWith(updatedAt: DateTime.now()).toMap();
    row.remove('id');
    return _db.update('savings_goals', row, where: 'id = ?', whereArgs: [id]);
  }

  /// Меняет накопленную сумму и, при достижении цели, её статус.
  Future<int> updateCurrentAmount(int id, int currentAmountMinor) async {
    final goal = await getById(id);
    if (goal == null) return 0;

    final updated = goal.copyWith(
      currentAmountMinor: currentAmountMinor,
      status: currentAmountMinor >= goal.targetAmountMinor
          ? SavingsGoalStatus.completed
          : SavingsGoalStatus.active,
    );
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
