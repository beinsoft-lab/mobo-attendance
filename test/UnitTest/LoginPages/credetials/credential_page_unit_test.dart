import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobo_attendance/CommonWidgets/core/company/services/company_session_service.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/models/bootstrap_config.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_cache_service.dart';
import 'package:mobo_attendance/LoginPages/bootstrap/services/bootstrap_service.dart';
import 'package:mobo_attendance/LoginPages/credetials/bloc/credentials_bloc.dart';
import 'package:mobo_attendance/LoginPages/login/models/session_model.dart';
import 'package:mobo_attendance/MainScreens/AppBars/services/common_storage_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockCompanySessionService extends Mock implements CompanySessionService {}

class MockCommonStorageService extends Mock implements CommonStorageService {}

class MockBootstrapService extends Mock implements BootstrapService {}

class MockBootstrapCacheService extends Mock implements BootstrapCacheService {}

class FakeBuildContext extends Fake implements BuildContext {
  @override
  bool get mounted => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockCompanySessionService sessionService;
  late MockCommonStorageService storageService;
  late MockBootstrapService bootstrapService;
  late MockBootstrapCacheService bootstrapCacheService;
  late BootstrapConfig currentConfig;
  late BootstrapConfig freshConfig;

  setUpAll(() {
    registerFallbackValue(FakeBuildContext());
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
    SharedPreferences.setMockInitialValues({});
    sessionService = MockCompanySessionService();
    storageService = MockCommonStorageService();
    bootstrapService = MockBootstrapService();
    bootstrapCacheService = MockBootstrapCacheService();
    currentConfig = BootstrapConfig(
      clientName: 'PT Test',
      odooBaseUrl: 'https://old-attendance.example.com',
      odooDatabase: 'attendance_v1',
      configVersion: 1,
      configUpdatedAt: DateTime.utc(2026, 8, 8),
      serverTime: DateTime.utc(2026, 8, 8, 1),
    );
    freshConfig = BootstrapConfig(
      clientName: 'PT Test',
      odooBaseUrl: 'https://new-attendance.example.com',
      odooDatabase: 'attendance_v2',
      configVersion: 2,
      configUpdatedAt: DateTime.utc(2026, 8, 8, 2),
      serverTime: DateTime.utc(2026, 8, 8, 3),
    );

    when(() => bootstrapService.close()).thenReturn(null);
    when(() => bootstrapService.fetch()).thenAnswer((_) async => currentConfig);
    when(() => bootstrapCacheService.save(any())).thenAnswer((_) async {});
  });

  CredentialsBloc buildBloc() {
    return CredentialsBloc(
      sessionService: sessionService,
      commonStorageService: storageService,
      bootstrapService: bootstrapService,
      bootstrapCacheService: bootstrapCacheService,
    );
  }

  SubmitLogin submit(BootstrapConfig config) {
    return SubmitLogin(
      context: FakeBuildContext(),
      bootstrapConfig: config,
      username: 'admin',
      password: 'admin',
    );
  }

