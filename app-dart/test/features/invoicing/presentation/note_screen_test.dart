import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/invoice_pdf_fake.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
);

late _MockRepository _repository;
String? _opened;

FiscalDocument _ownInvoice() => fullDoc(
  id: 'inv-1',
  issuerTaxId: 'J-00000001-1',
  receiverTaxId: 'J-40345678-9',
);

Future<void> _pump(
  WidgetTester tester, {
  NoteKind kind = NoteKind.credit,
  FiscalDocument? invoice,
  List<FiscalDocument> credits = const [],
  CertificateStatus certificate = CertificateStatus.active,
  Size size = const Size(400, 6000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final doc = invoice ?? _ownInvoice();
  when(
    () => _repository.document('inv-1'),
  ).thenAnswer((_) async => Success(doc));
  when(
    () => _repository.documents(
      direction: any(named: 'direction'),
      type: any(named: 'type'),
    ),
  ).thenAnswer((_) async => Success(credits));
  when(() => _repository.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J000000011',
        certificateStatus: certificate,
        actions: const {},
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
      fakeInvoicePdfRenderer(),
      // Sin certificado del telefono: la nota se firma con la clave.
      hasDeviceCertificateProvider.overrideWith((ref) async => false),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      invoicingAccountProvider.overrideWithValue(_account),
      biometricServiceProvider.overrideWithValue(biometrics),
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
        home: NoteScreen(
          documentId: 'inv-1',
          kind: kind,
          onBack: () {},
          onDocument: (id) => _opened = id,
          onCertificate: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Marca la linea 1 de la factura (la unica de `fullDoc`).
Future<void> _select(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('note_line_check_1')));
  await tester.tap(find.byKey(const Key('note_line_check_1')));
  await tester.pumpAndSettle();
}

/// El campo del valor de la linea 1.
Finder get _valueField => find.descendant(
  of: find.byKey(const Key('note_line_value_1')),
  matching: find.byType(EditableText),
);

/// Marca la linea 1 y le escribe [digits] como valor.
Future<void> _price(WidgetTester tester, String digits) async {
  await _select(tester);
  await tester.enterText(_valueField, digits);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Las opciones del selector con clave [key].
List<String> _optionTitles(WidgetTester tester, String key) => [
  for (final option
      in tester
          .widget<CatalogSelectField>(
            find.ancestor(
              of: find.byKey(Key(key)),
              matching: find.byType(CatalogSelectField),
            ),
          )
          .options!)
    option.label,
];

/// Los motivos que ofrece el selector «Motivo del ajuste» (debito).
List<String> _reasonTitles(WidgetTester tester) =>
    _optionTitles(tester, 'note_reason');

/// El campo del motivo libre de la nota de credito.
Finder get _reasonField => find.descendant(
  of: find.byKey(const Key('note_reason_text')),
  matching: find.byType(EditableText),
);

/// Elige el tipo de ajuste [label] en la hoja del selector.
Future<void> _chooseType(WidgetTester tester, String label) async {
  await _tap(tester, 'note_adjustment_type');
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Elige el tipo y escribe el motivo de una nota de credito.
Future<void> _creditReason(
  WidgetTester tester, {
  String type = 'Error en el precio (facturé de más)',
  String reason = 'Se cobró la tarifa vieja',
}) async {
  await _chooseType(tester, type);
  await tester.enterText(_reasonField, reason);
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(NoteKind.credit);
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(DocumentDirection.issued);
  });

  setUp(() {
    _repository = _MockRepository();
    _opened = null;
  });

  group('paso 1', () {
    testWidgets('a credit asks the adjustment type among the three of the '
        'core and a free reason', (tester) async {
      await _pump(tester);

      expect(_optionTitles(tester, 'note_adjustment_type'), [
        'Error en el precio (facturé de más)',
        'Devolución de bienes o servicios',
        'Anulación de la operación',
      ]);
      expect(find.text('Descuento posterior'), findsNothing);
      expect(find.byKey(const Key('note_reason')), findsNothing);
      expect(find.byKey(const Key('note_reason_text')), findsOneWidget);
      expect(find.text('0/250 caracteres'), findsOneWidget);
    });

    testWidgets('a credit without type nor reason stays on step 1', (
      tester,
    ) async {
      await _pump(tester);
      await _select(tester);

      await _tap(tester, 'note_continue');

      expect(find.text('Selecciona una opción.'), findsOneWidget);
      expect(find.text('Escribe el motivo.'), findsOneWidget);
      expect(find.byKey(const Key('note_confirm')), findsNothing);

      await _creditReason(tester);
      await _tap(tester, 'note_continue');
      expect(find.byKey(const Key('note_confirm')), findsOneWidget);
    });

    testWidgets('the reason counts up to 250 and keeps a single line', (
      tester,
    ) async {
      await _pump(tester);

      await tester.enterText(_reasonField, 'Devolvió\nla camisa');
      await tester.pump();
      expect(find.text('17/250 caracteres'), findsOneWidget);

      await tester.enterText(_reasonField, 'a' * 300);
      await tester.pump();
      expect(
        tester.widget<EditableText>(_reasonField).controller.text,
        hasLength(250),
      );
      expect(find.text('250/250 caracteres'), findsOneWidget);
    });

    testWidgets('a debit keeps its fixed reasons and no type', (
      tester,
    ) async {
      await _pump(tester, kind: NoteKind.debit);

      expect(find.byKey(const Key('note_adjustment_type')), findsNothing);
      expect(find.byKey(const Key('note_reason_text')), findsNothing);
    });

    testWidgets('debit reasons are exactly the three texts', (tester) async {
      await _pump(tester, kind: NoteKind.debit);

      expect(_reasonTitles(tester), [
        'Error en el precio (facturé de menos)',
        'Servicios o ítems no incluidos',
        'Intereses o cargos adicionales',
      ]);
    });

    testWidgets('the invoice lines are listed, no free concepts', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('note_line_1')), findsOneWidget);
      expect(find.text('Elaboración de libros'), findsOneWidget);
      expect(find.text('Agregar otro concepto'), findsNothing);
    });

    testWidgets('continue without choosing a line stays on step 1', (
      tester,
    ) async {
      await _pump(tester);

      await _tap(tester, 'note_continue');

      expect(find.text('Elige al menos un ítem de la factura.'), findsOne);
      expect(find.byKey(const Key('note_confirm')), findsNothing);
    });

    testWidgets('a credit shows the balance bar of the invoice', (
      tester,
    ) async {
      await _pump(
        tester,
        credits: [
          fiscalDoc(
            id: 'nc-1',
            type: FiscalDocumentType.creditNote,
            referenceId: 'inv-1',
            total: 58000,
            vat: 8000,
          ),
        ],
      );

      expect(find.byKey(const Key('credit_balance')), findsOneWidget);
      expect(find.text('Saldo por acreditar'), findsOneWidget);
      // 232.000,00 de la factura - 580,00 ya acreditado.
      expect(find.text('Bs. 231.420,00'), findsOneWidget);
      expect(
        find.textContaining('Ya acreditado Bs. 580,00'),
        findsOneWidget,
      );

      // La linea entera (232.000,00) pasa del saldo: la barra lo marca.
      await _select(tester);
      expect(find.textContaining('Esta nota'), findsOneWidget);
      expect(find.textContaining('Quedaría'), findsNothing);

      await tester.enterText(_valueField, '100000');
      await tester.pump();
      // El campo escribe los centimos al final: 1.000,00 + 16 % = 1.160,00.
      expect(find.textContaining('Quedaría Bs. 230.260,00'), findsOneWidget);
    });

    testWidgets('a debit has no balance bar', (tester) async {
      await _pump(tester, kind: NoteKind.debit);

      expect(find.byKey(const Key('credit_balance')), findsNothing);
    });

    testWidgets('a discount reason is not accepted in a credit note', (
      tester,
    ) async {
      await _pump(tester);

      await _select(tester);
      await _creditReason(tester, reason: 'Descuento por pronto pago');
      await _tap(tester, 'note_continue');

      expect(find.text(noteDiscountReasonMessage), findsOneWidget);
      expect(find.byKey(const Key('note_confirm')), findsNothing);
    });

    testWidgets('a credit starts with the whole value of the line', (
      tester,
    ) async {
      await _pump(tester);

      await _select(tester);

      expect(
        tester.widget<EditableText>(_valueField).controller.text,
        '200.000,00',
      );
    });

    testWidgets('a credit over the line value blocks the step', (
      tester,
    ) async {
      await _pump(tester);

      await _price(tester, '30000000');
      await _tap(tester, 'note_continue');

      expect(find.textContaining('No puede pasar de'), findsOneWidget);
      expect(find.byKey(const Key('note_confirm')), findsNothing);
    });

    testWidgets('2 camisas invoiced: the credit returns the 2 at their '
        'price, and not 3 (QA 10/12)', (tester) async {
      const shirts = FiscalDocumentLine(
        line: 1,
        description: 'Camisa',
        quantity: 2,
        unitPriceCents: 2500,
        rateCode: 'G',
        rateLabel: '16 % (general)',
        amountCents: 5000,
      );
      final invoice = fullDoc(
        id: 'inv-1',
        issuerTaxId: 'J-00000001-1',
        receiverTaxId: 'J-40345678-9',
        lines: const [shirts],
      );
      await _pump(tester, invoice: invoice);

      await _select(tester);
      final quantity = find.descendant(
        of: find.byKey(const Key('note_line_quantity_1')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(quantity).controller.text, '2');
      expect(
        tester.widget<EditableText>(_valueField).controller.text,
        '25,00',
      );
      expect(find.byKey(const Key('note_line_subtotal_1')), findsOneWidget);
      // El + se apaga en lo facturado.
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const Key('note_line_increase_1')),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(quantity, '3');
      await tester.pump();
      await _tap(tester, 'note_continue');
      expect(
        find.text('No puede pasar de 2, la cantidad facturada.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('note_confirm')), findsNothing);

      await tester.enterText(quantity, '2');
      await tester.pump();
      await _creditReason(tester);
      await _tap(tester, 'note_continue');
      expect(find.byKey(const Key('note_confirm')), findsOneWidget);
    });

    testWidgets('a debit starts empty and has no limit', (tester) async {
      await _pump(tester, kind: NoteKind.debit);

      await _select(tester);
      expect(tester.widget<EditableText>(_valueField).controller.text, '');
      await tester.enterText(_valueField, '30000000');
      await tester.pump();
      await _tap(tester, 'note_continue');

      expect(find.byKey(const Key('note_exceeds')), findsNothing);
      expect(find.byKey(const Key('note_confirm')), findsOneWidget);
    });
  });

  group('paso 2 y firma', () {
    Future<void> toStep2(WidgetTester tester) async {
      await _price(tester, '5000');
      await _creditReason(tester);
      await _tap(tester, 'note_continue');
    }

    testWidgets('note_sign is disabled until note_confirm is ticked', (
      tester,
    ) async {
      await _pump(tester);
      await toStep2(tester);

      AppButton sign() =>
          tester.widget<AppButton>(find.byKey(const Key('note_sign')));
      expect(sign().onPressed, isNull);
      await _tap(tester, 'note_confirm');
      expect(sign().onPressed, isNotNull);
    });

    testWidgets('step 2 previews the note as a pending document', (
      tester,
    ) async {
      await _pump(tester);
      await toStep2(tester);

      // La vista previa es el PDF real del borrador (03/12/2026).
      final view = tester.widget<InvoicePdfView>(
        find.byKey(const Key('note_preview')),
      );
      expect(view.document!.number, isEmpty);
      expect(view.document!.type, FiscalDocumentType.creditNote);
      expect(view.document!.reference?.number, isNotEmpty);
      expect(view.document!.reference?.totalCents, 23200000);
      expect(view.document!.adjustmentType, NoteAdjustmentType.priceError);
      expect(view.document!.reason, 'Se cobró la tarifa vieja');
      expect(find.byKey(const Key('invoice_pdf_page_0')), findsOneWidget);
    });

    testWidgets('a signed note shows the result and opens the note', (
      tester,
    ) async {
      await _pump(tester);
      final note = fullDoc(
        id: 'nota-1',
        type: FiscalDocumentType.creditNote,
        number: '000012',
      );
      when(
        () => _repository.issueNote(
          invoiceId: any(named: 'invoiceId'),
          kind: any(named: 'kind'),
          reason: any(named: 'reason'),
          adjustmentType: any(named: 'adjustmentType'),
          items: any(named: 'items'),
          authorization: any(named: 'authorization'),
          pricesIncludeVat: any(named: 'pricesIncludeVat'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(note));
      when(() => _repository.tracking('nota-1')).thenAnswer(
        (_) async => const Success(
          DocumentTracking(
            documentId: 'nota-1',
            events: [
              DocumentTrackingEvent(
                type: DocumentTrackingType.receiverNotice,
                state: DocumentTrackingState.noEmail,
              ),
            ],
          ),
        ),
      );
      await toStep2(tester);
      await _tap(tester, 'note_confirm');
      await _tap(tester, 'note_sign');
      await _tap(tester, 'sign_sheet_start');
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();

      await _tap(tester, 'sign_sheet_confirm');

      expect(find.text('Nota de crédito emitida'), findsOneWidget);
      final captured = verify(
        () => _repository.issueNote(
          invoiceId: any(named: 'invoiceId'),
          kind: any(named: 'kind'),
          reason: captureAny(named: 'reason'),
          adjustmentType: captureAny(named: 'adjustmentType'),
          items: captureAny(named: 'items'),
          authorization: any(named: 'authorization'),
          pricesIncludeVat: any(named: 'pricesIncludeVat'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).captured;
      // El orden de lo capturado es el de la declaracion, no el de la
      // llamada: se busca por tipo.
      expect(captured, contains('Se cobró la tarifa vieja'));
      expect(captured, contains(NoteAdjustmentType.priceError));
      final items = captured.whereType<List<ContingencyItem>>().single;
      expect(items.single.description, 'Elaboración de libros');
      expect(items.single.vat, VatRate.general);
      expect(items.single.quantity, 1);
      expect(items.single.priceCents, 5000);
      // El aviso al receptor nombra la nota, no la factura.
      expect(
        find.text(
          'El receptor no tiene correo registrado: verá la nota de crédito '
          'en sus recibidas',
        ),
        findsOneWidget,
      );
      await _tap(tester, 'note_view');
      expect(_opened, 'nota-1');
    });
  });

  group('estados', () {
    testWidgets('a not own invoice cannot get a note', (tester) async {
      await _pump(
        tester,
        invoice: fullDoc(id: 'inv-1'),
      );

      expect(find.text('No se puede emitir esta nota'), findsOneWidget);
      expect(find.byKey(const Key('note_continue')), findsNothing);
    });

    testWidgets('without an active certificate it asks for it', (
      tester,
    ) async {
      await _pump(tester, certificate: CertificateStatus.none);

      expect(find.byKey(const Key('note_no_certificate')), findsOneWidget);
      expect(find.byKey(const Key('note_certificate')), findsOneWidget);
      expect(find.byKey(const Key('note_continue')), findsNothing);
    });
  });

  group('responsive', () {
    testWidgets('step 1 fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );

      expect(find.byKey(const Key('note_continue')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
