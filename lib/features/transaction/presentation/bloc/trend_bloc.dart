import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/get_transactions.dart';
import 'trend_event.dart';
import 'trend_state.dart';

class IsolateComputationParams {
  final List<Map<String, dynamic>> rawTransactions;
  final String timeframe;

  const IsolateComputationParams({
    required this.rawTransactions,
    required this.timeframe,
  });
}

class IsolateComputationResult {
  final List<double> points;
  final List<String> labels;

  const IsolateComputationResult({
    required this.points,
    required this.labels,
  });
}

IsolateComputationResult computeTimeframeTrends(IsolateComputationParams params) {
  final List<Map<String, dynamic>> rawList = params.rawTransactions;
  final String timeframe = params.timeframe;
  
  final now = DateTime.now();
  final List<double> points = [];
  final List<String> labels = [];

  if (timeframe == 'weekly') {
    for (int i = 4; i >= 0; i--) {
      final start = DateTime(now.year, now.month, now.day - (i + 1) * 7);
      final end = DateTime(now.year, now.month, now.day - i * 7);
      
      double total = 0.0;
      for (final txMap in rawList) {
        final category = txMap['category'] as String?;
        if (category == 'Deposit') continue;
        
        final dateStr = txMap['date'] as String;
        final date = DateTime.parse(dateStr);
        if (date.isAfter(start) && date.isBefore(end) ||
            date.isAtSameMomentAs(start) || 
            date.isAtSameMomentAs(end)) {
          total += (txMap['amount'] as num).toDouble();
        }
      }
      points.add(total);
      
      final label = "Wk -$i";
      labels.add(i == 0 ? "Current" : label);
    }
  } else {
    for (int i = 4; i >= 0; i--) {
      final targetMonth = DateTime(now.year, now.month - i, 1);
      final targetMonthEnd = DateTime(now.year, now.month - i + 1, 1);
      
      double total = 0.0;
      for (final txMap in rawList) {
        final category = txMap['category'] as String?;
        if (category == 'Deposit') continue;

        final dateStr = txMap['date'] as String;
        final date = DateTime.parse(dateStr);
        if (date.isAtSameMomentAs(targetMonth) || 
            (date.isAfter(targetMonth) && date.isBefore(targetMonthEnd))) {
          total += (txMap['amount'] as num).toDouble();
        }
      }
      points.add(total);
      
      final label = DateFormat('MMM').format(targetMonth);
      labels.add(label);
    }
  }

  return IsolateComputationResult(points: points, labels: labels);
}

class TrendBloc extends Bloc<TrendEvent, TrendState> {
  final GetTransactions getTransactions;

  TrendBloc({required this.getTransactions}) : super(const TrendInitial()) {
    on<SwitchTimeframeEvent>(_onSwitchTimeframe);
  }

  Future<void> _onSwitchTimeframe(
    SwitchTimeframeEvent event,
    Emitter<TrendState> emit,
  ) async {
    emit(const TrendLoading());

    final txsResult = await getTransactions(const NoParams());
    
    await txsResult.fold(
      (failure) async {
        emit(TrendFailure("Failed to load trends: ${failure.message}"));
      },
      (txList) async {
        if (txList.isEmpty) {
          emit(TrendLoaded(points: const [], labels: const [], timeframe: event.timeframe));
          return;
        }

        final List<Map<String, dynamic>> rawTxs = txList.map((tx) => {
          'date': tx.date.toIso8601String(),
          'amount': tx.amount,
          'category': tx.category,
        }).toList();

        final params = IsolateComputationParams(
          rawTransactions: rawTxs,
          timeframe: event.timeframe,
        );

        final IsolateComputationResult computationResult;
        if (Platform.environment.containsKey('FLUTTER_TEST')) {
          computationResult = computeTimeframeTrends(params);
        } else {
          computationResult = await compute(computeTimeframeTrends, params);
        }

        emit(TrendLoaded(
          points: computationResult.points,
          labels: computationResult.labels,
          timeframe: event.timeframe,
        ));
      },
    );
  }
}
