import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/presentation/auth_identity_provider.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/taxpayer_fixtures.dart';

/// Sin sesion abierta por defecto: las pantallas de ingreso consultan
/// `session/active` antes de `signin`, y un mock sin respuesta reventaria.
class _MockAuthRepository extends Mock implements AuthRepository {
  _MockAuthRepository() {
    when(
      () => hasActiveSession(any()),
    ).thenAnswer((_) async => const Success(false));
  }
}

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    when(repository.currentUser).thenAnswer(
      (_) async => Success<User>(
        MeResponseDto.fromJson(specialMeJson).toEntity(),
      ),
    );
  });

  Future<ProviderContainer> container({required bool withSession}) async {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        authRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(c.dispose);
    if (withSession) {
      await c
          .read(tokenStoreProvider)
          .save(const AuthTokens(accessToken: 'jwt'));
    }
    await c.read(sessionControllerProvider).restore();
    return c;
  }

  test('sin sesion no hay identidad', () async {
    final c = await container(withSession: false);
    await c.read(authProvider.future);

    expect(c.read(authTaxpayerIdentityProvider), isNull);
  });

  test('con sesion expone la identidad del usuario', () async {
    final c = await container(withSession: true);
    c.listen(authTaxpayerIdentityProvider, (_, _) {});
    await c.read(authProvider.future);

    final identity = c.read(authTaxpayerIdentityProvider);
    expect(identity?.rif, 'J000000035');
    expect(identity?.isSpecial, isTrue);
  });

  group('authTaxpayerStatus', () {
    test('sin sesion: signedOut', () async {
      final c = await container(withSession: false);
      await c.read(authProvider.future);

      expect(
        c.read(authTaxpayerStatusProvider),
        SessionTaxpayerStatus.signedOut,
      );
    });

    test('con sesion, resuelve hasta que /api/auth/me responde', () async {
      // Es la ventana en la que el Inicio pintaba el panel personal de demo
      // antes de saber que la cuenta era de una empresa.
      final pending = Completer<Result<User>>();
      when(repository.currentUser).thenAnswer((_) => pending.future);
      final c = await container(withSession: true);
      c.listen(authTaxpayerStatusProvider, (_, _) {});

      expect(
        c.read(authTaxpayerStatusProvider),
        SessionTaxpayerStatus.resolving,
      );

      pending.complete(
        Success<User>(MeResponseDto.fromJson(specialMeJson).toEntity()),
      );
      await c.read(authProvider.future);

      expect(c.read(authTaxpayerStatusProvider), SessionTaxpayerStatus.ready);
    });

    test(
      'un login nuevo resuelve aunque el estado previo sea "sin sesion"',
      () async {
        // `login()` pone `AsyncLoading`, que conserva el valor anterior
        // (`unauthenticated`): mirar solo `hasValue` daba "ya resuelto".
        final pending = Completer<Result<User>>();
        final c = await container(withSession: false);
        await c.read(authProvider.future);
        c
          ..listen(authTaxpayerStatusProvider, (_, _) {})
          ..listen(authTaxpayerIdentityProvider, (_, _) {});

        when(repository.currentUser).thenAnswer((_) => pending.future);
        await c
            .read(sessionControllerProvider)
            .onAuthenticated(const AuthTokens(accessToken: 'jwt'));
        c.invalidate(authProvider);

        expect(
          c.read(authTaxpayerStatusProvider),
          SessionTaxpayerStatus.resolving,
        );
        expect(c.read(authTaxpayerIdentityProvider), isNull);
      },
    );

    test(
      'si /api/auth/me falla al arrancar, la identidad queda fallida',
      () async {
        when(repository.currentUser).thenAnswer(
          (_) async => const Error(NetworkFailure()),
        );
        final c = await container(withSession: true);
        c.listen(authTaxpayerStatusProvider, (_, _) {});
        await expectLater(c.read(authProvider.future), throwsA(anything));

        expect(
          c.read(authTaxpayerStatusProvider),
          SessionTaxpayerStatus.failed,
        );
      },
    );
  });

  group('cambio de cuenta', () {
    test(
      'tras una expulsion, la identidad anterior no pasa a la cuenta nueva',
      () async {
        // Token de 24 h vencido, y despues entra otra persona en el mismo
        // telefono. Si su /api/auth/me falla, antes quedaba la identidad de la
        // cuenta anterior: el Inicio mezclaba datos de dos contribuyentes.
        final c = await container(withSession: true);
        c.listen(authTaxpayerIdentityProvider, (_, _) {});
        await c.read(authProvider.future);
        expect(c.read(authTaxpayerIdentityProvider)?.rif, 'J000000035');

        final session = c.read(sessionControllerProvider);
        await session.forceLogout();
        expect(c.read(authTaxpayerIdentityProvider), isNull);

        when(repository.currentUser).thenAnswer(
          (_) async => const Error(NetworkFailure()),
        );
        await session.onAuthenticated(const AuthTokens(accessToken: 'otro'));
        c.invalidate(authProvider);
        await expectLater(c.read(authProvider.future), throwsA(anything));

        expect(c.read(authTaxpayerIdentityProvider), isNull);
      },
    );
  });

  group('authSessionLinks', () {
    test('con sesion lista expone las empresas del usuario', () async {
      when(repository.currentUser).thenAnswer(
        (_) async =>
            Success<User>(MeResponseDto.fromJson(linkedMeJson).toEntity()),
      );
      final c = await container(withSession: true);
      c.listen(authSessionLinksProvider, (_, _) {});
      await c.read(authProvider.future);

      expect(
        c.read(authSessionLinksProvider).companies.single.rif,
        'J401084400',
      );
    });

    test('mientras /me no responde, no hay vinculos', () async {
      final pending = Completer<Result<User>>();
      when(repository.currentUser).thenAnswer((_) => pending.future);
      final c = await container(withSession: true);
      c.listen(authSessionLinksProvider, (_, _) {});

      expect(c.read(authSessionLinksProvider), SessionLinks.none);
      pending.complete(
        Success<User>(MeResponseDto.fromJson(linkedMeJson).toEntity()),
      );
    });
  });
}
