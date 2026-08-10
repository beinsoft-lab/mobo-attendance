part of 'login_bloc.dart';

/// Lifecycle states for resolving a company connection before Odoo login.
enum LoginBootstrapStatus { initial, loading, ready, readyFromCache, failure }

/// Holds the bootstrap result and safe user-facing login message.
class LoginState extends Equatable {
  /// Creates an immutable login bootstrap state.
  const LoginState({
    this.status = LoginBootstrapStatus.initial,
    this.config,
    this.message,
  });

  /// Current bootstrap lifecycle status.
  final LoginBootstrapStatus status;

  /// Validated connection available in ready states.
  final BootstrapConfig? config;

  /// Friendly warning or blocking error displayed by the login UI.
  final String? message;

  /// Whether a bootstrap request is currently active.
  bool get isLoading => status == LoginBootstrapStatus.loading;

  /// Whether credentials can be submitted with a validated connection.
  bool get isReady =>
      status == LoginBootstrapStatus.ready ||
      status == LoginBootstrapStatus.readyFromCache;

  @override
  List<Object?> get props => [status, config, message];
}
