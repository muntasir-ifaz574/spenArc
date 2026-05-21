import '../../domain/entities/budget.dart';

class BudgetModel extends Budget {
  const BudgetModel({
    required super.category,
    required super.categoryLimit,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'categoryLimit': categoryLimit,
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      category: map['category'] as String,
      categoryLimit: (map['categoryLimit'] as num).toDouble(),
    );
  }

  factory BudgetModel.fromEntity(Budget entity) {
    return BudgetModel(
      category: entity.category,
      categoryLimit: entity.categoryLimit,
    );
  }
}
