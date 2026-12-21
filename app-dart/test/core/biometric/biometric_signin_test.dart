import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_repository.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockKeys extends Mock implements DeviceKeyService {}

class _MockRepository extends Mock implements BiometricRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

final _credential = BiometricCredential(
  id: 'cred-1',
  deviceName: 'Android',
  blocked: false,
  createdAt: DateTime.utc(2026, 11, 24),
);

const _record = BiometricDeviceRecord(
  credentialId: 'cred-1',
  username: 'msalas1985',
);

void main() {
  late _MockKeys keys;
  late _MockRepository repository;
  late _MockBiometrics biometrics;
  late BiometricCredentialStore store;
  late BiometricSignin signin;

  setUp(() {
    keys = _MockKeys();
    repository = _MockRepository();
    biometrics = _MockBiometrics();
    store = BiometricCredentialStore(InMemorySecureStorage());
    signin = BiometricSignin(
      keys: keys,
      repository: repository,
      store: store,
      biometrics: biometrics,
      deviceName: () => 'Android',
    );
    when(
      () => biometrics.availability(),
    ).thenAnswer((_) async => BiometricAvailability.available);
    when(() => keys.deleteKey()).thenAnswer((_) async {});
  });

  void stubCreateKey(DeviceKeyResult<String> result) => when(
    () => keys.createKey(reason: any(named: 'reason')),
  ).thenAnswer((_) async => result);

  void stubRegister(Result<BiometricCredential> result) => when(
    () => repository.register(
      publicKey: any(named: 'publicKey'),
      deviceName: any(named: 'deviceName'),
      password: any(named: 'password'),
    ),
  ).thenAnswer((_) async => result);

  group('enroll', () {
    test('sin biometria registrada no crea llave', () async {
      when(
        () => biometrics.availability(),
      ).thenAnswer((_) async => BiometricAvailability.notEnrolled);

      final outcome = await signin.enroll(username: 'u', password: 'p');

      expect(outcome, isA<BiometricEnrollUnavailable>());
      verifyNever(() => keys.createKey(reason: any(named: 'reason')));
    });

    test(
      'registra la llave publica con la clave y guarda credentialId + username',
      () async {
        stubCreateKey(const DeviceKeyDone('MFkw'));
        stubRegister(Success(_credential));

        final outcome = await signin.enroll(
          username: 'msalas1985',
          password: 'Clave1*',
        );

        expect((outcome as BiometricEnrolled).credential.id, 'cred-1');
        verify(
          () => keys.createKey(reason: BiometricSignin.enrollReason),
        ).called(1);
        verify(
          () => repository.register(
            publicKey: 'MFkw',
            deviceName: 'Android',
            password: 'Clave1*',
          ),
        ).called(1);
        final saved = await store.read();
        expect(saved?.credentialId, 'cred-1');
        expect(saved?.username, 'msalas1985');
      },
    );

    test(
      'con clave incorrecta borra la llave y devuelve Rejected con el code',
      () async {
        stubCreateKey(const DeviceKeyDone('MFkw'));
        stubRegister(
          const Error(
            ValidationFailure(
              message: 'Clave incorrecta',
              code: BiometricErrors.wrongPassword,
            ),
          ),
        );

        final outcome = await signin.enroll(username: 'u', password: 'mala');

        expect(
          (outcome as BiometricEnrollRejected).failure.code,
          BiometricErrors.wrongPassword,
        );
        verify(() => keys.deleteKey()).called(1);
        expect(await store.read(), isNull);
      },
    );

    test('pasa cada rechazo del backend, con el usuario, al bloqueo', () async {
      final rejections = <(String, Failure)>[];
      signin = BiometricSignin(
        keys: keys,
        repository: repository,
        store: store,
        biometrics: biometrics,
        deviceName: () => 'Android',
        recordRejection: (username, failure) async =>
            rejections.add((username, failure)),
      );
      const locked = RateLimitedFailure(
        code: 'CURRENT_PASSWORD_TOO_MANY_ATTEMPTS',
      );
      stubCreateKey(const DeviceKeyDone('MFkw'));
      stubRegister(const Error(locked));

      final outcome = await signin.enroll(
        username: 'msalas1985',
        password: 'p',
      );

      expect((outcome as BiometricEnrollRejected).failure, locked);
      expect(rejections, [('msalas1985', locked)]);
    });

    test(
      'activar de nuevo descarta el registro anterior aunque falle',
      () async {
        await store.save(_record);
        stubCreateKey(const DeviceKeyDone('MFkw'));
        stubRegister(const Error(NetworkFailure()));

        await signin.enroll(username: 'msalas1985', password: 'p');

        // La llave vieja ya se reemplazo en el chip: el registro viejo no
        // firmaria nada, asi que tampoco puede quedar ofreciendose.
        expect(await store.read(), isNull);
      },
    );

    test('cancelado no llama al backend', () async {
      stubCreateKey(const DeviceKeyCancelled());

      final outcome = await signin.enroll(username: 'u', password: 'p');

      expect(outcome, isA<BiometricEnrollCancelled>());
      verifyNever(
        () => repository.register(
          publicKey: any(named: 'publicKey'),
          deviceName: any(named: 'deviceName'),
          password: any(named: 'password'),
        ),
      );
    });

    test('un fallo de la llave es Rejected con su mensaje', () async {
      stubCreateKey(const DeviceKeyFailed('bloqueada'));

      final outcome = await signin.enroll(username: 'u', password: 'p');

      expect((outcome as BiometricEnrollRejected).failure.message, 'bloqueada');
    });
  });

  group('unlock', () {
    setUp(() async {
      await store.save(_record);
      when(() => repository.challenge('cred-1')).thenAnswer(
        (_) async =>
            const Success(BiometricChallenge(id: 'ch-1', nonce: 'n-1')),
      );
    });

    void stubSign(DeviceKeyResult<String> result) => when(
      () => keys.sign(any(), reason: any(named: 'reason')),
    ).thenAnswer((_) async => result);

    void stubSignIn(Result<AuthTokens> result) => when(
      () => repository.signIn(
        credentialId: any(named: 'credentialId'),
        challengeId: any(named: 'challengeId'),
        signature: any(named: 'signature'),
      ),
    ).thenAnswer((_) async => result);

    test(
      r'firma seniat-biometric-v1\nchallengeId\ncredentialId\nnonce',
      () async {
        stubSign(const DeviceKeyDone('MEUC'));
        stubSignIn(const Success(AuthTokens(accessToken: 'jwt')));

        final outcome = await signin.unlock();

        final unlocked = outcome as BiometricUnlocked;
        expect(unlocked.tokens.accessToken, 'jwt');
        expect(unlocked.username, 'msalas1985');
        verify(
          () => keys.sign(
            'seniat-biometric-v1\nch-1\ncred-1\nn-1',
            reason: BiometricSignin.unlockReason,
          ),
        ).called(1);
        verify(
          () => repository.signIn(
            credentialId: 'cred-1',
            challengeId: 'ch-1',
            signature: 'MEUC',
          ),
        ).called(1);
      },
    );

    test('sin registro no pide reto', () async {
      await store.clear();

      final outcome = await signin.unlock();

      expect(outcome, isA<BiometricUnlockFailed>());
      verifyNever(() => repository.challenge(any()));
    });

    test('cancelar no borra nada', () async {
      stubSign(const DeviceKeyCancelled());

      expect(await signin.unlock(), isA<BiometricUnlockCancelled>());
      expect(await store.read(), isNotNull);
    });

    test(
      'con llave invalidada borra lo local y devuelve changedMessage',
      () async {
        stubSign(const DeviceKeyInvalidated());

        final outcome = await signin.unlock();

        expect(
          (outcome as BiometricUnlockRevoked).message,
          BiometricSignin.changedMessage,
        );
        expect(await store.read(), isNull);
        verify(() => keys.deleteKey()).called(1);
      },
    );

    test('con BIOMETRIC_SIGNIN_DENIED borra lo local', () async {
      stubSign(const DeviceKeyDone('MEUC'));
      stubSignIn(
        const Error(
          UnauthorizedFailure(
            message: 'Inicie sesión con su clave.',
            code: BiometricErrors.signinDenied,
          ),
        ),
      );

      final outcome = await signin.unlock();

      expect(
        (outcome as BiometricUnlockRevoked).message,
        'Inicie sesión con su clave.',
      );
      expect(await store.read(), isNull);
    });

    test('sin red conserva lo local', () async {
      stubSign(const DeviceKeyDone('MEUC'));
      stubSignIn(const Error(NetworkFailure()));

      final outcome = await signin.unlock();

      expect(outcome, isA<BiometricUnlockFailed>());
      expect(await store.read(), isNotNull);
    });

    test('un reto que no llega no pide la biometria', () async {
      when(
        () => repository.challenge('cred-1'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      expect(await signin.unlock(), isA<BiometricUnlockFailed>());
      verifyNever(() => keys.sign(any(), reason: any(named: 'reason')));
    });
  });

  group('deactivate', () {
    setUp(() => store.save(_record));

    test('204 borra lo local', () async {
      when(
        () => repository.revoke('cred-1'),
      ).thenAnswer((_) async => const Success(null));

      expect(await signin.deactivate(), isA<Success<void>>());
      expect(await store.read(), isNull);
    });

    test('con 404 tambien borra lo local', () async {
      when(() => repository.revoke('cred-1')).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(code: BiometricErrors.credentialNotFound),
        ),
      );

      expect(await signin.deactivate(), isA<Success<void>>());
      expect(await store.read(), isNull);
    });

    test('sin red no borra nada', () async {
      when(
        () => repository.revoke('cred-1'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      expect(await signin.deactivate(), isA<Error<void>>());
      expect(await store.read(), isNotNull);
      verifyNever(() => keys.deleteKey());
    });
  });

  group('keepOnlyFor', () {
    setUp(() => store.save(_record));

    test('otro usuario borra la llave y el registro', () async {
      await signin.keepOnlyFor('otra.persona');

      expect(await store.read(), isNull);
      verify(() => keys.deleteKey()).called(1);
    });

    test('el mismo usuario con otras mayusculas conserva', () async {
      await signin.keepOnlyFor('MSalas1985');

      expect(await store.read(), isNotNull);
      verifyNever(() => keys.deleteKey());
    });
  });

  group('status', () {
    final other = BiometricCredential(
      id: 'cred-otro',
      deviceName: 'iPhone',
      blocked: false,
      createdAt: DateTime.utc(2026, 11, 20),
    );

    void stubDevices(Result<List<BiometricCredential>> result) => when(
      () => repository.credentials(),
    ).thenAnswer((_) async => result);

    test(
      'registro local que el servidor lista: activa con su equipo',
      () async {
        await store.save(_record);
        stubDevices(Success([_credential]));

        final status = await signin.status();

        expect(status.active, isTrue);
        expect(status.device?.id, 'cred-1');
        expect(status.otherDevice, isNull);
      },
    );

    test('registro local que el servidor ya no lista: se olvida', () async {
      await store.save(_record);
      stubDevices(Success([other]));

      final status = await signin.status();

      expect(status.active, isFalse);
      expect(status.otherDevice?.deviceName, 'iPhone');
      expect(await store.read(), isNull);
      verify(() => keys.deleteKey()).called(1);
    });

    test('sin registro local avisa del equipo de otro telefono', () async {
      stubDevices(Success([other]));

      final status = await signin.status();

      expect(status.active, isFalse);
      expect(status.otherDevice?.id, 'cred-otro');
    });

    test('un equipo bloqueado no cuenta como el de otro telefono', () async {
      stubDevices(
        Success([
          BiometricCredential(
            id: 'x',
            blocked: true,
            createdAt: DateTime.utc(2026),
          ),
        ]),
      );

      expect((await signin.status()).otherDevice, isNull);
    });

    test(
      'un registro de otra cuenta no se olvida ni cuenta como activo',
      () async {
        // A tiene su llave en el telefono; B entro por un camino sin D3 (el
        // login de operador) y abre Perfil: la lista del servidor es la de B.
        await store.save(_record);
        stubDevices(Success([other]));

        final status = await signin.status(username: 'otra.persona');

        expect(status.active, isFalse);
        expect(await store.read(), isNotNull);
        verifyNever(() => keys.deleteKey());
      },
    );

    test('el mismo usuario con otras mayusculas si se reconcilia', () async {
      await store.save(_record);
      stubDevices(Success([_credential]));

      final status = await signin.status(username: 'MSalas1985');

      expect(status.active, isTrue);
    });

    test('sin red se fia del registro local y no borra nada', () async {
      await store.save(_record);
      stubDevices(const Error(NetworkFailure()));

      final status = await signin.status();

      expect(status.active, isTrue);
      expect(await store.read(), isNotNull);
    });

    test('sin consultar al servidor solo mira el registro local', () async {
      await store.save(_record);

      final status = await signin.status(queryServer: false);

      expect(status.active, isTrue);
      verifyNever(() => repository.credentials());
    });
  });

  group('forgetFor', () {
    setUp(() => store.save(_record));

    test('la cuenta duenia (sin mayusculas) olvida la llave', () async {
      await signin.forgetFor('MSalas1985');

      expect(await store.read(), isNull);
      verify(() => keys.deleteKey()).called(1);
    });

    test('otra cuenta no toca la llave', () async {
      // B recupera su clave en el telefono de A: la llave de A sigue.
      await signin.forgetFor('otra.persona');

      expect(await store.read(), isNotNull);
      verifyNever(() => keys.deleteKey());
    });

    test('sin saber la cuenta, olvida', () async {
      await signin.forgetFor(null);

      expect(await store.read(), isNull);
    });
  });

  group('canUnlock', () {
    test('pide registro y biometria disponible', () async {
      expect(await signin.canUnlock(), isFalse);

      await store.save(_record);
      expect(await signin.canUnlock(), isTrue);

      when(
        () => biometrics.availability(),
      ).thenAnswer((_) async => BiometricAvailability.notEnrolled);
      expect(await signin.canUnlock(), isFalse);
    });
  });

  group('shouldInvite', () {
    test('sin registro y con biometria disponible, invita', () async {
      expect(await signin.shouldInvite(username: 'msalas1985'), isTrue);
    });

    test('con el registro de la sesion, no invita', () async {
      await store.save(_record);

      expect(await signin.shouldInvite(username: 'MSalas1985'), isFalse);
      verifyNever(() => biometrics.availability());
    });

    test('con el registro de otra cuenta, invita a la sesion', () async {
      await store.save(_record);

      expect(await signin.shouldInvite(username: 'otro'), isTrue);
    });

    test('sin huella ni rostro en el telefono, no invita', () async {
      when(
        () => biometrics.availability(),
      ).thenAnswer((_) async => BiometricAvailability.notEnrolled);

      expect(await signin.shouldInvite(username: 'msalas1985'), isFalse);
    });
  });

  group('keyStillValid', () {
    test('sin registro no hay nada que avisar', () async {
      expect(await signin.keyStillValid(), isTrue);
      verifyNever(() => keys.isKeyValid());
    });

    test('llave invalidada: borra llave y registro', () async {
      await store.save(_record);
      when(() => keys.isKeyValid()).thenAnswer((_) async => false);

      expect(await signin.keyStillValid(), isFalse);
      expect(await store.read(), isNull);
      verify(() => keys.deleteKey()).called(1);
    });

    test('llave valida: no toca nada', () async {
      await store.save(_record);
      when(() => keys.isKeyValid()).thenAnswer((_) async => true);

      expect(await signin.keyStillValid(), isTrue);
      expect(await store.read(), isNotNull);
    });
  });

  group('unlinkWithBiometrics', () {
    late List<String> revokedTokens;

    setUp(() async {
      revokedTokens = [];
      signin = BiometricSignin(
        keys: keys,
        repository: repository,
        store: store,
        biometrics: biometrics,
        deviceName: () => 'Android',
        revokeSession: (token) async {
          revokedTokens.add(token);
          return true;
        },
      );
      await store.save(_record);
      when(() => repository.challenge('cred-1')).thenAnswer(
        (_) async =>
            const Success(BiometricChallenge(id: 'ch-1', nonce: 'n-1')),
      );
      when(
        () => keys.sign(any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async => const DeviceKeyDone('sig'));
      when(
        () => repository.signIn(
          credentialId: any(named: 'credentialId'),
          challengeId: any(named: 'challengeId'),
          signature: any(named: 'signature'),
        ),
      ).thenAnswer(
        (_) async => const Success(AuthTokens(accessToken: 'tok-1')),
      );
    });

    test(
      'sin registro devuelve BiometricUnlinked sin pedir biometria',
      () async {
        await store.clear();

        expect(await signin.unlinkWithBiometrics(), isA<BiometricUnlinked>());
        verifyNever(() => repository.challenge(any()));
      },
    );

    test(
      'entra, revoca con ese token, cierra sesion temporal y borra local',
      () async {
        when(
          () => repository.revoke('cred-1', bearer: 'tok-1'),
        ).thenAnswer((_) async => const Success(null));

        expect(await signin.unlinkWithBiometrics(), isA<BiometricUnlinked>());
        expect(await store.read(), isNull);
        expect(revokedTokens, ['tok-1']);
        verify(
          () => keys.sign(any(), reason: BiometricSignin.unlinkReason),
        ).called(1);
      },
    );

    test(
      '404 credentialNotFound borra local y devuelve BiometricUnlinked',
      () async {
        when(() => repository.revoke('cred-1', bearer: 'tok-1')).thenAnswer(
          (_) async => const Error(
            NotFoundFailure(code: BiometricErrors.credentialNotFound),
          ),
        );

        expect(await signin.unlinkWithBiometrics(), isA<BiometricUnlinked>());
        expect(await store.read(), isNull);
        expect(revokedTokens, ['tok-1']);
      },
    );

    test('sin red al revocar: no borra nada', () async {
      when(
        () => repository.revoke('cred-1', bearer: 'tok-1'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      expect(await signin.unlinkWithBiometrics(), isA<BiometricUnlinkFailed>());
      expect(await store.read(), isNotNull);
    });

    test('cancelar la biometria no borra nada', () async {
      when(
        () => keys.sign(any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async => const DeviceKeyCancelled());

      expect(
        await signin.unlinkWithBiometrics(),
        isA<BiometricUnlinkCancelled>(),
      );
      expect(await store.read(), isNotNull);
      expect(revokedTokens, isEmpty);
    });

    test('llave invalidada devuelve BiometricUnlinked (ya borrada)', () async {
      when(
        () => keys.sign(any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async => const DeviceKeyInvalidated());

      expect(await signin.unlinkWithBiometrics(), isA<BiometricUnlinked>());
      expect(await store.read(), isNull);
    });
  });
}
