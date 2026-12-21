import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/note_qr_screen.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
);
const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';
const _invoiceId = '3fa85f64-5717-4562-b3fc-2c963f66afa6';
const _qrKey = '9b2c1e4a-7d3f-4a8e-b1c2-5e6f7a8b9c0d';

late _MockRepository _repository;
String? _opened;
String? _noteInApp;
var _certificateTaps = 0;

String _d(Map<String, Object?> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

/// La linea 1 de `fullDoc` vale 200.000,00 en G: se acredita entera.
Map<String, Object?> _json() => {
  'v': 1,
  't': 'NC',
  'f': _invoiceId,
  'm': 'Error en el precio (facturé de más)',
  'k': _qrKey,
  'i': [
    [1, 20000000],
  ],
  'c': 23200000,
};

FiscalDocument _ownInvoice({
  FiscalDocumentType type = FiscalDocumentType.invoice,
  FiscalDocumentStatus status = FiscalDocumentStatus.issued,
  String issuer = 'J-00000001-1',
}) => fullDoc(
  id: _invoiceId,
  type: type,
  status: status,
  issuerTaxId: issuer,
  receiverTaxId: 'J-40345678-9',
);

FiscalDocument _issuedNote() => fullDoc(
  id: 'nc-1',
  type: FiscalDocumentType.creditNote,
  number: '000012',
  reference: FiscalDocumentReference(
    id: _invoiceId,
    type: FiscalDocumentType.invoice,
    number: '000086',
    controlNumber: '00000086',
    issuedAt: DateTime.parse('2026-10-28T10:00:00-04:00'),
    totalCents: 23200000,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  String? payload,
  FiscalDocument? invoice,
  Result<FiscalDocument>? document,
  CertificateStatus? device = CertificateStatus.active,
  CertificateStatus server = CertificateStatus.active,
  Size size = const Size(400, 6000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(
    () => _repository.document(_invoiceId),
  ).thenAnswer((_) async => document ?? Success(invoice ?? _ownInvoice()));
  when(
    () => _repository.documents(
      direction: any(named: 'direction'),
      type: any(named: 'type'),
    ),
  ).thenAnswer((_) async => const Success([]));
  when(() => _repository.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J000000011',
        certificateStatus: server,
        serverCertificateStatus: server,
        deviceCertificateStatus: device,
        actions: const {},
      ),
    ),
  );
  final container = ProviderContainer(
    overrides: [
      hasDeviceCertificateProvider.overrideWith((ref) async => true),
      signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
      deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
      biometricServiceProvider.overrideWithValue(CountingBiometrics()),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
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
        home: NoteQrScreen(
          payload: payload ?? _d(_json()),
          onBack: () {},
          onDocument: (id) => _opened = id,
          onCertificate: () => _certificateTaps++,
          onNoteInApp: (id, kind) => _noteInApp = '$id/${kind.name}',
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

void _answerIssue(Result<FiscalDocument> result) {
  when(
    () => _repository.issueNote(
      invoiceId: any(named: 'invoiceId'),
      kind: any(named: 'kind'),
      reason: any(named: 'reason'),
      adjustmentType: any(named: 'adjustmentType'),
      items: any(named: 'items'),
      authorization: any(named: 'authorization'),
      idempotencyKey: any(named: 'idempotencyKey'),
      pricesIncludeVat: any(named: 'pricesIncludeVat'),
    ),
  ).thenAnswer((_) async => result);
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
    _noteInApp = null;
    _certificateTaps = 0;
  });

  group('the code', () {
    testWidgets('an invalid code says so and loads nothing', (tester) async {
      await _pump(tester, payload: 'esto-no-es-un-codigo');

      expect(find.byKey(const Key('note_qr_invalid')), findsOneWidget);
      expect(find.text(noteQrInvalidMessage), findsOneWidget);
      verifyNever(() => _repository.document(any()));
    });

    testWidgets('a newer version asks to update the app', (tester) async {
      await _pump(tester, payload: _d({..._json(), 'v': 4}));

      expect(find.text(noteQrUpdateAppMessage), findsOneWidget);
      verifyNever(() => _repository.document(any()));
    });

    testWidgets('a missing payload is invalid', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const NoteQrScreen(payload: null),
          ),
        ),
      );

      expect(find.byKey(const Key('note_qr_invalid')), findsOneWidget);
    });
  });

  group('the invoice', () {
    testWidgets('shows a spinner while it loads', (tester) async {
      when(() => _repository.document(_invoiceId)).thenAnswer(
        (_) => Future.delayed(
          const Duration(seconds: 1),
          () => Success(_ownInvoice()),
        ),
      );
      when(
        () => _repository.documents(
          direction: any(named: 'direction'),
          type: any(named: 'type'),
        ),
      ).thenAnswer((_) async => const Success([]));
      when(() => _repository.module()).thenAnswer(
        (_) async => const Success(
          InvoicingModule(
            taxId: 'J000000011',
            certificateStatus: CertificateStatus.active,
            deviceCertificateStatus: CertificateStatus.active,
            actions: {},
          ),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
            invoicingAccountProvider.overrideWithValue(_account),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: NoteQrScreen(payload: _d(_json())),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('note_qr_loading')), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('a 404 says it is not from the account', (tester) async {
      await _pump(
        tester,
        document: const Error(NotFoundFailure(message: 'No existe')),
      );

      expect(find.byKey(const Key('note_qr_not_own')), findsOneWidget);
      expect(find.text('Esta factura no es de tu cuenta.'), findsOneWidget);
      expect(find.byKey(const Key('note_qr_sign')), findsNothing);
    });

    testWidgets('a network failure offers to retry', (tester) async {
      await _pump(tester, document: const Error(NetworkFailure()));

      expect(find.text('No pudimos cargar la factura'), findsOneWidget);
      expect(find.byKey(const Key('note_qr_retry')), findsOneWidget);
    });

    testWidgets('an invoice of another issuer is not from the account', (
      tester,
    ) async {
      await _pump(tester, invoice: _ownInvoice(issuer: 'J-99999999-9'));

      expect(find.byKey(const Key('note_qr_not_own')), findsOneWidget);
    });

    testWidgets('a document that is not an invoice is rejected', (
      tester,
    ) async {
      await _pump(
        tester,
        invoice: _ownInvoice(type: FiscalDocumentType.creditNote),
      );

      expect(find.byKey(const Key('note_qr_not_invoice')), findsOneWidget);
    });

    testWidgets('an annulled invoice is rejected', (tester) async {
      await _pump(
        tester,
        invoice: _ownInvoice(status: FiscalDocumentStatus.annulled),
      );

      expect(find.byKey(const Key('note_qr_annulled')), findsOneWidget);
    });

    testWidgets('a line that is not in the invoice does not match', (
      tester,
    ) async {
      await _pump(
        tester,
        payload: _d({
          ..._json(),
          'i': [
            [7, 1000],
          ],
        }),
      );

      expect(find.byKey(const Key('note_qr_mismatch')), findsOneWidget);
      expect(find.text('El código no coincide con la factura.'), findsOne);
      expect(find.byKey(const Key('note_qr_sign')), findsNothing);
    });

    testWidgets('a total that is not the recalculated one does not match', (
      tester,
    ) async {
      await _pump(tester, payload: _d({..._json(), 'c': 23200001}));

      expect(find.byKey(const Key('note_qr_mismatch')), findsOneWidget);
    });
  });

  group('the account', () {
    testWidgets('without a phone key it warns and sends to the app note', (
      tester,
    ) async {
      await _pump(tester, device: null);

      expect(find.byKey(const Key('note_qr_no_phone_key')), findsOneWidget);
      expect(find.byKey(const Key('note_qr_sign')), findsNothing);

      await _tap(tester, 'note_qr_open_note');

      expect(_noteInApp, '$_invoiceId/credit');
    });

    testWidgets('a phone certificate that is not active blocks the sign', (
      tester,
    ) async {
      await _pump(tester, device: CertificateStatus.inProcess);

      expect(find.byKey(const Key('note_qr_phone_not_active')), findsOne);
      expect(find.byKey(const Key('note_qr_sign')), findsNothing);

      await _tap(tester, 'note_qr_certificate');
      expect(_certificateTaps, 1);
    });

    testWidgets('a server certificate that is not active blocks the sign', (
      tester,
    ) async {
      await _pump(tester, server: CertificateStatus.expired);

      expect(find.byKey(const Key('note_qr_no_certificate')), findsOne);
      expect(find.byKey(const Key('note_qr_sign')), findsNothing);
    });
  });

  group('the review', () {
    testWidgets('shows the note and has nothing to edit', (tester) async {
      await _pump(tester);

      expect(find.text('Nota de crédito, factura Nº 000086'), findsOne);
      // En la v1 el tipo sale del motivo: los dos dicen lo mismo.
      expect(find.text('Tipo de ajuste'), findsOne);
      expect(
        find.text('Error en el precio (facturé de más)'),
        findsNWidgets(2),
      );
      expect(find.text('Elaboración de libros'), findsOneWidget);
      expect(find.text('Se acredita al cliente'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byKey(const Key('note_qr_sign')), findsOneWidget);
    });

    testWidgets('a v3 credit shows its type and free reason and signs them', (
      tester,
    ) async {
      _answerIssue(Success(_issuedNote()));
      final v3 = {
        'v': 3,
        't': 'NC',
        'f': _invoiceId,
        'j': 'DEVOLUCION',
        'm': 'Devolvió los libros dañados',
        'k': _qrKey,
        'i': [
          [1, 1, 20000000],
        ],
        'c': 23200000,
      };
      await _pump(tester, payload: _d(v3));

      expect(find.text('Tipo de ajuste'), findsOne);
      expect(find.text('Devolución de bienes o servicios'), findsOne);
      expect(find.text('Devolvió los libros dañados'), findsOne);

      await _tap(tester, 'note_qr_sign');
      await _tap(tester, 'sign_sheet_start');

      expect(find.text('Nota de crédito emitida'), findsOneWidget);
      final captured = verify(
        () => _repository.issueNote(
          invoiceId: any(named: 'invoiceId'),
          kind: any(named: 'kind'),
          reason: captureAny(named: 'reason'),
          adjustmentType: captureAny(named: 'adjustmentType'),
          items: any(named: 'items'),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
          pricesIncludeVat: any(named: 'pricesIncludeVat'),
        ),
      ).captured;
      expect(captured, contains('Devolvió los libros dañados'));
      expect(captured, contains(NoteAdjustmentType.returned));
    });

    testWidgets('an annulment lists every line of the invoice', (tester) async {
      final annul = _json()
        ..remove('i')
        ..['a'] = 1
        ..['m'] = noteAnnulmentReason;
      await _pump(tester, payload: _d(annul));

      expect(find.text('Se anulan todos los ítems de la factura.'), findsOne);
      expect(find.text('Elaboración de libros'), findsOneWidget);
    });

    testWidgets('signing issues the note with the QR key and shows its '
        'number', (tester) async {
      _answerIssue(Success(_issuedNote()));
      await _pump(tester);

      await _tap(tester, 'note_qr_sign');
      await _tap(tester, 'sign_sheet_start');

      expect(find.text('Nota de crédito emitida'), findsOneWidget);
      expect(find.text('000012'), findsOneWidget);
      final captured = verify(
        () => _repository.issueNote(
          invoiceId: any(named: 'invoiceId'),
          kind: any(named: 'kind'),
          reason: any(named: 'reason'),
          adjustmentType: any(named: 'adjustmentType'),
          items: any(named: 'items'),
          authorization: any(named: 'authorization'),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
          pricesIncludeVat: any(named: 'pricesIncludeVat'),
        ),
      ).captured;
      expect(captured.single, _qrKey);

      await _tap(tester, 'note_qr_view');
      expect(_opened, 'nc-1');
    });

    testWidgets('a core error stays in the sheet and can be retried', (
      tester,
    ) async {
      _answerIssue(
        const Error(
          ValidationFailure(
            message: 'Hay una revocación en curso.',
            code: 'REVOCACION_EN_CURSO',
          ),
        ),
      );
      await _pump(tester);

      await _tap(tester, 'note_qr_sign');
      await _tap(tester, 'sign_sheet_start');

      expect(find.text('Hay una revocación en curso.'), findsOneWidget);
      expect(find.text('Nota de crédito emitida'), findsNothing);
    });

    testWidgets('a note that is not the one shown is not given as issued', (
      tester,
    ) async {
      _answerIssue(
        Success(
          fullDoc(
            id: 'otra',
            type: FiscalDocumentType.creditNote,
            number: '000099',
          ),
        ),
      );
      await _pump(tester);

      await _tap(tester, 'note_qr_sign');
      await _tap(tester, 'sign_sheet_start');

      expect(find.text('Nota de crédito emitida'), findsNothing);
      expect(find.textContaining('distinta de la del código'), findsOne);
    });
  });

  group('responsive', () {
    testWidgets('survives large text on a small phone', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 640),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
