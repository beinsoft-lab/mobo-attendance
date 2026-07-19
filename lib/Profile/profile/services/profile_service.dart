import 'package:shared_preferences/shared_preferences.dart';

import '../../../CommonWidgets/core/company/session/company_session_manager.dart';
import '../models/profile.dart';

/// Service responsible for all profile-related API interactions with the backend
/// (typically an Odoo instance via XML-RPC / JSON-RPC through CompanySessionManager).
///
/// Handles:
/// - Loading current user's profile data
/// - Updating basic profile fields (name, email, phone, image, etc.)
/// - Updating address-related fields (street, state, country)
/// - Fetching dropdown data for countries and states
///
/// All methods assume an active session is available via [CompanySessionManager].
/// Throws exceptions or returns error maps on failure.
class ProfileService {
  /// Ensures there's an active session before any API call.
  /// Call this method before using any other method in this service.
  ///
  /// Throws [Exception] if no session is found.
  Future<void> initializeClient() async {
    final session = await CompanySessionManager.getCurrentSession();
    if (session == null) throw Exception("No active session");
  }

  /// Parses the major version number from a server version string.
  int parseMajorVersion(String serverVersion) {
    final match = RegExp(r'\d+').firstMatch(serverVersion);
    if (match != null) {
      return int.tryParse(match.group(0)!) ?? 0;
    }
    return 0;
  }

  /// Loads the current authenticated user's profile data.
  ///
  /// Prefers using `res.partner` using partnerId if available to bypass res.users restrictions.
  /// Otherwise, falls back to `res.users` with userId.
  ///
  /// Returns a list of [Profile] objects (usually 0 or 1 item).
  /// Returns empty list if no data or on error.
  Future<List<Profile>> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    int userId = prefs.getInt('userId') ?? 0;
    int partnerId = prefs.getInt('partnerId') ?? 0;

    final String serverVersion = prefs.getString('serverVersion') ?? '0';
    final int version = parseMajorVersion(serverVersion);

    final bool usePartnerModel = partnerId > 0;
    final String modelName = usePartnerModel ? 'res.partner' : 'res.users';
    final int searchId = usePartnerModel ? partnerId : userId;

    String mobile;
    if (usePartnerModel) {
      mobile = 'mobile';
    } else {
      if (version < 18) {
        mobile = 'mobile';
      } else {
        mobile = 'mobile_phone';
      }
    }

    final details = [
      'id',
      'name',
      'phone',
      'email',
      'contact_address',
      'company_id',
      'street',
      'street2',
      'state_id',
      'country_id',
      'image_1920',
      'website',
      'function',
      mobile,
    ];

    dynamic response;
    try {
      response = await CompanySessionManager.callKwWithCompany({
        'model': modelName,
        'method': 'search_read',
        'args': [
          [
            ['id', '=', searchId],
          ],
        ],
        'kwargs': {'fields': details},
      });
    } catch (e) {
      final errText = e.toString();
      if (errText.contains(mobile) || errText.contains('mobile')) {
        // Self-heal: retry without mobile field
        details.remove(mobile);
        if (details.contains('mobile')) details.remove('mobile');
        response = await CompanySessionManager.callKwWithCompany({
          'model': modelName,
          'method': 'search_read',
          'args': [
            [
              ['id', '=', searchId],
            ],
          ],
          'kwargs': {'fields': details},
        });
      } else {
        rethrow;
      }
    }

    final profileItems = response is List ? response : [];

    final normalizedItems = profileItems.map((item) {
      final map = Map<String, dynamic>.from(item);
      if (usePartnerModel && mobile == 'mobile' && item.containsKey('mobile')) {
        // Ensure the factory gets it under 'mobile' key
        map['mobile'] = item['mobile'];
      }
      return map;
    }).toList();

    return normalizedItems.map((item) => Profile.fromJson(item)).toList();
  }

  /// Updates the current user's profile fields.
  ///
  /// Prefers using `res.partner` using partnerId if available to bypass res.users restrictions.
  /// Otherwise, falls back to `res.users` with userId.
  ///
  /// Returns:
  ///   - `{'success': true, 'error': null}` on success
  ///   - `{'success': false, 'error': '...'}`
  Future<Map<String, dynamic>> updateUserProfile(
    Map<String, dynamic> data,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      int userId = prefs.getInt('userId') ?? 0;
      int partnerId = prefs.getInt('partnerId') ?? 0;

      final bool usePartnerModel = partnerId > 0;
      final String modelName = usePartnerModel ? 'res.partner' : 'res.users';
      final int writeId = usePartnerModel ? partnerId : userId;

      try {
        final result = await CompanySessionManager.callKwWithCompany({
          'model': modelName,
          'method': 'write',
          'args': [
            [writeId],
            data,
          ],
          'kwargs': {},
        });
        return {'success': result == true, 'error': null};
      } catch (e) {
        final errText = e.toString();
        if (errText.contains('mobile') || errText.contains('mobile_phone')) {
          // Self-heal: retry without mobile fields
          final sanitizedData = Map<String, dynamic>.from(data);
          sanitizedData.remove('mobile');
          sanitizedData.remove('mobile_phone');
          final result = await CompanySessionManager.callKwWithCompany({
            'model': modelName,
            'method': 'write',
            'args': [
              [writeId],
              sanitizedData,
            ],
            'kwargs': {},
          });
          return {'success': result == true, 'error': null};
        } else {
          rethrow;
        }
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Specialized method to update address-related fields on the current user.
  ///
  /// Prefers using `res.partner` using partnerId if available to bypass res.users restrictions.
  /// Otherwise, falls back to `res.users` with userId.
  ///
  /// Returns same format as [updateUserProfile].
  Future<Map<String, dynamic>> updateUserAddress(
    Map<String, dynamic> data,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      int userId = prefs.getInt('userId') ?? 0;
      int partnerId = prefs.getInt('partnerId') ?? 0;

      final bool usePartnerModel = partnerId > 0;
      final String modelName = usePartnerModel ? 'res.partner' : 'res.users';
      final int writeId = usePartnerModel ? partnerId : userId;

      final result = await CompanySessionManager.callKwWithCompany({
        'model': modelName,
        'method': 'write',
        'args': [
          [writeId],
          data,
        ],
        'kwargs': {},
      });
      return {'success': result == true, 'error': null};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Fetches all countries from `res.country` model.
  ///
  /// Returns list of maps like:
  ///   [{'id': 1, 'name': 'India'}, ...]
  Future<List<Map<String, dynamic>>> fetchCountries() async {
    final result = await CompanySessionManager.callKwWithCompany({
      'model': 'res.country',
      'method': 'search_read',
      'args': [[]],
      'kwargs': {
        'fields': ['id', 'name'],
      },
    });

    if (result is List) {
      return List<Map<String, dynamic>>.from(result);
    } else {
      return [];
    }
  }

  /// Fetches all states/provinces from `res.country.state`.
  ///
  /// Returns list of maps like:
  ///   [{'id': 12, 'name': 'Kerala'}, ...]
  ///
  /// Note: In real apps you usually want to filter by country
  /// (add domain `[('country_id', '=', selectedCountryId)]`).
  /// This implementation fetches everything for simplicity.
  Future<List<Map<String, dynamic>>> fetchStates() async {
    final result = await CompanySessionManager.callKwWithCompany({
      'model': 'res.country.state',
      'method': 'search_read',
      'args': [[]],
      'kwargs': {
        'fields': ['id', 'name'],
      },
    });

    if (result is List) {
      return List<Map<String, dynamic>>.from(result);
    } else {
      return [];
    }
  }
}
