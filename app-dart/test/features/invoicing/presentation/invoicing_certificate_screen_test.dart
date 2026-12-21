import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness_provider.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker_provider.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_certificate_screen.dart';

import '../../../support/fake_signing_key_service.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _AvailableLauncher implements FaceLivenessLauncher {
  @override
  bool get capturesBeforeSubmit => false;

  @override
  bool get isAvailable => true;

  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async => const LivenessResult(LivenessOutcome.canceled);
}

class _FakeRevoker implements CertificateRevoker {
  final revoked = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<Result<List<RevocationReason>>> reasons(String customerId) async =>
      const Success([RevocationReason(code: 3, label: 'Pérdida del teléfono')]);

  @override
  Future<RevocationAttempt> revoke({
    required List<String> customerIds,
    required int reasonCode,
  }) async {
    revoked.addAll(customerIds);
    return RevocationAttempt(revoked: customerIds);
  }
}

const _identity = TaxpayerIdentity(
  rif: 'J-00000001-1',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

const _user = 'j000000011';

void main() {
  late _MockRepository repository;
  late InMemorySecureStorage storage;
  late ProviderContainer container;
  late FakeSigningKeyService keys;

  setUp(() {
    repository = _MockRepository();
    storage = InMemorySecureStorage();
    keys = FakeSigningKeyService(present: {});
  });

  Future<void> pump(
    WidgetTester tester, {
    VoidCallback? onRequest,
    CertificateRevoker? revoker,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        deviceCertificateStoreProvider.overrideWithValue(
          DeviceCertificateStore(storage),
        ),
        sessionTaxpayerProvider.overrideWithValue(_identity),
        sessionUsernameProvider.overrideWithValue(_user),
        signingKeyServiceProvider.overrideWithValue(keys),
        faceLivenessLauncherProvider.overrideWithValue(_AvailableLauncher()),
        if (revoker != null)
          certificateRevokerProvider.overrideWithValue(revoker),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: InvoicingCertificateScreen(
            onBack: () {},
            onRequest: onRequest,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('en tramite, actualizar sincroniza el RIF y pasa a activo', (
    tester,
  ) async {
    final modules = [
      invoicingModule(certificate: CertificateStatus.inProcess),
      invoicingModule(),
    ];
    when(
      () => repository.module(),
    ).thenAnswer((_) async => Success(modules.removeAt(0)));
    when(() => repository.syncCertificate()).thenAnswer(
      (_) async => const Success(
        CertificateEnrollment(
          taxId: 'J000000011',
          status: CertificateEnrollmentStatus.active,
        ),
      ),
    );
    await pump(tester);

    expect(find.text('Tu solicitud está en revisión'), findsOneWidget);
    expect(find.text('Actualizar estado'), findsOneWidget);
    await tester.tap(find.byKey(const Key('certificate_sync_button')));
    await tester.pumpAndSettle();

    verify(() => repository.syncCertificate()).called(1);
    expect(find.text('Tu certificado está activo'), findsOneWidget);
    expect(find.text('Actualizar estado'), findsNothing);
  });

  testWidgets('si la sincronizacion falla muestra el error', (tester) async {
    when(() => repository.module()).thenAnswer(
      (_) async =>
          Success(invoicingModule(certificate: CertificateStatus.inProcess)),
    );
    when(() => repository.syncCertificate()).thenAnswer(
      (_) async =>
          const Error(ValidationFailure(message: 'Apacuana no responde')),
    );
    await pump(tester);

    await tester.tap(find.byKey(const Key('certificate_sync_button')));
    await tester.pumpAndSettle();

    expect(find.text('Apacuana no responde'), findsOneWidget);
    expect(find.text('Actualizar estado'), findsOneWidget);
  });

  testWidgets('sin certificado lo deja pedir desde la app, sin lector '
      'redundante', (tester) async {
    var requests = 0;
    when(() => repository.module()).thenAnswer(
      (_) async =>
          Success(invoicingModule(certificate: CertificateStatus.none)),
    );
    await pump(tester, onRequest: () => requests++);

    expect(
      find.textContaining('Pídelo aquí con la foto de tu cédula'),
      findsOne,
    );
    await tester.tap(find.text('Solicitar el certificado'));

    expect(requests, 1);
    // El QR del portal se lee con el lector de la cabecera del Inicio.
    expect(find.byKey(const Key('certificate_scan_button')), findsNothing);
    expect(find.text('Actualizar estado'), findsNothing);
    // Sin certificado no hay nada que revocar.
    expect(find.byKey(const Key('certificate_revoke_button')), findsNothing);
  });

  testWidgets('con el certificado activo no ofrece pedir otro', (
    tester,
  ) async {
    var requests = 0;
    when(() => repository.module()).thenAnswer(
      (_) async => Success(invoicingModule()),
    );
    await pump(tester, onRequest: () => requests++);

    expect(find.byKey(const Key('certificate_request_button')), findsNothing);
    expect(find.text('Solicitar el certificado'), findsNothing);
    expect(requests, 0);
    expect(
      find.text('Ya puedes firmar facturas, notas y comprobantes.'),
      findsOneWidget,
    );
  });

  testWidgets('revocar se ve pero esta deshabilitado', (tester) async {
    when(() => repository.module()).thenAnswer(
      // El modulo de ejemplo trae el certificado activo.
      (_) async => Success(invoicingModule()),
    );
    await pump(tester);

    expect(find.text('Disponible próximamente'), findsOneWidget);
    final button = tester.widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(const Key('certificate_revoke_button')),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(button.enabled, isFalse);
  });

  testWidgets('en tramite muestra la biometría pendiente del telefono y lo '
      'que pidio corregir el ente certificador', (tester) async {
    when(() => repository.module()).thenAnswer(
      (_) async =>
          Success(invoicingModule(certificate: CertificateStatus.inProcess)),
    );
    when(() => repository.certificate()).thenAnswer(
      (_) async => const Success(
        CertificateEnrollment(
          taxId: 'J000000011',
          status: CertificateEnrollmentStatus.inProcess,
          customerId: 'srv-1',
          review: RegistryReview(
            liveness: RegistryLiveness.notRequired,
            dataRequested: true,
            notes: [
              ReviewNote(
                name: 'Documento de identidad',
                isDocument: true,
                comment: 'se ve borroso',
              ),
            ],
          ),
          device: DeviceCertificate(
            status: CertificateEnrollmentStatus.inProcess,
            customerId: 'dev-1',
            review: RegistryReview(liveness: RegistryLiveness.pending),
          ),
        ),
      ),
    );
    await pump(tester);

    expect(find.text('Te falta verificar tu identidad'), findsOneWidget);
    expect(find.text('Verificar identidad'), findsOneWidget);
    expect(find.textContaining('se ve borroso'), findsOneWidget);
    expect(find.text('Enviar otra foto de la cédula'), findsOneWidget);
  });

  testWidgets('con el certificado activo revoca los dos registros y pasa a '
      'revocacion en curso', (tester) async {
    final revoker = _FakeRevoker();
    final modules = [
      invoicingModule(),
      invoicingModule(certificate: CertificateStatus.revocationRequested),
    ];
    when(
      () => repository.module(),
    ).thenAnswer((_) async => Success(modules.removeAt(0)));
    const active = CertificateEnrollment(
      taxId: 'J000000011',
      status: CertificateEnrollmentStatus.active,
      customerId: 'srv-1',
      device: DeviceCertificate(
        status: CertificateEnrollmentStatus.active,
        customerId: 'dev-1',
      ),
    );
    when(
      () => repository.certificate(),
    ).thenAnswer((_) async => const Success(active));
    when(
      () => repository.requestRevocation(any()),
    ).thenAnswer((_) async => const Success(active));
    when(
      () => repository.syncCertificate(),
    ).thenAnswer((_) async => const Success(active));
    await pump(tester, revoker: revoker);

    await tester.tap(find.byKey(const Key('certificate_revoke_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pérdida del teléfono'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('certificate_revocation_confirm')));
    await tester.pumpAndSettle();

    expect(revoker.revoked, ['srv-1', 'dev-1']);
    verify(() => repository.requestRevocation('Pérdida del teléfono'))
        .called(1);
    expect(find.text('La revocación está en curso'), findsOneWidget);
  });

  group('certificado del telefono', () {
    const rif = 'J000000011';
    final scope = deviceKeyScope(rif);
    final pemKey = DeviceCertificateStore.keyFor(rif);
    late DeviceCertificateStore store;

    setUp(() => store = DeviceCertificateStore(storage));

    /// Deja adoptada una llave que existe en el telefono.
    Future<void> adoptKey() async {
      keys.present!.add('${scope}_k');
      await store.setKeyAlias(rif, '${scope}_k');
    }

    CertificateEnrollment enrollment(String pem) => CertificateEnrollment(
      taxId: 'J000000011',
      status: CertificateEnrollmentStatus.active,
      device: DeviceCertificate(
        status: CertificateEnrollmentStatus.active,
        pem: pem,
      ),
    );

    testWidgets('muestra un solo estado de la validacion, no los dos '
        'certificados', (tester) async {
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          invoicingModule(
            certificate: CertificateStatus.inProcess,
            server: CertificateStatus.active,
            device: CertificateStatus.inProcess,
          ),
        ),
      );
      await pump(tester);

      expect(
        find.text('Estado de la validación del certificado'),
        findsOneWidget,
      );
      expect(find.text('Certificado del servidor'), findsNothing);
      expect(find.text('Certificado del teléfono'), findsNothing);
      final tag = tester.widget<StatusTag>(
        find.byKey(const Key('certificate_validation_tag')),
      );
      expect(tag.label, 'En revisión');
      expect(find.text('Tu solicitud está en revisión'), findsOneWidget);
    });

    testWidgets('con los dos activos la validacion sale activa', (
      tester,
    ) async {
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          invoicingModule(
            server: CertificateStatus.active,
            device: CertificateStatus.active,
          ),
        ),
      );
      await pump(tester);

      final tag = tester.widget<StatusTag>(
        find.byKey(const Key('certificate_validation_tag')),
      );
      expect(tag.label, 'Activo');
    });

    testWidgets('sin certificado del telefono no se dibuja la tarjeta', (
      tester,
    ) async {
      when(
        () => repository.module(),
      ).thenAnswer((_) async => Success(invoicingModule()));
      await pump(tester);

      expect(
        find.text('Estado de la validación del certificado'),
        findsNothing,
      );
    });

    testWidgets('al sincronizar guarda el PEM solo con la llave, y reemplaza '
        'uno distinto', (tester) async {
      await adoptKey();
      final modules = [
        invoicingModule(certificate: CertificateStatus.inProcess),
        invoicingModule(device: CertificateStatus.active),
        invoicingModule(device: CertificateStatus.active),
      ];
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          modules.length > 1 ? modules.removeAt(0) : modules.first,
        ),
      );
      when(
        () => repository.certificate(),
      ).thenAnswer((_) async => Success(enrollment('PEM-1')));
      final answers = [enrollment('PEM-1'), enrollment('PEM-2')];
      when(
        () => repository.syncCertificate(),
      ).thenAnswer((_) async => Success(answers.removeAt(0)));
      await pump(tester);

      await tester.tap(find.byKey(const Key('certificate_sync_button')));
      await tester.pumpAndSettle();
      expect(storage.values[pemKey], 'PEM-1');
      expect(await container.read(hasDeviceCertificateProvider.future), isTrue);

      await container.read(certificateModuleProvider.notifier).sync();
      expect(storage.values[pemKey], 'PEM-2', reason: 'no deja uno viejo');
    });

    testWidgets('sin la llave en el telefono el PEM no se guarda', (
      tester,
    ) async {
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          invoicingModule(certificate: CertificateStatus.inProcess),
        ),
      );
      when(
        () => repository.syncCertificate(),
      ).thenAnswer((_) async => Success(enrollment('PEM-1')));
      await pump(tester);

      await tester.tap(find.byKey(const Key('certificate_sync_button')));
      await tester.pumpAndSettle();

      expect(storage.values[pemKey], isNull);
    });

    testWidgets('un dispositivo que no esta activo no guarda nada', (
      tester,
    ) async {
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          invoicingModule(certificate: CertificateStatus.inProcess),
        ),
      );
      when(() => repository.syncCertificate()).thenAnswer(
        (_) async => const Success(
          CertificateEnrollment(
            taxId: 'J000000011',
            status: CertificateEnrollmentStatus.inProcess,
            device: DeviceCertificate(
              status: CertificateEnrollmentStatus.inProcess,
              pem: 'PEM',
            ),
          ),
        ),
      );
      await adoptKey();
      await pump(tester);

      await tester.tap(find.byKey(const Key('certificate_sync_button')));
      await tester.pumpAndSettle();

      expect(storage.values[pemKey], isNull);
    });

    void activeDeviceModule(String pem) {
      when(() => repository.module()).thenAnswer(
        (_) async => Success(
          invoicingModule(
            server: CertificateStatus.active,
            device: CertificateStatus.active,
          ),
        ),
      );
      when(
        () => repository.certificate(),
      ).thenAnswer((_) async => Success(enrollment(pem)));
    }

    testWidgets('si el modulo ya trae el telefono activo y no hay PEM, lo '
        'trae y lo guarda', (tester) async {
      await adoptKey();
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(storage.values[pemKey], 'PEM-9');
    });

    testWidgets('un PEM guardado distinto del del core se reemplaza', (
      tester,
    ) async {
      await adoptKey();
      storage.values[pemKey] = 'PEM-VIEJO';
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(storage.values[pemKey], 'PEM-9');
    });

    testWidgets('sin la llave no guarda el PEM, borra uno viejo y avisa', (
      tester,
    ) async {
      await store.setKeyAlias(rif, '${scope}_gone');
      storage.values[pemKey] = 'PEM-VIEJO';
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(storage.values[pemKey], isNull);
      verifyNever(() => repository.certificate());
      expect(
        find.byKey(const Key('certificate_missing_device_key')),
        findsOneWidget,
      );
      expect(
        find.text('Ya puedes firmar facturas, notas y comprobantes.'),
        findsNothing,
      );
    });

    testWidgets('con la llave presente no muestra el aviso de llave faltante', (
      tester,
    ) async {
      await adoptKey();
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(
        find.byKey(const Key('certificate_missing_device_key')),
        findsNothing,
      );
      // Con el del telefono la firma se confirma aqui, sin clave (11/12).
      expect(
        find.textContaining('Cada firma la confirmas en este teléfono'),
        findsOneWidget,
      );
      expect(find.textContaining('clave'), findsNothing);
    });

    testWidgets('la llave heredada (sin puntero) cuenta como la llave: su '
        'PEM de la version anterior se conserva', (tester) async {
      keys.present!.add(scope);
      storage.values['invoicing.device_cert.J000000011'] = 'PEM-9';
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(storage.values[pemKey], 'PEM-9');
      expect(await store.keyAlias(rif), isNull, reason: 'no crea puntero');
      expect(keys.deleted, isEmpty);
      expect(keys.generated, isEmpty);
    });

    testWidgets('una llave en espera (respuesta perdida) se adopta al ver el '
        'certificado activo', (tester) async {
      keys.present!.add('${scope}_p');
      await store.savePending(
        rif,
        PendingDeviceKey(alias: '${scope}_p', publicKey: fakeSpki),
      );
      activeDeviceModule('PEM-9');
      await pump(tester);

      expect(await store.keyAlias(rif), '${scope}_p');
      expect(await store.pending(rif), isNull);
      expect(storage.values[pemKey], 'PEM-9');
    });
  });
}
