import 'package:sqflite/sqflite.dart';
import '../models/transaction_model.dart';
import '../models/sync_item_model.dart';

import '../models/budget_model.dart';

abstract class TransactionLocalDataSource {
  Future<List<TransactionModel>> getCachedTransactions();
  Future<void> cacheTransaction(TransactionModel transaction);
  Future<void> deleteCachedTransaction(String id);
  Future<void> updateSyncStatus(String id, bool isSynced);
  
  // Sync Queue methods
  Future<List<SyncItemModel>> getQueuedSyncItems();
  Future<void> addSyncItem(SyncItemModel syncItem);
  Future<void> removeSyncItem(int id);

  // Budget methods
  Future<BudgetModel> getBudget(String category);
  Future<void> updateBudgetLimit(String category, double limit);
  Future<List<TransactionModel>> getPaginatedTransactions({
    required int page,
    required int limit,
    String? category,
    required bool sortByRecent,
  });
}

class TransactionLocalDataSourceImpl implements TransactionLocalDataSource {
  final Database database;

  TransactionLocalDataSourceImpl({required this.database});

  @override
  Future<List<TransactionModel>> getPaginatedTransactions({
    required int page,
    required int limit,
    String? category,
    required bool sortByRecent,
  }) async {
    final offset = (page - 1) * limit;
    final orderBy = sortByRecent ? 'date DESC' : 'date ASC';
    
    final List<Map<String, dynamic>> result;
    if (category != null && category != 'All') {
      result = await database.query(
        'transactions',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
    } else {
      result = await database.query(
        'transactions',
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
    }
    return result.map((map) => TransactionModel.fromMap(map)).toList();
  }

  @override
  Future<List<TransactionModel>> getCachedTransactions() async {
    final result = await database.query('transactions', orderBy: 'date DESC');
    return result.map((map) => TransactionModel.fromMap(map)).toList();
  }

  @override
  Future<void> cacheTransaction(TransactionModel transaction) async {
    await database.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCachedTransaction(String id) async {
    await database.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> updateSyncStatus(String id, bool isSynced) async {
    await database.update(
      'transactions',
      {'isSynced': isSynced ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<SyncItemModel>> getQueuedSyncItems() async {
    final result = await database.query('sync_queue', orderBy: 'timestamp ASC');
    return result.map((map) => SyncItemModel.fromMap(map)).toList();
  }

  @override
  Future<void> addSyncItem(SyncItemModel syncItem) async {
    await database.insert('sync_queue', syncItem.toMap());
  }

  @override
  Future<void> removeSyncItem(int id) async {
    await database.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<BudgetModel> getBudget(String category) async {
    final result = await database.query(
      'budgets',
      where: 'category = ?',
      whereArgs: [category],
    );
    if (result.isEmpty) {
      return BudgetModel(category: category, categoryLimit: 2000.0);
    }
    return BudgetModel.fromMap(result.first);
  }

  @override
  Future<void> updateBudgetLimit(String category, double limit) async {
    await database.insert(
      'budgets',
      {'category': category, 'categoryLimit': limit},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
