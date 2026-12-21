import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/header_round_button.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_document_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/invoice_pdf_fake.dart';
import '../../../support/navigation_bar.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _identity = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

/// El «ahora» de las pantallas: antes de que venzan las proformas de los
/// tests (2026-11-17), para que sigan vigentes.
final DateTime _now = DateTime.parse('2026-11-16T12:00:00-04:00');

late _MockRepository _repository;
late FakeFileShareService _share;

/// Una factura que emitio la cuenta activa.
FiscalDocument _issued({
  FiscalDocumentType type = FiscalDocumentType.invoice,
  FiscalDocumentStatus status = FiscalDocumentStatus.issued,
  String issuedAt = '2026-10-28T10:00:00-04:00',
  String number = '000086',
  FiscalDocumentReference? reference,
  String? reason,
  DateTime? expiresAt,
}) => fullDoc(
  type: type,
  status: status,
  issuedAt: issuedAt,
  number: number,
  reference: reference,
  reason: reason,
  expiresAt: expiresAt,
  issuerTaxId: 'J-00000001-1',
  receiverTaxId: 'J-40345678-9',
  issuerName: 'COMERCIALIZADORA HORIZONTE, C.A.',
);

Future<void> _pump(
  WidgetTester tester, {
  FiscalDocument? document,
  Failure? documentFailure,
  Result<WithholdingStatus> withholding = const Success(
    WithholdingStatus.notApplicable,
  ),
  List<WithholdingVoucher> receivedVouchers = const [],
  ValueChanged<String>? onWithholdingVoucher,
  Result<String>? xml,
  Size surfaceSize = const Size(400, 6000),
  double textScale = 1,
  VoidCallback? onCreditNote,
  VoidCallback? onDebitNote,
  VoidCallback? onWithholding,
  VoidCallback? onIslrWithholding,
  ValueChanged<String>? onConverted,
  bool hasDevice = false,
  FakeSigningKeyService? keys,
  InvoicePdfBuilder? pdfBuilder,
  Completer<void>? hold,
  String? documentId,
  bool fromQr = false,
  ValueChanged<String>? onOpenInvoice,
  VoidCallback? onBack,
  DateTime? now,
  Future<Result<DocumentTracking>> Function()? tracking,
  bool mayWithhold = true,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final doc = document ?? _issued();
  when(() => _repository.document(any())).thenAnswer((_) async {
    // Con [hold] el detalle se queda cargando hasta que el test lo suelte.
    await hold?.future;
    return documentFailure != null ? Error(documentFailure) : Success(doc);
  });
  final withholdings = withholdingRepositoryWith(received: receivedVouchers);
  when(withholdings.documentStates).thenAnswer(
    (_) async => switch (withholding) {
      Success(:final value) => Success([withholdingState(doc.id, value)]),
      Error(:final failure) => Error(failure),
    },
  );
  when(
    () => _repository.documentXml(any()),
  ).thenAnswer((_) async => xml ?? const Success('<factura/>'));
  when(() => _repository.tracking(any())).thenAnswer(
    (_) =>
        tracking?.call() ??
        Future.value(const Error(NotFoundFailure(code: 'NO_ENCONTRADO'))),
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
      biometricServiceProvider.overrideWithValue(biometrics),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      withholdingRepositoryProvider.overrideWithValue(withholdings),
      hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
      deviceSigningKeyProvider.overrideWith(
        (ref) async => hasDevice ? 'seniat_invoicing_test_k' : null,
      ),
      signingKeyServiceProvider.overrideWithValue(
        keys ?? FakeSigningKeyService(),
      ),
      sessionTaxpayerProvider.overrideWithValue(_identity),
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
        home: InvoiceDocumentScreen(
          documentId: documentId ?? doc.id,
          onBack: onBack ?? () {},
          fromQr: fromQr,
          onOpenInvoice: onOpenInvoice,
          now: () => now ?? _now,
          onCreditNote: onCreditNote,
          onDebitNote: onDebitNote,
          onWithholding: onWithholding,
          onIslrWithholding: onIslrWithholding,
          mayWithhold: mayWithhold,
          onWithholdingVoucher: onWithholdingVoucher,
          onConverted: onConverted,
          pdfBuilder: pdfBuilder ?? (_) async => Uint8List.fromList([37, 80]),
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

int _amountCents(WidgetTester tester) => tester
    .widget<BolivaresAmount>(find.byKey(const Key('document_amount')))
    .cents;

void main() {
  setUp(() {
    registerFallbackValue(const ConversionAuthorization.key(''));
    _repository = _MockRepository();
    _share = FakeFileShareService();
  });

  group('factura emitida', () {
    testWidgets('shows the equivalent in the reference currency (11/12)', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          currencyEquivalent: CurrencyEquivalent(
            currency: 'EUR',
            rate: 1014.0371,
            valueDate: DateTime(2026, 12, 11),
            totalCents: 22879,
            totalToPayCents: 22879,
          ),
        ),
      );

      expect(
        find.text(
          'Equivalente en EUR: € 228,79 (tasa BCV Bs. 1.014,0371 · fecha '
          'valor 11/12/2026)',
        ),
        findsOneWidget,
      );
    });

    testWidgets('without reference currency there is no equivalent line', (
      tester,
    ) async {
      await _pump(tester);

      expect(
        find.byKey(const Key('document_reference_equivalent')),
        findsNothing,
      );
    });

    testWidgets('shows the title, the summary and the rows', (tester) async {
      await _pump(tester);

      expect(find.text('Factura Nº 000086'), findsOneWidget);
      expect(find.text('Emitida'), findsOneWidget);
      // Una vez en el resumen; la otra esta dentro del PDF (imagen).
      expect(find.text('Total a pagar'), findsOneWidget);
      expect(_amountCents(tester), 23200000);
      expect(
        find.text(r'IVA Bs. 32.000,00, equivale a US$ 356,92'),
        findsOneWidget,
      );
      expect(find.text('Cliente'), findsOneWidget);
      expect(find.text('J403456789'), findsOneWidget);
      expect(find.text('28/10/2026, 10:00 a. m.'), findsOneWidget);
      expect(find.text('Nº de control'), findsOneWidget);
      expect(find.text('00000086'), findsOneWidget);
      expect(find.text('Documento'), findsOneWidget);
      expect(find.text('Seguimiento'), findsOneWidget);
      // El documento en pantalla es el PDF real del mismo documento, con su QR
      // de verificacion adentro.
      final pdf = tester.widget<InvoicePdfView>(
        find.byKey(const Key('document_pdf')),
      );
      expect(pdf.document!.number, '000086');
      expect(pdf.document!.qrUrl, isNotNull);
      expect(find.byKey(const Key('invoice_pdf_page_0')), findsOneWidget);
    });

    testWidgets('shows the address of a legal entity client (08/12)', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          issuerTaxId: 'J-00000001-1',
          receiverTaxId: 'J-40345678-9',
          receiverAddress: 'CALLE 5, VALENCIA',
        ),
      );

      expect(find.text('Domicilio fiscal'), findsOneWidget);
      expect(
        find.byKey(const Key('document_receiver_address')),
        findsOneWidget,
      );
      expect(find.text('CALLE 5, VALENCIA'), findsOneWidget);
    });

    testWidgets('no client address for a natural person or without one', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          issuerTaxId: 'J-00000001-1',
          receiverTaxId: 'V-12345678-9',
          receiverAddress: 'CARACAS',
        ),
      );
      expect(find.byKey(const Key('document_receiver_address')), findsNothing);
    });

    testWidgets('a received invoice shows the own address of a legal entity', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(receiverAddress: 'AV. BOLIVAR, CARACAS'),
      );

      expect(find.text('Tu domicilio fiscal'), findsOneWidget);
      expect(find.text('AV. BOLIVAR, CARACAS'), findsOneWidget);
    });

    testWidgets('omits the foreign equivalent when there is none', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          issuerTaxId: 'J-00000001-1',
          foreignEquivalentCents: null,
        ),
      );

      expect(find.text('IVA Bs. 32.000,00'), findsOneWidget);
    });

    testWidgets(
      'the correct-invoice card sits between Descargar/Compartir and '
      'Documento, with Cobré de más (credit) left of Cobré de menos (debit)',
      (tester) async {
        var debit = 0;
        var credit = 0;
        await _pump(
          tester,
          onDebitNote: () => debit++,
          onCreditNote: () => credit++,
        );

        final cardFinder = find.byKey(const Key('document_correct_invoice'));
        final documentFinder = find.text('Documento');
        final moreFinder = find.byKey(
          const Key('document_more_actions_button'),
        );
        final debitFinder = find.byKey(const Key('document_debit_note_button'));
        final creditFinder = find.byKey(
          const Key('document_credit_note_button'),
        );

        expect(find.text('¿Hay que corregir esta factura?'), findsOneWidget);
        expect(
          find.text(
            'Una factura firmada no se cambia: se corrige con una nota que '
            'queda unida a ella y le llega a tu cliente.',
          ),
          findsOneWidget,
        );
        expect(find.text('Cobré de más'), findsOneWidget);
        expect(find.text('Cobré de menos'), findsOneWidget);
        expect(find.text('Nota de crédito'), findsOneWidget);
        expect(find.text('Nota de débito'), findsOneWidget);
        expect(find.text('Emitir nota'), findsNothing);

        final moreRect = tester.getRect(moreFinder);
        final cardRect = tester.getRect(cardFinder);
        final debitRect = tester.getRect(debitFinder);
        final creditRect = tester.getRect(creditFinder);
        final documentRect = tester.getRect(documentFinder);

        expect(cardRect.top, greaterThan(moreRect.bottom));
        expect(documentRect.top, greaterThan(cardRect.bottom));
        expect(creditRect.left, lessThan(debitRect.left));
        expect(debitRect.top, creditRect.top);

        await tester.tap(debitFinder);
        await tester.tap(creditFinder);

        expect(debit, 1);
        expect(credit, 1);
      },
    );

    testWidgets('the footnote says to correct with a note, never annul', (
      tester,
    ) async {
      await _pump(tester);

      expect(
        find.textContaining('no se modifica ni se anula'),
        findsOneWidget,
      );
      expect(find.textContaining('nota de crédito'), findsWidgets);
    });

    testWidgets('the follow up lists the signature and the receipt', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Factura firmada y emitida'), findsOneWidget);
      expect(find.text('Nº de control 00000086'), findsOneWidget);
      expect(find.text('Enviada al receptor'), findsOneWidget);
      expect(find.text('Por correo y en su cuenta'), findsOneWidget);
      // Emitida: el proveedor no sabe si su cliente es agente.
      expect(find.text('Sin retención del IVA'), findsNothing);
      expect(find.textContaining('Retención: comprobante'), findsNothing);
    });

    testWidgets('the client voucher shows as a notice that opens it', (
      tester,
    ) async {
      String? opened;
      await _pump(
        tester,
        receivedVouchers: [
          sampleWithholdingVoucher(
            id: 'v-1',
            number: '20261200000007',
            documentId: _issued().id,
          ),
        ],
        onWithholdingVoucher: (id) => opened = id,
      );

      expect(
        find.text('Retención: comprobante Nº 20261200000007'),
        findsNWidgets(2),
      );
      await tester.tap(
        find.byKey(const Key('document_withholding_voucher_button')),
      );
      expect(opened, 'v-1');
    });
  });

  group('factura recibida', () {
    testWidgets('shows the provider and the pending withholding action', (
      tester,
    ) async {
      var called = 0;
      await _pump(
        tester,
        document: fullDoc(),
        withholding: const Success(WithholdingStatus.pending),
        onWithholding: () => called++,
      );

      expect(find.text('Proveedor'), findsOneWidget);
      expect(find.text('Recibida'), findsOneWidget);
      expect(find.text('Retención pendiente'), findsOneWidget);
      expect(find.text('Emitir nota'), findsNothing);
      expect(find.text('Débito'), findsNothing);
      expect(find.text('Crédito'), findsNothing);
      await tester.tap(find.text('Generar comprobante de retención'));
      expect(called, 1);
    });

    testWidgets('the ISLR action shows only when the router offers it', (
      tester,
    ) async {
      var called = 0;
      await _pump(
        tester,
        document: fullDoc(),
        onIslrWithholding: () => called++,
      );

      await tester.tap(find.byKey(const Key('document_islr_button')));
      expect(called, 1);
    });

    testWidgets('without the router callback there is no ISLR action', (
      tester,
    ) async {
      await _pump(tester, document: fullDoc());

      expect(find.byKey(const Key('document_islr_button')), findsNothing);
    });

    testWidgets('an issued invoice never offers the ISLR action', (
      tester,
    ) async {
      await _pump(tester, document: _issued(), onIslrWithholding: () {});

      expect(find.byKey(const Key('document_islr_button')), findsNothing);
    testWidgets('without the role permission it does not offer to withhold', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(),
        withholding: const Success(WithholdingStatus.pending),
        onWithholding: () {},
        mayWithhold: false,
      );

      expect(find.text('Retención pendiente'), findsOneWidget);
      expect(find.text('Generar comprobante de retención'), findsNothing);
    });

    testWidgets('no withholding action when it is already issued', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(),
        withholding: const Success(WithholdingStatus.issued),
      );

      expect(find.text('Generar comprobante de retención'), findsNothing);
      expect(find.text('Retención emitida'), findsOneWidget);
      expect(find.text('Ver comprobante de retención'), findsOneWidget);
    });

    testWidgets('a note waiting for its invoice explains it', (tester) async {
      await _pump(
        tester,
        document: fullDoc(type: FiscalDocumentType.creditNote),
        withholding: const Success(WithholdingStatus.awaitingInvoice),
      );

      expect(find.text('Generar comprobante de retención'), findsNothing);
      expect(find.text('Retención en espera'), findsOneWidget);
    });

    testWidgets('a withholding failure just drops the action', (tester) async {
      await _pump(
        tester,
        document: fullDoc(),
        withholding: const Error(NetworkFailure()),
      );

      expect(find.text('Proveedor'), findsOneWidget);
      expect(find.text('Generar comprobante de retención'), findsNothing);
    });

    testWidgets('has no more actions button', (tester) async {
      await _pump(tester, document: fullDoc());

      expect(find.byType(HeaderRoundButton), findsNothing);
    });
  });

  group('nota de crédito', () {
    final note = _issued(
      type: FiscalDocumentType.creditNote,
      number: '000045',
      reference: FiscalDocumentReference(
        id: 'doc-0',
        type: FiscalDocumentType.invoice,
        number: '000039',
        controlNumber: '00000039',
        issuedAt: DateTime.parse('2026-10-20T10:00:00-04:00'),
      ),
      reason: 'Devolución de mercancía',
    );

    testWidgets('shows a negative amount and the adjusted document', (
      tester,
    ) async {
      await _pump(tester, document: note);

      expect(find.text('Nota de crédito Nº 000045'), findsOneWidget);
      expect(_amountCents(tester), -23200000);
      expect(find.text('Total de la nota de crédito'), findsWidgets);
      expect(find.text('Sobre la factura'), findsOneWidget);
      // La factura que se ajusta y el motivo van dentro del PDF de la nota.
      final pdf = tester.widget<InvoicePdfView>(
        find.byKey(const Key('document_pdf')),
      );
      expect(pdf.document!.reference, isNotNull);
      expect(pdf.document!.reason, 'Devolución de mercancía');
      // El QR de verificacion de la nota tambien va dentro del PDF.
      expect(pdf.document!.qrUrl, isNotNull);
    });

    testWidgets('has no primary action and no more actions', (tester) async {
      await _pump(tester, document: note);

      expect(find.text('Emitir nota'), findsNothing);
      expect(find.text('Débito'), findsNothing);
      expect(find.text('Crédito'), findsNothing);
      expect(find.byType(HeaderRoundButton), findsNothing);
      expect(find.text('Descargar'), findsOneWidget);
    });
  });

  group('proforma', () {
    final proforma = _issued(
      type: FiscalDocumentType.proforma,
      status: FiscalDocumentStatus.proformaOpen,
      number: 'PF-000040',
      expiresAt: DateTime.parse('2026-11-17T11:00:00-04:00'),
    );

    testWidgets('has no download, no QR and no control number', (tester) async {
      await _pump(tester, document: proforma);

      expect(find.text('Proforma PF-000040'), findsOneWidget);
      expect(find.text('Enviada'), findsOneWidget);
      expect(find.text('Descargar'), findsNothing);
      expect(find.text('Compartir'), findsNothing);
      expect(find.byType(VerificationQr), findsNothing);
      expect(find.text('Nº de control'), findsNothing);
      expect(find.text('Válida hasta'), findsOneWidget);
      expect(find.text('Generar comprobante de retención'), findsNothing);
    });

    testWidgets('no convert button without the callback', (tester) async {
      await _pump(tester, document: proforma);

      expect(find.text('Convertir en factura'), findsNothing);
    });

    testWidgets('converting signs in the sheet and reports the invoice', (
      tester,
    ) async {
      String? converted;
      await _pump(
        tester,
        document: proforma,
        onConverted: (id) => converted = id,
      );
      when(
        () => _repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(fullDoc(id: 'inv-9')));

      await tester.tap(find.byKey(const Key('document_convert_button')));
      await tester.pumpAndSettle();
      expect(find.text('Proforma Nº'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(converted, 'inv-9');
      verify(
        () => _repository.convertProforma(
          proforma.id,
          authorization: const ConversionAuthorization.key('Clave-123'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });
  });

  group('convertir con el teléfono', () {
    const fingerprint = 'HUELLA|2026-11-18|J000000011|100,00';

    testWidgets('keyless: no key field, signs the fingerprint and converts '
        'with the device signature', (tester) async {
      String? converted;
      final keys = FakeSigningKeyService();
      final proforma = fullDoc(
        id: 'prof-1',
        type: FiscalDocumentType.proforma,
        status: FiscalDocumentStatus.proformaOpen,
        number: 'PF-000040',
        issuerTaxId: 'J-00000001-1',
        expiresAt: DateTime.parse('2026-11-17T11:00:00-04:00'),
        fingerprint: fingerprint,
      );
      await _pump(
        tester,
        document: proforma,
        onConverted: (id) => converted = id,
        hasDevice: true,
        keys: keys,
      );
      when(
        () => _repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Success(fullDoc(id: 'inv-9')));

      await tester.tap(find.byKey(const Key('document_convert_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Confirmarás con tu rostro o tu huella.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
      expect(converted, 'inv-9');
      expect(keys.signed, hasLength(1));
      final authorization = verify(
        () => _repository.convertProforma(
          proforma.id,
          authorization: captureAny(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).captured.single;
      expect(authorization, isA<DeviceAuthorization>());
    });
  });

  group('desde el QR de firma', () {
    const id = '3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';

    /// Una proforma de la cuenta activa, con un UUID por id.
    FiscalDocument own({
      FiscalDocumentStatus status = FiscalDocumentStatus.proformaOpen,
      DateTime? expiresAt,
      String? invoiceId,
    }) => fullDoc(
      id: id,
      type: FiscalDocumentType.proforma,
      status: status,
      number: 'PF-000040',
      issuerTaxId: 'J-00000001-1',
      receiverTaxId: 'J-40345678-9',
      expiresAt: expiresAt ?? DateTime.parse('2026-11-17T11:00:00-04:00'),
      invoiceId: invoiceId,
    );

    testWidgets('an own open proforma shows what is signed and offers to '
        'convert it', (tester) async {
      await _pump(
        tester,
        document: own(),
        fromQr: true,
        onConverted: (_) {},
      );

      expect(find.text('Proforma PF-000040'), findsOneWidget);
      expect(find.byKey(const Key('document_convert_button')), findsOneWidget);
      expect(find.byKey(const Key('document_expired_banner')), findsNothing);
      expect(find.byKey(const Key('document_received_banner')), findsNothing);
    });

    testWidgets('past its due date it says so and does not offer to sign', (
      tester,
    ) async {
      await _pump(
        tester,
        document: own(),
        fromQr: true,
        onConverted: (_) {},
        now: DateTime.parse('2026-11-17T11:00:00-04:00'),
      );

      expect(find.byKey(const Key('document_expired_banner')), findsOneWidget);
      expect(find.text('Esta proforma venció'), findsOneWidget);
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.byKey(const Key('document_convert_button')), findsNothing);
    });

    testWidgets('the core saying it expired is enough', (tester) async {
      await _pump(
        tester,
        document: own(status: FiscalDocumentStatus.proformaExpired),
        fromQr: true,
        onConverted: (_) {},
      );

      expect(find.byKey(const Key('document_expired_banner')), findsOneWidget);
      expect(find.byKey(const Key('document_convert_button')), findsNothing);
    });

    testWidgets('the expiry also applies outside the QR flow', (tester) async {
      await _pump(
        tester,
        document: own(),
        onConverted: (_) {},
        now: DateTime.parse('2026-11-18T09:00:00-04:00'),
      );

      expect(find.byKey(const Key('document_expired_banner')), findsOneWidget);
      expect(find.byKey(const Key('document_convert_button')), findsNothing);
    });

    testWidgets('the receiver can read it but is never offered to sign', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          id: id,
          type: FiscalDocumentType.proforma,
          status: FiscalDocumentStatus.proformaOpen,
          number: 'PF-000040',
          expiresAt: DateTime.parse('2026-11-17T11:00:00-04:00'),
        ),
        fromQr: true,
        onConverted: (_) {},
      );

      expect(
        find.byKey(const Key('document_received_banner')),
        findsOneWidget,
      );
      expect(find.text('Esta proforma es para ti'), findsOneWidget);
      expect(find.byKey(const Key('document_convert_button')), findsNothing);
    });

    testWidgets('the receiver banner shows outside the QR flow too', (
      tester,
    ) async {
      await _pump(
        tester,
        document: fullDoc(
          id: id,
          type: FiscalDocumentType.proforma,
          status: FiscalDocumentStatus.proformaOpen,
        ),
        onConverted: (_) {},
      );

      expect(
        find.byKey(const Key('document_received_banner')),
        findsOneWidget,
      );
    });

    testWidgets('an already converted proforma opens its invoice, once', (
      tester,
    ) async {
      final opened = <String>[];
      await _pump(
        tester,
        document: own(
          status: FiscalDocumentStatus.proformaConverted,
          invoiceId: 'inv-1',
        ),
        fromQr: true,
        onOpenInvoice: opened.add,
      );
      expect(opened, ['inv-1']);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(opened, ['inv-1']);
    });

    testWidgets('a converted proforma opens nothing outside the QR flow', (
      tester,
    ) async {
      final opened = <String>[];
      await _pump(
        tester,
        document: own(
          status: FiscalDocumentStatus.proformaConverted,
          invoiceId: 'inv-1',
        ),
        onOpenInvoice: opened.add,
      );

      expect(opened, isEmpty);
    });

    testWidgets('a converted proforma without its invoice says where to '
        'look', (tester) async {
      final opened = <String>[];
      await _pump(
        tester,
        document: own(status: FiscalDocumentStatus.proformaConverted),
        fromQr: true,
        onOpenInvoice: opened.add,
      );

      expect(opened, isEmpty);
      expect(
        find.byKey(const Key('document_converted_banner')),
        findsOneWidget,
      );
    });

    testWidgets('a 404 says the proforma is not from this account and goes '
        'back instead of retrying', (tester) async {
      var back = 0;
      await _pump(
        tester,
        documentId: id,
        documentFailure: const NotFoundFailure(),
        fromQr: true,
        onBack: () => back++,
      );

      expect(find.text('Esta proforma no es de tu cuenta'), findsOneWidget);
      expect(find.textContaining('perfil de esa empresa'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('No encontramos ese documento.'), findsNothing);

      await tester.tap(find.byKey(const Key('document_back_button')));
      expect(back, 1);
    });

    testWidgets('another failure still offers to retry', (tester) async {
      await _pump(
        tester,
        documentId: id,
        documentFailure: const NetworkFailure(),
        fromQr: true,
      );

      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.text('Volver'), findsNothing);
    });

    testWidgets('an id that is not a UUID says the link is invalid and asks '
        'nothing', (tester) async {
      var back = 0;
      await _pump(
        tester,
        documentId: 'no-es-uuid',
        fromQr: true,
        onBack: () => back++,
      );

      expect(find.text('Este enlace no es válido'), findsOneWidget);
      verifyNever(() => _repository.document(any()));

      await tester.tap(find.byKey(const Key('document_back_button')));
      expect(back, 1);
    });

    testWidgets('the expired banner fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        document: own(),
        fromQr: true,
        onConverted: (_) {},
        surfaceSize: const Size(320, 9000),
        textScale: 1.6,
        now: DateTime.parse('2026-11-18T09:00:00-04:00'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the not-owned error fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        documentId: id,
        documentFailure: const NotFoundFailure(),
        fromQr: true,
        surfaceSize: const Size(320, 900),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('más acciones', () {
    testWidgets('issued invoice offers only resend, not debit note or annul', (
      tester,
    ) async {
      await _pump(tester);

      // 07/12: «Más acciones» es un boton bajo Descargar y Compartir, no el
      // «⋯» del encabezado.
      expect(find.byType(HeaderRoundButton), findsNothing);
      final more = find.byKey(const Key('document_more_actions_button'));
      final download = find.byKey(const Key('document_download_button'));
      expect(
        tester.getRect(more).top,
        greaterThan(tester.getRect(download).bottom),
      );
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();

      expect(find.text('Reenviar al cliente'), findsOneWidget);
      expect(find.text('Emitir nota de débito'), findsNothing);
      expect(find.text('Anular la factura'), findsNothing);
    });

    testWidgets('resend shows the toast with the receiver', (tester) async {
      await _pump(tester);

      final more = find.byKey(const Key('document_more_actions_button'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reenviar al cliente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text('Le reenviamos la factura a COMERCIAL LOS ANDES C.A'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('an annulled invoice has no more actions', (tester) async {
      await _pump(
        tester,
        document: _issued(status: FiscalDocumentStatus.annulled),
      );

      expect(
        find.byKey(const Key('document_more_actions_button')),
        findsNothing,
      );
      expect(find.text('Anulada'), findsWidgets);
      expect(find.byKey(const Key('document_correct_invoice')), findsNothing);
      expect(find.text('Anulada por el emisor'), findsOneWidget);
    });
  });

  group('descargar y compartir', () {
    testWidgets('Descargar offers the PDF and the signed XML', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();

      expect(find.text('PDF de la factura'), findsOneWidget);
      expect(find.text('XML firmado'), findsOneWidget);
      expect(_share.files, isEmpty);
    });

    testWidgets('the PDF is built in the app and shared as a file', (
      tester,
    ) async {
      FiscalDocument? built;
      await _pump(
        tester,
        pdfBuilder: (d) async {
          built = d;
          return Uint8List.fromList([37, 80, 68, 70]);
        },
      );

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PDF de la factura'));
      await tester.pumpAndSettle();

      expect(built?.id, 'doc-1');
      verifyNever(() => _repository.documentXml(any()));
      expect(_share.files, hasLength(1));
      expect(_share.files.single.$1, 'factura-000086.pdf');
    });

    testWidgets('a PDF that cannot be built shows an inline error', (
      tester,
    ) async {
      await _pump(tester, pdfBuilder: (_) async => throw StateError('font'));

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PDF de la factura'));
      await tester.pumpAndSettle();

      // El error se reporta a FlutterError (crash reporting): se toma.
      expect(tester.takeException(), isA<StateError>());
      expect(find.text('No pudimos descargar el documento'), findsOneWidget);
      expect(
        find.text('No pudimos armar el PDF. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(_share.files, isEmpty);
    });

    testWidgets('XML firmado fetches the XML and shares it as a file', (
      tester,
    ) async {
      await _pump(tester, xml: const Success('<factura>ñ</factura>'));

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('XML firmado'));
      await tester.pumpAndSettle();

      verify(() => _repository.documentXml('doc-1')).called(1);
      expect(_share.files, hasLength(1));
      expect(_share.files.single.$1, 'factura-000086.xml');
    });

    testWidgets('a failed download shows an inline error', (tester) async {
      await _pump(tester, xml: const Error(NetworkFailure()));

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('XML firmado'));
      await tester.pumpAndSettle();

      expect(find.text('No pudimos descargar el documento'), findsOneWidget);
      expect(_share.files, isEmpty);
    });

    testWidgets('Compartir shares the verification text', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('Compartir'));
      await tester.pumpAndSettle();

      const expected =
          'Factura Nº 000086 de COMERCIALIZADORA HORIZONTE, C.A por Bs. '
          '232.000,00. Verifícala en https://verificar.example.test/factura?c=86';
      expect(_share.texts, [expected]);
    });
  });

  group('errores', () {
    testWidgets('a failure shows the message and Reintentar reloads', (
      tester,
    ) async {
      await _pump(tester, documentFailure: const NetworkFailure());

      expect(find.text('No pudimos cargar el documento'), findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsOneWidget);

      when(
        () => _repository.document(any()),
      ).thenAnswer((_) async => Success(_issued()));
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Factura Nº 000086'), findsOneWidget);
    });

    testWidgets('a 404 says the document was not found', (tester) async {
      await _pump(tester, documentFailure: const NotFoundFailure());

      expect(find.text('No encontramos ese documento.'), findsOneWidget);
    });
  });

  group('carga', () {
    testWidgets('shows the skeleton, not a spinner, and fits 320px at '
        '160%', (tester) async {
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

      expect(find.byType(DocumentDetailSkeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byType(DocumentDetailSkeleton), findsNothing);
    });
  });

  group('responsive', () {
    testWidgets('invoice fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        surfaceSize: const Size(320, 9000),
        textScale: 1.6,
        withholding: const Success(WithholdingStatus.pending),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('received invoice fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        document: fullDoc(igtf: 700, exempt: 5000),
        surfaceSize: const Size(320, 9000),
        textScale: 1.6,
        withholding: const Success(WithholdingStatus.pending),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('the error fits 320px at 160%', (tester) async {
      await _pump(
        tester,
        documentFailure: const NetworkFailure(),
        surfaceSize: const Size(320, 900),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('the list does not go under the navigation bar', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester, surfaceSize: const Size(360, 640));

      expectListsClearNavigationBar(tester);
    });
  });

  group('seguimiento del core (11/12)', () {
    DocumentTracking tracking(
      DocumentTrackingState notice, {
      bool withheld = false,
    }) => DocumentTracking(
      documentId: 'doc-1',
      events: [
        DocumentTrackingEvent(
          type: DocumentTrackingType.issued,
          state: DocumentTrackingState.done,
          at: DateTime.parse('2026-10-28T10:00:00-04:00'),
        ),
        DocumentTrackingEvent(
          type: DocumentTrackingType.receiverNotice,
          state: notice,
          destination: 'j***@dominio.com',
          at: notice == DocumentTrackingState.pending
              ? null
              : DateTime.parse('2026-10-28T10:01:00-04:00'),
        ),
        if (withheld)
          DocumentTrackingEvent(
            type: DocumentTrackingType.vatWithholding,
            state: DocumentTrackingState.withheld,
            at: DateTime.parse('2026-10-29T10:00:00-04:00'),
            voucherId: 'ret-9',
            voucherNumber: '20261000000009',
          ),
      ],
    );

    testWidgets('shows the timeline and links the withholding voucher', (
      tester,
    ) async {
      String? opened;
      await _pump(
        tester,
        tracking: () async =>
            Success(tracking(DocumentTrackingState.sent, withheld: true)),
        onWithholdingVoucher: (id) => opened = id,
      );

      expect(find.text('Aviso enviado al receptor'), findsOneWidget);
      expect(
        find.textContaining('Al correo j***@dominio.com'),
        findsOneWidget,
      );
      expect(find.text('Comprobante de retención emitido'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('document_tracking_voucher')),
      );
      await tester.tap(find.byKey(const Key('document_tracking_voucher')));
      expect(opened, 'ret-9');
    });

    testWidgets('a 404 is silent: no core steps and no error', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('document_tracking')), findsOneWidget);
      expect(find.text('Aviso enviado al receptor'), findsNothing);
      expect(find.text('No se pudo avisar por correo'), findsNothing);
      expect(find.text('No pudimos cargar el documento'), findsNothing);
    });

    testWidgets('a pending notice refreshes itself every 10 s', (
      tester,
    ) async {
      final answers = [
        tracking(DocumentTrackingState.pending),
        tracking(DocumentTrackingState.sent),
      ];
      await _pump(tester, tracking: () async => Success(answers.removeAt(0)));

      expect(find.text('Enviando aviso al receptor'), findsOneWidget);

      await tester.pump(const Duration(seconds: 10));
      await tester.pump();

      expect(find.text('Enviando aviso al receptor'), findsNothing);
      expect(find.text('Aviso enviado al receptor'), findsOneWidget);
      verify(() => _repository.tracking('doc-1')).called(2);
    });

    testWidgets('a proforma does not ask for the tracking', (tester) async {
      await _pump(
        tester,
        document: _issued(
          type: FiscalDocumentType.proforma,
          status: FiscalDocumentStatus.proformaOpen,
          number: 'PF-000039',
          expiresAt: DateTime.parse('2026-11-17T12:00:00-04:00'),
        ),
      );

      verifyNever(() => _repository.tracking(any()));
    });
  });
}
