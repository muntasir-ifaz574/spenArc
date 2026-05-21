import 'package:get_it/get_it.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../../features/transaction/data/datasources/transaction_local_data_source.dart';
import '../../features/transaction/data/datasources/transaction_remote_data_source.dart';
import '../../features/transaction/data/repositories/transaction_repository_impl.dart';
import '../../features/transaction/domain/repositories/transaction_repository.dart';
import '../../features/transaction/domain/usecases/add_transaction.dart';
import '../../features/transaction/domain/usecases/delete_transaction.dart';
import '../../features/transaction/domain/usecases/get_transactions.dart';
import '../../features/transaction/domain/usecases/sync_transactions.dart';
import '../../features/transaction/domain/usecases/get_budget_limit.dart';
import '../../features/transaction/domain/usecases/update_budget_limit.dart';
import '../../features/transaction/domain/usecases/get_paginated_transactions.dart';
import '../../features/transaction/presentation/bloc/transaction_bloc.dart';
import '../../features/transaction/presentation/bloc/budget_bloc.dart';
import '../../features/transaction/presentation/bloc/trend_bloc.dart';
import '../../features/transaction/presentation/bloc/history_bloc.dart';

final sl = GetIt.instance;
Future<void> init() async {

  //Presentation Layer (Bloc)
  sl.registerFactory(() => TransactionBloc(
        getTransactions: sl(),
        addTransaction: sl(),
        deleteTransaction: sl(),
        syncTransactions: sl(),
      ));
  sl.registerFactory(() => BudgetBloc(
        getBudgetLimit: sl(),
        updateBudgetLimit: sl(),
      ));
  sl.registerFactory(() => TrendBloc(
        getTransactions: sl(),
      ));
  sl.registerFactory(() => HistoryBloc(
        getPaginatedTransactions: sl(),
      ));

  //Domain Layer (UseCases)
  sl.registerLazySingleton(() => GetTransactions(sl()));
  sl.registerLazySingleton(() => AddTransaction(sl()));
  sl.registerLazySingleton(() => DeleteTransaction(sl()));
  sl.registerLazySingleton(() => SyncTransactions(sl()));
  sl.registerLazySingleton(() => GetBudgetLimit(sl()));
  sl.registerLazySingleton(() => UpdateBudgetLimit(sl()));
  sl.registerLazySingleton(() => GetPaginatedTransactions(sl()));

  //Data Layer (Repositories & DataSources)
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
      database: sl(),
    ),
  );

  sl.registerLazySingleton<TransactionLocalDataSource>(
    () => TransactionLocalDataSourceImpl(database: sl()),
  );

  sl.registerLazySingleton<TransactionRemoteDataSource>(
    () => TransactionRemoteDataSourceImpl(),
  );
  
  // SQLite Database instance initialization
  final database = await DatabaseHelper.instance.database;
  sl.registerLazySingleton<Database>(() => database);
}
