import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/phone_link_service.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockSignin extends Mock implements BiometricSignin {}

class _MockBiometrics extends Mock implements BiometricService {}

const _receipt = <String, Object?>{'taxId': 'V-12345678-3'};

void main() {
  late _MockSignin signin;
  late _MockBiometrics biometrics;
  late Result<Map<String, Object?>> fetched;
  late PhoneLinkStore store;
  late PhoneLinkService service;
  const profile = PersonalProfile();

  setUp(() {
    signin = _MockSignin();
    biometrics = _MockBiometrics();
    fetched = const Success(_receipt);
    store = PhoneLinkStore(InMemorySecureStorage());
    service = PhoneLinkService(
      signin: signin,
      store: store,
      biometrics: biometrics,
      fetchRif: (_) async => fetched,
      now: () => DateTime(2026, 11, 26),
    );
    when(
      () => biometrics.availability(),
    ).thenAnswer((_) async => BiometricAvailability.available);
    when(() => signin.record()).thenAnswer((_) async => null);
    when(() => signin.forgetFor(any())).thenAnswer((_) async {});
    when(() => signin.keepOnlyFor(any())).thenAnswer((_) async {});
  });

  test('activar: registra el equipo y guarda el RIF', () async {
    when(() => signin.enroll(username: 'ana', password: 'p')).thenAnswer(
      (_) async => BiometricEnrolled(
        BiometricCredential(
          id: 'c',
          blocked: false,
          createdAt: DateTime(2026),
        ),
      ),
    );

    final outcome = await service.activate(
      username: 'ana',
      password: 'p',
      profile: profile,
    );

    expect(outcome, isA<BiometricEnrolled>());
    expect((await store.savedReceipt('ana'))?.data, _receipt);
  });

  test('activar: si el RIF no baja, la vinculacion queda igual', () async {
    when(() => signin.enroll(username: 'ana', password: 'p')).thenAnswer(
      (_) async => BiometricEnrolled(
        BiometricCredential(
          id: 'c',
          blocked: false,
          createdAt: DateTime(2026),
        ),
      ),
    );
    fetched = const Error(NetworkFailure());

    final outcome = await service.activate(
      username: 'ana',
      password: 'p',
      profile: profile,
    );

    expect(outcome, isA<BiometricEnrolled>());
    expect(await store.savedReceipt('ana'), isNull);
  });

  test(
    'al abrir login con llave invalida: limpia RIF y guarda bandera',
    () async {
      await store.saveReceipt('ana', _receipt);
      when(() => signin.record()).thenAnswer(
        (_) async =>
            const BiometricDeviceRecord(credentialId: 'c', username: 'ana'),
      );
      when(() => signin.keyStillValid()).thenAnswer((_) async => false);

      expect(await service.checkOnLoginOpen(), 'ana');
      expect(await store.disabledByBiometricChange(), 'ana');
      expect(await store.savedReceipt('ana'), isNull);
    },
  );

  test('despues del login con clave: limpia bandera de cambio', () async {
    await store.setDisabledByBiometricChange('ana');

    await service.afterPasswordLogin('ANA');

    expect(await store.disabledByBiometricChange(), isNull);
  });

  test('desvincular desde el login borra los datos guardados', () async {
    await store.saveReceipt('ana', _receipt);
    when(() => signin.record()).thenAnswer(
      (_) async =>
          const BiometricDeviceRecord(credentialId: 'c', username: 'ana'),
    );
    when(
      () => signin.unlinkWithBiometrics(),
    ).thenAnswer((_) async => const BiometricUnlinked());

    expect(await service.unlinkFromLogin(), isA<BiometricUnlinked>());
    expect(await store.savedReceipt('ana'), isNull);
  });

  test('forgetFor borra tambien el RIF del usuario olvidado', () async {
    await store.saveReceipt('ana', _receipt);
    when(() => signin.record()).thenAnswer(
      (_) async =>
          const BiometricDeviceRecord(credentialId: 'c', username: 'ana'),
    );

    await service.forgetFor('ANA');

    verify(() => signin.forgetFor('ANA')).called(1);
    expect(await store.savedReceipt('ana'), isNull);
  });

  test('keepOnlyFor borra tambien el RIF del duenio anterior', () async {
    await store.saveReceipt('ana', _receipt);
    when(() => signin.record()).thenAnswer(
      (_) async =>
          const BiometricDeviceRecord(credentialId: 'c', username: 'ana'),
    );

    await service.keepOnlyFor('luis');

    verify(() => signin.keepOnlyFor('luis')).called(1);
    expect(await store.savedReceipt('ana'), isNull);
  });

  test(
    'linkRequirement exige vincular si hay biometria, detecta otro equipo y '
    'se salta sin biometria o si ya esta vinculado',
    () async {
      when(
        () => signin.status(
          queryServer: any(named: 'queryServer'),
          username: any(named: 'username'),
        ),
      ).thenAnswer(
        (_) async => BiometricDeviceStatus(
          active: false,
          otherDevice: BiometricCredential(
            id: 'otro',
            deviceName: 'iPhone',
            blocked: false,
            createdAt: DateTime(2026),
          ),
        ),
      );

      final req = await service.linkRequirement('ana');
      expect(req.required, isTrue);
      expect(req.otherDevice, isTrue);

      when(
        () => biometrics.availability(),
      ).thenAnswer((_) async => BiometricAvailability.notEnrolled);
      expect((await service.linkRequirement('ana')).required, isFalse);

      when(
        () => biometrics.availability(),
      ).thenAnswer((_) async => BiometricAvailability.available);
      when(() => signin.record()).thenAnswer(
        (_) async =>
            const BiometricDeviceRecord(credentialId: 'c', username: 'ANA'),
      );
      expect((await service.linkRequirement('ana')).required, isFalse);
    },
  );

  test(
    'keepOnlyFor limpia bandera de biometria cambiada aunque record sea null',
    () async {
      await store.setDisabledByBiometricChange('ana');
      await store.saveReceipt('ana', _receipt);
      when(signin.record).thenAnswer((_) async => null);

      await service.keepOnlyFor('luis');

      expect(await store.disabledByBiometricChange(), isNull);
      expect(await store.savedReceipt('ana'), isNull);
    },
  );

  test('forgetFor limpia store del usuario aunque record sea null', () async {
    await store.setDisabledByBiometricChange('ana');
    await store.saveReceipt('ana', _receipt);
    when(signin.record).thenAnswer((_) async => null);

    await service.forgetFor('ana');

    expect(await store.disabledByBiometricChange(), isNull);
    expect(await store.savedReceipt('ana'), isNull);
  });

  group('sin biometria («Ahora no», 30/11)', () {
    test('linkWithPassword vincula el telefono sin registrar nada', () async {
      await store.setDisabledByBiometricChange('ana');

      await service.linkWithPassword('ana');

      expect(await service.passwordLinkedUser(), 'ana');
      expect(await store.disabledByBiometricChange(), isNull);
      verifyNever(
        () => signin.enroll(
          username: any(named: 'username'),
          password: any(named: 'password'),
        ),
      );
    });

    test('con la biometria de alguien, manda ella', () async {
      await service.linkWithPassword('ana');
      when(() => signin.record()).thenAnswer(
        (_) async =>
            const BiometricDeviceRecord(credentialId: 'c', username: 'luis'),
      );

      expect(await service.passwordLinkedUser(), isNull);
    });

    test('activar la biometria borra el vinculo con contraseña', () async {
      await service.linkWithPassword('ana');
      when(() => signin.enroll(username: 'ana', password: 'p')).thenAnswer(
        (_) async => BiometricEnrolled(
          BiometricCredential(
            id: 'c',
            blocked: false,
            createdAt: DateTime(2026),
          ),
        ),
      );

      await service.activate(username: 'ana', password: 'p', profile: profile);

      expect(await store.passwordLinkedUser(), isNull);
    });

    test('no se le vuelve a pedir vincular, pero a otra cuenta si', () async {
      when(
        () => signin.status(
          queryServer: any(named: 'queryServer'),
          username: any(named: 'username'),
        ),
      ).thenAnswer((_) async => const BiometricDeviceStatus(active: false));
      await service.linkWithPassword('ana');

      expect((await service.linkRequirement('ANA')).required, isFalse);
      expect((await service.linkRequirement('luis')).required, isTrue);
    });

    test('desvincular desde el login solo lo olvida aqui', () async {
      await service.linkWithPassword('ana');

      expect(await service.unlinkFromLogin(), isA<BiometricUnlinked>());
      expect(await service.passwordLinkedUser(), isNull);
      verifyNever(() => signin.unlinkWithBiometrics());
    });

    test('otra cuenta que entra con clave borra el vinculo anterior', () async {
      await service.linkWithPassword('ana');

      await service.keepOnlyFor('luis');

      expect(await service.passwordLinkedUser(), isNull);
    });
  });

  group('deactivateBiometrics', () {
    test('confirma con la biometria, revoca, borra el RIF y queda '
        'vinculado con la contraseña', () async {
      await store.saveReceipt('ana', _receipt);
      when(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).thenAnswer((_) async => const BiometricConfirmed());
      when(signin.deactivate).thenAnswer((_) async => const Success(null));

      final outcome = await service.deactivateBiometrics(
        username: 'ana',
        reason: 'Confirma',
      );

      expect(outcome, isA<BiometricDeactivated>());
      expect(await store.savedReceipt('ana'), isNull);
      expect(await store.passwordLinkedUser(), 'ana');
    });

    test('si cancela el aviso del sistema, no revoca', () async {
      when(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).thenAnswer((_) async => const BiometricCancelled());

      final outcome = await service.deactivateBiometrics(
        username: 'ana',
        reason: 'Confirma',
      );

      expect(outcome, isA<BiometricDeactivateCancelled>());
      verifyNever(signin.deactivate);
    });

    // QA 2026-12-07: el bloqueo por intentos se veia como una cancelacion.
    test(
      'si el sistema bloqueo la biometria, no revoca y lo explica',
      () async {
        await store.saveReceipt('ana', _receipt);
        when(
          () => biometrics.authenticate(reason: any(named: 'reason')),
        ).thenAnswer(
          (_) async => const BiometricLockedOut(untilDeviceUnlock: false),
        );

        final outcome = await service.deactivateBiometrics(
          username: 'ana',
          reason: 'Confirma',
        );

        expect(
          outcome,
          isA<BiometricDeactivateDenied>().having(
            (o) => o.message,
            'message',
            BiometricAuthResult.lockedOutMessage,
          ),
        );
        verifyNever(signin.deactivate);
        expect(await store.savedReceipt('ana'), isNotNull);
      },
    );

    test('si el backend falla, sigue activa', () async {
      await store.saveReceipt('ana', _receipt);
      when(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).thenAnswer((_) async => const BiometricConfirmed());
      when(
        signin.deactivate,
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      final outcome = await service.deactivateBiometrics(
        username: 'ana',
        reason: 'Confirma',
      );

      expect(outcome, isA<BiometricDeactivateFailed>());
      expect(await store.savedReceipt('ana'), isNotNull);
      expect(await store.passwordLinkedUser(), isNull);
    });
  });
}
