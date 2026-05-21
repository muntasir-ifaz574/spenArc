import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/transaction.dart';
import '../repositories/transaction_repository.dart';

class GetPaginatedTransactions implements UseCase<List<Transaction>, GetPaginatedTransactionsParams> {
  final TransactionRepository repository;

  GetPaginatedTransactions(this.repository);

  @override
  Future<Either<Failure, List<Transaction>>> call(GetPaginatedTransactionsParams params) async {
    return await repository.getPaginatedTransactions(
      page: params.page,
      limit: params.limit,
      category: params.category,
      sortByRecent: params.sortByRecent,
    );
  }
}

class GetPaginatedTransactionsParams extends Equatable {
  final int page;
  final int limit;
  final String? category;
  final bool sortByRecent;

  const GetPaginatedTransactionsParams({
    required this.page,
    required this.limit,
    this.category,
    required this.sortByRecent,
  });

  @override
  List<Object?> get props => [page, limit, category, sortByRecent];
}
