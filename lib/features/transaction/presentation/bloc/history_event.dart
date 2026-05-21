import 'package:equatable/equatable.dart';

abstract class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadHistoryEvent extends HistoryEvent {
  const LoadHistoryEvent();
}

class LoadNextPageEvent extends HistoryEvent {
  const LoadNextPageEvent();
}

class ChangeFiltersEvent extends HistoryEvent {
  final String? categoryFilter;
  final bool sortByRecent;

  const ChangeFiltersEvent({
    this.categoryFilter,
    required this.sortByRecent,
  });

  @override
  List<Object?> get props => [categoryFilter, sortByRecent];
}
