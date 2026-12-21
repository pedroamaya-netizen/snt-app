import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/crypto/pkcs10.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/certificate_request_repository.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_home.dart';
import 'package:seniat/features/invoicing/presentation/certificate_enrollment_provider.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/certificate_request_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements CertificateRequestRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

/// El inicio de Facturar sin red: solo cuenta cuantas veces se arma.
class _CountingHome extends InvoicingHomeNotifier {
  _CountingHome(this.onBuild);

  final void Function() onBuild;

  @override
  Future<InvoicingHome> build() async {
    onBuild();
    throw const FailureException(NetworkFailure());
  }
}

const _id = 'sol-1';
const _taxId = 'V-12345678-9';

const _waiting = CertificateAppRequest(
  id: _id,
  taxId: _taxId,
  holderName: 'MARIANA ALEJANDRA SALAS ROJAS',
  status: CertificateAppRequestStatus.waitingForApp,
);

final _application = CertificateApplication(
  idDocument: Uint8List.fromList([1]),
  pin: 'Fact#2026x',
  acceptsCustody: true,
);

const _enrollment = CertificateEnrollment(
  taxId: 'V123456789',
  status: CertificateEnrollmentStatus.inProcess,
  customerId: 'cust-1',
);

void main() {
  setUpAll(() => registerFallbackValue(_application));

  late _MockRepository repository;
  late _MockBiometrics biometrics;
  late ProviderContainer container;
  late FakeSigningKeyService keys;
  late FakeRuntimeEnvironment runtime;
  late InMemorySecureStorage storage;
  var modeReads = 0;

  ProviderContainer build({
    bool demo = false,
    String? user,
    List<Override> extra = const [],
  }) {
    final c = ProviderContainer(
      overrides: [
        certificateRequestRepositoryProvider.overrideWithValue(repository),
        biometricServiceProvider.overrideWithValue(biometrics),
        demoHelpersEnabledProvider.overrideWithValue(demo),
        signingKeyServiceProvider.overrideWithValue(keys),
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(
          FakeEnvironmentPrompter(),
        ),
        sessionUsernameProvider.overrideWithValue(user),
        deviceCertificateStoreProvider.overrideWithValue(
          DeviceCertificateStore(storage),
        ),
        hasDeviceCertificateProvider.overrideWith((ref) async {
          modeReads++;
          return true;
        }),
        ...extra,
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// El notifier con la solicitud [id] ya leida.
  Future<CertificateRequestFlow> loaded([String id = _id]) async {
    final provider = certificateRequestFlowProvider(id);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await container.read(provider.future);
    return container.read(provider.notifier);
  }

  void biometricsAnswer({
    BiometricAvailability availability = BiometricAvailability.available,
    bool ok = true,
  }) {
    when(biometrics.availability).thenAnswer((_) async => availability);
    when(
      () => biometrics.authenticate(reason: any(named: 'reason')),
    ).thenAnswer(
      (_) async => ok ? const BiometricConfirmed() : const BiometricCancelled(),
    );
  }

  setUp(() {
    repository = _MockRepository();
    biometrics = _MockBiometrics();
    keys = FakeSigningKeyService(failure: unsupportedKeyFailure);
    runtime = FakeRuntimeEnvironment();
    storage = InMemorySecureStorage();
    modeReads = 0;
    container = build();
    when(
      () => repository.fetch(_id),
    ).thenAnswer((_) async => const Success(_waiting));
  });

  test('lee la solicitud del QR', () async {
    await loaded();
    final state = container.read(certificateRequestFlowProvider(_id)).value!;
    expect(state.isWaitingForApp, isTrue);
    expect(state.holderName, 'MARIANA ALEJANDRA SALAS ROJAS');
  });

  test('un error al leer llega como FailureException', () async {
    when(() => repository.fetch(_id)).thenAnswer(
      (_) async =>
          const Error(NotFoundFailure(message: 'La solicitud no existe.')),
    );
    final provider = certificateRequestFlowProvider(_id);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      container.read(provider.future),
      throwsA(isA<FailureException>()),
    );
  });

  test('con biometria pide el certificado del RIF del QR y devuelve el '
      'customerId', () async {
    biometricsAnswer();
    when(
      () => repository.apply(_application),
    ).thenAnswer((_) async => const Success(_enrollment));

    final result = await (await loaded()).apply(_application);

    final enrollment = (result as Success<CertificateEnrollment>).value;
    expect(enrollment.customerId, 'cust-1');
    final state = container.read(certificateRequestFlowProvider(_id)).value!;
    expect(state.status, CertificateAppRequestStatus.inReview);
    expect(state.holderName, 'MARIANA ALEJANDRA SALAS ROJAS');
  });

  test('con el entorno bloqueado no crea la llave ni llama al core', () async {
    biometricsAnswer();
    runtime.signals = {EnvironmentSignal.hooking};

    final result = await (await loaded()).apply(_application);

    expect(
      (result as Error<CertificateEnrollment>).failure.message,
      environmentStoppedMessage,
    );
    expect(keys.generated, isEmpty);
    expect(await DeviceCertificateStore(storage).pending('V123456789'), isNull);
    verifyNever(() => repository.apply(any()));
  });

  test('si la biometria falla no llama al core', () async {
    biometricsAnswer(ok: false);

    final result = await (await loaded()).apply(_application);

    expect(
      (result as Error<CertificateEnrollment>).failure.message,
      contains('biometría'),
    );
    verifyNever(() => repository.apply(any()));
  });

  test('sin biometria registrada, fuera de la demo, no deja seguir', () async {
    biometricsAnswer(availability: BiometricAvailability.notEnrolled);

    final result = await (await loaded()).apply(_application);

    expect(
      (result as Error<CertificateEnrollment>).failure.message,
      contains('Registra tu huella'),
    );
    verifyNever(() => repository.apply(any()));
  });

  test('en la demo, un emulador sin huella puede seguir', () async {
    container = build(demo: true);
    biometricsAnswer(availability: BiometricAvailability.notEnrolled);
    when(
      () => repository.apply(_application),
    ).thenAnswer((_) async => const Success(_enrollment));

    final result = await (await loaded()).apply(_application);

    expect(result, isA<Success<CertificateEnrollment>>());
  });

  test('un rechazo del core no mueve la solicitud', () async {
    biometricsAnswer();
    when(() => repository.apply(_application)).thenAnswer(
      (_) async => const Error(
        ValidationFailure(message: 'El RIF ya tiene un certificado.'),
      ),
    );

    final result = await (await loaded()).apply(_application);

    expect(
      (result as Error<CertificateEnrollment>).failure.message,
      'El RIF ya tiene un certificado.',
    );
    final state = container.read(certificateRequestFlowProvider(_id)).value!;
    expect(state.isWaitingForApp, isTrue);
  });

  group('certificado del telefono', () {
    const user = 'v123456789';
    const rif = 'V123456789';
    final scope = deviceKeyScope(rif);
    late DeviceCertificateStore store;

    CertificateApplication? sent;

    void coreAnswers(Result<CertificateEnrollment> Function() answer) {
      sent = null;
      when(() => repository.apply(any())).thenAnswer((invocation) async {
        sent = invocation.positionalArguments.first as CertificateApplication;
        return answer();
      });
    }

    setUp(() {
      keys = FakeSigningKeyService(present: {});
      container = build(user: user);
      store = DeviceCertificateStore(storage);
      biometricsAnswer();
    });

    test('el alcance es seniat_invoicing_<RIF>, sin hash ni usuario', () {
      expect(scope, 'seniat_invoicing_V123456789');
      expect(CertificateRequestFlow.deviceKeyAlias(rif), scope);
    });

    test('con la llave heredada, una solicitud nueva usa un alias temporal, '
        'adopta el puntero al 202 y nunca toca la heredada', () async {
      keys.present!.add(scope);
      await store.save(rif, 'PEM-HEREDADO');
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);

      final alias = keys.generated.single;
      expect(alias, startsWith('${scope}_'));
      expect(alias, isNot(scope));
      expect(keys.signedAliases, [alias]);
      expect(await store.keyAlias(rif), alias);
      expect(keys.deleted, isEmpty);
      expect(keys.present, contains(scope));
    });

    test('con la llave heredada, un rechazo borra solo la temporal', () async {
      keys.present!.add(scope);
      coreAnswers(
        () => const Error(
          ValidationFailure(message: 'Cédula inválida.', code: 'CEDULA'),
        ),
      );

      await (await loaded()).apply(_application);

      expect(keys.deleted, [keys.generated.single]);
      expect(keys.deleted, isNot(contains(scope)));
      expect(keys.present, contains(scope));
      expect(await store.keyAlias(rif), isNull);
    });

    test('con la llave disponible manda csrDispositivo, sin pedir otra '
        'biometria, y al 202 adopta la llave', () async {
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);

      final alias = keys.generated.single;
      expect(alias, startsWith('${scope}_'));
      final csr = sent!.deviceCsrPem!;
      expect(csr, startsWith('-----BEGIN CERTIFICATE REQUEST-----'));
      expect(sent!.pin, _application.pin);
      final info = Pkcs10.certificationRequestInfo(
        commonName: 'V123456789',
        subjectPublicKeyInfo: fakeSpki,
      );
      expect(keys.signed.single, info);
      expect(keys.prompts.single.title, 'Proteger tu certificado');
      verifyNever(() => biometrics.authenticate(reason: any(named: 'reason')));
      expect(await store.keyAlias(rif), alias);
      expect(await store.pending(rif), isNull);
      expect(keys.deleted, isEmpty);
    });

    test('si la persona cancela el dialogo no llama al core y borra la llave '
        'temporal', () async {
      keys.signFailures.add(
        const DeviceKeyFailure(reason: DeviceKeyFailureReason.canceled),
      );
      coreAnswers(() => const Success(_enrollment));

      final result = await (await loaded()).apply(_application);

      expect(
        (result as Error<CertificateEnrollment>).failure.message,
        contains('biometría'),
      );
      verifyNever(() => repository.apply(any()));
      expect(keys.deleted, keys.generated);
      expect(await store.pending(rif), isNull);
    });

    test('un rechazo del core borra solo la llave temporal y no toca la '
        'adoptada', () async {
      keys.present!.add('${scope}_old');
      await store.setKeyAlias(rif, '${scope}_old');
      coreAnswers(
        () => const Error(
          ValidationFailure(message: 'Cédula inválida.', code: 'CEDULA'),
        ),
      );

      await (await loaded()).apply(_application);

      expect(keys.deleted, [keys.generated.single]);
      expect(await store.keyAlias(rif), '${scope}_old');
      expect(keys.present, contains('${scope}_old'));
      expect(await store.pending(rif), isNull);
    });

    test('al 202 de una solicitud nueva la llave anterior no se borra y el '
        'PEM viejo se descarta', () async {
      keys.present!.add('${scope}_old');
      await store.setKeyAlias(rif, '${scope}_old');
      await store.save(rif, 'PEM-VIEJO');
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);

      expect(await store.keyAlias(rif), keys.generated.single);
      expect(keys.deleted, isEmpty);
      expect(await store.has(rif), isFalse);
    });

    test('una respuesta perdida deja la llave en espera y el reintento la '
        'reutiliza en vez de crear otra', () async {
      coreAnswers(() => const Error(NetworkFailure()));
      final flow = await loaded();

      await flow.apply(_application);

      final alias = keys.generated.single;
      expect(keys.deleted, isEmpty);
      expect((await store.pending(rif))!.alias, alias);
      expect(await store.keyAlias(rif), isNull);

      coreAnswers(() => const Success(_enrollment));
      await flow.apply(_application);

      expect(keys.generated, [alias], reason: 'no crea otra llave');
      expect(keys.signedAliases, [alias, alias]);
      expect(await store.keyAlias(rif), alias);
      expect(await store.pending(rif), isNull);
    });

    test(
      'con una llave reutilizada, CERTIFICADO_YA_EXISTE la conserva',
      () async {
        coreAnswers(() => const Error(NetworkFailure()));
        final flow = await loaded();
        await flow.apply(_application);
        coreAnswers(
          () => const Error(
            ValidationFailure(
              message: 'Ya existe.',
              code: 'CERTIFICADO_YA_EXISTE',
            ),
          ),
        );

        await flow.apply(_application);

        expect(keys.deleted, isEmpty);
        expect(await store.pending(rif), isNotNull);
      },
    );

    test('una empresa (J) no crea llave y confirma con local_auth', () async {
      when(() => repository.fetch('sol-j')).thenAnswer(
        (_) async => const Success(
          CertificateAppRequest(
            id: 'sol-j',
            taxId: 'J-00000001-1',
            status: CertificateAppRequestStatus.waitingForApp,
          ),
        ),
      );
      coreAnswers(() => const Success(_enrollment));

      await (await loaded('sol-j')).apply(_application);

      expect(keys.generated, isEmpty);
      expect(sent!.deviceCsrPem, isNull);
      verify(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).called(1);
    });

    test(
      'sin soporte manda la solicitud sin csrDispositivo, con local_auth',
      () async {
        keys.failure = unsupportedKeyFailure;
        coreAnswers(() => const Success(_enrollment));

        final result = await (await loaded()).apply(_application);

        expect(result, isA<Success<CertificateEnrollment>>());
        expect(sent!.deviceCsrPem, isNull);
        verify(
          () => biometrics.authenticate(reason: any(named: 'reason')),
        ).called(1);
      },
    );

    test('en Android 8 confirma con local_auth y reintenta la firma', () async {
      keys.signFailures.add(
        const DeviceKeyFailure(
          reason: DeviceKeyFailureReason.notAuthenticated,
        ),
      );
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);

      expect(sent!.deviceCsrPem, isNotNull);
      expect(keys.signed, hasLength(2));
      verify(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).called(1);
    });

    test('al 202 se vuelven a leer el inicio de Facturar y la revision, '
        'que siguen montados en el shell', () async {
      var homeBuilds = 0;
      var enrollmentReads = 0;
      container = build(
        user: user,
        extra: [
          invoicingHomeProvider.overrideWith(
            () => _CountingHome(() => homeBuilds++),
          ),
          certificateEnrollmentProvider.overrideWith((ref) async {
            enrollmentReads++;
            return _enrollment;
          }),
        ],
      );
      final home = container.listen(invoicingHomeProvider, (_, _) {});
      addTearDown(home.close);
      final review = container.listen(
        certificateEnrollmentProvider,
        (_, _) {},
      );
      addTearDown(review.close);
      await container.read(certificateEnrollmentProvider.future);
      await pumpEventQueue();
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);
      await container.read(certificateEnrollmentProvider.future);
      await pumpEventQueue();

      expect(homeBuilds, 2);
      expect(enrollmentReads, 2);
    });

    test('al 202 se descarta el modulo compartido: lo que siga lo vuelve '
        'a leer', () async {
      var moduleReads = 0;
      final modules = InvoicingModuleCache(() async {
        moduleReads++;
        return Success(invoicingModule());
      });
      container = build(
        user: user,
        extra: [invoicingModuleCacheProvider.overrideWithValue(modules)],
      );
      await modules.read();
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);
      await modules.read();

      expect(moduleReads, 2);
    });

    test('al 202 se vuelve a preguntar como se firma', () async {
      await container.read(hasDeviceCertificateProvider.future);
      coreAnswers(() => const Success(_enrollment));

      await (await loaded()).apply(_application);
      await container.read(hasDeviceCertificateProvider.future);

      expect(modeReads, 2);
    });
  });
}
