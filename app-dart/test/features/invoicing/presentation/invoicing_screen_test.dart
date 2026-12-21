import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/featured_card.dart';
import 'package:seniat/core/widgets/header_round_button.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_access_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_row.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/month_summary_card.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/fake_invoicing_access.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/navigation_bar.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _identity = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

final DateTime _october = DateTime.parse('2026-10-30T12:00:00-04:00');

/// 40 facturas de octubre, la mas reciente primero, numeradas desde 100.
List<FiscalDocument> _manyDocs(int count) => [
  for (var i = 0; i < count; i++)
    fiscalDoc(
      id: 'doc$i',
      number: '${100 + i}',
      issuedAt: DateTime.utc(
        2026,
        10,
        28,
        12,
      ).subtract(Duration(minutes: i)).toIso8601String(),
      receiverName: 'CLIENTE $i C.A.',
    ),
];

late _MockRepository _repository;

Future<void> _pump(
  WidgetTester tester, {
  List<FiscalDocument>? issued,
  List<FiscalDocument>? received,
  InvoicingModule? module,
  Map<String, WithholdingStatus> withholding = const {},
  Failure? documentsFailure,
  DateTime? now,
  Size surfaceSize = const Size(400, 6000),
  double textScale = 1,
  ValueChanged<String>? onDocument,
  VoidCallback? onNewInvoice,
  VoidCallback? onNewProforma,
  VoidCallback? onQrInvoice,
  VoidCallback? onBooks,
  VoidCallback? onCertificate,
  VoidCallback? onMyCode,
  VoidCallback? onCustomization,
  VoidCallback? onDpp,
  VoidCallback? onIslrReturn,
  VoidCallback? onCatalog,
  VoidCallback? onDispatches,
  Completer<void>? hold,
  DocumentTab initialTab = DocumentTab.issued,
  InvoicingAccess? access,
  FakeInvoicingAccessRepository? accessRepository,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  when(() => _repository.module()).thenAnswer((_) async {
    // Con [hold] el inicio se queda cargando hasta que el test lo suelte.
    await hold?.future;
    return Success(module ?? invoicingModule());
  });
  when(
    () => _repository.documents(
      direction: DocumentDirection.issued,
    ),
  ).thenAnswer(
    (_) async => documentsFailure != null
        ? Error(documentsFailure)
        : Success(issued ?? _manyDocs(3)),
  );
  when(
    () => _repository.documents(
      direction: DocumentDirection.received,
    ),
  ).thenAnswer((_) async => Success(received ?? const []));
  final withholdings = withholdingRepositoryWith(
    states: [
      for (final MapEntry(:key, :value) in withholding.entries)
        withholdingState(key, value),
    ],
  );

  final container = ProviderContainer(
    overrides: [
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      withholdingRepositoryProvider.overrideWithValue(withholdings),
      sessionTaxpayerProvider.overrideWithValue(_identity),
      if (access != null || accessRepository != null)
        invoicingAccessRepositoryProvider.overrideWithValue(
          accessRepository ?? FakeInvoicingAccessRepository(access),
        ),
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
        home: InvoicingScreen(
          initialTab: initialTab,
          now: () => now ?? _october,
          onBack: () {},
          onDocument: onDocument,
          onNewInvoice: onNewInvoice,
          onNewProforma: onNewProforma,
          onQrInvoice: onQrInvoice,
          onBooks: onBooks,
          onCertificate: onCertificate,
          onMyCode: onMyCode,
          onCustomization: onCustomization,
          onDpp: onDpp,
          onIslrReturn: onIslrReturn,
          onCatalog: onCatalog,
          onDispatches: onDispatches,
        ),
      ),
    ),
  );
  // El esqueleto late sin parar: mientras carga no se puede esperar reposo.
  if (hold != null) {
    await tester.pump();
    return;
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(DocumentDirection.issued);
    FeaturedCard.debugFreeze = true;
  });
  tearDownAll(() => FeaturedCard.debugFreeze = false);
  setUp(() => _repository = _MockRepository());

  group('resumen', () {
    testWidgets('muestra el mes, los montos y la cuenta de documentos', (
      tester,
    ) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(id: 'a', total: 1160000, vat: 160000),
          fiscalDoc(id: 'b', total: 2320000, vat: 320000),
          fiscalDoc(
            id: 'nc',
            type: FiscalDocumentType.creditNote,
            total: 232000,
            vat: 32000,
          ),
        ],
      );

      expect(find.text('Tus facturas'), findsOneWidget);
      expect(find.text('RIF J000000011'), findsOneWidget);
      expect(find.text('COMERCIALIZADORA HORIZONTE, C.A.'), findsOneWidget);
      expect(find.text('Octubre 2026'), findsOneWidget);
      // Resumen y encabezado de la lista cuentan los mismos tres.
      expect(find.text('Tres documentos'), findsNWidgets(2));
      // El resumen del mes y el neto de lo emitido (11/12) coinciden aqui.
      expect(find.text('Bs. 32.480,00'), findsNWidgets(2));
      // El IVA cobrado (Bs. 4.480,00) no se muestra desde el 28/11.
      expect(find.text('Bs. 4.480,00'), findsNothing);
      expect(
        find.text('Este mes aún no has emitido facturas.'),
        findsNothing,
      );
    });

    testWidgets('avisa cuando muestra el ultimo mes con facturas', (
      tester,
    ) async {
      await _pump(tester, now: DateTime.parse('2026-11-16T12:00:00-04:00'));

      expect(find.text('Octubre 2026'), findsOneWidget);
      expect(
        find.text('Este mes aún no has emitido facturas.'),
        findsOneWidget,
      );
    });

    testWidgets('una factura de las 22:00 del 31 sigue en octubre', (
      tester,
    ) async {
      await _pump(
        tester,
        issued: [fiscalDoc(id: 'edge', issuedAt: '2026-11-01T02:00:00Z')],
        now: DateTime.parse('2026-10-31T23:00:00-04:00'),
      );

      expect(find.text('Octubre 2026'), findsOneWidget);
      expect(find.textContaining('31/10/2026'), findsOneWidget);
    });
  });

  group('certificado', () {
    testWidgets('en revision ofrece ver el estado', (tester) async {
      var opened = 0;
      await _pump(
        tester,
        module: invoicingModule(certificate: CertificateStatus.inProcess),
        onCertificate: () => opened++,
      );

      expect(find.text('Tu certificado está en revisión'), findsOneWidget);
      expect(
        find.text('Mientras lo aprueban, puedes guardar proformas sin firmar.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver el estado'));
      expect(opened, 1);
    });

    testWidgets('sin certificado ofrece solicitarlo', (tester) async {
      await _pump(
        tester,
        module: invoicingModule(certificate: CertificateStatus.none),
      );

      expect(
        find.text('Solicita tu certificado de facturación'),
        findsOneWidget,
      );
      expect(
        find.text('Lo necesitas para firmar tus facturas.'),
        findsOneWidget,
      );
      expect(find.text('Solicitar el certificado'), findsOneWidget);
    });

    testWidgets('con certificado activo no hay aviso', (tester) async {
      await _pump(tester);

      expect(
        find.byKey(const Key('invoicing_certificate_banner')),
        findsNothing,
      );
    });
  });

  group('permisos del rol', () {
    const viewer = {InvoicingPermission.viewInvoices};
    const biller = {
      InvoicingPermission.viewInvoices,
      InvoicingPermission.createInvoices,
      InvoicingPermission.issueNotes,
      InvoicingPermission.generateWithholdings,
    };

    Future<void> pumpAs(
      WidgetTester tester, {
      InvoicingAccess? access,
      FakeInvoicingAccessRepository? accessRepository,
    }) => _pump(
      tester,
      access: access,
      accessRepository: accessRepository,
      onNewInvoice: () {},
      onNewProforma: () {},
      onQrInvoice: () {},
      onBooks: () {},
      onCertificate: () {},
      onCatalog: () {},
      onDispatches: () {},
    );

    bool enabled(WidgetTester tester, String title) {
      final inkWell = find.ancestor(
        of: find.text(title),
        matching: find.byType(InkWell),
      );
      return tester.widget<InkWell>(inkWell.first).onTap != null;
    }

    testWidgets('solo visualización: no emite y lo explica', (tester) async {
      await pumpAs(
        tester,
        access: accessOf(
          permissions: viewer,
          roleCode: 'SOLO_VISUALIZACION',
        ),
      );

      expect(find.byType(HeaderRoundButton), findsNothing);
      expect(find.byType(FeaturedCard), findsNothing);
      expect(enabled(tester, 'Proforma'), isFalse);
      expect(enabled(tester, 'Con QR'), isFalse);
      expect(enabled(tester, 'Despachos'), isFalse);
      expect(enabled(tester, 'Certificado'), isFalse);
      expect(enabled(tester, 'Mi catálogo'), isTrue);
      expect(enabled(tester, 'Libros'), isTrue);
      expect(find.text('Sin permiso'), findsNWidgets(4));
      expect(
        find.text('RIF J000000011 · Solo visualización'),
        findsOneWidget,
      );
    });

    testWidgets('facturador: emite pero no administra el certificado', (
      tester,
    ) async {
      await pumpAs(
        tester,
        access: accessOf(permissions: biller, roleCode: 'FACTURADOR'),
      );

      expect(find.byType(FeaturedCard), findsOneWidget);
      expect(enabled(tester, 'Proforma'), isTrue);
      expect(enabled(tester, 'Despachos'), isTrue);
      expect(enabled(tester, 'Certificado'), isFalse);
      expect(find.text('Sin permiso'), findsOneWidget);
    });

    testWidgets('sin «Ver facturas» se esconden las listas y los libros', (
      tester,
    ) async {
      await pumpAs(
        tester,
        access: accessOf(
          permissions: {InvoicingPermission.createInvoices},
        ),
      );

      expect(find.byKey(const Key('invoicing_documents_hidden')), findsOne);
      expect(enabled(tester, 'Mi catálogo'), isFalse);
      expect(enabled(tester, 'Libros'), isFalse);
    });

    testWidgets('administrador: todo disponible', (tester) async {
      await pumpAs(
        tester,
        access: accessOf(
          permissions: InvoicingPermission.values.toSet(),
          roleCode: 'ADMINISTRADOR',
        ),
      );
      expect(find.text('Sin permiso'), findsNothing);
      expect(enabled(tester, 'Certificado'), isTrue);
    });

    testWidgets('un core que no publica el acceso: sin restricciones', (
      tester,
    ) async {
      await pumpAs(
        tester,
        accessRepository: FakeInvoicingAccessRepository(null),
      );
      expect(find.text('Sin permiso'), findsNothing);
      expect(find.byKey(const Key('invoicing_role_line')), findsOneWidget);
    });

    testWidgets('acceso en espera: solo explica, sin accesos ni lista', (
      tester,
    ) async {
      await pumpAs(
        tester,
        access: accessOf(
          status: InvoicingAccessStatus.pending,
          representativeName: 'Ana Pérez',
        ),
      );

      expect(find.byKey(const Key('invoicing_limited_banner')), findsOneWidget);
      expect(
        find.textContaining('Mientras Ana Pérez no apruebe tu acceso'),
        findsOneWidget,
      );
      expect(find.byType(HeaderRoundButton), findsNothing);
      expect(find.text('Proforma'), findsNothing);
      expect(find.byKey(const Key('invoicing_request_again')), findsNothing);
    });

    testWidgets('acceso rechazado: vuelve a pedirlo', (tester) async {
      final repository = FakeInvoicingAccessRepository(
        accessOf(
          status: InvoicingAccessStatus.rejected,
          representativeName: 'Ana Pérez',
        ),
        requestResult: Success(
          accessOf(
            status: InvoicingAccessStatus.pending,
            representativeName: 'Ana Pérez',
          ),
        ),
      );
      await pumpAs(tester, accessRepository: repository);

      expect(find.textContaining('rechazó tu solicitud'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invoicing_request_again')));
      await tester.pumpAndSettle();

      expect(repository.requests, 1);
      expect(find.byKey(const Key('invoicing_request_again')), findsNothing);
      expect(find.textContaining('no apruebe tu acceso'), findsOneWidget);
    });

    testWidgets('si volver a pedirlo falla, lo dice', (tester) async {
      final repository = FakeInvoicingAccessRepository(
        accessOf(status: InvoicingAccessStatus.rejected),
        requestResult: const Error(
          ValidationFailure(message: 'Ya tienes una solicitud en espera.'),
        ),
      );
      await pumpAs(tester, accessRepository: repository);

      await tester.tap(find.byKey(const Key('invoicing_request_again')));
      await tester.pumpAndSettle();

      expect(find.text('Ya tienes una solicitud en espera.'), findsOneWidget);
      expect(find.byKey(const Key('invoicing_request_again')), findsOneWidget);
    });
  });

  group('accesos', () {
    testWidgets('«Aporte DPP» no sale si el core no lo ofrece', (tester) async {
      await _pump(tester);

      expect(find.text('Aporte DPP'), findsNothing);
    });

    testWidgets('«Renta (ISLR)» no sale si el core no la ofrece', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Renta (ISLR)'), findsNothing);
    });

    testWidgets('«Renta (ISLR)» llama a su callback', (tester) async {
      final calls = <String>[];
      await _pump(tester, onIslrReturn: () => calls.add('renta'));
      await tester.tap(find.text('Renta (ISLR)'));

      expect(calls, ['renta']);
    });

    testWidgets('«Aporte DPP» llama a su callback', (tester) async {
      final calls = <String>[];
      await _pump(tester, onDpp: () => calls.add('dpp'));
      await tester.tap(find.text('Aporte DPP'));

      expect(calls, ['dpp']);
    });

    testWidgets('cada uno llama a su callback', (tester) async {
      final calls = <String>[];
      await _pump(
        tester,
        onNewInvoice: () => calls.add('factura'),
        onNewProforma: () => calls.add('proforma'),
        onQrInvoice: () => calls.add('qr'),
        onBooks: () => calls.add('libros'),
        onCertificate: () => calls.add('certificado'),
        onMyCode: () => calls.add('codigo'),
        onCustomization: () => calls.add('personalizacion'),
      );

      await tester.tap(find.text('Con QR'));
      await tester.tap(find.text('Proforma'));
      await tester.tap(find.text('Libros'));
      await tester.tap(find.text('Certificado'));
      await tester.tap(find.text('Mi código'));
      await tester.tap(find.text('Personalización'));
      await tester.tap(find.byKey(const Key('featured_card')));

      // 07/12: la tarjeta grande es «Facturar» (factura nueva) y el acceso
      // chico, «Con QR». El «+» del encabezado sigue.
      expect(find.byType(HeaderRoundButton), findsOneWidget);
      expect(find.text('Facturar'), findsOneWidget);
      expect(
        find.text('Escribe la Cédula o el RIF de tu cliente.'),
        findsOneWidget,
      );
      expect(find.text('Facturar con QR'), findsNothing);
      expect(calls, [
        'qr',
        'proforma',
        'libros',
        'certificado',
        'codigo',
        'personalizacion',
        'factura',
      ]);
    });

    // Visto en el emulador: el Wrap de la cabecera no ocupaba el ancho y el
    // «+» quedaba pegado al nombre. Va en el borde derecho.
    testWidgets('el + de la cabecera va en el borde derecho', (tester) async {
      await _pump(tester);

      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final plus = tester.getRect(find.byType(HeaderRoundButton));
      expect(width - plus.right, lessThanOrEqualTo(AppSpacing.lg + 1));
    });

    testWidgets('sin permiso de emitir no hay +, QR ni Factura/Proforma', (
      tester,
    ) async {
      final calls = <String>[];
      await _pump(
        tester,
        module: invoicingModule(actions: {InvoicingAction.viewIssued}),
        onNewInvoice: () => calls.add('factura'),
        onNewProforma: () => calls.add('proforma'),
        onQrInvoice: () => calls.add('qr'),
        onBooks: () => calls.add('libros'),
      );

      expect(find.byType(HeaderRoundButton), findsNothing);
      expect(find.byKey(const Key('featured_card')), findsNothing);
      await tester.tap(find.text('Con QR'));
      await tester.tap(find.text('Proforma'));
      expect(calls, isEmpty);
      await tester.tap(find.text('Libros'));
      expect(calls, ['libros']);
    });

    testWidgets('sin ver emitidas, Libros esta deshabilitado', (tester) async {
      var books = 0;
      await _pump(
        tester,
        module: invoicingModule(actions: {InvoicingAction.createProforma}),
        onBooks: () => books++,
      );

      await tester.tap(find.text('Libros'));

      expect(books, 0);
    });
  });

  group('lista', () {
    testWidgets('recibidas muestra el emisor y las etiquetas de retencion', (
      tester,
    ) async {
      await _pump(
        tester,
        received: [
          fiscalDoc(id: 'r1', issuerName: 'EDITORIAL CARABOBO C.A.'),
          fiscalDoc(id: 'r2', issuerName: 'SEGUROS LA FORTALEZA C.A.'),
          fiscalDoc(id: 'r3', issuerName: 'SIN RETENCION C.A.'),
        ],
        withholding: const {
          'r1': WithholdingStatus.pending,
          'r2': WithholdingStatus.issued,
          'r3': WithholdingStatus.notApplicable,
        },
      );

      expect(find.text('Retención pendiente'), findsNothing);
      await tester.tap(find.byKey(const Key('invoicing_tab_received')));
      await tester.pumpAndSettle();

      expect(find.text('EDITORIAL CARABOBO C.A.'), findsOneWidget);
      expect(find.text('Retención pendiente'), findsOneWidget);
      expect(find.text('Retención emitida'), findsOneWidget);
      expect(find.text('CLIENTE 0 C.A.'), findsNothing);
    });

    testWidgets('el aviso de una factura recibida la abre en Recibidas', (
      tester,
    ) async {
      await _pump(
        tester,
        initialTab: DocumentTab.received,
        issued: [fiscalDoc(id: 'a')],
        received: [fiscalDoc(id: 'r')],
      );

      expect(find.byKey(const Key('issued_indicators')), findsNothing);
    });

    testWidgets('lo emitido muestra los indicadores de la web (11/12)', (
      tester,
    ) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(id: 'f1', receiverName: 'ALFA C.A.'),
          fiscalDoc(
            id: 'n1',
            type: FiscalDocumentType.creditNote,
            total: 1600,
            receiverName: 'ALFA C.A.',
          ),
          fiscalDoc(
            id: 'p1',
            type: FiscalDocumentType.proforma,
            status: FiscalDocumentStatus.proformaOpen,
            receiverName: 'BETA C.A.',
          ),
        ],
      );

      expect(find.text('Total facturado (neto) sin IGTF'), findsOneWidget);
      expect(
        tester
            .widget<BolivaresAmount>(
              find.byKey(const Key('issued_indicator_net')),
            )
            .cents,
        10000,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('issued_indicator_count')))
            .data,
        '3',
      );

      await tester.enterText(find.byType(TextField), 'beta');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('issued_indicator_count')))
            .data,
        '1',
      );
      expect(find.textContaining('según la búsqueda'), findsWidgets);

      await tester.tap(find.byKey(const Key('invoicing_tab_received')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('issued_indicators')), findsNothing);
    });

    testWidgets('la nota de credito lleva signo menos y su etiqueta', (
      tester,
    ) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(
            id: 'nc',
            type: FiscalDocumentType.creditNote,
            total: 10498348,
          ),
        ],
      );

      // La fila, el «Facturado» del resumen y el neto de lo emitido (11/12),
      // que tambien restan la nota.
      expect(find.text('−Bs. 104.983,48'), findsNWidgets(3));
      expect(find.text('Nota de crédito'), findsOneWidget);
    });

    testWidgets('el resumen del mes muestra lo facturado sin el IVA cobrado', (
      tester,
    ) async {
      await _pump(tester, issued: [fiscalDoc(id: 'f1')]);

      expect(find.text('Facturado'), findsOneWidget);
      // Oculto hasta que tributos confirme si va y por alicuota (28/11).
      expect(find.text('IVA cobrado'), findsNothing);
    });

    // Visto en el emulador: con Expanded + Flexible el monto quedaba a media
    // fila. Va pegado al borde derecho, como en la captura 000.
    testWidgets('el monto de la fila va pegado a la derecha', (tester) async {
      // Un monto corto: no llena su mitad de la fila, que es el caso del
      // emulador (un monto largo la llena y esconde el fallo).
      await _pump(tester, issued: [fiscalDoc(id: 'f1', total: 100)]);

      final row = tester.getRect(find.byType(DocumentRow));
      final amount = tester.getRect(
        find.descendant(
          of: find.byType(DocumentRow),
          matching: find.byType(BolivaresAmount),
        ),
      );
      expect(row.right - amount.right, lessThanOrEqualTo(AppSpacing.lg));
    });

    testWidgets('anulada y contingencia llevan su etiqueta', (tester) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(id: 'x', status: FiscalDocumentStatus.annulled),
          fiscalDoc(
            id: 'c',
            contingency: FiscalDocumentContingency(
              paperDate: '2026-10-01',
              registeredAt: DateTime.parse('2026-10-29T10:00:00-04:00'),
            ),
          ),
        ],
      );

      expect(find.text('Anulada'), findsOneWidget);
      expect(find.text('Contingencia'), findsOneWidget);
    });

    testWidgets('proformas muestra su estado', (tester) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(
            id: 'p',
            type: FiscalDocumentType.proforma,
            status: FiscalDocumentStatus.proformaOpen,
          ),
          fiscalDoc(id: 'i', receiverName: 'SOLO FACTURA C.A.'),
        ],
      );

      await tester.tap(find.byKey(const Key('invoicing_tab_proformas')));
      await tester.pumpAndSettle();

      expect(find.text('Enviada'), findsOneWidget);
      expect(find.text('SOLO FACTURA C.A.'), findsNothing);
    });

    testWidgets('tocar una fila entrega el id del documento', (tester) async {
      String? opened;
      await _pump(tester, onDocument: (id) => opened = id);

      await tester.tap(find.byKey(const Key('document_row_doc1')));

      expect(opened, 'doc1');
    });

    testWidgets('la busqueda filtra y se puede borrar', (tester) async {
      await _pump(
        tester,
        issued: [
          fiscalDoc(id: 'a', receiverName: 'FERRETERÍA EL MARQUÉS C.A.'),
          fiscalDoc(id: 'b', receiverName: 'PESQUERA NUEVA ESPARTA C.A.'),
        ],
      );

      await tester.enterText(
        find.byKey(const Key('document_search_field')),
        'ferreteria',
      );
      await tester.pumpAndSettle();

      expect(find.text('FERRETERÍA EL MARQUÉS C.A.'), findsOneWidget);
      expect(find.text('PESQUERA NUEVA ESPARTA C.A.'), findsNothing);
      expect(find.text('Un documento'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('document_search_field')),
        'zzzz',
      );
      await tester.pumpAndSettle();

      expect(find.text('Ningún documento coincide'), findsOneWidget);
      await tester.tap(find.text('Borrar la búsqueda'));
      await tester.pumpAndSettle();

      expect(find.text('PESQUERA NUEVA ESPARTA C.A.'), findsOneWidget);
    });

    testWidgets('cambiar de pestaña vacia la busqueda', (tester) async {
      await _pump(tester);

      await tester.enterText(
        find.byKey(const Key('document_search_field')),
        'cliente 1',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invoicing_tab_received')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('document_search_field')))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets('pagina de a 15 con «Ver N más»', (tester) async {
      await _pump(tester, issued: _manyDocs(40));

      expect(find.byType(DocumentRow), findsNWidgets(15));
      expect(find.text('Ver 15 más'), findsOneWidget);

      await tester.tap(find.byKey(const Key('invoicing_more_button')));
      await tester.pumpAndSettle();

      expect(find.byType(DocumentRow), findsNWidgets(30));
      expect(find.text('Ver 10 más'), findsOneWidget);

      await tester.tap(find.byKey(const Key('invoicing_more_button')));
      await tester.pumpAndSettle();

      expect(find.byType(DocumentRow), findsNWidgets(40));
      expect(find.byKey(const Key('invoicing_more_button')), findsNothing);
    });
  });

  group('vacios', () {
    testWidgets('sin documentos ofrece emitir si puede', (tester) async {
      var opened = 0;
      await _pump(tester, issued: const [], onNewInvoice: () => opened++);

      expect(find.text('Aún no has emitido facturas'), findsOneWidget);
      await tester.tap(find.text('Emitir factura'));
      expect(opened, 1);

      await tester.tap(find.byKey(const Key('invoicing_tab_received')));
      await tester.pumpAndSettle();
      expect(find.text('Aún no has recibido facturas'), findsOneWidget);
      expect(find.text('Emitir factura'), findsNothing);

      await tester.tap(find.byKey(const Key('invoicing_tab_proformas')));
      await tester.pumpAndSettle();
      expect(find.text('Aún no tienes proformas'), findsOneWidget);
      expect(find.text('Nueva proforma'), findsOneWidget);
    });

    testWidgets('sin permiso de emitir no ofrece la accion', (tester) async {
      await _pump(
        tester,
        issued: const [],
        module: invoicingModule(actions: {InvoicingAction.viewIssued}),
      );

      expect(find.text('Aún no has emitido facturas'), findsOneWidget);
      expect(find.text('Emitir factura'), findsNothing);
    });
  });

  group('error', () {
    testWidgets('muestra el mensaje y Reintentar vuelve a cargar', (
      tester,
    ) async {
      await _pump(tester, documentsFailure: const NetworkFailure());

      expect(find.text('No pudimos cargar tus facturas'), findsOneWidget);
      expect(find.textContaining('conexión'), findsOneWidget);
      verify(() => _repository.module()).called(1);
      verify(
        () => _repository.documents(direction: DocumentDirection.issued),
      ).called(1);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      // Los documentos se vuelven a pedir; el modulo, que si llego, se
      // reusa de la lectura compartida.
      verify(
        () => _repository.documents(direction: DocumentDirection.issued),
      ).called(1);
      verifyNever(() => _repository.module());
    });
  });

  group('carga', () {
    testWidgets('muestra el esqueleto, no un cargador, y entra en 320px '
        'con tipografía al 160%', (tester) async {
      final hold = Completer<void>();
      await _pump(
        tester,
        hold: hold,
        surfaceSize: const Size(320, 900),
        textScale: 1.6,
      );
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.byType(InvoicingHomeSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Cargando tus facturas'), findsOneWidget);
      expect(tester.takeException(), isNull);

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byType(InvoicingHomeSkeleton), findsNothing);
      expect(find.text('Tus facturas'), findsOneWidget);
    });
  });

  group('buscador', () {
    testWidgets('cada tecla redibuja solo la lista, no el encabezado ni el '
        'resumen', (tester) async {
      await _pump(tester, issued: _manyDocs(5));
      final header = tester.widget(find.byType(DetailHeader));
      final summary = tester.widget(find.byType(MonthSummaryCard));

      await tester.enterText(
        find.byKey(const Key('document_search_field')),
        '1',
      );
      await tester.pump();

      expect(tester.widget(find.byType(DetailHeader)), same(header));
      expect(tester.widget(find.byType(MonthSummaryCard)), same(summary));
      expect(find.byType(InvoicingDocumentsSection), findsOneWidget);
    });
  });

  group('responsive', () {
    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      await _pump(
        tester,
        issued: _manyDocs(20),
        module: invoicingModule(certificate: CertificateStatus.none),
        surfaceSize: const Size(320, 7000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('el error entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      await _pump(
        tester,
        documentsFailure: const NetworkFailure(),
        surfaceSize: const Size(320, 900),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('la lista no queda bajo la barra de navegación', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester, surfaceSize: const Size(360, 640));

      expectListsClearNavigationBar(tester);
    });
  });
}
