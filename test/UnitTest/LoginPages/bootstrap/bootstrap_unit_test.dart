import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/models/bootstrap_config.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_cache_service.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final validPayload = {
    'client': 'PT Test',
    'connection': {
      'odoo_base_url': 'https://attendance.example.com/',
      'odoo_database': 'attendance_prod',
    },
    'config_version': 3,
    'config_updated_at': '2026-08-08T01:00:00Z',
    'server_time': '2026-08-08T01:01:00Z',
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BootstrapConfig', () {
    test('parses and normalizes a valid response', () {
      final config = BootstrapConfig.fromJson(validPayload);

      expect(config.clientName, 'PT Test');
      expect(config.odooBaseUrl, 'https://attendance.example.com');
      expect(config.odooDatabase, 'attendance_prod');
      expect(config.configVersion, 3);
    });

    test('rejects missing or unsafe connection data', () {
      expect(
        () => BootstrapConfig.fromJson({
          ...validPayload,
          'connection': {
            'odoo_base_url': 'https://user:secret@example.com/web/login',
            'odoo_database': '',
          },
        }),
        throwsFormatException,
      );
    });

    test('rejects malformed timestamps and versions', () {
      expect(
        () => BootstrapConfig.fromJson({
          ...validPayload,
          'config_version': 0,
          'server_time': 'not-a-date',
        }),
        throwsFormatException,
      );
    });
  });

  group('BootstrapService', () {
    test('sends required headers and parses success', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(jsonEncode(validPayload), 200);
      });
      final service = BootstrapService(
        httpClient: client,
        apiBaseUrl: 'http://127.0.0.1:8000/',
        clientKey: 'client-test',
      );

      final config = await service.fetch();

      expect(config.configVersion, 3);
      expect(capturedRequest.url.path, '/api/v1/app/bootstrap');
      expect(capturedRequest.headers['X-Client-Key'], 'client-test');
      expect(capturedRequest.headers['Accept'], 'application/json');
    });

    test('maps unconfigured client to an authoritative failure', () async {
      final service = BootstrapService(
        httpClient: MockClient((_) async => http.Response('{}', 409)),
        apiBaseUrl: 'http://127.0.0.1:8000',
        clientKey: 'client-test',
      );

      expect(
        service.fetch(),
        throwsA(
          isA<BootstrapException>()
              .having(
                (error) => error.kind,
                'kind',
                BootstrapFailureKind.connectionUnconfigured,
              )
              .having((error) => error.isAuthoritative, 'authoritative', true),
        ),
      );
    });

    for (final testCase in <(int, BootstrapFailureKind)>[
      (404, BootstrapFailureKind.clientUnavailable),
      (422, BootstrapFailureKind.invalidApplication),
      (500, BootstrapFailureKind.serverUnavailable),
    ]) {
      test('maps HTTP ${testCase.$1} to ${testCase.$2}', () async {
        final service = BootstrapService(
          httpClient: MockClient((_) async => http.Response('{}', testCase.$1)),
          apiBaseUrl: 'http://127.0.0.1:8000',
          clientKey: 'client-test',
        );

        expect(
          service.fetch(),
          throwsA(
            isA<BootstrapException>().having(
              (error) => error.kind,
              'kind',
              testCase.$2,
            ),
          ),
        );
      });
    }

    test('preserves Retry-After seconds on HTTP 429', () async {
      final service = BootstrapService(
        httpClient: MockClient(
          (_) async => http.Response('{}', 429, headers: {'retry-after': '30'}),
        ),
        apiBaseUrl: 'http://127.0.0.1:8000',
        clientKey: 'client-test',
      );

      expect(
        service.fetch(),
        throwsA(
          isA<BootstrapException>()
              .having(
                (error) => error.kind,
                'kind',
                BootstrapFailureKind.rateLimited,
              )
              .having(
                (error) => error.retryAfterSeconds,
                'retryAfterSeconds',
                30,
              ),
        ),
      );
    });

    test('maps client transport failures to a network failure', () async {
      final service = BootstrapService(
        httpClient: MockClient((_) async => throw http.ClientException('down')),
        apiBaseUrl: 'http://127.0.0.1:8000',
        clientKey: 'client-test',
      );

      expect(
        service.fetch(),
        throwsA(
          isA<BootstrapException>().having(
            (error) => error.kind,
            'kind',
            BootstrapFailureKind.network,
          ),
        ),
      );
    });

    test('maps an HTML success body to invalid response', () async {
      final service = BootstrapService(
        httpClient: MockClient(
          (_) async => http.Response('<html>Odoo</html>', 200),
        ),
        apiBaseUrl: 'http://127.0.0.1:8000',
        clientKey: 'client-test',
      );

      expect(
        service.fetch(),
        throwsA(
          isA<BootstrapException>().having(
            (error) => error.kind,
            'kind',
            BootstrapFailureKind.invalidResponse,
          ),
        ),
      );
    });
  });

  group('BootstrapCacheService', () {
    test('saves and reads the full validated response', () async {
      final service = BootstrapCacheService();
      final config = BootstrapConfig.fromJson(validPayload);

      await service.save(config);
      final restored = await service.read();

      expect(restored, isNotNull);
      expect(restored!.odooBaseUrl, config.odooBaseUrl);
      expect(restored.odooDatabase, config.odooDatabase);
      expect(restored.configVersion, config.configVersion);
    });

    test('removes corrupt cache without throwing', () async {
      SharedPreferences.setMockInitialValues({
        BootstrapCacheService.cacheKey: '{invalid-json',
      });
      final service = BootstrapCacheService();

      expect(await service.read(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(BootstrapCacheService.cacheKey), isFalse);
    });

    test('restores cache after a broad session clear', () async {
      final service = BootstrapCacheService();
      await service.save(BootstrapConfig.fromJson(validPayload));
      final captured = await service.captureForSessionClear();
      final prefs = await SharedPreferences.getInstance();

      await prefs.clear();
      await service.restoreAfterSessionClear(captured);

      expect(await service.read(), isNotNull);
    });

    test('replaces the full connection pair on a version change', () async {
      final service = BootstrapCacheService();
      await service.save(BootstrapConfig.fromJson(validPayload));
      await service.save(
        BootstrapConfig.fromJson({
          ...validPayload,
          'connection': {
            'odoo_base_url': 'https://new-attendance.example.com',
            'odoo_database': 'attendance_v2',
          },
          'config_version': 4,
        }),
      );

      final restored = await service.read();
      expect(restored?.odooBaseUrl, 'https://new-attendance.example.com');
      expect(restored?.odooDatabase, 'attendance_v2');
      expect(restored?.configVersion, 4);
    });
  });
}
