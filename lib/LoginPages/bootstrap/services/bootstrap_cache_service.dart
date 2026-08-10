import 'dart:convert';
import 'dart:developer' as dev;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bootstrap_config.dart';

/// Stores the last fully validated bootstrap response as one atomic value.
class BootstrapCacheService {
  /// Versioned preference key used by logout preservation and cache migration.
  static const String cacheKey = 'app_bootstrap_cache_v1';

  /// Saves a complete validated bootstrap configuration.
  Future<void> save(BootstrapConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, jsonEncode(config.toJson()));
    dev.log(
      'bootstrap_cache_saved version=${config.configVersion}',
      name: 'BootstrapCacheService',
    );
  }

  /// Returns the last valid configuration or `null` when no usable cache exists.
  ///
  /// Corrupt values are removed so future reads cannot repeatedly fail.
  Future<BootstrapConfig?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(cacheKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('cached bootstrap must be an object');
      }
      return BootstrapConfig.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      await prefs.remove(cacheKey);
      dev.log(
        'bootstrap_cache_invalid type=${error.runtimeType}',
        name: 'BootstrapCacheService',
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Captures the raw validated-cache value before a broad preference clear.
  Future<String?> captureForSessionClear() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(cacheKey);
  }

  /// Restores a previously captured cache after session preferences are cleared.
  Future<void> restoreAfterSessionClear(String? rawCache) async {
    if (rawCache == null || rawCache.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, rawCache);
  }
}
