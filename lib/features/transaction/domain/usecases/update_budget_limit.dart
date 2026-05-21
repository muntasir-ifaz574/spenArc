import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/transaction_repository.dart';

class UpdateBudgetParams {
  final String category;
  final double limit;

  const UpdateBudgetParams({required this.category, required this.limit});
}

class UpdateBudgetLimit implements UseCase<Unit, UpdateBudgetParams> {
  final TransactionRepository repository;

  UpdateBudgetLimit(this.repository);

  @override
  Future<Either<Failure, Unit>> call(UpdateBudgetParams params) async {
    return await repository.updateBudgetLimit(params.category, params.limit);
  }
}
