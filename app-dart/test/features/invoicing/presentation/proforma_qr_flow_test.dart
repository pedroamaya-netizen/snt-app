import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/invoice_pdf_fake.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

class _FakeScanner implements QrScannerService {
  List<String> codes = const [];

  @override
  Future<List<String>> scan(CameraFrame frame) async => codes;
}

const _identity = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

const _proformaId = '3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';
const _qr = 'seniat://app/factura?proforma=$_proformaId';

/// Del QR de la web a la proforma, a la conversion y a la factura, con un
/// repositorio falso y el router real del modulo.
void main() {
  late _MockRepository repository;
  late FakeCameraFacade camera;
  late _FakeScanner scanner;
  late FakeSigningKeyService keys;

  FiscalDocument proforma({
    FiscalDocumentStatus status = FiscalDocumentStatus.proformaOpen,
    String? invoiceId,
  }) => fullDoc(
    id: _proformaId,
    type: FiscalDocumentType.proforma,
    status: status,
    number: 'PF-000040',
    issuerTaxId: 'J-00000001-1',
    receiverTaxId: 'J-40345678-9',
    expiresAt: DateTime.parse('2999-01-01T00:00:00-04:00'),
    invoiceId: invoiceId,
    fingerprint: 'HUELLA|2026-11-23|J000000011|100,00',
  );

  FiscalDocument invoice() => fullDoc(
    id: 'inv-9',
    issuerTaxId: 'J-00000001-1',
    receiverTaxId: 'J-40345678-9',
  );

  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key(''));
  });

  setUp(() {
    repository = _MockRepository();
    camera = FakeCameraFacade();
    scanner = _FakeScanner();
    keys = FakeSigningKeyService();
    when(
      () => repository.document('inv-9'),
    ).thenAnswer((_) async => Success(invoice()));
  });

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final biometrics = _MockBiometrics();
    when(
      biometrics.availability,
    ).thenAnswer((_) async => BiometricAvailability.available);
    when(
      () => biometrics.authenticate(reason: any(named: 'reason')),
    ).thenAnswer((_) async => const BiometricConfirmed());

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => const Scaffold(body: Text('Inicio')),
        ),
        GoRoute(
          path: Routes.home,
          builder: (context, _) =>
              const Scaffold(body: Text('Inicio de la app')),
        ),
        ...InvoicingRoutes.build().whereType<GoRoute>().where(
          (route) => route.path != InvoicingRoutes.home,
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fakeInvoicePdfRenderer(),
          fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
          withholdingRepositoryProvider.overrideWithValue(
            withholdingRepositoryWith(),
          ),
          sessionTaxpayerProvider.overrideWithValue(_identity),
          biometricServiceProvider.overrideWithValue(biometrics),
          hasDeviceCertificateProvider.overrideWith((ref) async => true),
          deviceSigningKeyProvider.overrideWith(
            (ref) async => 'seniat_invoicing_test_k',
          ),
          signingKeyServiceProvider.overrideWithValue(keys),
          cameraFacadeFactoryProvider.overrideWithValue(() => camera),
          qrScannerServiceProvider.overrideWithValue(scanner),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> scanQr(WidgetTester tester, GoRouter router) async {
    scanner.codes = [_qr];
    router.go(InvoicingRoutes.qrReader);
    await tester.pumpAndSettle();
    camera.emitFrame();
    await tester.pumpAndSettle();
  }

  testWidgets('QR to proforma to signature to the invoice', (tester) async {
    when(
      () => repository.document(_proformaId),
    ).thenAnswer((_) async => Success(proforma()));
    when(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => Success(invoice()));
    final router = await pumpApp(tester);

    await scanQr(tester, router);
    expect(find.text('Proforma PF-000040'), findsOneWidget);
    expect(find.byKey(const Key('document_expired_banner')), findsNothing);

    await tester.tap(find.byKey(const Key('document_convert_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign_sheet_start')));
    await tester.pumpAndSettle();

    expect(find.text('Factura Nº 000086'), findsOneWidget);
    expect(keys.signed, hasLength(1));
    final authorization = verify(
      () => repository.convertProforma(
        _proformaId,
        authorization: captureAny(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).captured.single;
    expect(authorization, isA<DeviceAuthorization>());
  });

  testWidgets('an already converted proforma goes straight to its invoice', (
    tester,
  ) async {
    when(() => repository.document(_proformaId)).thenAnswer(
      (_) async => Success(
        proforma(
          status: FiscalDocumentStatus.proformaConverted,
          invoiceId: 'inv-9',
        ),
      ),
    );
    final router = await pumpApp(tester);

    await scanQr(tester, router);

    expect(find.text('Factura Nº 000086'), findsOneWidget);
    expect(find.text('Proforma PF-000040'), findsNothing);
    verifyNever(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('the core says it converted while signing: the invoice opens', (
    tester,
  ) async {
    var converted = false;
    when(() => repository.document(_proformaId)).thenAnswer(
      (_) async => Success(
        converted
            ? proforma(
                status: FiscalDocumentStatus.proformaConverted,
                invoiceId: 'inv-9',
              )
            : proforma(),
      ),
    );
    when(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {
      converted = true;
      return const Error(
        ValidationFailure(
          message: 'La proforma ya fue convertida.',
          code: 'PROFORMA_YA_CONVERTIDA',
        ),
      );
    });
    final router = await pumpApp(tester);

    await scanQr(tester, router);
    await tester.tap(find.byKey(const Key('document_convert_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign_sheet_start')));
    await tester.pumpAndSettle();

    expect(find.text('Factura Nº 000086'), findsOneWidget);
  });

  testWidgets('a proforma of another account says so and goes back', (
    tester,
  ) async {
    when(
      () => repository.document(_proformaId),
    ).thenAnswer((_) async => const Error(NotFoundFailure()));
    final router = await pumpApp(tester);

    await scanQr(tester, router);
    expect(find.text('Esta proforma no es de tu cuenta'), findsOneWidget);

    await tester.tap(find.byKey(const Key('document_back_button')));
    await tester.pumpAndSettle();

    expect(find.text('Inicio de la app'), findsOneWidget);
  });
}
