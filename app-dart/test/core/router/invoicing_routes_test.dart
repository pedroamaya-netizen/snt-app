import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/qr_scanner_service.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_qr_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_customization_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_document_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_books_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_certificate_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/my_code_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_qr_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/proforma_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/qr_reader_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/quick_charge_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_batch_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_voucher_screen.dart';

/// Adaptador sin red: toda llamada falla al instante, como un telefono sin
/// conexion, para que cada pantalla muestre su error.
class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException.connectionError(
    requestOptions: options,
    reason: 'sin red en el test',
  );

  @override
  void close({bool force = false}) {}
}

/// Lector que contesta lo que diga [codes] en cada cuadro.
class _FakeScanner implements QrScannerService {
  List<String> codes = const [];

  @override
  Future<List<String>> scan(CameraFrame frame) async => codes;
}

Dio _offlineDio() =>
    Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = _OfflineAdapter();

const _proformaId = '3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';

/// El `d` del vector compartido con la web (nota de credito).
const _noteD =
    'eyJ2IjoxLCJ0IjoiTkMiLCJmIjoiM2ZhODVmNjQtNTcxNy00NTYyLWIzZmMtMmM5NjNmNjZh'
    'ZmE2IiwibSI6IkVycm9yIGVuIGVsIHByZWNpbyAoZmFjdHVyw6kgZGUgbcOhcykiLCJrIjoi'
    'OWIyYzFlNGEtN2QzZi00YThlLWIxYzItNWU2ZjdhOGI5YzBkIiwiaSI6W1sxLDEwMDBdXSwi'
    'YyI6MTE2MH0';

