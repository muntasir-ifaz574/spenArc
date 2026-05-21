import '../../domain/entities/transaction.dart';

class TransactionModel extends Transaction {
  const TransactionModel({
    required super.id,
    required super.title,
    required super.amount,
    required super.date,
    required super.category,
    super.isSynced,
    super.categoryLimit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'category': category,
      'isSynced': isSynced ? 1 : 0,
      'categoryLimit': categoryLimit,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      category: map['category'] as String,
      isSynced: (map['isSynced'] as int) == 1,
      categoryLimit: map['categoryLimit'] != null 
          ? (map['categoryLimit'] as num).toDouble() 
          : 0.0,
    );
  }

  factory TransactionModel.fromEntity(Transaction entity) {
    return TransactionModel(
      id: entity.id,
      title: entity.title,
      amount: entity.amount,
      date: entity.date,
      category: entity.category,
      isSynced: entity.isSynced,
      categoryLimit: entity.categoryLimit,
    );
  }
}
