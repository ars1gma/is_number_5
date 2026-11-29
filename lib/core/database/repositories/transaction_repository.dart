// sqflite экспортирует собственный класс Transaction (транзакция базы данных).
// Он не нужен в этом файле, а имя пересекается с моделью операции.
import 'package:sqflite/sqflite.dart' hide Transaction;

import '../../constants/transaction_type.dart';
import '../models/transaction.dart';

/// Доступ к финансовым операциям.
///
/// Ключевое разделение: [getTestTransactions] возвращает только учебные
/// операции, [getUserTransactions] — только введённые пользователем.
/// Анализ подсказок должен получать данные исключительно первым методом.
class TransactionRepository {
  TransactionRepository(this._db);

  final Database _db;

  /// Учебные операции. Только этот источник допустим в подсказках.
  Future<List<Transaction>> getTestTransactions({String? scenarioId}) async {
    final rows = await _db.query(
      'transactions',
      where: scenarioId == null
          ? 'source = ?'
          : 'source = ? AND scenario_id = ?',
      whereArgs: [
        TransactionSource.test.code,
        ?scenarioId,
      ],
      orderBy: 'transaction_date DESC, id DESC',
    );
    return rows.map(Transaction.fromMap).toList();
  }

  /// Операции пользователя. Для личного учёта и только для него.
  Future<List<Transaction>> getUserTransactions() async {
    final rows = await _db.query(
      'transactions',
      where: 'source = ?',
      whereArgs: [TransactionSource.user.code],
      orderBy: 'transaction_date DESC, id DESC',
    );
    return rows.map(Transaction.fromMap).toList();
  }

  /// Учебные и пользовательские операции вместе — **только для показа**.
  ///
  /// На экране «Финансы» источники не разделяются, чтобы было проще проверять
  /// интерфейс. При этом анализатор подсказок обязан по-прежнему получать
  /// только [getTestTransactions]: смешивание допустимо на экране, но не в
  /// данных. Порядок: сначала новые по дате.
  Future<List<Transaction>> getAllOperations() async {
    final rows = await _db.query(
      'transactions',
      orderBy: 'transaction_date DESC, source DESC, id DESC',
    );
    return rows.map(Transaction.fromMap).toList();
  }

  /// Операция по идентификатору.
  Future<Transaction?> getById(int id) async {
    final rows = await _db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Transaction.fromMap(rows.first);
  }

  /// Сохраняет введённую пользователем операцию.
  ///
  /// Источник принудительно выставляется в `USER`: пользовательские операции
  /// не должны попадать в финансовый анализ.
  Future<int> createUserTransaction(Transaction transaction) async {
    final row = transaction
        .copyWith(source: TransactionSource.user, clearScenarioId: true)
        .toMap();
    row.remove('id');
    return _db.insert('transactions', row);
  }

  /// Обновляет операцию пользователя и возвращает число изменённых строк.
  ///
  /// Учебные операции не редактируются, чтобы сценарии оставались
  /// неизменными.
  Future<int> updateUserTransaction(Transaction transaction) async {
    final id = transaction.id;
    if (id == null) return 0;
    return _db.update(
      'transactions',
      transaction
          .copyWith(source: TransactionSource.user, clearScenarioId: true)
          .toMap(),
      where: 'id = ? AND source = ?',
      whereArgs: [id, TransactionSource.user.code],
    );
  }

  /// Удаляет операцию пользователя.
  Future<int> deleteUserTransaction(int id) => _db.delete(
    'transactions',
    where: 'id = ? AND source = ?',
    whereArgs: [id, TransactionSource.user.code],
  );

  /// Удаляет все операции пользователя, не затрагивая учебные сценарии.
  Future<int> deleteAllUserTransactions() => _db.delete(
    'transactions',
    where: 'source = ?',
    whereArgs: [TransactionSource.user.code],
  );

  /// Записывает подготовленные учебные операции.
  ///
  /// Повторный вызов не создаёт дубликаты: пара «сценарий + описание + дата»
  /// проверяется перед вставкой.
  Future<int> insertTestTransactions(List<Transaction> transactions) async {
    var inserted = 0;
    for (final transaction in transactions) {
      final existing = await _db.query(
        'transactions',
        columns: ['id'],
        where:
            'source = ? AND scenario_id = ? AND description = ? '
            'AND transaction_date = ? AND amount = ?',
        whereArgs: [
          TransactionSource.test.code,
          transaction.scenarioId,
          transaction.description,
          transaction.toMap()['transaction_date'],
          transaction.amountMinor,
        ],
        limit: 1,
      );
      if (existing.isNotEmpty) continue;

      final row = transaction.copyWith(source: TransactionSource.test).toMap();
      row.remove('id');
      await _db.insert('transactions', row);
      inserted++;
    }
    return inserted;
  }
}
