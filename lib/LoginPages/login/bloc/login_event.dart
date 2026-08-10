part of 'login_bloc.dart';

/// Base class for company-bootstrap events on the login screen.
abstract class LoginEvent extends Equatable {
  /// Creates an immutable login event.
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

/// Requests company configuration when unauthenticated login is opened.
class BootstrapRequested extends LoginEvent {
  /// Creates the initial bootstrap request event.
  const BootstrapRequested();
}

/// Retries a failed company bootstrap request after an explicit user action.
class BootstrapRetried extends LoginEvent {
  /// Creates a manual retry event.
  const BootstrapRetried();
}
