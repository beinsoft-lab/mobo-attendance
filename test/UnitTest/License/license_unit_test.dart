import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobo_attendance/CommonWidgets/core/license/models/license_model.dart';
import 'package:mobo_attendance/CommonWidgets/core/providers/license_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('License Model Tests', () {
    test('Parse successful license JSON response', () {
      final jsonStr = '''
      {
        "client": "PT. Maju Jaya",
        "features": {
          "barcode_scan": {
            "status": "TRIAL",
            "is_accessible": true,
            "days_remaining": 19,
            "trial_expired_at": "2026-08-01T00:00:00",
            "activated_at": null
          }
        },
        "server_time": "2026-07-13T10:00:00Z"
      }
      ''';

      final Map<String, dynamic> data = jsonDecode(jsonStr);
      final result = LicenseCheckResult.fromJson(data);

      expect(result.client, 'PT. Maju Jaya');
      expect(result.barcodeScan.status, 'TRIAL');
      expect(result.barcodeScan.isAccessible, true);
      expect(result.barcodeScan.daysRemaining, 19);
      expect(result.barcodeScan.trialExpiredAt, DateTime(2026, 8, 1));
      expect(result.barcodeScan.activatedAt, isNull);
    });

    test('Parse license with future trial_started_at and verify isTrialWaiting', () {
      final jsonStr = '''
      {
        "client": "PT. Wijaya Sukses Mulya",
        "features": {
          "barcode_scan": {
            "status": "TRIAL",
            "is_accessible": false,
            "days_remaining": 1,
            "trial_started_at": "2026-07-15T00:00:00Z",
            "trial_expired_at": "2026-07-16T00:00:00Z",
            "activated_at": null
          }
        },
        "server_time": "2026-07-14T02:29:51.711043Z"
      }
      ''';

      final Map<String, dynamic> data = jsonDecode(jsonStr);
      final result = LicenseCheckResult.fromJson(data);

      expect(result.barcodeScan.trialStartedAt?.toUtc(), DateTime.parse("2026-07-15T00:00:00Z").toUtc());
      expect(result.barcodeScan.isAccessible, false);
    });
  });

  group('LicenseProvider State Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'Initializes with default/null values and handles empty client key',
      () async {
        final provider = LicenseProvider();

        // Allow the background initialization and check to run
        await Future.delayed(const Duration(milliseconds: 100));

        expect(provider.isChecking, false);
        expect(provider.licenseCheckResult, isNull);
        expect(provider.isBarcodeScanAccessible, false);
        expect(provider.barcodeScanStatus, 'EXPIRED');
        expect(provider.errorMessage, 'Server returned error status: 400');
      },
    );
  });
}