  void stubSuccessfulOdooLogin() {
    when(
      () => sessionService.loginAndSaveSession(
        serverUrl: any(named: 'serverUrl'),
        database: any(named: 'database'),
        userLogin: any(named: 'userLogin'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => true);
    when(() => sessionService.getCurrentSession()).thenAnswer(
      (_) async => SessionModel(
        userName: 'John',
        userLogin: 'john',
        userId: 1,
        sessionId: 'abc',
        serverVersion: '17.0',
        userLang: 'en',
        partnerId: 10,
        userTimezone: 'UTC',
        companyId: 1,
        companyName: 'Test Company',
        isSystem: false,
      ),
    );
    when(() => storageService.saveAccount(any())).thenAnswer((_) async => {});
  }

  group('CredentialsBloc bootstrap revalidation', () {
    blocTest<CredentialsBloc, CredentialsState>(
      'uses a fresh unchanged configuration for Odoo login',
      build: () {
        stubSuccessfulOdooLogin();
        return buildBloc();
      },
      act: (bloc) => bloc.add(submit(currentConfig)),
      expect: () => [
        CredentialsState.initial().copyWith(
          isLoading: true,
          errorMessage: null,
        ),
        isA<CredentialsState>()
            .having((state) => state.isLoading, 'isLoading', false)
            .having((state) => state.loginSuccess, 'loginSuccess', true)
            .having((state) => state.session, 'session', isNotNull),
      ],
      verify: (_) {
        verify(() => bootstrapService.fetch()).called(1);
        verify(() => bootstrapCacheService.save(currentConfig)).called(1);
        verify(
          () => sessionService.loginAndSaveSession(
            serverUrl: currentConfig.odooBaseUrl,
            database: currentConfig.odooDatabase,
            userLogin: 'admin',
            password: 'admin',
          ),
        ).called(1);
      },
    );

    blocTest<CredentialsBloc, CredentialsState>(
      'uses a changed fresh pair in the same login attempt',
      build: () {
        when(
          () => bootstrapService.fetch(),
        ).thenAnswer((_) async => freshConfig);
        stubSuccessfulOdooLogin();
        return buildBloc();
      },
      act: (bloc) => bloc.add(submit(currentConfig)),
      expect: () => [
        isA<CredentialsState>().having(
          (state) => state.isLoading,
          'isLoading',
          true,
        ),
        isA<CredentialsState>().having(
          (state) => state.loginSuccess,
          'loginSuccess',
          true,
        ),
      ],
      verify: (_) {
        verify(() => bootstrapCacheService.save(freshConfig)).called(1);
        verify(
          () => sessionService.loginAndSaveSession(
            serverUrl: freshConfig.odooBaseUrl,
            database: freshConfig.odooDatabase,
            userLogin: 'admin',
            password: 'admin',
          ),
        ).called(1);
        final account =
            verify(
                  () => storageService.saveAccount(captureAny()),
                ).captured.single
                as Map<String, dynamic>;
        expect(account['url'], freshConfig.odooBaseUrl);
        expect(account['database'], freshConfig.odooDatabase);
      },
    );

    blocTest<CredentialsBloc, CredentialsState>(
      'uses a fresh changed pair even when its version is unchanged',
      build: () {
        final changedPair = BootstrapConfig(
          clientName: currentConfig.clientName,
          odooBaseUrl: freshConfig.odooBaseUrl,
          odooDatabase: freshConfig.odooDatabase,
          configVersion: currentConfig.configVersion,
          configUpdatedAt: freshConfig.configUpdatedAt,
          serverTime: freshConfig.serverTime,
        );
        when(
          () => bootstrapService.fetch(),
        ).thenAnswer((_) async => changedPair);
        when(
          () => sessionService.loginAndSaveSession(
            serverUrl: any(named: 'serverUrl'),
            database: any(named: 'database'),
            userLogin: any(named: 'userLogin'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => false);
        return buildBloc();
      },
      act: (bloc) => bloc.add(submit(currentConfig)),
      expect: () => [
        isA<CredentialsState>().having(
          (state) => state.isLoading,
          'isLoading',
          true,
        ),
        isA<CredentialsState>().having(
          (state) => state.errorMessage,
          'errorMessage',
          'Authentication failed.',
        ),
      ],
      verify: (_) {
        verify(
          () => sessionService.loginAndSaveSession(
            serverUrl: freshConfig.odooBaseUrl,
            database: freshConfig.odooDatabase,
            userLogin: 'admin',
            password: 'admin',
          ),
        ).called(1);
      },
    );

    for (final kind in <BootstrapFailureKind>[
      BootstrapFailureKind.network,
      BootstrapFailureKind.rateLimited,
      BootstrapFailureKind.serverUnavailable,
      BootstrapFailureKind.invalidResponse,
    ]) {
      blocTest<CredentialsBloc, CredentialsState>(
        'falls back to the current config for $kind',
        build: () {
          when(
            () => bootstrapService.fetch(),
          ).thenThrow(BootstrapException(kind));
          when(
            () => sessionService.loginAndSaveSession(
              serverUrl: any(named: 'serverUrl'),
              database: any(named: 'database'),
              userLogin: any(named: 'userLogin'),
              password: any(named: 'password'),
            ),
          ).thenAnswer((_) async => false);
          return buildBloc();
        },
        act: (bloc) => bloc.add(submit(currentConfig)),
        expect: () => [
          isA<CredentialsState>().having(
            (state) => state.isLoading,
            'isLoading',
            true,
          ),
          isA<CredentialsState>().having(
            (state) => state.errorMessage,
            'errorMessage',
            'Authentication failed.',
          ),
        ],
        verify: (_) {
          verify(
            () => sessionService.loginAndSaveSession(
              serverUrl: currentConfig.odooBaseUrl,
              database: currentConfig.odooDatabase,
              userLogin: 'admin',
              password: 'admin',
            ),
          ).called(1);
          verifyNever(() => bootstrapCacheService.save(any()));
        },
      );
    }

    for (final testCase in <(BootstrapFailureKind, String)>[
      (
        BootstrapFailureKind.clientUnavailable,
        'This application is not registered or has been disabled. Please contact your administrator.',
      ),
      (
        BootstrapFailureKind.connectionUnconfigured,
        'Company connection settings are not ready. Please contact your administrator.',
      ),
      (
        BootstrapFailureKind.invalidApplication,
        'Application setup is incomplete. Please contact support.',
      ),
    ]) {
      blocTest<CredentialsBloc, CredentialsState>(
        'blocks Odoo login for ${testCase.$1}',
        build: () {
          when(
            () => bootstrapService.fetch(),
          ).thenThrow(BootstrapException(testCase.$1));
          return buildBloc();
        },
        act: (bloc) => bloc.add(submit(currentConfig)),
        expect: () => [
          isA<CredentialsState>().having(
            (state) => state.isLoading,
            'isLoading',
            true,
          ),
          isA<CredentialsState>()
              .having((state) => state.isLoading, 'isLoading', false)
              .having(
                (state) => state.errorMessage,
                'errorMessage',
                testCase.$2,
              ),
        ],
        verify: (_) {
          verifyNever(
            () => sessionService.loginAndSaveSession(
              serverUrl: any(named: 'serverUrl'),
              database: any(named: 'database'),
              userLogin: any(named: 'userLogin'),
              password: any(named: 'password'),
            ),
          );
        },
      );
    }

    blocTest<CredentialsBloc, CredentialsState>(
      'continues with fresh config when cache persistence fails',
      build: () {
        when(
          () => bootstrapService.fetch(),
        ).thenAnswer((_) async => freshConfig);
        when(
          () => bootstrapCacheService.save(freshConfig),
        ).thenThrow(Exception('storage unavailable'));
        when(
          () => sessionService.loginAndSaveSession(
            serverUrl: any(named: 'serverUrl'),
            database: any(named: 'database'),
            userLogin: any(named: 'userLogin'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => false);
        return buildBloc();
      },
      act: (bloc) => bloc.add(submit(currentConfig)),
      expect: () => [
        isA<CredentialsState>().having(
          (state) => state.isLoading,
          'isLoading',
          true,
        ),
        isA<CredentialsState>().having(
          (state) => state.errorMessage,
          'errorMessage',
          'Authentication failed.',
        ),
      ],
      verify: (_) {
        verify(
          () => sessionService.loginAndSaveSession(
            serverUrl: freshConfig.odooBaseUrl,
            database: freshConfig.odooDatabase,
            userLogin: 'admin',
            password: 'admin',
          ),
        ).called(1);
      },
    );

    blocTest<CredentialsBloc, CredentialsState>(
      'keeps the friendly Odoo network error after revalidation',
      build: () {
        when(
          () => sessionService.loginAndSaveSession(
            serverUrl: any(named: 'serverUrl'),
            database: any(named: 'database'),
            userLogin: any(named: 'userLogin'),
            password: any(named: 'password'),
          ),
        ).thenThrow(Exception('Network error'));
        return buildBloc();
      },
      act: (bloc) => bloc.add(submit(currentConfig)),
      expect: () => [
        isA<CredentialsState>().having(
          (state) => state.isLoading,
          'isLoading',
          true,
        ),
        isA<CredentialsState>().having(
          (state) => state.errorMessage,
          'errorMessage',
          'The attendance server is temporarily unavailable. Please try again later.',
        ),
      ],
    );
  });

  test('ignores duplicate submissions while revalidation is active', () async {
    final completer = Completer<BootstrapConfig>();
    when(() => bootstrapService.fetch()).thenAnswer((_) => completer.future);
    when(
      () => sessionService.loginAndSaveSession(
        serverUrl: any(named: 'serverUrl'),
        database: any(named: 'database'),
        userLogin: any(named: 'userLogin'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => false);
    final bloc = buildBloc();

    bloc.add(submit(currentConfig));
    bloc.add(submit(currentConfig));
    await Future<void>.delayed(Duration.zero);
    verify(() => bootstrapService.fetch()).called(1);

    completer.complete(currentConfig);
    await bloc.stream.firstWhere((state) => !state.isLoading);
    verify(
      () => sessionService.loginAndSaveSession(
        serverUrl: currentConfig.odooBaseUrl,
        database: currentConfig.odooDatabase,
        userLogin: 'admin',
        password: 'admin',
      ),
    ).called(1);
    await bloc.close();
  });
}
