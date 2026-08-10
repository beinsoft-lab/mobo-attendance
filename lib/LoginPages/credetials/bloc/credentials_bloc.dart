import 'dart:convert';
import 'dart:developer' as dev;
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../CommonWidgets/core/company/services/company_session_service.dart';
import '../../../MainScreens/AppBars/services/common_storage_service.dart';
import '../../bootstrap/models/bootstrap_config.dart';
import '../../bootstrap/services/bootstrap_cache_service.dart';
import '../../bootstrap/services/bootstrap_service.dart';
import '../../bootstrap/utils/bootstrap_error_message.dart';
import '../../login/models/session_model.dart';
import '../pages/totp_page.dart';
import '../services/storage_service.dart';

part 'credentials_event.dart';

part 'credentials_state.dart';

/// Bloc responsible for handling login credential flow.
///
/// Responsibilities:
/// • Handles login submission
/// • Revalidates the locked bootstrap connection before Odoo authentication
/// • Manages password visibility toggle
/// • Stores session + account details
/// • Maintains URL login history
/// • Handles error formatting and navigation (like TOTP flow)
///
/// This acts as the business logic layer between UI and session services.
class CredentialsBloc extends Bloc<CredentialsEvent, CredentialsState> {
  /// Odoo session service used after bootstrap has been revalidated.
  final CompanySessionService sessionService;

  /// Persists the authenticated account with its active Odoo connection.
  final CommonStorageService commonStorageService;

  /// Fetches the latest company connection immediately before authentication.
  final BootstrapService _bootstrapService;

  /// Persists a successfully revalidated connection as one atomic value.
  final BootstrapCacheService _bootstrapCacheService;

  /// Prevents concurrent bootstrap and Odoo authentication attempts.
  bool _loginInProgress = false;

  /// Creates the credential bloc with optional bootstrap dependencies for tests.
  CredentialsBloc({
    required this.sessionService,
    required this.commonStorageService,
    BootstrapService? bootstrapService,
    BootstrapCacheService? bootstrapCacheService,
  }) : _bootstrapService =
           bootstrapService ??
           BootstrapService(timeout: const Duration(seconds: 5)),
       _bootstrapCacheService =
           bootstrapCacheService ?? BootstrapCacheService(),
       super(CredentialsState.initial()) {
    on<TogglePasswordVisibility>(_onTogglePasswordVisibility);
    on<SubmitLogin>(_onSubmitLogin);
    on<ClearErrorMessage>(_onClearErrorMessage);
  }

  void _onClearErrorMessage(
    ClearErrorMessage event,
    Emitter<CredentialsState> emit,
  ) {
    emit(state.copyWith(errorMessage: null));
  }

  void _onTogglePasswordVisibility(
    TogglePasswordVisibility event,
    Emitter<CredentialsState> emit,
  ) {
    emit(state.copyWith(isPasswordVisible: !state.isPasswordVisible));
  }

  /// Handles login submission process.
  ///
  /// Flow:
  /// 1. Revalidates the typed bootstrap connection
  /// 2. Blocks authoritative bootstrap failures or selects a safe fallback
  /// 3. Calls Odoo with the selected atomic URL/database pair
  /// 4. Saves login history and account data with the same pair
  /// 5. Updates UI state with a friendly result
  ///
  /// Also triggers TOTP navigation if server requires 2FA.
  Future<void> _onSubmitLogin(
    SubmitLogin event,
    Emitter<CredentialsState> emit,
  ) async {
    final context = event.context;
    if (_loginInProgress || !context.mounted) return;
    _loginInProgress = true;

    emit(state.copyWith(isLoading: true, errorMessage: null));
    var activeConfig = event.bootstrapConfig;

    try {
      try {
        activeConfig = await _resolveConfigForAuthentication(activeConfig);
      } on BootstrapException catch (error, stackTrace) {
        dev.log(
          'bootstrap_login_revalidation_blocked kind=${error.kind} status=${error.statusCode}',
          name: 'CredentialsBloc',
          stackTrace: stackTrace,
        );
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: bootstrapFailureMessage(error.kind),
          ),
        );
        return;
      }
      if (!context.mounted) return;

