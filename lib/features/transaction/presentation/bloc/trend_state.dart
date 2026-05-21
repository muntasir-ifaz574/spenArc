import 'package:equatable/equatable.dart';

abstract class TrendState extends Equatable {
  const TrendState();

  @override
  List<Object?> get props => [];
}

class TrendInitial extends TrendState {
  const TrendInitial();
}

class TrendLoading extends TrendState {
  const TrendLoading();
}

class TrendLoaded extends TrendState {
  final List<double> points;
  final List<String> labels;
  final String timeframe;

  const TrendLoaded({
    required this.points,
    required this.labels,
    required this.timeframe,
  });

  @override
  List<Object?> get props => [points, labels, timeframe];
}

class TrendFailure extends TrendState {
  final String errorMessage;

  const TrendFailure(this.errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}
