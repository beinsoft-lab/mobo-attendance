import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/client_api_config.dart';
import '../../security/self_signed.dart';
import '../models/license_model.dart';

/// Exception thrown during license verification processes.
class LicenseException implements Exception {
  final String message;
  final int? statusCode;

  LicenseException(this.message, {this.statusCode});

  @override
  String toString() => 'LicenseException: $message (Status: $statusCode)';
}

/// Service class for communicating with BeInSoft License API.
///
/// Features:
/// - Fetches/caches license result using [SharedPreferences]
/// - Uses device unique identifier header (generated & stored locally)
/// - Bypasses bad SSL certificates via global `ioClient`
/// - Gracefully falls back to cache on server/network failures
class LicenseService {
  static const String _keyCachedLicense = 'cached_license_result';
  static const String _keyDeviceId = 'license_device_id';

  /// Returns the compile-time Mobo API base URL for this company APK.
  Future<String> getBaseUrl() async {
    return ClientApiConfig.apiBaseUrl;
  }

  /// Returns the compile-time company key shared with bootstrap requests.
  Future<String> getClientKey() async {
    return ClientApiConfig.clientKey;
  }

  /// Clears the cached license response so the next check must use the backend.
  Future<void> clearCachedLicense() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCachedLicense);
  }

  /// Returns or generates a persistent device unique identifier.
  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_keyDeviceId);
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = _generateDeviceId();
      await prefs.setString(_keyDeviceId, deviceId);
    }
    return deviceId;
  }

  String _generateDeviceId() {
    final random = Random();
    final chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final result = StringBuffer('device-');
    for (var i = 0; i < 16; i++) {
      result.write(chars[random.nextInt(chars.length)]);
    }
    return result.toString();
  }

  /// Fetches license details from BeInSoft License API.
  ///
  /// On success (200): Caches and returns [LicenseCheckResult].
  /// On invalid/inactive client key (404): Invalidates cache and throws [LicenseException].
  /// On rate limit (429): Throws [LicenseException].
  /// On server/network error: Restores from cache if available, otherwise throws [LicenseException].
  Future<LicenseCheckResult> checkLicense() async {
    final baseUrl = await getBaseUrl();
    final clientKey = await getClientKey();
    final deviceId = await getDeviceId();

    if (clientKey.isEmpty) {
      throw LicenseException('Client key is not set', statusCode: 400);
    }

    final cleanUrl = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$cleanUrl/api/v1/license/check');

    try {
      final response = await ioClient
          .get(
            uri,
            headers: {
              'X-Client-Key': clientKey,
              'X-Device-ID': deviceId,
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      final statusCode = response.statusCode;

      if (statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final result = LicenseCheckResult.fromJson(data);

        // Cache the successful response
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyCachedLicense, response.body);

        return result;
      } else if (statusCode == 404) {
        // Client key is invalid or inactive
        // We should clear the cached license so it falls back to expired/locked
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_keyCachedLicense);
        throw LicenseException(
          'Client key invalid or inactive',
          statusCode: 404,
        );
      } else if (statusCode == 429) {
        throw LicenseException('Rate limit exceeded', statusCode: 429);
      } else {
        throw LicenseException(
          'Server returned error status: $statusCode',
          statusCode: statusCode,
        );
      }
    } catch (e) {
      // Re-throw specific LicenseExceptions we explicitly raised
      if (e is LicenseException) {
        rethrow;
      }

      // For network errors or server 500 errors, attempt fallback to cache
      final cachedResult = await getCachedLicense();
      if (cachedResult != null) {
        return cachedResult;
      }

      throw LicenseException('Network error or server unreachable: $e');
    }
  }

  /// Retrieves the cached license result if available.
  Future<LicenseCheckResult?> getCachedLicense() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCachedLicense);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Map<String, dynamic> data = jsonDecode(raw);
      return LicenseCheckResult.fromJson(data);
    } catch (_) {
      return null;
    }
  }
}
