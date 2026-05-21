import 'package:equatable/equatable.dart';
import '../../domain/entities/transaction.dart';

abstract class TransactionState extends Equatable {
  final List<Transaction> transactions;
  final String? errorMessage;

  const TransactionState({required this.transactions, this.errorMessage});

  @override
  List<Object?> get props => [transactions, errorMessage];
}

class TransactionInitial extends TransactionState {
  const TransactionInitial() : super(transactions: const []);
}

class TransactionLoading extends TransactionState {
  const TransactionLoading({required super.transactions});
}

class TransactionLoaded extends TransactionState {
  const TransactionLoaded({required super.transactions});
}

class TransactionActionFailure extends TransactionState {
  const TransactionActionFailure({
    required super.transactions,
    required super.errorMessage,
  });
}