      final connectionUri = Uri.parse(activeConfig.odooBaseUrl);
      final protocol = '${connectionUri.scheme}://';
      final authority = connectionUri.authority;

      final success = await sessionService.loginAndSaveSession(
        serverUrl: activeConfig.odooBaseUrl,
        database: activeConfig.odooDatabase,
        userLogin: event.username.trim(),
        password: event.password.trim(),
      );
      await _saveUrlHistory(
        protocol: protocol,
        url: authority,
        database: activeConfig.odooDatabase,
        username: event.username.trim(),
      );

      if (!success) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Authentication failed.',
          ),
        );
        return;
      }

      final session = await sessionService.getCurrentSession();
      await StorageService().clearAccounts();
      await commonStorageService.saveAccount({
        'userName': session?.userName,
        'userLogin': session?.userLogin,
        'userId': session?.userId,
        'sessionId': session?.sessionId,
        'serverVersion': session?.serverVersion,
        'userLang': session?.userLang,
        'partnerId': session?.partnerId,
        'userTimezone': session?.userTimezone,
        'companyId': session?.companyId,
        'companyName': session?.companyName,
        'isSystem': session?.isSystem,
        'url': activeConfig.odooBaseUrl,
        'database': activeConfig.odooDatabase,
        'image': '',
      });

      emit(
        state.copyWith(isLoading: false, loginSuccess: true, session: session),
      );
    } catch (e, stackTrace) {
      dev.log(
        'odoo_login_failed type=${e.runtimeType}',
        name: 'CredentialsBloc',
        stackTrace: stackTrace,
      );
      final message = await _formatError(e, event, activeConfig);
      emit(state.copyWith(isLoading: false, errorMessage: message));
    } finally {
      _loginInProgress = false;
    }
  }

  /// Resolves the freshest safe connection immediately before Odoo login.
  ///
  /// Successful responses are used even if cache persistence fails. Temporary
  /// bootstrap failures retain [currentConfig], while authoritative client or
  /// configuration failures are rethrown to block Odoo authentication.
  Future<BootstrapConfig> _resolveConfigForAuthentication(
    BootstrapConfig currentConfig,
  ) async {
    dev.log(
      'bootstrap_login_revalidation_started version=${currentConfig.configVersion}',
      name: 'CredentialsBloc',
    );

    try {
      final freshConfig = await _bootstrapService.fetch();
      final changed =
          freshConfig.configVersion != currentConfig.configVersion ||
          freshConfig.odooBaseUrl != currentConfig.odooBaseUrl ||
          freshConfig.odooDatabase != currentConfig.odooDatabase;

      if (changed) {
        dev.log(
          'bootstrap_login_config_changed old_version=${currentConfig.configVersion} new_version=${freshConfig.configVersion}',
          name: 'CredentialsBloc',
        );
      }

      try {
        await _bootstrapCacheService.save(freshConfig);
      } catch (error, stackTrace) {
        dev.log(
          'bootstrap_cache_save_failed type=${error.runtimeType}',
          name: 'CredentialsBloc',
          stackTrace: stackTrace,
        );
      }

      dev.log(
        'bootstrap_login_revalidation_succeeded version=${freshConfig.configVersion}',
        name: 'CredentialsBloc',
      );
      return freshConfig;
    } on BootstrapException catch (error, stackTrace) {
      if (error.isAuthoritative) rethrow;

      dev.log(
        'bootstrap_login_revalidation_fallback kind=${error.kind} status=${error.statusCode}',
        name: 'CredentialsBloc',
        stackTrace: stackTrace,
      );
      return currentConfig;
    } catch (error, stackTrace) {
      dev.log(
        'bootstrap_login_revalidation_fallback type=${error.runtimeType}',
        name: 'CredentialsBloc',
        stackTrace: stackTrace,
      );
      return currentConfig;
    }
  }

  /// Saves recently used login URLs into local storage.
  ///
  /// Features:
  /// • Maintains latest 10 login entries
  /// • Removes duplicates
  /// • Normalizes protocol (http / https)
  /// • Stores database + username for quick login reuse
  Future<void> _saveUrlHistory({
    required String protocol,
    required String url,
    required String database,
    required String username,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('urlHistory') ?? [];

    String finalProtocol = protocol;
    String finalUrl = url.trim();

    if (finalUrl.startsWith('https://')) {
      finalProtocol = 'https://';
      finalUrl = finalUrl.replaceFirst('https://', '');
    } else if (finalUrl.startsWith('http://')) {
      finalProtocol = 'http://';
      finalUrl = finalUrl.replaceFirst('http://', '');
    }

    final entry = jsonEncode({
      'protocol': finalProtocol,
      'url': finalUrl,
      'db': database,
      'username': username,
    });

    history.removeWhere((entry) {
      try {
        final decoded = jsonDecode(entry);
        return decoded is! Map ||
            (decoded['url'] == finalUrl &&
                decoded['protocol'] == finalProtocol);
      } catch (error, stackTrace) {
        dev.log(
          'login_history_entry_invalid type=${error.runtimeType}',
          name: 'CredentialsBloc',
          stackTrace: stackTrace,
        );
        return true;
      }
    });

    history.insert(0, entry);
    await prefs.setStringList('urlHistory', history.take(10).toList());
  }

  /// Converts raw login errors into user-friendly messages.
  ///
  /// Handles:
  /// • Authentication errors
  /// • Network failures
  /// • Server configuration issues
  /// • Database not found errors
  /// • SSL / certificate issues
  ///
  /// Also detects 2FA requirement and navigates to TOTP screen.
  Future<String> _formatError(
    dynamic error,
    SubmitLogin event,
    BootstrapConfig activeConfig,
  ) async {
    final errorStr = error.toString().toLowerCase();

    final context = event.context;
    final connectionUri = Uri.parse(activeConfig.odooBaseUrl);
    final protocol = '${connectionUri.scheme}://';

    if (errorStr.contains('null') ||
        errorStr.contains('two factor') ||
        errorStr.contains('2fa')) {
      await StorageService().clearAccounts();
      if (context.mounted) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => TotpPage(
              protocol: protocol,
              serverUrl: activeConfig.odooBaseUrl,
              database: activeConfig.odooDatabase,
              username: event.username.trim(),
              password: event.password.trim(),
            ),
          ),
        );
      }
    }

    if (errorStr.contains('accessdenied') ||
        errorStr.contains('wrong login/password') ||
        errorStr.contains('invalid login') ||
        errorStr.contains('{code: 200') && errorStr.contains('accessdenied')) {
      return 'Incorrect username or password. Please check your login credentials.';
    } else if (errorStr.contains('html instead of json') ||
        errorStr.contains('formatexception')) {
      return 'Server configuration issue. This may not be an Odoo server or the URL is incorrect.';
    } else if (errorStr.contains('invalid login') ||
        errorStr.contains('wrong credentials')) {
      return 'Incorrect username or password. Please check your login credentials.';
    } else if (errorStr.contains('user not found') ||
        errorStr.contains('no such user')) {
      return 'User account not found. Please check your email address or contact your administrator.';
    } else if (errorStr.contains('database') &&
        errorStr.contains('not found')) {
      return 'Selected database is not available. Please choose a different database.';
    } else if (errorStr.contains('network') ||
        errorStr.contains('socket') ||
        errorStr.contains('connection refused')) {
      return 'The attendance server is temporarily unavailable. Please try again later.';
    } else if (errorStr.contains('timeout')) {
      return 'The attendance server is temporarily unavailable. Please try again later.';
    } else if (errorStr.contains('unauthorized') || errorStr.contains('403')) {
      return 'Access denied. Your account may not have permission to access this database.';
    } else if (errorStr.contains('server') || errorStr.contains('500')) {
      return 'Server error occurred. Please try again later or contact your administrator.';
    } else if (errorStr.contains('ssl') || errorStr.contains('certificate')) {
      return 'SSL connection failed. Try using HTTP instead of HTTPS.';
    } else if (errorStr.contains('null')) {
      return '';
    } else {
      return 'Login failed. Please check your credentials and server settings.';
    }
  }

  /// Releases the HTTP resources used for pre-authentication revalidation.
  @override
  Future<void> close() {
    _bootstrapService.close();
    return super.close();
  }
}
