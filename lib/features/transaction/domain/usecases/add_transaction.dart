import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/transaction.dart';
import '../repositories/transaction_repository.dart';

class AddTransaction implements UseCase<Unit, AddTransactionParams> {
  final TransactionRepository repository;

  AddTransaction(this.repository);

  @override
  Future<Either<Failure, Unit>> call(AddTransactionParams params) async {
    return await repository.addTransaction(params.transaction);
  }
}

class AddTransactionParams extends Equatable {
  final Transaction transaction;

  const AddTransactionParams(this.transaction);

  @override
  List<Object?> get props => [transaction];
}
