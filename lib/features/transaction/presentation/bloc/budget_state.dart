import 'package:equatable/equatable.dart';
import '../../domain/entities/budget.dart';

abstract class BudgetState extends Equatable {
  final Budget? budget;
  final Map<String, Budget> categoryBudgets;

  const BudgetState({this.budget, this.categoryBudgets = const {}});

  @override
  List<Object?> get props => [budget, categoryBudgets];
}

class BudgetInitial extends BudgetState {
  const BudgetInitial() : super(categoryBudgets: const {});
}

class BudgetLoading extends BudgetState {
  const BudgetLoading({super.budget, super.categoryBudgets});
}

class BudgetLoaded extends BudgetState {
  const BudgetLoaded({
    required Budget budget,
    Map<String, Budget> categoryBudgets = const {},
  }) : super(budget: budget, categoryBudgets: categoryBudgets);
}

class BudgetActionFailure extends BudgetState {
  final String errorMessage;

  const BudgetActionFailure({
    required Budget budget,
    Map<String, Budget> categoryBudgets = const {},
    required this.errorMessage,
  }) : super(budget: budget, categoryBudgets: categoryBudgets);

  @override
  List<Object?> get props => [budget, categoryBudgets, errorMessage];
}
