import 'dart:developer' as dev;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bootstrap/models/bootstrap_config.dart';
import '../../bootstrap/services/bootstrap_cache_service.dart';
import '../../bootstrap/services/bootstrap_service.dart';
import '../../bootstrap/utils/bootstrap_error_message.dart';

part 'login_event.dart';
part 'login_state.dart';

/// Resolves the company Odoo connection before showing credential input.
///
/// Fresh bootstrap data is authoritative. A last-known-good cache is used only
/// for temporary transport, rate-limit, server, or malformed-response failures.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  /// Creates a login bloc with optional services for deterministic tests.
  LoginBloc({
    BootstrapService? bootstrapService,
    BootstrapCacheService? cacheService,
  }) : _bootstrapService = bootstrapService ?? BootstrapService(),
       _cacheService = cacheService ?? BootstrapCacheService(),
       super(const LoginState()) {
    on<BootstrapRequested>(_onBootstrapRequested);
    on<BootstrapRetried>(_onBootstrapRetried);
  }

  final BootstrapService _bootstrapService;
  final BootstrapCacheService _cacheService;
  DateTime? _retryAllowedAt;

  /// Handles the first bootstrap request made when the login route opens.
  Future<void> _onBootstrapRequested(
    BootstrapRequested event,
    Emitter<LoginState> emit,
  ) async {
    await _loadBootstrap(emit);
  }

  /// Handles a user-initiated retry after a blocking bootstrap failure.
  Future<void> _onBootstrapRetried(
    BootstrapRetried event,
    Emitter<LoginState> emit,
  ) async {
    final retryAllowedAt = _retryAllowedAt;
    if (retryAllowedAt != null && DateTime.now().isBefore(retryAllowedAt)) {
      final remainingSeconds = retryAllowedAt
          .difference(DateTime.now())
          .inSeconds
          .clamp(1, 3600);
      emit(
        LoginState(
          status: LoginBootstrapStatus.failure,
          message:
              'Too many requests. Please try again in $remainingSeconds seconds.',
        ),
      );
      return;
    }
    _retryAllowedAt = null;
    await _loadBootstrap(emit);
  }

  /// Fetches fresh configuration and applies the documented cache policy.
  Future<void> _loadBootstrap(Emitter<LoginState> emit) async {
    if (state.isLoading) return;
    emit(const LoginState(status: LoginBootstrapStatus.loading));

    try {
      final config = await _bootstrapService.fetch();
      _retryAllowedAt = null;
      await _cacheService.save(config);
      emit(LoginState(status: LoginBootstrapStatus.ready, config: config));
    } on BootstrapException catch (error, stackTrace) {
      dev.log(
        'bootstrap_flow_failed kind=${error.kind}',
        name: 'LoginBloc',
        stackTrace: stackTrace,
      );

      if (error.kind == BootstrapFailureKind.rateLimited &&
          error.retryAfterSeconds != null &&
          error.retryAfterSeconds! > 0) {
        final retryDelay = error.retryAfterSeconds!.clamp(1, 3600);
        _retryAllowedAt = DateTime.now().add(Duration(seconds: retryDelay));
      } else {
        _retryAllowedAt = null;
      }

      if (!error.isAuthoritative) {
        final cachedConfig = await _cacheService.read();
        if (cachedConfig != null) {
          dev.log(
            'bootstrap_cache_used version=${cachedConfig.configVersion}',
            name: 'LoginBloc',
          );
          emit(
            LoginState(
              status: LoginBootstrapStatus.readyFromCache,
              config: cachedConfig,
              message:
                  'Unable to refresh company settings. Using the last saved configuration.',
            ),
          );
          return;
        }
      }

      emit(
        LoginState(
          status: LoginBootstrapStatus.failure,
          message: bootstrapFailureMessage(error.kind),
        ),
      );
    } catch (error, stackTrace) {
      dev.log(
        'bootstrap_flow_failed type=${error.runtimeType}',
        name: 'LoginBloc',
        stackTrace: stackTrace,
      );
      final cachedConfig = await _cacheService.read();
      if (cachedConfig != null) {
        emit(
          LoginState(
            status: LoginBootstrapStatus.readyFromCache,
            config: cachedConfig,
            message:
                'Unable to refresh company settings. Using the last saved configuration.',
          ),
        );
        return;
      }
      emit(
        const LoginState(
          status: LoginBootstrapStatus.failure,
          message:
              'Unable to load company settings. Check your connection and try again.',
        ),
      );
    }
  }

  /// Releases the HTTP client owned by the bootstrap service.
  @override
  Future<void> close() {
    _bootstrapService.close();
    return super.close();
  }
}
