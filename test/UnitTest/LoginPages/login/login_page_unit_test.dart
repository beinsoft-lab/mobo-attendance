import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/models/bootstrap_config.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_cache_service.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_service.dart';
import 'package:mobo_attendance/LoginPages/login/bloc/login_bloc.dart';
import 'package:mocktail/mocktail.dart';

class MockBootstrapService extends Mock implements BootstrapService {}

class MockBootstrapCacheService extends Mock implements BootstrapCacheService {}

void main() {
  late MockBootstrapService bootstrapService;
  late MockBootstrapCacheService cacheService;
  late BootstrapConfig config;

  setUpAll(() {
    registerFallbackValue(
      BootstrapConfig(
        clientName: 'Fallback',
        odooBaseUrl: 'https://fallback.example.com',
        odooDatabase: 'fallback',
        configVersion: 1,
        configUpdatedAt: DateTime.utc(2026),
        serverTime: DateTime.utc(2026),
      ),
    );
  });

  setUp(() {
    bootstrapService = MockBootstrapService();
    cacheService = MockBootstrapCacheService();
    config = BootstrapConfig(
      clientName: 'PT Test',
      odooBaseUrl: 'https://attendance.example.com',
      odooDatabase: 'attendance_prod',
      configVersion: 2,
      configUpdatedAt: DateTime.utc(2026, 8, 8),
      serverTime: DateTime.utc(2026, 8, 8, 1),
    );
    when(() => bootstrapService.close()).thenReturn(null);
  });

  group('LoginBloc bootstrap flow', () {
    blocTest<LoginBloc, LoginState>(
      'caches a fresh response and exposes credentials',
      build: () {
        when(() => bootstrapService.fetch()).thenAnswer((_) async => config);
        when(() => cacheService.save(any())).thenAnswer((_) async {});
        return LoginBloc(
          bootstrapService: bootstrapService,
          cacheService: cacheService,
        );
      },
      act: (bloc) => bloc.add(const BootstrapRequested()),
      expect: () => [
        const LoginState(status: LoginBootstrapStatus.loading),
        LoginState(status: LoginBootstrapStatus.ready, config: config),
      ],
      verify: (_) {
        verify(() => bootstrapService.fetch()).called(1);
        verify(() => cacheService.save(config)).called(1);
      },
    );

    blocTest<LoginBloc, LoginState>(
      'uses last-known-good configuration for a temporary failure',
      build: () {
        when(
          () => bootstrapService.fetch(),
        ).thenThrow(const BootstrapException(BootstrapFailureKind.network));
        when(() => cacheService.read()).thenAnswer((_) async => config);
        return LoginBloc(
          bootstrapService: bootstrapService,
          cacheService: cacheService,
        );
      },
      act: (bloc) => bloc.add(const BootstrapRequested()),
      expect: () => [
        const LoginState(status: LoginBootstrapStatus.loading),
        LoginState(
          status: LoginBootstrapStatus.readyFromCache,
          config: config,
          message:
              'Unable to refresh company settings. Using the last saved configuration.',
        ),
      ],
      verify: (_) {
        verify(() => cacheService.read()).called(1);
      },
    );

    blocTest<LoginBloc, LoginState>(
      'does not use cache when the client is inactive or unknown',
      build: () {
        when(() => bootstrapService.fetch()).thenThrow(
          const BootstrapException(
            BootstrapFailureKind.clientUnavailable,
            statusCode: 404,
          ),
        );
        return LoginBloc(
          bootstrapService: bootstrapService,
          cacheService: cacheService,
        );
      },
      act: (bloc) => bloc.add(const BootstrapRequested()),
      expect: () => [
        const LoginState(status: LoginBootstrapStatus.loading),
        const LoginState(
          status: LoginBootstrapStatus.failure,
          message:
              'This application is not registered or has been disabled. Please contact your administrator.',
        ),
      ],
      verify: (_) {
        verifyNever(() => cacheService.read());
      },
    );

    blocTest<LoginBloc, LoginState>(
      'shows a retryable error when network and cache are unavailable',
      build: () {
        when(
          () => bootstrapService.fetch(),
        ).thenThrow(const BootstrapException(BootstrapFailureKind.network));
        when(() => cacheService.read()).thenAnswer((_) async => null);
        return LoginBloc(
          bootstrapService: bootstrapService,
          cacheService: cacheService,
        );
      },
      act: (bloc) => bloc.add(const BootstrapRequested()),
      expect: () => [
        const LoginState(status: LoginBootstrapStatus.loading),
        const LoginState(
          status: LoginBootstrapStatus.failure,
          message:
              'Unable to load company settings. Check your connection and try again.',
        ),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'blocks an immediate retry while Retry-After is active',
      build: () {
        when(() => bootstrapService.fetch()).thenThrow(
          const BootstrapException(
            BootstrapFailureKind.rateLimited,
            statusCode: 429,
            retryAfterSeconds: 30,
          ),
        );
        when(() => cacheService.read()).thenAnswer((_) async => null);
        return LoginBloc(
          bootstrapService: bootstrapService,
          cacheService: cacheService,
        );
      },
      act: (bloc) async {
        bloc.add(const BootstrapRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BootstrapRetried());
      },
      expect: () => [
        const LoginState(status: LoginBootstrapStatus.loading),
        const LoginState(
          status: LoginBootstrapStatus.failure,
          message: 'Too many requests. Please wait a moment and try again.',
        ),
        isA<LoginState>()
            .having(
              (state) => state.status,
              'status',
              LoginBootstrapStatus.failure,
            )
            .having(
              (state) => state.message,
              'message',
              startsWith('Too many requests. Please try again in '),
            ),
      ],
      verify: (_) {
        verify(() => bootstrapService.fetch()).called(1);
      },
    );
  });
}
