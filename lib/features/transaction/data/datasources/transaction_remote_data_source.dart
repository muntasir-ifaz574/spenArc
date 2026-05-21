import 'dart:math';
import '../models/transaction_model.dart';

abstract class TransactionRemoteDataSource {
  Future<bool> syncTransaction(TransactionModel transaction, String action);
}

class TransactionRemoteDataSourceImpl implements TransactionRemoteDataSource {
  final Random _random = Random();
  bool simulatedOnline = true;

  @override
  Future<bool> syncTransaction(TransactionModel transaction, String action) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    if (!simulatedOnline || _random.nextDouble() < 0.10) {
      throw Exception("Network connectivity failed.");
    }
    return true;
  }
}
