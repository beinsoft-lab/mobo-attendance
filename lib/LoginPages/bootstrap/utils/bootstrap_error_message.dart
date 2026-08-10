import '../services/bootstrap_service.dart';

/// Returns a stable client-facing message for a bootstrap failure category.
///
/// Raw backend details and exception text are intentionally excluded so both
/// login flows can present the same safe message.
String bootstrapFailureMessage(BootstrapFailureKind kind) {
  return switch (kind) {
    BootstrapFailureKind.clientUnavailable =>
      'This application is not registered or has been disabled. Please contact your administrator.',
    BootstrapFailureKind.connectionUnconfigured =>
      'Company connection settings are not ready. Please contact your administrator.',
    BootstrapFailureKind.invalidApplication =>
      'Application setup is incomplete. Please contact support.',
    BootstrapFailureKind.rateLimited =>
      'Too many requests. Please wait a moment and try again.',
    BootstrapFailureKind.serverUnavailable =>
      'The configuration service is temporarily unavailable. Please try again.',
    BootstrapFailureKind.invalidResponse =>
      'The configuration service returned an invalid response. Please try again or contact support.',
    BootstrapFailureKind.network || BootstrapFailureKind.unexpected =>
      'Unable to load company settings. Check your connection and try again.',
  };
}
