import 'package:equatable/equatable.dart';

abstract class TrendEvent extends Equatable {
  const TrendEvent();

  @override
  List<Object?> get props => [];
}

class SwitchTimeframeEvent extends TrendEvent {
  final String timeframe;

  const SwitchTimeframeEvent(this.timeframe);

  @override
  List<Object?> get props => [timeframe];
}
