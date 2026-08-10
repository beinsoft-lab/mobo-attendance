/// Represents a validated company connection returned by the bootstrap API.
class BootstrapConfig {
  /// Creates an immutable bootstrap configuration.
  const BootstrapConfig({
    required this.clientName,
    required this.odooBaseUrl,
    required this.odooDatabase,
    required this.configVersion,
    required this.configUpdatedAt,
    required this.serverTime,
  });

  /// Company display name associated with the APK client key.
  final String clientName;

  /// Normalized Odoo HTTP(S) origin without an endpoint path.
  final String odooBaseUrl;

  /// Odoo database locked to this company APK.
  final String odooDatabase;

  /// Monotonic revision of the Odoo connection pair.
  final int configVersion;

  /// Server timestamp of the last real connection change.
  final DateTime configUpdatedAt;

  /// Backend time included in the bootstrap response.
  final DateTime serverTime;

  /// Parses and validates an API or cached JSON payload.
  ///
  /// Throws [FormatException] when any required field is missing, has an
  /// unexpected type, or contains an unsafe Odoo origin.
  factory BootstrapConfig.fromJson(Map<String, dynamic> json) {
    final clientName = _requiredString(json['client'], 'client');
    final rawConnection = json['connection'];
    if (rawConnection is! Map) {
      throw const FormatException('connection must be an object');
    }

    final odooBaseUrl = _normalizeOrigin(
      _requiredString(rawConnection['odoo_base_url'], 'odoo_base_url'),
    );
    final odooDatabase = _requiredString(
      rawConnection['odoo_database'],
      'odoo_database',
    );

    final configVersion = json['config_version'];
    if (configVersion is! int || configVersion < 1) {
      throw const FormatException('config_version must be a positive integer');
    }

    return BootstrapConfig(
      clientName: clientName,
      odooBaseUrl: odooBaseUrl,
      odooDatabase: odooDatabase,
      configVersion: configVersion,
      configUpdatedAt: _requiredDateTime(
        json['config_updated_at'],
        'config_updated_at',
      ),
      serverTime: _requiredDateTime(json['server_time'], 'server_time'),
    );
  }

  /// Serializes the complete connection pair for atomic local caching.
  Map<String, dynamic> toJson() {
    return {
      'client': clientName,
      'connection': {
        'odoo_base_url': odooBaseUrl,
        'odoo_database': odooDatabase,
      },
      'config_version': configVersion,
      'config_updated_at': configUpdatedAt.toUtc().toIso8601String(),
      'server_time': serverTime.toUtc().toIso8601String(),
    };
  }

  /// Reads a required non-empty string without unsafe casts.
  static String _requiredString(Object? value, String fieldName) {
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$fieldName must be a non-empty string');
    }
    return value.trim();
  }

  /// Reads a required ISO timestamp without throwing a parser exception.
  static DateTime _requiredDateTime(Object? value, String fieldName) {
    if (value is! String) {
      throw FormatException('$fieldName must be an ISO timestamp');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('$fieldName must be an ISO timestamp');
    }
    return parsed.toUtc();
  }

  /// Validates and normalizes an Odoo origin returned by the backend.
  static String _normalizeOrigin(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException('odoo_base_url must be an HTTP(S) origin');
    }

    final normalized = value.trim();
    return normalized.endsWith('/')
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
  }
}
