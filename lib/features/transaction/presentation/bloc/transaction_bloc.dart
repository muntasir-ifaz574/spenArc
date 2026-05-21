import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/usecases/add_transaction.dart';
import '../../domain/usecases/delete_transaction.dart';
import '../../domain/usecases/get_transactions.dart';
import '../../domain/usecases/sync_transactions.dart';
import 'transaction_event.dart';
import 'transaction_state.dart';

class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final GetTransactions getTransactions;
  final AddTransaction addTransaction;
  final DeleteTransaction deleteTransaction;
  final SyncTransactions syncTransactions;

  StreamSubscription<void>? _syncTimerSubscription;

  TransactionBloc({
    required this.getTransactions,
    required this.addTransaction,
    required this.deleteTransaction,
    required this.syncTransactions,
  }) : super(const TransactionInitial()) {
    on<LoadTransactionsEvent>(_onLoadTransactions);
    on<AddTransactionEvent>(_onAddTransaction);
    on<DeleteTransactionEvent>(_onDeleteTransaction);

    _syncTimerSubscription = Stream.periodic(const Duration(seconds: 30)).listen((_) {
      _triggerBackgroundSync();
    });
  }

  Future<void> _onLoadTransactions(
    LoadTransactionsEvent event,
    Emitter<TransactionState> emit,
  ) async {
    emit(TransactionLoading(transactions: state.transactions));
    final result = await getTransactions(const NoParams());
    result.fold(
      (failure) => emit(TransactionActionFailure(
        transactions: state.transactions,
        errorMessage: failure.message,
      )),
      (list) => emit(TransactionLoaded(transactions: list)),
    );
  }

  Future<void> _onAddTransaction(
    AddTransactionEvent event,
    Emitter<TransactionState> emit,
  ) async {
    final previousState = state.transactions;

    final existsIndex = previousState.indexWhere((t) => t.id == event.transaction.id);
    final updatedList = List<Transaction>.from(previousState);
    if (existsIndex != -1) {
      updatedList[existsIndex] = event.transaction;
    } else {
      updatedList.insert(0, event.transaction);
    }
    emit(TransactionLoaded(transactions: updatedList));

    final result = await addTransaction(AddTransactionParams(event.transaction));
    
    result.fold(
      (failure) {
        emit(TransactionActionFailure(
          transactions: previousState,
          errorMessage: "Failed to add transaction: ${failure.message}",
        ));
      },
      (_) {
        add(const LoadTransactionsEvent());
      },
    );
  }

  Future<void> _onDeleteTransaction(
    DeleteTransactionEvent event,
    Emitter<TransactionState> emit,
  ) async {
    final previousState = state.transactions;

    final updatedList = List<Transaction>.from(previousState)..removeWhere((t) => t.id == event.id);
    emit(TransactionLoaded(transactions: updatedList));

    final result = await deleteTransaction(DeleteTransactionParams(event.id));

    result.fold(
      (failure) {
        emit(TransactionActionFailure(
          transactions: previousState,
          errorMessage: "Failed to delete transaction: ${failure.message}",
        ));
      },
      (_) {
        add(const LoadTransactionsEvent());
      },
    );
  }

  void _triggerBackgroundSync() {
    syncTransactions(const NoParams());
  }


  @override
  Future<void> close() {
    _syncTimerSubscription?.cancel();
    return super.close();
  }
}
