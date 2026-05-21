import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/budget.dart';
import '../repositories/transaction_repository.dart';

class GetBudgetLimit implements UseCase<Budget, String> {
  final TransactionRepository repository;

  GetBudgetLimit(this.repository);

  @override
  Future<Either<Failure, Budget>> call(String category) async {
    return await repository.getBudget(category);
  }
}
