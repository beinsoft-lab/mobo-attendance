import 'dart:developer' as dev;
import '../../../CommonWidgets/core/company/session/company_session_manager.dart';

/// Service responsible for fetching barcode (RFID/Badge Number) details from Odoo.
class BarcodeService {
  /// Fetches the barcode string for the current logged-in employee.
  ///
  /// Returns null if the employee record doesn't exist or barcode is not configured.
  Future<String?> fetchEmployeeBarcode() async {
    dev.log(
      'Starting Odoo RPC to get_my_barcode on res.users',
      name: 'BarcodeService',
    );

    try {
      final result = await CompanySessionManager.callKwWithCompany({
        'model': 'res.users',
        'method': 'get_my_barcode',
        'args': [],
        'kwargs': {},
      });

      dev.log('Received Odoo RPC response: $result', name: 'BarcodeService');

      if (result != null && result is Map) {
        final status = result['status'];
        if (status == 'success') {
          final barcode = result['barcode'];
          if (barcode != null && barcode is String && barcode.isNotEmpty) {
            dev.log(
              'Found barcode RFID value: $barcode',
              name: 'BarcodeService',
            );
            return barcode;
          } else {
            dev.log(
              'Warning: Barcode field is empty on employee record',
              name: 'BarcodeService',
            );
          }
        } else {
          final message = result['message'] ?? 'Unknown Odoo backend error';
          dev.log(
            'Error from get_my_barcode: $message',
            name: 'BarcodeService',
          );
          throw Exception(message);
        }
      } else {
        dev.log(
          'Warning: get_my_barcode returned invalid format: $result',
          name: 'BarcodeService',
        );
      }
    } catch (e) {
      dev.log(
        'Error during Odoo RPC fetch: $e',
        name: 'BarcodeService',
        error: e,
      );
      rethrow;
    }
    return null;
  }
}
