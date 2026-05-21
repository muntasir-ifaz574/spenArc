import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import '../../../../core/errors/failures.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/budget.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transaction_local_data_source.dart';
import '../datasources/transaction_remote_data_source.dart';
import '../models/transaction_model.dart';
import '../models/sync_item_model.dart';
import '../workers/sync_worker.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionLocalDataSource localDataSource;
  final TransactionRemoteDataSource remoteDataSource;
  final Database database;

  TransactionRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.database,
  });

  @override
  Future<Either<Failure, List<Transaction>>> getTransactions() async {
    try {
      final transactions = await localDataSource.getCachedTransactions();
      return Right(transactions);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Transaction>>> getPaginatedTransactions({
    required int page,
    required int limit,
    String? category,
    required bool sortByRecent,
  }) async {
    try {
      final transactions = await localDataSource.getPaginatedTransactions(
        page: page,
        limit: limit,
        category: category,
        sortByRecent: sortByRecent,
      );
      return Right(transactions);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> addTransaction(Transaction transaction) async {
    try {
      final model = TransactionModel.fromEntity(transaction);
      
      await localDataSource.cacheTransaction(model);

      final syncItem = SyncItemModel(
        transactionId: transaction.id,
        action: 'CREATE',
        payload: jsonEncode(model.toMap()),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      await localDataSource.addSyncItem(syncItem);

      _triggerBackgroundSync();

      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteTransaction(String id) async {
    try {
      final transactions = await localDataSource.getCachedTransactions();
      final item = transactions.firstWhere((t) => t.id == id);
      
      await localDataSource.deleteCachedTransaction(id);

      final syncItem = SyncItemModel(
        transactionId: id,
        action: 'DELETE',
        payload: jsonEncode(TransactionModel.fromEntity(item).toMap()),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      await localDataSource.addSyncItem(syncItem);

      _triggerBackgroundSync();

      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> syncQueuedTransactions() async {
    try {
      await _triggerBackgroundSync();
      return const Right(unit);
    } catch (e) {
      return Left(SyncFailure(e.toString()));
    }
  }

  Future<void> _triggerBackgroundSync() async {
    final queued = await localDataSource.getQueuedSyncItems();
    if (queued.isEmpty) return;

    final queuedRaw = queued.map((e) => e.toMap()).toList();
    final params = SyncParams(dbPath: database.path, queuedItemsRaw: queuedRaw);

    compute(runBackgroundSync, params);
  }

  @override
  Future<Either<Failure, Budget>> getBudget(String category) async {
    try {
      final budget = await localDataSource.getBudget(category);
      return Right(budget);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateBudgetLimit(String category, double limit) async {
    try {
      await localDataSource.updateBudgetLimit(category, limit);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
