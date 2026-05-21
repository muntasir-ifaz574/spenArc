import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/budget.dart';

abstract class TransactionRepository {
  Future<Either<Failure, List<Transaction>>> getTransactions();
  Future<Either<Failure, List<Transaction>>> getPaginatedTransactions({
    required int page,
    required int limit,
    String? category,
    required bool sortByRecent,
  });
  Future<Either<Failure, Unit>> addTransaction(Transaction transaction);
  Future<Either<Failure, Unit>> deleteTransaction(String id);
  Future<Either<Failure, Unit>> syncQueuedTransactions();
  Future<Either<Failure, Budget>> getBudget(String category);
  Future<Either<Failure, Unit>> updateBudgetLimit(String category, double limit);
}
