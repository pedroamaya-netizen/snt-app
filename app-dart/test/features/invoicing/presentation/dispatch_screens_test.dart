import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatch_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/dispatches_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_deliveries_section.dart';

import '../../../support/catalog_select.dart';
import '../../../support/document_detail_fixtures.dart';
import '../dispatch_test_support.dart';

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _account = InvoicingAccount(taxId: 'J000000011', name: 'EMISOR, C.A.');

const _guideId = 'd0000000-0000-4000-8000-000000000001';

late _MockDocuments _documents;
late MockDispatchRepository _dispatches;
late FakeFileShareService _share;

Future<Uint8List> _fakePdf(Dispatch dispatch) async =>
    Uint8List.fromList('%PDF-fake'.codeUnits);

/// El reloj de las pruebas del detalle: el mes de la guia de ejemplo
/// (11/12/2026), asi el aviso de periodo cerrado no aparece.
DateTime _december() => DateTime.utc(2026, 12, 14, 15);

AppButton _button(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(Key(key)));

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  InvoicingAccount account = _account,
  CertificateStatus certificate = CertificateStatus.active,
  Size size = const Size(400, 5000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(() => _documents.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J000000011',
        certificateStatus: certificate,
        actions: const {},
      ),
    ),
  );
  when(() => _documents.taxpayer('J000000011')).thenAnswer(
    (_) async => const Success(
      FiscalParty(
        taxId: 'J000000011',
        name: 'EMISOR, C.A.',
        address: 'Av. Principal, Caracas',
      ),
    ),
  );
  final biometrics = _MockBiometrics();
  when(
    biometrics.availability,
  ).thenAnswer((_) async => BiometricAvailability.available);
  when(
    () => biometrics.authenticate(reason: any(named: 'reason')),
  ).thenAnswer((_) async => const BiometricConfirmed());
  final container = ProviderContainer(
    overrides: [
      hasDeviceCertificateProvider.overrideWith((ref) async => false),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_documents),
      dispatchRepositoryProvider.overrideWithValue(_dispatches),
      invoicingAccountProvider.overrideWithValue(account),
      biometricServiceProvider.overrideWithValue(biometrics),
      fileShareServiceProvider.overrideWithValue(_share),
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
        home: Scaffold(body: screen),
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

Future<void> _type(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(EditableText),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

/// El RIF del destinatario: la letra de la hoja y los digitos.
Future<void> _recipient(
  WidgetTester tester,
  String letter,
  String digits,
) async {
  await _tap(tester, 'dispatch_recipient_rif_type');
  await tester.tap(find.text(documentTypeNames[letter]!).last);
  await tester.pumpAndSettle();
  await _type(tester, 'dispatch_recipient_rif', digits);
}

Future<void> _fillTransport(WidgetTester tester) async {
  await _type(tester, 'dispatch_destination', 'Calle 2, Valencia');
  await chooseCatalogOption(tester, 'dispatch_vehicle_type', 'Moto');
  await _type(tester, 'dispatch_plate', 'ab123cd');
  await _type(tester, 'dispatch_driver_id', '12345678');
  await _type(tester, 'dispatch_driver_name', 'PEDRO PÉREZ');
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
    _share = FakeFileShareService();
  });

  group('DispatchesScreen (listado y filtros)', () {
    void listAnswers() {
      when(
        () => _dispatches.dispatches(
          type: any(named: 'type'),
          status: any(named: 'status'),
        ),
      ).thenAnswer((invocation) async {
        final type = invocation.namedArguments[#type] as DispatchType?;
        return Success([
          if (type != DispatchType.deliveryOrder) sampleDispatch(),
          if (type != DispatchType.dispatchGuide) sampleOrder(),
        ]);
      });
    }

    testWidgets('lista todo y filtra por tipo y estado', (tester) async {
      listAnswers();
      String? opened;
      await _pump(tester, DispatchesScreen(onDispatch: (id) => opened = id));

      expect(find.text('Guía de despacho Nº 000001'), findsOneWidget);
      expect(find.text('Orden de entrega Nº 000001'), findsOneWidget);

      await _tap(tester, 'dispatches_type_GUIA_DESPACHO');
      expect(find.text('Orden de entrega Nº 000001'), findsNothing);

      await _tap(tester, 'dispatches_status_PENDIENTE_FACTURAR');
      verify(
        () => _dispatches.dispatches(
          type: DispatchType.dispatchGuide,
          status: DispatchStatus.pendingInvoice,
        ),
      ).called(1);

      await _tap(tester, 'dispatches_row_$_guideId');
      expect(opened, _guideId);
    });

    testWidgets('sin despachos muestra el vacio', (tester) async {
      when(
        () => _dispatches.dispatches(
          type: any(named: 'type'),
          status: any(named: 'status'),
        ),
      ).thenAnswer((_) async => const Success([]));
      await _pump(tester, const DispatchesScreen());

      expect(find.byKey(const Key('dispatches_empty')), findsOneWidget);
    });

    testWidgets('sobrevive a 320px con texto al 160 %', (tester) async {
      listAnswers();
      await _pump(
        tester,
        const DispatchesScreen(),
        size: const Size(320, 3000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('DispatchScreen (detalle y transiciones)', () {
    testWidgets('muestra precios, totales, peso y el estado en tres datos', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      expect(find.byKey(const Key('dispatch_register_invoice')), findsNothing);
      expect(find.byKey(const Key('dispatch_state_facts')), findsOneWidget);
      expect(find.text('Vigente'), findsOneWidget);
      expect(find.text('Sin entregar'), findsOneWidget);
      expect(
        find.text('10 UND · Bs. 25,50 c/u · subtotal Bs. 255,00 · 12 kg'),
        findsOneWidget,
      );
      expect(find.text('Bs. 505,00'), findsOneWidget);
      expect(find.text('24 kg'), findsOneWidget);
      expect(find.byKey(const Key('dispatch_void')), findsOneWidget);
    });

    testWidgets('marcar entregada confirma, espera 15 s y luego envia', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      when(() => _dispatches.markDelivered(_guideId)).thenAnswer(
        (_) async => Success(
          saleDispatch(id: _guideId, deliveredAt: '2026-12-14T15:00:00Z'),
        ),
      );
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      await _tap(tester, 'dispatch_mark_delivered');
      expect(find.text(markDeliveredWarning), findsOneWidget);
      await _tap(tester, 'dispatch_delivered_confirm');

      // Se ve entregada con «Deshacer»; el core aun no se llamo.
      expect(
        find.byKey(const Key('dispatch_delivered_snackbar')),
        findsOneWidget,
      );
      expect(find.text('Marcada como entregada'), findsOneWidget);
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsNothing);
      expect(find.byKey(const Key('dispatch_void')), findsNothing);
      await tester.pump(const Duration(seconds: 14));
      verifyNever(() => _dispatches.markDelivered(_guideId));

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      verify(() => _dispatches.markDelivered(_guideId)).called(1);
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsNothing);
    });

    testWidgets('«Deshacer» no llama al core', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      await _tap(tester, 'dispatch_mark_delivered');
      await _tap(tester, 'dispatch_delivered_confirm');
      await tester.tap(find.byKey(const Key('dispatch_delivered_undo')));
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();

      verifyNever(() => _dispatches.markDelivered(_guideId));
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsOneWidget);
    });

    testWidgets('cancelar la confirmacion no marca nada', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      await _tap(tester, 'dispatch_mark_delivered');
      await _tap(tester, 'dispatch_delivered_cancel');

      expect(
        find.byKey(const Key('dispatch_delivered_snackbar')),
        findsNothing,
      );
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsOneWidget);
    });

    testWidgets('si sale de la pantalla antes de 15 s envia en el acto', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      when(() => _dispatches.markDelivered(_guideId)).thenAnswer(
        (_) async => Success(
          saleDispatch(id: _guideId, deliveredAt: '2026-12-14T15:00:00Z'),
        ),
      );
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      await _tap(tester, 'dispatch_mark_delivered');
      await _tap(tester, 'dispatch_delivered_confirm');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      verify(() => _dispatches.markDelivered(_guideId)).called(1);
    });

    testWidgets('un rechazo del core queda a la vista', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));
      when(() => _dispatches.markDelivered(_guideId)).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Este despacho ya está entregado.',
            code: 'X',
          ),
        ),
      );
      await _pump(tester, const DispatchScreen(dispatchId: _guideId));

      await _tap(tester, 'dispatch_mark_delivered');
      await _tap(tester, 'dispatch_delivered_confirm');
      await tester.pump(markDeliveredUndoWindow);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dispatch_error')), findsOneWidget);
      expect(find.text('Este despacho ya está entregado.'), findsOneWidget);
    });

    testWidgets('anular pide el motivo y muestra el documento anulado', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      when(
        () => _dispatches.voidDispatch(_guideId, reason: 'Pedido cancelado'),
      ).thenAnswer(
        (_) async => Success(
          saleDispatch(
            id: _guideId,
            validity: 'ANULADA',
            extra: {
              'anuladaEn': '2026-12-14T11:00:00-04:00',
              'motivoAnulacion': 'Pedido cancelado',
            },
          ),
        ),
      );
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: _december,
          onInvoiceGuide: (_) {},
        ),
      );

      await _tap(tester, 'dispatch_void');
      await _tap(tester, 'dispatch_void_confirm');
      expect(find.text('Escribe el motivo de la anulación.'), findsOneWidget);
      verifyNever(
        () => _dispatches.voidDispatch(any(), reason: any(named: 'reason')),
      );

      await _type(tester, 'dispatch_void_reason', 'Pedido cancelado');
      await _tap(tester, 'dispatch_void_confirm');

      expect(find.byKey(const Key('dispatch_voided')), findsOneWidget);
      expect(find.text('Pedido cancelado'), findsWidgets);
      expect(find.byKey(const Key('dispatch_void')), findsNothing);
      expect(find.byKey(const Key('dispatch_invoice_guide')), findsNothing);
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsNothing);
    });

    testWidgets('lo entregado o facturado despues no ofrece anular', (
      tester,
    ) async {
      when(() => _dispatches.dispatch(_guideId)).thenAnswer(
        (_) async => Success(saleDispatch(id: _guideId, billing: 'FACTURADA')),
      );
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      expect(find.byKey(const Key('dispatch_void')), findsNothing);
      expect(find.byKey(const Key('dispatch_mark_delivered')), findsOneWidget);
    });

    testWidgets('«Facturar esta orden» para la orden pendiente', (
      tester,
    ) async {
      when(() => _dispatches.dispatch(_guideId)).thenAnswer(
        (_) async => Success(saleDispatch(id: _guideId, type: 'ORDEN_ENTREGA')),
      );
      Dispatch? invoiced;
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: _december,
          onInvoiceGuide: (d) => invoiced = d,
        ),
      );

      expect(find.text('Facturar esta orden'), findsOneWidget);
      await _tap(tester, 'dispatch_invoice_guide');
      expect(invoiced?.type, DispatchType.deliveryOrder);
    });

    testWidgets('«Facturar esta guía» abre la factura con la guia', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      Dispatch? invoiced;
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: _december,
          onInvoiceGuide: (guide) => invoiced = guide,
        ),
      );

      expect(find.byKey(const Key('dispatch_closed_period')), findsNothing);
      expect(find.text('Facturar esta guía'), findsOneWidget);
      await _tap(tester, 'dispatch_invoice_guide');

      expect(invoiced?.id, _guideId);
    });

    testWidgets('sin callback no ofrece «Facturar esta guía»', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
      );

      expect(find.byKey(const Key('dispatch_invoice_guide')), findsNothing);
    });

    testWidgets('de un mes cerrado avisa y espera a aceptar el riesgo', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      Dispatch? invoiced;
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: () => DateTime.utc(2027, 1, 5, 12),
          onInvoiceGuide: (guide) => invoiced = guide,
        ),
      );

      expect(find.byKey(const Key('dispatch_closed_period')), findsOneWidget);
      expect(
        find.text(
          'La mercancía salió en diciembre de 2026, un mes ya cerrado.',
        ),
        findsOneWidget,
      );
      expect(_button(tester, 'dispatch_invoice_guide').onPressed, isNull);

      await _tap(tester, 'dispatch_closed_period_accept');

      expect(_button(tester, 'dispatch_invoice_guide').onPressed, isNotNull);
      await _tap(tester, 'dispatch_invoice_guide');
      expect(invoiced?.id, _guideId);
    });

    testWidgets('la guia facturada no muestra el aviso', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: () => DateTime.utc(2027, 1, 5, 12),
          onInvoiceGuide: (_) {},
        ),
      );

      expect(find.byKey(const Key('dispatch_closed_period')), findsNothing);
      expect(find.byKey(const Key('dispatch_invoice_guide')), findsNothing);
    });

    testWidgets('el aviso sobrevive a 320px con texto al 160 %', (
      tester,
    ) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(saleDispatch(id: _guideId)));
      await _pump(
        tester,
        DispatchScreen(
          dispatchId: _guideId,
          now: () => DateTime.utc(2027, 1, 5, 12),
          onInvoiceGuide: (_) {},
        ),
        size: const Size(320, 5000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('el anulado sobrevive a 320px con texto al 160 %', (
      tester,
    ) async {
      when(() => _dispatches.dispatch(_guideId)).thenAnswer(
        (_) async => Success(
          saleDispatch(
            id: _guideId,
            validity: 'ANULADA',
            extra: {
              'anuladaEn': '2026-12-14T11:00:00-04:00',
              'motivoAnulacion': 'Pedido cancelado por el cliente',
            },
          ),
        ),
      );
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, now: _december),
        size: const Size(320, 5000),
        textScale: 1.6,
      );

      expect(find.byKey(const Key('dispatch_voided')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el destinatario solo ve el documento', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId),
        account: const InvoicingAccount(taxId: 'J412345678', name: 'OTRO'),
      );

      expect(find.byKey(const Key('dispatch_mark_delivered')), findsNothing);
      expect(find.byKey(const Key('dispatch_void')), findsNothing);
      expect(find.byKey(const Key('dispatch_pdf')), findsOneWidget);
    });

    testWidgets('descarga el PDF con su nombre', (tester) async {
      when(
        () => _dispatches.dispatch(_guideId),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      await _pump(
        tester,
        const DispatchScreen(dispatchId: _guideId, pdfBuilder: _fakePdf),
      );

      await _tap(tester, 'dispatch_pdf');

      expect(_share.files.single.$1, 'guia-despacho-000001.pdf');
    });
  });

  group('DispatchNewScreen (asistente)', () {
    testWidgets('la orden respeta lo pendiente de cada linea', (tester) async {
      when(
        () => _dispatches.invoiceDeliveries(dispatchInvoiceId),
      ).thenAnswer((_) async => Success(sampleDeliveries()));
      when(
        () => _dispatches.issue(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(sampleOrder()));
      String? opened;
      await _pump(
        tester,
        DispatchNewScreen(
          type: DispatchType.deliveryOrder,
          invoiceId: dispatchInvoiceId,
          onDispatch: (id) => opened = id,
        ),
      );

      // Con factura el motivo es la venta y no se pide destinatario; los
      // precios los copia el core.
      expect(find.byKey(const Key('dispatch_recipient_rif')), findsNothing);
      expect(find.byKey(const Key('dispatch_reason_sale')), findsOneWidget);
      await _fillTransport(tester);
      await _tap(tester, 'dispatch_continue');
      expect(
        find.byKey(const Key('dispatch_prices_from_invoice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dispatch_line_price_0')), findsNothing);

      // Solo la linea con pendiente; la entregada no aparece.
      expect(find.byKey(const Key('dispatch_line_pending_1')), findsOneWidget);
      expect(find.byKey(const Key('dispatch_line_pending_2')), findsNothing);

      await _type(tester, 'dispatch_line_unit_weight_0', '1,2');
      await _type(tester, 'dispatch_line_quantity_0', '7');
      await _tap(tester, 'dispatch_confirm');
      await _tap(tester, 'dispatch_sign');
      expect(find.text('Quedan 6 por entregar.'), findsOneWidget);
      verifyNever(
        () => _dispatches.issue(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );

      await _type(tester, 'dispatch_line_quantity_0', '6');
      await _tap(tester, 'dispatch_sign');
      await _tap(tester, 'sign_sheet_start');
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-1',
      );
      await tester.pump();
      await _tap(tester, 'sign_sheet_confirm');

      final request =
          verify(
                () => _dispatches.issue(
                  captureAny(),
                  authorization: any(named: 'authorization'),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as DispatchRequest;
      expect(request.invoiceId, dispatchInvoiceId);
      expect(request.transport.plate, 'AB123CD');
      expect(request.reason, DispatchReason.sale);
      expect(request.withPrices, isNull, reason: 'el core copia el precio');
      expect(request.issuer, isNull);
      expect(request.lines.single.invoiceLine, 1);
      expect(request.lines.single.quantity, 6000000);
      expect(request.lines.single.description, isNull);
      expect(request.lines.single.unitPriceCents, isNull);
      expect(request.lines.single.unitWeightGrams, 1200);
      expect(find.text('Orden de entrega emitida'), findsOneWidget);
      await _tap(tester, 'dispatch_view');
      expect(opened, 'o0000000-0000-4000-8000-000000000001');
    });

    testWidgets('la orden sin nada pendiente no se puede crear', (
      tester,
    ) async {
      when(() => _dispatches.invoiceDeliveries(dispatchInvoiceId)).thenAnswer(
        (_) async => Success(
          sampleDeliveries(
            status: 'COMPLETA',
            lines: [
              {
                'linea': 1,
                'descripcion': 'Silla',
                'facturado': 10,
                'entregado': 10,
                'pendiente': 0,
              },
            ],
          ),
        ),
      );
      await _pump(
        tester,
        const DispatchNewScreen(
          type: DispatchType.deliveryOrder,
          invoiceId: dispatchInvoiceId,
        ),
      );

      expect(find.byKey(const Key('dispatch_new_complete')), findsOneWidget);
    });

    testWidgets('una factura con guía vigente no admite otra (18/12)', (
      tester,
    ) async {
      String? opened;
      when(() => _dispatches.invoiceDeliveries(dispatchInvoiceId)).thenAnswer(
        (_) async => Success(
          sampleDeliveries(
            orders: [
              dispatchJson(
                id: 'g0000000-0000-4000-8000-000000000001',
                number: '000007',
              ),
            ],
          ),
        ),
      );
      await _pump(
        tester,
        DispatchNewScreen(
          type: DispatchType.dispatchGuide,
          invoiceId: dispatchInvoiceId,
          onDispatch: (id) => opened = id,
        ),
      );

      expect(find.byKey(const Key('dispatch_new_has_guide')), findsOneWidget);
      expect(find.textContaining('000007'), findsOneWidget);
      expect(find.byKey(const Key('dispatch_continue')), findsNothing);
      await _tap(tester, 'dispatch_new_open_guide');
      expect(opened, 'g0000000-0000-4000-8000-000000000001');
    });

    testWidgets('la orden sí se puede emitir aunque haya una guía', (
      tester,
    ) async {
      when(() => _dispatches.invoiceDeliveries(dispatchInvoiceId)).thenAnswer(
        (_) async => Success(
          sampleDeliveries(
            orders: [
              dispatchJson(
                id: 'g0000000-0000-4000-8000-000000000001',
              ),
            ],
          ),
        ),
      );
      await _pump(
        tester,
        const DispatchNewScreen(
          type: DispatchType.deliveryOrder,
          invoiceId: dispatchInvoiceId,
        ),
      );

      expect(find.byKey(const Key('dispatch_new_has_guide')), findsNothing);
    });

    testWidgets(
      'el tipo de vehiculo es obligatorio y dice la licencia (21/12)',
      (
        tester,
      ) async {
        await _pump(
          tester,
          const DispatchNewScreen(type: DispatchType.dispatchGuide),
        );
        expect(
          find.text('La licencia se determina según el tipo de vehículo.'),
          findsOneWidget,
        );

        await _tap(tester, 'dispatch_continue');
        expect(find.text('Elige el tipo de vehículo.'), findsOneWidget);

        await chooseCatalogOption(tester, 'dispatch_vehicle_type', 'Moto');
        expect(find.text('Elige el tipo de vehículo.'), findsNothing);
        expect(find.textContaining('2DA · 2.º grado'), findsOneWidget);

        await chooseCatalogOption(
          tester,
          'dispatch_vehicle_type',
          'Camión ligero (2.500 a 6.000 kg)',
        );
        expect(find.textContaining('4TA · 4.º grado'), findsOneWidget);
        expect(find.textContaining('2DA'), findsNothing);
      },
    );

    testWidgets(
      'el RIF y la cedula llevan la letra como en Facturacion (21/12)',
      (
        tester,
      ) async {
        await _pump(
          tester,
          const DispatchNewScreen(type: DispatchType.dispatchGuide),
        );

        for (final key in [
          'dispatch_recipient_rif_type',
          'dispatch_driver_id_type',
        ]) {
          await _tap(tester, key);
          final names = [
            for (final letter in ['V', 'E', 'J', 'P', 'G', 'C'])
              documentTypeNames[letter]!,
          ];
          final tops = [
            for (final name in names)
              tester.getTopLeft(find.text(name).last).dy,
          ];
          expect(tops, orderedEquals([...tops]..sort()));
          await tester.tap(find.text('Pasaporte').last);
          await tester.pumpAndSettle();
        }

        await _type(tester, 'dispatch_recipient_rif', '12345');
        await _tap(tester, 'dispatch_continue');
        expect(
          find.text(
            'Revisa el RIF (la letra y los nueve dígitos) o la cédula.',
          ),
          findsOneWidget,
        );
        expect(find.text('Escribe la cédula del conductor.'), findsOneWidget);
      },
    );

    testWidgets('la guia pide destinatario y motivo y manda el emisor', (
      tester,
    ) async {
      when(
        () => _dispatches.issue(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(sampleDispatch()));
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.dispatchGuide),
      );

      await _tap(tester, 'dispatch_continue');
      expect(
        find.text('Escribe el RIF o la cédula del destinatario.'),
        findsOneWidget,
      );
      expect(find.text('Selecciona una opción.'), findsOneWidget);

      await _recipient(tester, 'J', '412345678');
      await _type(tester, 'dispatch_recipient_name', 'CLIENTE C.A.');
      await chooseCatalogOption(tester, 'dispatch_reason', 'Otro');
      await _type(tester, 'dispatch_reason_text', 'Exhibición en feria');
      expect(find.text(otherReasonHint), findsOneWidget);
      await _fillTransport(tester);
      await _tap(tester, 'dispatch_continue');

      // «Otro» deja elegir si lleva precios; sin marcar no los pide.
      expect(find.byKey(const Key('dispatch_with_prices')), findsOneWidget);
      expect(find.byKey(const Key('dispatch_line_price_0')), findsNothing);
      await _type(tester, 'dispatch_line_description_0', 'Silla | blanca');
      await _type(tester, 'dispatch_line_quantity_0', '2,5');
      // La unidad es una lista (14/12): arranca en UND, que pide peso.
      expect(selectedCatalogCode(tester, 'dispatch_line_unit_0'), 'UND');
      await _tap(tester, 'dispatch_confirm');
      await _tap(tester, 'dispatch_sign');
      expect(
        find.text('Con esta unidad, indica el peso unitario o el total (kg).'),
        findsOneWidget,
      );
      // KG precarga 1 kg por unidad y ya no exige el peso.
      await chooseCatalogOption(
        tester,
        'dispatch_line_unit_0',
        'KG · Kilogramo',
      );
      expect(find.text('1'), findsWidgets);
      await _tap(tester, 'dispatch_sign');
      await _tap(tester, 'sign_sheet_start');
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-1',
      );
      await tester.pump();
      await _tap(tester, 'sign_sheet_confirm');

      final request =
          verify(
                () => _dispatches.issue(
                  captureAny(),
                  authorization: any(named: 'authorization'),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as DispatchRequest;
      expect(request.type, DispatchType.dispatchGuide);
      expect(request.invoiceId, isNull);
      expect(request.recipient?.taxId, 'J412345678');
      expect(request.reason, DispatchReason.other);
      expect(request.reasonDescription, 'Exhibición en feria');
      expect(request.issuer?.address, 'Av. Principal, Caracas');
      expect(request.lines.single.quantity, 2500000);
      expect(request.lines.single.unit, 'KG');
      expect(request.lines.single.description, 'Silla | blanca');
      expect(request.lines.single.unitWeightGrams, 1000);
      expect(request.withPrices, isFalse);
      expect(find.text('Guía de despacho emitida'), findsOneWidget);
    });

    testWidgets('la venta sin factura exige precio; el peso total manda', (
      tester,
    ) async {
      when(
        () => _dispatches.issue(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(saleDispatch()));
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.dispatchGuide),
      );

      // El tipo es una opcion del mismo asistente.
      await _tap(tester, 'dispatch_type_ORDEN_ENTREGA');
      await _recipient(tester, 'J', '412345678');
      await _type(tester, 'dispatch_recipient_name', 'CLIENTE C.A.');
      await chooseCatalogOption(tester, 'dispatch_reason', 'Venta');
      await _fillTransport(tester);
      await _tap(tester, 'dispatch_continue');

      final prices = tester.widget<AppCheckbox>(
        find.byKey(const Key('dispatch_with_prices')),
      );
      expect(prices.value, isTrue);
      expect(prices.onChanged, isNull);
      await _type(tester, 'dispatch_line_description_0', 'Silla');
      await _type(tester, 'dispatch_line_quantity_0', '10');
      await _type(tester, 'dispatch_line_unit_weight_0', '1,2');
      await _type(tester, 'dispatch_line_total_weight_0', '12,5');
      // Escribir el total limpia el unitario: el total manda.
      expect(
        tester
            .widget<AppTextField>(
              find.byKey(const Key('dispatch_line_unit_weight_0')),
            )
            .controller
            ?.text,
        isEmpty,
      );
      await _tap(tester, 'dispatch_confirm');
      await _tap(tester, 'dispatch_sign');
      expect(
        find.text('Indica el precio o desactiva «Incluir precios».'),
        findsOneWidget,
      );

      await _type(tester, 'dispatch_line_price_0', '25,50');
      await tester.pumpAndSettle();
      expect(find.text('Bs. 255,00'), findsOneWidget);
      await _tap(tester, 'dispatch_sign');
      await _tap(tester, 'sign_sheet_start');
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-1',
      );
      await tester.pump();
      await _tap(tester, 'sign_sheet_confirm');

      final request =
          verify(
                () => _dispatches.issue(
                  captureAny(),
                  authorization: any(named: 'authorization'),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as DispatchRequest;
      expect(request.type, DispatchType.deliveryOrder);
      expect(request.reason, DispatchReason.sale);
      expect(request.withPrices, isTrue);
      expect(request.lines.single.unitPriceCents, 2550);
      expect(request.lines.single.unitWeightGrams, isNull);
      expect(request.lines.single.totalWeightGrams, 12500);
    });

    testWidgets('el traslado entre almacenes no ofrece precios', (
      tester,
    ) async {
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.deliveryOrder),
      );

      // La orden sin factura arranca sin motivo: se elige el traslado.
      await chooseCatalogOption(
        tester,
        'dispatch_reason',
        DispatchReason.warehouseTransfer.label,
      );
      expect(find.byKey(const Key('dispatch_recipient_rif')), findsNothing);
      await _fillTransport(tester);
      await _tap(tester, 'dispatch_continue');

      expect(find.byKey(const Key('dispatch_with_prices')), findsNothing);
      expect(find.byKey(const Key('dispatch_line_price_0')), findsNothing);
    });

    testWidgets('sin certificado activo lleva al certificado', (tester) async {
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.dispatchGuide),
        certificate: CertificateStatus.inProcess,
      );

      expect(
        find.byKey(const Key('dispatch_new_no_certificate')),
        findsOneWidget,
      );
    });

    testWidgets('el paso 1 sobrevive a 320px con texto al 160 %', (
      tester,
    ) async {
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.dispatchGuide),
        size: const Size(320, 4000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('las lineas con precio y peso sobreviven a 320px al 160 %', (
      tester,
    ) async {
      await _pump(
        tester,
        const DispatchNewScreen(type: DispatchType.dispatchGuide),
        size: const Size(320, 6000),
        textScale: 1.6,
      );
      await _recipient(tester, 'J', '412345678');
      await _type(tester, 'dispatch_recipient_name', 'CLIENTE C.A.');
      await chooseCatalogOption(tester, 'dispatch_reason', 'Venta');
      await _fillTransport(tester);
      await _tap(tester, 'dispatch_continue');

      expect(find.byKey(const Key('dispatch_line_price_0')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('InvoiceDeliveriesSection (factura)', () {
    testWidgets('muestra lo pendiente, ordenes y guias, y crea cualquiera', (
      tester,
    ) async {
      when(() => _dispatches.invoiceDeliveries('f1')).thenAnswer(
        (_) async => Success(
          sampleDeliveries(
            orders: [
              dispatchJson(
                id: 'o1',
                type: 'ORDEN_ENTREGA',
                status: 'ENTREGADA',
              ),
              dispatchJson(
                id: 'g1',
                number: '000002',
                status: 'FACTURADA',
              ),
            ],
          ),
        ),
      );
      final created = <DispatchType>[];
      String? opened;
      await _pump(
        tester,
        SingleChildScrollView(
          child: InvoiceDeliveriesSection(
            invoiceId: 'f1',
            onNewDispatch: created.add,
            onDispatch: (id) => opened = id,
          ),
        ),
      );

      expect(find.text('Despacho de la mercancía'), findsOneWidget);
      expect(find.text('Entrega parcial'), findsOneWidget);
      expect(find.text('Pendiente 6 de 10'), findsOneWidget);
      expect(find.text('Orden de entrega Nº 000001'), findsOneWidget);
      expect(find.text('Guía de despacho Nº 000002'), findsOneWidget);
      await _tap(tester, 'deliveries_order_o1');
      expect(opened, 'o1');
      await _tap(tester, 'deliveries_new_order');
      await _tap(tester, 'deliveries_new_guide');
      expect(created, [DispatchType.deliveryOrder, DispatchType.dispatchGuide]);
    });

    testWidgets('completa no ofrece otra orden', (tester) async {
      when(
        () => _dispatches.invoiceDeliveries('f1'),
      ).thenAnswer((_) async => Success(sampleDeliveries(status: 'COMPLETA')));
      await _pump(
        tester,
        SingleChildScrollView(
          child: InvoiceDeliveriesSection(
            invoiceId: 'f1',
            onNewDispatch: (_) {},
          ),
        ),
      );

      expect(find.text('Entrega completa'), findsOneWidget);
      expect(find.byKey(const Key('deliveries_new_order')), findsNothing);
      expect(find.byKey(const Key('deliveries_new_guide')), findsNothing);
    });

    testWidgets('un fallo se puede reintentar', (tester) async {
      when(
        () => _dispatches.invoiceDeliveries('f1'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      await _pump(
        tester,
        const SingleChildScrollView(
          child: InvoiceDeliveriesSection(invoiceId: 'f1'),
        ),
      );

      expect(find.byKey(const Key('deliveries_error')), findsOneWidget);
      when(
        () => _dispatches.invoiceDeliveries('f1'),
      ).thenAnswer((_) async => Success(sampleDeliveries()));
      await _tap(tester, 'deliveries_retry');
      expect(find.text('Entrega parcial'), findsOneWidget);
    });
  });
}
