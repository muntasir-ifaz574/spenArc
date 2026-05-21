import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/budget.dart';
import '../../domain/usecases/get_budget_limit.dart';
import '../../domain/usecases/update_budget_limit.dart';
import 'budget_event.dart';
import 'budget_state.dart';

class BudgetBloc extends Bloc<BudgetEvent, BudgetState> {
  final GetBudgetLimit getBudgetLimit;
  final UpdateBudgetLimit updateBudgetLimit;

  BudgetBloc({
    required this.getBudgetLimit,
    required this.updateBudgetLimit,
  }) : super(const BudgetInitial()) {
    on<LoadBudgetLimitEvent>(_onLoadBudgetLimit);
    on<UpdateBudgetLimitEvent>(_onUpdateBudgetLimit);
  }

  Future<void> _onLoadBudgetLimit(
    LoadBudgetLimitEvent event,
    Emitter<BudgetState> emit,
  ) async {
    emit(BudgetLoading(
      budget: state.budget,
      categoryBudgets: state.categoryBudgets,
    ));
    final result = await getBudgetLimit(event.category);
    result.fold(
      (failure) => emit(BudgetActionFailure(
        budget: state.budget ?? Budget(category: event.category, categoryLimit: 2000.0),
        categoryBudgets: state.categoryBudgets,
        errorMessage: failure.message,
      )),
      (budget) {
        final Map<String, Budget> updatedMap = Map.from(state.categoryBudgets);
        if (event.category != 'All') {
          updatedMap[event.category] = budget;
        }
        final bool shouldUpdateMain = event.category == 'All' || state.budget == null || state.budget?.category == event.category;
        final mainBudget = shouldUpdateMain ? budget : state.budget!;
        emit(BudgetLoaded(
          budget: mainBudget,
          categoryBudgets: updatedMap,
        ));
      },
    );
  }

  Future<void> _onUpdateBudgetLimit(
    UpdateBudgetLimitEvent event,
    Emitter<BudgetState> emit,
  ) async {
    final previousBudget = state.budget ?? Budget(category: 'All', categoryLimit: 2000.0);
    final previousCategoryBudgets = state.categoryBudgets;
    final categories = ['Food', 'Bills', 'Entertainment', 'Shopping', 'Travel'];

    final Map<String, double> spends = event.categorySpends ?? {};
    double totalMinRequired = 0.0;
    for (final cat in categories) {
      totalMinRequired += spends[cat] ?? 0.0;
    }

    Budget mainBudget;
    Map<String, Budget> updatedMap = {};
    final Map<String, double> newLimits = {};

    if (event.category == 'All') {
      final double targetAll = event.newLimit.clamp(totalMinRequired, double.infinity);
      mainBudget = Budget(category: 'All', categoryLimit: targetAll);

      final double flexiblePool = targetAll - totalMinRequired;
      final double equalFlexibleShare = flexiblePool / categories.length;

      for (final cat in categories) {
        final double minLimit = spends[cat] ?? 0.0;
        final double limit = minLimit + equalFlexibleShare;
        newLimits[cat] = limit;
        updatedMap[cat] = Budget(category: cat, categoryLimit: limit);
      }
    } else {
      final double maxBudget = state.budget?.categoryLimit ?? 2000.0;
      
      final List<String> otherCategories = categories.where((cat) => cat != event.category).toList();
      double otherCommittedSpend = 0.0;
      for (final cat in otherCategories) {
        otherCommittedSpend += spends[cat] ?? 0.0;
      }

      final double minLimit = spends[event.category] ?? 0.0;
      final double maxLimit = (maxBudget - otherCommittedSpend).clamp(minLimit, maxBudget);

      final double clampedLimit = event.newLimit.clamp(minLimit, maxLimit);
      newLimits[event.category] = clampedLimit;

      final double remainingPool = (maxBudget - clampedLimit).clamp(0.0, maxBudget);
      final double remainingFlexible = (remainingPool - otherCommittedSpend).clamp(0.0, maxBudget);

      final Map<String, double> currentOtherLimits = {};
      for (final cat in otherCategories) {
        currentOtherLimits[cat] = state.categoryBudgets[cat]?.categoryLimit ?? (maxBudget / categories.length);
      }

      final Map<String, double> otherFlexibleCapacities = {};
      double totalOtherFlexible = 0.0;
      for (final cat in otherCategories) {
        final double currentVal = currentOtherLimits[cat] ?? 0.0;
        final double sp = spends[cat] ?? 0.0;
        final double flex = (currentVal - sp).clamp(0.0, double.infinity);
        otherFlexibleCapacities[cat] = flex;
        totalOtherFlexible += flex;
      }

      if (totalOtherFlexible > 0.01) {
        final double scale = remainingFlexible / totalOtherFlexible;
        for (final cat in otherCategories) {
          final double flex = otherFlexibleCapacities[cat] ?? 0.0;
          final double sp = spends[cat] ?? 0.0;
          newLimits[cat] = sp + flex * scale;
        }
      } else {
        final double equalFlexibleShare = remainingFlexible / otherCategories.length;
        for (final cat in otherCategories) {
          final double sp = spends[cat] ?? 0.0;
          newLimits[cat] = sp + equalFlexibleShare;
        }
      }

      double currentTotal = 0.0;
      for (final cat in categories) {
        currentTotal += newLimits[cat] ?? 0.0;
      }
      final double discrepancy = maxBudget - currentTotal;
      if (discrepancy.abs() > 0.001) {
        String? categoryToAdjust;
        double maxVal = -1.0;
        for (final cat in otherCategories) {
          final val = newLimits[cat] ?? 0.0;
          if (val > maxVal) {
            maxVal = val;
            categoryToAdjust = cat;
          }
        }
        if (categoryToAdjust != null) {
          final double sp = spends[categoryToAdjust] ?? 0.0;
          newLimits[categoryToAdjust] = (newLimits[categoryToAdjust]! + discrepancy).clamp(sp, maxBudget);
        }
      }

      mainBudget = state.budget ?? Budget(category: 'All', categoryLimit: maxBudget);

      for (final cat in categories) {
        updatedMap[cat] = Budget(category: cat, categoryLimit: newLimits[cat]!);
      }
    }

    emit(BudgetLoaded(
      budget: mainBudget,
      categoryBudgets: updatedMap,
    ));

    final List<Future> dbUpdates = [];
    if (event.category == 'All') {
      dbUpdates.add(updateBudgetLimit(UpdateBudgetParams(
        category: 'All',
        limit: event.newLimit,
      )));
    }
    for (final cat in categories) {
      dbUpdates.add(updateBudgetLimit(UpdateBudgetParams(
        category: cat,
        limit: newLimits[cat]!,
      )));
    }

    try {
      final List results = await Future.wait(dbUpdates);
      
      for (final res in results) {
        if (res is Either && res.isLeft()) {
          res.fold(
            (failure) {
              throw Exception(failure.message);
            },
            (_) {},
          );
        }
      }
    } catch (e) {
      emit(BudgetActionFailure(
        budget: previousBudget,
        categoryBudgets: previousCategoryBudgets,
        errorMessage: "Failed to update budget limit: ${e.toString().replaceAll("Exception: ", "")}",
      ));
    }
  }
}
