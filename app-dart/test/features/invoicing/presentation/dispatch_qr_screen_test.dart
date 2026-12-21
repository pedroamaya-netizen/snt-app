import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_qr_screen.dart';

import '../../../support/fake_signing_key_service.dart';
import '../../../support/fixtures.dart';
import '../dispatch_test_support.dart';

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(taxId: 'J000000011', name: 'EMISOR, C.A.');

const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';

/// Los casos del vector compartido con la web.
List<Map<String, dynamic>> get _cases =>
    ((fixture('invoicing/dispatch_qr_vector.json')
                as Map<String, dynamic>)['casos']
            as List)
        .cast<Map<String, dynamic>>();

String _dOf(Map<String, dynamic> c) =>
    Uri.parse(c['url'] as String).queryParameters['d']!;

late _MockDocuments _documents;
late MockDispatchRepository _dispatches;
late FakeSigningKeyService _keys;
String? _opened;
(DispatchType, String?)? _inApp;

Future<void> _pump(
  WidgetTester tester, {
  required String payload,
  CertificateStatus? device = CertificateStatus.active,
  Size size = const Size(400, 4000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(() => _documents.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J000000011',
        certificateStatus: CertificateStatus.active,
        serverCertificateStatus: CertificateStatus.active,
        deviceCertificateStatus: device,
        actions: const {},
      ),
    ),
  );
  when(() => _documents.taxpayer('J000000011')).thenAnswer(
    (_) async =>
        const Success(FiscalParty(taxId: 'J000000011', name: 'EMISOR, C.A.')),
  );
  final container = ProviderContainer(
    overrides: [
      hasDeviceCertificateProvider.overrideWith((ref) async => device != null),
      signingKeyServiceProvider.overrideWithValue(_keys),
      deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
      biometricServiceProvider.overrideWithValue(CountingBiometrics()),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_documents),
      dispatchRepositoryProvider.overrideWithValue(_dispatches),
      invoicingAccountProvider.overrideWithValue(_account),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: DispatchQrScreen(
          payload: payload,
          onBack: () {},
          onDispatch: (id) => _opened = id,
          onNewInApp: (type, invoiceId) => _inApp = (type, invoiceId),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(
      const DispatchRequest(
        type: DispatchType.dispatchGuide,
        destination: '',
        transport: DispatchTransport(plate: '', driverId: '', driverName: ''),
        lines: [],
      ),
    );
  });

  setUp(() {
    _documents = _MockDocuments();
    _dispatches = MockDispatchRepository();
    _keys = FakeSigningKeyService();
    _opened = null;
    _inApp = null;
    when(
      () => _dispatches.invoiceDeliveries(any()),
    ).thenAnswer((_) async => Success(sampleDeliveries()));
    when(
      () => _dispatches.issue(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => Success(sampleOrder()));
  });

  testWidgets('la orden del vector: firma la intencion con la llave del QR', (
    tester,
  ) async {
    final c = _cases[0];
    await _pump(tester, payload: _dOf(c));

    expect(find.text('Calle 2, Valencia'), findsOneWidget);
    expect(find.text('Nº 000007'), findsOneWidget);
    expect(find.textContaining('4 UND · Silla'), findsOneWidget);

    await _tap(tester, 'dispatch_qr_sign');
    await _tap(tester, 'sign_sheet_start');

    expect(find.text('Orden de entrega emitida'), findsOneWidget);
    final captured = verify(
      () => _dispatches.issue(
        captureAny(),
        authorization: captureAny(named: 'authorization'),
        idempotencyKey: captureAny(named: 'idempotencyKey'),
      ),
    ).captured;
    expect(
      (captured[0] as DispatchRequest).invoiceId,
      (c['cuerpo'] as Map<String, dynamic>)['facturaId'],
    );
    expect(captured[1], isA<DeviceAuthorization>());
    expect(captured[2], c['llave']);
    expect(
      _keys.signed.single,
      Uint8List.fromList(utf8.encode(c['intencion'] as String)),
    );
    await _tap(tester, 'dispatch_qr_view');
    expect(_opened, 'o0000000-0000-4000-8000-000000000001');
  });

  testWidgets('la guia de venta muestra destinatario, precios y peso', (
    tester,
  ) async {
    await _pump(tester, payload: _dOf(_cases[2]));

    expect(find.text('Guía de despacho'), findsWidgets);
    expect(find.text('Venta'), findsOneWidget);
    expect(
      find.textContaining('10 UND · Silla plástica | blanca'),
      findsOneWidget,
    );
    expect(find.textContaining('Bs. 25,50 c/u'), findsOneWidget);
    expect(find.textContaining('2,5 CAJA · Tornillos'), findsOneWidget);
    expect(find.text('Bs. 505,00'), findsOneWidget);
    expect(find.text('24 kg'), findsOneWidget);
    verifyNever(() => _dispatches.invoiceDeliveries(any()));
  });

  testWidgets('la guia de venta sobrevive a 320px con texto al 160 %', (
    tester,
  ) async {
    await _pump(
      tester,
      payload: _dOf(_cases[2]),
      size: const Size(320, 6000),
      textScale: 1.6,
    );

    expect(find.textContaining('Bs. 25,50 c/u'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin llave del telefono ofrece el despacho de la app', (
    tester,
  ) async {
    await _pump(tester, payload: _dOf(_cases[1]), device: null);

    expect(find.byKey(const Key('dispatch_qr_sign')), findsNothing);
    await _tap(tester, 'dispatch_qr_open_new');

    expect(_inApp, (DispatchType.deliveryOrder, null));
  });

  testWidgets('con el certificado del telefono inactivo no firma', (
    tester,
  ) async {
    await _pump(
      tester,
      payload: _dOf(_cases[1]),
      device: CertificateStatus.inProcess,
    );

    expect(find.byKey(const Key('dispatch_qr_no_certificate')), findsOne);
    expect(find.byKey(const Key('dispatch_qr_sign')), findsNothing);
  });

  testWidgets('un codigo que no sirve lo explica', (tester) async {
    await _pump(tester, payload: 'basura');

    expect(find.byKey(const Key('dispatch_qr_invalid')), findsOneWidget);
  });
}
