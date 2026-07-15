import 'package:flutter/material.dart';
import '../license/models/license_model.dart';
import '../license/services/license_service.dart';

/// Provider responsible for managing the application licensing state.
///
/// Features:
/// - Persists/restores the cached license status on initialization
/// - Connects to LicenseService for API checks
/// - Exposes helper getters for barcode scanner feature availability
class LicenseProvider extends ChangeNotifier {
  final LicenseService _licenseService = LicenseService();

  LicenseCheckResult? _licenseCheckResult;
  bool _isChecking = false;
  String? _errorMessage;

  LicenseProvider() {
    _init();
  }

  /// Current license check result details.
  LicenseCheckResult? get licenseCheckResult => _licenseCheckResult;

  /// Whether the license verification is currently running.
  bool get isChecking => _isChecking;

  /// Error message if license check failed and no cache is available.
  String? get errorMessage => _errorMessage;

  /// Helper to determine if barcode scan feature is accessible.
  /// Defaults to `false` if no license is loaded.
  bool get isBarcodeScanAccessible =>
      _licenseCheckResult?.barcodeScan.isAccessible ?? false;

  /// Returns true if the trial/license started time is in the future.
  bool get isTrialWaiting {
    final result = _licenseCheckResult;
    if (result == null) return false;
    final trialStarted = result.barcodeScan.trialStartedAt;
    if (trialStarted == null) return false;
    return trialStarted.isAfter(result.serverTime);
  }

  /// Returns current barcode scan feature license status (e.g. 'TRIAL', 'ACTIVE', 'EXPIRED').
  String get barcodeScanStatus =>
      _licenseCheckResult?.barcodeScan.status ?? 'EXPIRED';

  /// Returns remaining trial days for barcode scan feature if status is 'TRIAL'.
  int? get barcodeScanDaysRemaining =>
      _licenseCheckResult?.barcodeScan.status == 'TRIAL'
      ? _licenseCheckResult?.barcodeScan.daysRemaining
      : null;

  /// Loads cached license details from local storage on startup.
  Future<void> _init() async {
    _licenseCheckResult = await _licenseService.getCachedLicense();
    if (_licenseCheckResult != null) {
      notifyListeners();
    }
    // Perform an initial check in background
    verifyLicense();
  }

  /// Triggers license verification request.
  Future<void> verifyLicense() async {
    _isChecking = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _licenseCheckResult = await _licenseService.checkLicense();
      _errorMessage = null;
    } on LicenseException catch (e) {
      _errorMessage = e.message;
      // If we got a 404 client key invalid, clear local reference
      if (e.statusCode == 404) {
        _licenseCheckResult = null;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Updates API configuration and performs a fresh verification.
  Future<void> updateConfig(String baseUrl, String clientKey) async {
    await _licenseService.setBaseUrl(baseUrl);
    await _licenseService.setClientKey(clientKey);
    await _licenseService.clearCachedLicense();

    _licenseCheckResult = null;
    _errorMessage = null;
    notifyListeners();

    await verifyLicense();
  }
}
