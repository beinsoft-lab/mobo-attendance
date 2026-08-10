part of 'credentials_bloc.dart';

/// Base class for all credential related events.
///
/// Uses Equatable to optimize Bloc state comparison
/// and prevent unnecessary UI rebuilds.
abstract class CredentialsEvent extends Equatable {
  const CredentialsEvent();
  @override
  List<Object?> get props => [];
}

/// Event triggered when user taps password visibility toggle.
///
/// Updates UI state to show or hide password text field value.
class TogglePasswordVisibility extends CredentialsEvent {}

/// Event triggered when user submits login form.
///
/// Carries one validated bootstrap configuration so the Odoo URL and database
/// cannot come from different revisions. Credentials remain in memory only for
/// the active authentication attempt.
class SubmitLogin extends CredentialsEvent {
  /// Context used only for mounted-safe TOTP navigation.
  final BuildContext context;

  /// Last validated connection displayed by the credential form.
  final BootstrapConfig bootstrapConfig;

  /// Odoo login identifier entered by the user.
  final String username;

  /// Odoo password entered by the user.
  final String password;

  /// Creates a typed login submission for one company connection.
  const SubmitLogin({
    required this.context,
    required this.bootstrapConfig,
    required this.username,
    required this.password,
  });

  @override
  List<Object?> get props => [context, bootstrapConfig, username];
}

/// Event used to clear existing error message from state.
///
/// Typically triggered when:
/// • User edits input fields
/// • User retries login
/// • UI needs to reset error state
class ClearErrorMessage extends CredentialsEvent {}