void main() {
  late FakeCameraFacade camera;
  late _FakeScanner scanner;

  setUp(() {
    camera = FakeCameraFacade();
    scanner = _FakeScanner();
  });

  /// Router propio: una `/` trivial y las rutas del modulo sin el inicio,
  /// que necesita providers y no es parte de este test.
  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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

    // El detalle del documento y los libros leen providers: sin sesion y con
    // el repositorio sin configurar, cada uno muestra su error.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          invoicingDioProvider.overrideWithValue(_offlineDio()),
          sessionTaxpayerProvider.overrideWithValue(null),
          cameraFacadeFactoryProvider.overrideWithValue(() => camera),
          qrScannerServiceProvider.overrideWithValue(scanner),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('cada ruta del modulo abre su pantalla', (tester) async {
    final router = await pumpRouter(tester);

    final cases = <(String, Type, String)>[
      (InvoicingRoutes.newInvoice, InvoiceNewScreen, 'Nueva factura'),
      (InvoicingRoutes.newProforma, ProformaNewScreen, 'Nueva proforma'),
      (InvoicingRoutes.qrReader, QrReaderScreen, 'Escanear código'),
      (InvoicingRoutes.myCode, MyCodeScreen, 'Mi código para facturas'),
      (
        InvoicingRoutes.withholdingBatch,
        WithholdingBatchScreen,
        'Comprobantes de retención',
      ),
      (
        InvoicingRoutes.books,
        InvoicingBooksScreen,
        'No pudimos cargar los libros',
      ),
      (
        InvoicingRoutes.certificate,
        InvoicingCertificateScreen,
        'Certificado de facturación',
      ),
      (InvoicingRoutes.contingency, ContingencyScreen, 'Contingencia'),
      (
        InvoicingRoutes.customization,
        InvoiceCustomizationScreen,
        'Personalización de la factura',
      ),
      (
        InvoicingRoutes.contingencyNew,
        ContingencyNewScreen,
        'Toma la foto de la factura',
      ),
      (
        InvoicingRoutes.documentPath('FAC-1'),
        InvoiceDocumentScreen,
        'No pudimos cargar el documento',
      ),
      (
        InvoicingRoutes.notePath('FAC-1', NoteKind.credit),
        NoteScreen,
        'Nota de crédito',
      ),
      (
        InvoicingRoutes.withholdingPath('FAC-1'),
        WithholdingScreen,
        'Comprobante de retención',
      ),
      (
        InvoicingRoutes.withholdingVoucherPath('C-1'),
        WithholdingVoucherScreen,
        'Comprobante de retención',
      ),
    ];

    for (final (path, type, title) in cases) {
      router.go(path);
      await tester.pumpAndSettle();

      expect(find.byType(type), findsOneWidget, reason: path);
      // Las pantallas de proceso repiten su nombre en la cabecera y en el
      // cuerpo: basta con que aparezca.
      expect(find.text(title), findsWidgets, reason: path);
    }
  });

  testWidgets('el id del documento viaja codificado y llega decodificado', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    expect(
      InvoicingRoutes.documentPath('a/b c'),
      '/facturas/documento/a%2Fb%20c',
    );

    router.go(InvoicingRoutes.documentPath('a/b c'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<InvoiceDocumentScreen>(find.byType(InvoiceDocumentScreen))
          .documentId,
      'a/b c',
    );
  });

  testWidgets('la nota de debito se abre con tipo=debito', (tester) async {
    final router = await pumpRouter(tester);
    final path = InvoicingRoutes.notePath('X', NoteKind.debit);

    expect(path, contains('tipo=debito'));

    router.go(path);
    await tester.pumpAndSettle();

    expect(find.text('Nota de débito'), findsWidgets);
    expect(
      tester.widget<NoteScreen>(find.byType(NoteScreen)).kind,
      NoteKind.debit,
    );
  });

  testWidgets('la ruta de cobro abre Facturar con QR con su RIF', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(InvoicingRoutes.quickChargePath('V123456789'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<QuickChargeScreen>(find.byType(QuickChargeScreen)).rif,
      'V123456789',
    );
    expect(find.text('No pudimos preparar la factura'), findsOneWidget);
  });

  test('la ruta de Facturar con QR lleva el RIF en el query', () {
    expect(InvoicingRoutes.quickChargePath(), '/facturas/cobrar');
    expect(
      InvoicingRoutes.quickChargePath('V123456789'),
      '/facturas/cobrar?rif=V123456789',
    );
  });

  testWidgets('el lector lleva el codigo de un cliente a Facturar con QR', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    scanner.codes = ['SENIAT:RIF:j-40345678-9'];

    router.go(InvoicingRoutes.qrReader);
    await tester.pumpAndSettle();
    camera.emitFrame();
    await tester.pumpAndSettle();

    expect(find.byType(QrReaderScreen), findsNothing);
    final screen = tester.widget<QuickChargeScreen>(
      find.byType(QuickChargeScreen),
    );
    expect(screen.rif, 'J403456789');
  });

  testWidgets('Escribir el RIF del lector abre Facturar con QR sin RIF', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.go(InvoicingRoutes.qrReader);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qr_reader_type_rif')));
    await tester.pumpAndSettle();

    expect(find.byType(QrReaderScreen), findsNothing);
    expect(
      tester.widget<QuickChargeScreen>(find.byType(QuickChargeScreen)).rif,
      isNull,
    );
  });

  testWidgets('el lector del asistente devuelve el RIF y rechaza el QR del '
      'certificado', (tester) async {
    final router = await pumpRouter(tester);
    String? read;
    var closed = false;

    unawaited(
      router.push<String>(InvoicingRoutes.qrReaderClientPath).then((rif) {
        read = rif;
        closed = true;
      }),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qr_reader_type_rif')), findsNothing);

    scanner.codes = ['seniat://app/certificado?rif=V123456789'];
    camera.emitFrame();
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    expect(find.byKey(const Key('qr_reader_rejected')), findsOneWidget);

    scanner.codes = ['SENIAT:RIF:J403456789'];
    camera.emitFrame();
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(read, 'J403456789');
    expect(find.byType(QrReaderScreen), findsNothing);
  });

  test('NoteKind.fromQuery', () {
    expect(NoteKind.fromQuery('debito'), NoteKind.debit);
    expect(NoteKind.fromQuery(null), NoteKind.credit);
    expect(NoteKind.fromQuery('credito'), NoteKind.credit);
    expect(NoteKind.fromQuery('otro'), NoteKind.credit);
  });

  group('QR de una nota', () {
    NoteQrScreen screen(WidgetTester tester) =>
        tester.widget<NoteQrScreen>(find.byType(NoteQrScreen));

    testWidgets('el lector lleva el QR a la pantalla de la nota', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      scanner.codes = ['seniat://app/nota?d=$_noteD'];

      router.go(InvoicingRoutes.qrReader);
      await tester.pumpAndSettle();
      camera.emitFrame();
      await tester.pumpAndSettle();

      expect(find.byType(QrReaderScreen), findsNothing);
      expect(screen(tester).payload, _noteD);
      expect(screen(tester).key, const ValueKey<String?>(_noteD));
    });

    testWidgets('el enlace abre la pantalla con su parametro d', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/nota?d=$_noteD');
      await tester.pumpAndSettle();

      expect(screen(tester).payload, _noteD);
    });

    testWidgets('otro QR es otra nota: la pantalla se recrea', (tester) async {
      final router = await pumpRouter(tester);

      router.go('/nota?d=$_noteD');
      await tester.pumpAndSettle();
      final first = tester.state(find.byType(NoteQrScreen));

      router.go('/nota?d=otroCodigo');
      await tester.pumpAndSettle();

      expect(screen(tester).payload, 'otroCodigo');
      expect(tester.state(find.byType(NoteQrScreen)), isNot(first));
    });

    testWidgets('un codigo que no sirve lo dice y Volver va al Inicio', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/nota?d=basura');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('note_qr_invalid')), findsOneWidget);

      await tester.tap(find.byKey(const Key('note_qr_back')));
      await tester.pumpAndSettle();

      expect(find.text('Inicio de la app'), findsOneWidget);
    });

    testWidgets('sin el parametro tambien es un codigo invalido', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/nota');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('note_qr_invalid')), findsOneWidget);
    });
  });

  group('QR de un despacho', () {
    // La orden del vector compartido con la web (caso 1).
    const dispatchD =
        'eyJ2IjoxLCJ0IjoiT0UiLCJmIjoiM2ZhODVmNjQtNTcxNy00NTYyLWIzZmMtMmM5NjNmNj'
        'ZhZmE2IiwiZCI6IkNhbGxlIDIsIFZhbGVuY2lhIiwicCI6IkFCMTIzQ0QiLCJjYyI6IlYx'
        'MjM0NTY3OCIsImNuIjoiUEVEUk8gUMOJUkVaIiwiaSI6W1sxLCI0IiwiVU5EIixudWxsXV'
        '0sImsiOiJhYmMxMjMifQ';
    DispatchQrScreen screen(WidgetTester tester) =>
        tester.widget<DispatchQrScreen>(find.byType(DispatchQrScreen));

    testWidgets('el lector lleva el QR a la pantalla del despacho', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      scanner.codes = ['seniat://app/despacho?d=$dispatchD'];

      router.go(InvoicingRoutes.qrReader);
      await tester.pumpAndSettle();
      camera.emitFrame();
      await tester.pumpAndSettle();

      expect(find.byType(QrReaderScreen), findsNothing);
      expect(screen(tester).payload, dispatchD);
      expect(screen(tester).key, const ValueKey<String?>(dispatchD));
    });

    testWidgets('un codigo que no sirve lo dice y Volver va al Inicio', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/despacho?d=basura');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dispatch_qr_invalid')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dispatch_qr_back')));
      await tester.pumpAndSettle();

      expect(find.text('Inicio de la app'), findsOneWidget);
    });
  });

  group('QR de firma de una proforma', () {
    InvoiceDocumentScreen screen(WidgetTester tester) => tester
        .widget<InvoiceDocumentScreen>(find.byType(InvoiceDocumentScreen));

    testWidgets('el lector lleva el QR a la proforma, en el lugar del lector', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      scanner.codes = ['seniat://app/factura?proforma=$_proformaId'];

      router.go(InvoicingRoutes.qrReader);
      await tester.pumpAndSettle();
      camera.emitFrame();
      await tester.pumpAndSettle();

      expect(find.byType(QrReaderScreen), findsNothing);
      expect(screen(tester).documentId, _proformaId);
      expect(screen(tester).fromQr, isTrue);
      expect(screen(tester).key, const ValueKey(_proformaId));
    });

    testWidgets('el enlace llega con el id en mayusculas y se normaliza', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/factura?proforma=${_proformaId.toUpperCase()}');
      await tester.pumpAndSettle();

      expect(screen(tester).documentId, _proformaId);
    });

    testWidgets('otro QR es otra proforma: la pantalla se recrea', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      const other = '11111111-2222-4333-8444-555555555555';

      router.go('/factura?proforma=$_proformaId');
      await tester.pumpAndSettle();
      final first = tester.state(find.byType(InvoiceDocumentScreen));

      router.go('/factura?proforma=$other');
      await tester.pumpAndSettle();

      expect(screen(tester).documentId, other);
      expect(tester.state(find.byType(InvoiceDocumentScreen)), isNot(first));
    });

    testWidgets('un id que no es UUID dice que el enlace no sirve y Volver '
        'va al Inicio', (tester) async {
      final router = await pumpRouter(tester);

      router.go('/factura?proforma=123');
      await tester.pumpAndSettle();
      expect(find.text('Este enlace no es válido'), findsOneWidget);

      await tester.tap(find.byKey(const Key('document_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Inicio de la app'), findsOneWidget);
    });

    testWidgets('sin el parametro tambien es un enlace invalido', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      router.go('/factura');
      await tester.pumpAndSettle();

      expect(find.text('Este enlace no es válido'), findsOneWidget);
    });

    testWidgets('con algo debajo, Volver regresa a esa pantalla', (
      tester,
    ) async {
      final router = await pumpRouter(tester);

      unawaited(router.push('/factura?proforma=123'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('document_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Inicio'), findsOneWidget);
      expect(find.text('Inicio de la app'), findsNothing);
    });

    testWidgets('el documento abierto solo tambien vuelve al Inicio', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final router = await pumpRouter(tester);

      router.go(InvoicingRoutes.documentPath('FAC-1'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('Inicio de la app'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('el enlace de la web para revocar abre el certificado y Volver '
      'va al Inicio (11/12)', (tester) async {
    final semantics = tester.ensureSemantics();
    final router = await pumpRouter(tester);

    // `seniat://app/facturas/certificado` llega al router como esta ruta.
    router.go('/facturas/certificado');
    await tester.pumpAndSettle();
    expect(find.byType(InvoicingCertificateScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Volver'));
    await tester.pumpAndSettle();

    expect(find.text('Inicio de la app'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('volver regresa a la pantalla anterior', (tester) async {
    final semantics = tester.ensureSemantics();
    final router = await pumpRouter(tester);

    unawaited(router.push(InvoicingRoutes.books));
    await tester.pumpAndSettle();
    expect(find.byType(InvoicingBooksScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Volver'));
    await tester.pumpAndSettle();

    expect(find.byType(InvoicingBooksScreen), findsNothing);
    expect(find.text('Inicio'), findsOneWidget);
    semantics.dispose();
  });
}
