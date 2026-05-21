import 'package:equatable/equatable.dart';

class Transaction extends Equatable {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String category;
  final bool isSynced;
  final double categoryLimit;

  const Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.isSynced = false,
    this.categoryLimit = 0.0,
  });

  Transaction copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    String? category,
    bool? isSynced,
    double? categoryLimit,
  }) {
    return Transaction(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      isSynced: isSynced ?? this.isSynced,
      categoryLimit: categoryLimit ?? this.categoryLimit,
    );
  }

  @override
  List<Object?> get props => [id, title, amount, date, category, isSynced, categoryLimit];
}
