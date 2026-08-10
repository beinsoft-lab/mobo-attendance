import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../CommonWidgets/core/config/client_api_config.dart';
import '../models/bootstrap_config.dart';

/// Categories used by the login flow to decide user messages and cache policy.
enum BootstrapFailureKind {
  invalidApplication,
  clientUnavailable,
  connectionUnconfigured,
  rateLimited,
  serverUnavailable,
  network,
  invalidResponse,
  unexpected,
}

/// Describes a sanitized bootstrap failure without exposing raw response data.
class BootstrapException implements Exception {
  /// Creates a typed bootstrap failure.
  const BootstrapException(
    this.kind, {
    this.statusCode,
    this.retryAfterSeconds,
  });

  /// Failure category used by the orchestration layer.
  final BootstrapFailureKind kind;

  /// HTTP status when the request reached the backend.
  final int? statusCode;

  /// Optional retry delay returned by a rate-limited response.
  final int? retryAfterSeconds;

  /// Whether cached connection data must be rejected for this failure.
  bool get isAuthoritative => switch (kind) {
    BootstrapFailureKind.invalidApplication ||
    BootstrapFailureKind.clientUnavailable ||
    BootstrapFailureKind.connectionUnconfigured => true,
    _ => false,
  };

  @override
  String toString() => 'BootstrapException($kind, status: $statusCode)';
}

/// Fetches and validates the company bootstrap contract from Mobo Trials.
class BootstrapService {
  /// Creates a service with optional dependencies for deterministic tests.
  BootstrapService({
    http.Client? httpClient,
    String apiBaseUrl = ClientApiConfig.apiBaseUrl,
    String clientKey = ClientApiConfig.clientKey,
    this.timeout = const Duration(seconds: 10),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _apiBaseUrl = apiBaseUrl,
       _clientKey = clientKey;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String _apiBaseUrl;
  final String _clientKey;

  /// Maximum time allowed for the bootstrap HTTP request.
  final Duration timeout;

  /// Requests and parses the active company Odoo connection.
  Future<BootstrapConfig> fetch() async {
    final uri = _buildUri();
    if (_clientKey.trim().isEmpty) {
      throw const BootstrapException(BootstrapFailureKind.invalidApplication);
    }

    dev.log('bootstrap_request_started', name: 'BootstrapService');

    try {
      final response = await _httpClient
          .get(
            uri,
            headers: {'X-Client-Key': _clientKey, 'Accept': 'application/json'},
          )
          .timeout(timeout);

      if (response.statusCode == HttpStatus.ok) {
        final config = _parseSuccess(response.body);
        dev.log(
          'bootstrap_request_succeeded version=${config.configVersion}',
          name: 'BootstrapService',
        );
        return config;
      }

      throw _mapHttpFailure(response);
    } on BootstrapException {
      rethrow;
    } on TimeoutException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const BootstrapException(BootstrapFailureKind.network);
    } on SocketException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const BootstrapException(BootstrapFailureKind.network);
    } on HandshakeException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const BootstrapException(BootstrapFailureKind.network);
    } on http.ClientException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const BootstrapException(BootstrapFailureKind.network);
    } catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const BootstrapException(BootstrapFailureKind.unexpected);
    }
  }

  /// Closes the internally owned HTTP client when the login bloc is disposed.
  void close() {
    if (_ownsHttpClient) _httpClient.close();
  }

  /// Builds a safe bootstrap URI from the configured API origin.
  Uri _buildUri() {
    final normalized = _apiBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse('$normalized/api/v1/app/bootstrap');
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty) {
      throw const BootstrapException(BootstrapFailureKind.invalidApplication);
    }
    return uri;
  }

  /// Parses a successful response without unsafe JSON assumptions.
  BootstrapConfig _parseSuccess(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map) {
        throw const FormatException('bootstrap response must be an object');
      }
      return BootstrapConfig.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      dev.log(
        'bootstrap_payload_invalid type=${error.runtimeType}',
        name: 'BootstrapService',
        stackTrace: stackTrace,
      );
      throw const BootstrapException(BootstrapFailureKind.invalidResponse);
    }
  }

  /// Converts backend status codes into the small frontend failure contract.
  BootstrapException _mapHttpFailure(http.Response response) {
    final statusCode = response.statusCode;
    final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
    final kind = switch (statusCode) {
      HttpStatus.notFound => BootstrapFailureKind.clientUnavailable,
      HttpStatus.conflict => BootstrapFailureKind.connectionUnconfigured,
      HttpStatus.tooManyRequests => BootstrapFailureKind.rateLimited,
      >= 400 && < 500 => BootstrapFailureKind.invalidApplication,
      >= 500 => BootstrapFailureKind.serverUnavailable,
      _ => BootstrapFailureKind.invalidResponse,
    };

    dev.log(
      'bootstrap_request_failed status=$statusCode kind=$kind',
      name: 'BootstrapService',
    );
    return BootstrapException(
      kind,
      statusCode: statusCode,
      retryAfterSeconds: retryAfter,
    );
  }

  /// Logs only the exception type and stack trace to avoid leaking payloads.
  void _logFailure(Object error, StackTrace stackTrace) {
    dev.log(
      'bootstrap_request_failed type=${error.runtimeType}',
      name: 'BootstrapService',
      stackTrace: stackTrace,
    );
  }
}
