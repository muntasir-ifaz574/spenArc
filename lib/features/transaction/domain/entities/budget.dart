import 'package:equatable/equatable.dart';

class Budget extends Equatable {
  final String category;
  final double categoryLimit;

  const Budget({
    required this.category,
    required this.categoryLimit,
  });

  Budget copyWith({
    String? category,
    double? categoryLimit,
  }) {
    return Budget(
      category: category ?? this.category,
      categoryLimit: categoryLimit ?? this.categoryLimit,
    );
  }

  @override
  List<Object?> get props => [category, categoryLimit];
}
