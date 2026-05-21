import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/transaction_repository.dart';

class SyncTransactions implements UseCase<Unit, NoParams> {
  final TransactionRepository repository;

  SyncTransactions(this.repository);

  @override
  Future<Either<Failure, Unit>> call(NoParams params) async {
    return await repository.syncQueuedTransactions();
  }
}
