import 'package:equatable/equatable.dart';

abstract class BudgetEvent extends Equatable {
  const BudgetEvent();

  @override
  List<Object?> get props => [];
}

class LoadBudgetLimitEvent extends BudgetEvent {
  final String category;

  const LoadBudgetLimitEvent(this.category);

  @override
  List<Object?> get props => [category];
}

class UpdateBudgetLimitEvent extends BudgetEvent {
  final String category;
  final double newLimit;
  final Map<String, double>? categorySpends;

  const UpdateBudgetLimitEvent({
    required this.category,
    required this.newLimit,
    this.categorySpends,
  });

  @override
  List<Object?> get props => [category, newLimit, categorySpends];
}
