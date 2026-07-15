import 'dart:convert';
import 'dart:developer' as dev;
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../../CommonWidgets/core/company/session/company_session_manager.dart';

class ScanResult {
  final bool success;
  final String message;
  final String? employeeName;
  final String? attendanceState; // 'checked_in' or 'checked_out'

  ScanResult({
    required this.success,
    required this.message,
    this.employeeName,
    this.attendanceState,
  });
}

class SupervisorScannerService {
  String _normalizeDate(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime.toUtc());
  }

  /// Collects current GPS coordinates, IP address, browser/device info, and mode.
  Future<Map<String, dynamic>> _getDeviceMetadata() async {
    double? latitude;
    double? longitude;
    String? ipAddress;

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        // Try getting last known position first (instant lookup)
        Position? lastPosition = await Geolocator.getLastKnownPosition();
        if (lastPosition != null) {
          latitude = lastPosition.latitude;
          longitude = lastPosition.longitude;
        } else {
          // If no last known position, query with a short 2-second timeout to prevent scanning lags in poor signal zones
          Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 2),
          );
          latitude = position.latitude;
          longitude = position.longitude;
        }
      }
    } catch (e) {
      dev.log(
        'Error getting location for scanner: $e',
        name: 'SupervisorScannerService',
      );
    }

    try {
      // Fetch public IP with a short 2-second timeout to prevent scanning lags in poor signal zones
      final response = await http
          .get(Uri.parse("https://api.ipify.org?format=json"))
          .timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        ipAddress = jsonDecode(response.body)["ip"];
      }
    } catch (e) {
      dev.log(
        'Error getting IP for scanner: $e',
        name: 'SupervisorScannerService',
      );
    }

    return {
      'latitude': latitude,
      'longitude': longitude,
      'ip_address': ipAddress,
      'browser': 'WSM Mobile App',
      'mode': 'kiosk',
    };
  }

  /// Main entry point for barcode attendance verification.
  ///
  /// Employs a robust fallback mechanism:
  /// 0. Try custom Odoo `scan_barcode_attendance` RPC call (uses sudo to allow all roles).
  /// 1. Try standard Odoo `attendance_scan` RPC call.
  /// 2. If not supported, try finding the employee and calling `attendance_manual`.
  /// 3. If still failing, perform direct CRUD on `hr.attendance`.
  Future<ScanResult> processBarcodeScan(String barcode) async {
    try {
      dev.log(
        'Starting barcode scan processing for: $barcode',
        name: 'SupervisorScannerService',
      );

      // --- LEVEL 0: scan_barcode_attendance (sudo) ---
      try {
        final metadata = await _getDeviceMetadata();
        final result = await CompanySessionManager.callKwWithCompany({
          'model': 'res.users',
          'method': 'scan_barcode_attendance',
          'args': [barcode],
          'kwargs': {
            'latitude': metadata['latitude'] ?? false,
            'longitude': metadata['longitude'] ?? false,
            'ip_address': metadata['ip_address'] ?? false,
            'browser': metadata['browser'] ?? 'WSM Mobile App',
            'mode': metadata['mode'] ?? 'kiosk',
          },
        });

        dev.log(
          'Level 0 scan_barcode_attendance result: $result',
          name: 'SupervisorScannerService',
        );

        if (result is Map) {
          if (result['status'] == 'success') {
            final employeeName =
                result['employee_name']?.toString() ?? 'Employee';
            final state =
                result['attendance_state']?.toString() ?? 'checked_in';

            return ScanResult(
              success: true,
              message: state == 'checked_in'
                  ? 'Successfully checked in'
                  : 'Successfully checked out',
              employeeName: employeeName,
              attendanceState: state,
            );
          } else if (result['status'] == 'error') {
            return ScanResult(
              success: false,
              message:
                  result['message']?.toString() ??
                  'Failed to record attendance',
            );
          }
        }
      } catch (e) {
        dev.log(
          'Level 0 scan_barcode_attendance failed: $e. Proceeding to standard Level 1.',
          name: 'SupervisorScannerService',
        );
      }

      // --- LEVEL 1: attendance_scan ---
      try {
        final result = await CompanySessionManager.callKwWithCompany({
          'model': 'hr.employee',
          'method': 'attendance_scan',
          'args': [barcode],
          'kwargs': {},
        });

        dev.log(
          'Level 1 attendance_scan result: $result',
          name: 'SupervisorScannerService',
        );

        if (result is Map) {
          if (result.containsKey('warning')) {
            final warningMsg =
                result['warning']?.toString() ?? 'Unknown warning';
            dev.log(
              'Warning from attendance_scan: $warningMsg',
              name: 'SupervisorScannerService',
            );
            // Try fallback if warning suggests method/employee issue
          } else {
            // Success! Parse employee name and new state if available
            final employeeName =
                result['employee_name']?.toString() ?? 'Employee';
            final state =
                result['attendance_state']?.toString() ??
                (result['attendance']?['check_out'] == null
                    ? 'checked_in'
                    : 'checked_out');

            return ScanResult(
              success: true,
              message: state == 'checked_in'
                  ? 'Successfully checked in'
                  : 'Successfully checked out',
              employeeName: employeeName,
              attendanceState: state,
            );
          }
        }
      } catch (e) {
        dev.log(
          'Level 1 attendance_scan failed: $e. Proceeding to Level 2.',
          name: 'SupervisorScannerService',
        );
      }

      // --- LEVEL 2: search employee + attendance_manual ---
      Map<String, dynamic>? employee;
      try {
        final employeeResult = await CompanySessionManager.callKwWithCompany({
          'model': 'hr.employee',
          'method': 'search_read',
          'args': [
            [
              ['barcode', '=', barcode],
            ],
          ],
          'kwargs': {
            'fields': ['id', 'name', 'attendance_state'],
            'limit': 1,
          },
        });

        if (employeeResult != null &&
            employeeResult is List &&
            employeeResult.isNotEmpty) {
          employee = Map<String, dynamic>.from(employeeResult[0]);
        }
      } catch (e) {
        dev.log(
          'Failed to search employee by barcode: $e',
          name: 'SupervisorScannerService',
        );
      }

      if (employee == null) {
        return ScanResult(
          success: false,
          message: 'Employee not found with this barcode.',
        );
      }

      final int employeeId = employee['id'];
      final String employeeName = employee['name'] ?? 'Employee';
      final String currentState = employee['attendance_state'] ?? 'checked_out';

      try {
        final manualResult = await CompanySessionManager.callKwWithCompany({
          'model': 'hr.employee',
          'method': 'attendance_manual',
          'args': [
            [employeeId],
            'hr_attendance.hr_attendance_action_my_attendances',
          ],
          'kwargs': {},
        });

        dev.log(
          'Level 2 attendance_manual result: $manualResult',
          name: 'SupervisorScannerService',
        );

        final newState = currentState == 'checked_in'
            ? 'checked_out'
            : 'checked_in';
        return ScanResult(
          success: true,
          message: newState == 'checked_in'
              ? 'Successfully checked in'
              : 'Successfully checked out',
          employeeName: employeeName,
          attendanceState: newState,
        );
      } catch (e) {
        dev.log(
          'Level 2 attendance_manual failed: $e. Proceeding to Level 3 direct CRUD.',
          name: 'SupervisorScannerService',
        );
      }

      // --- LEVEL 3: Direct CRUD on hr.attendance ---
      try {
        final activeAttendance = await CompanySessionManager.callKwWithCompany({
          'model': 'hr.attendance',
          'method': 'search_read',
          'args': [],
          'kwargs': {
            'domain': [
              ['employee_id', '=', employeeId],
              ['check_out', '=', false],
            ],
            'fields': ['id'],
            'limit': 1,
          },
        });

        final nowStr = _normalizeDate(DateTime.now());

        if (activeAttendance != null &&
            activeAttendance is List &&
            activeAttendance.isNotEmpty) {
          // Employee is checked in, so check them out
          final attendanceId = activeAttendance[0]['id'];
          await CompanySessionManager.callKwWithCompany({
            'model': 'hr.attendance',
            'method': 'write',
            'args': [
              [attendanceId],
              {'check_out': nowStr},
            ],
            'kwargs': {},
          });

          return ScanResult(
            success: true,
            message: 'Successfully checked out (CRUD)',
            employeeName: employeeName,
            attendanceState: 'checked_out',
          );
        } else {
          // Employee is checked out, so check them in
          await CompanySessionManager.callKwWithCompany({
            'model': 'hr.attendance',
            'method': 'create',
            'args': [
              {'employee_id': employeeId, 'check_in': nowStr},
            ],
            'kwargs': {},
          });

          return ScanResult(
            success: true,
            message: 'Successfully checked in (CRUD)',
            employeeName: employeeName,
            attendanceState: 'checked_in',
          );
        }
      } catch (e) {
        dev.log(
          'Level 3 direct CRUD failed: $e',
          name: 'SupervisorScannerService',
        );
        return ScanResult(
          success: false,
          message: 'Failed to record attendance in backend: $e',
        );
      }
    } catch (e) {
      dev.log(
        'Unhandled error in processBarcodeScan: $e',
        name: 'SupervisorScannerService',
      );
      return ScanResult(success: false, message: 'Something went wrong: $e');
    }
  }
}
