import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = "A server error occurred. Please try again."]);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = "Failed to access local storage. Please check device space."]);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = "No internet connection. Operations will be queued."]);
}

class SyncFailure extends Failure {
  const SyncFailure([super.message = "Data synchronization failed."]);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = "An unexpected error occurred."]);
}
