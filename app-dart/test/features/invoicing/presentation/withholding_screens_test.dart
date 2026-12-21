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
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_batch_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_voucher_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/invoice_pdf_fake.dart';
import '../withholding_test_support.dart';

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'AGENTE DE RETENCIÓN, C.A.',
);

late _MockDocuments _documents;
late MockWithholdingRepository _withholdings;
late FakeFileShareService _share;

Future<Uint8List> _fakePdf(WithholdingVoucher voucher) async =>
    Uint8List.fromList('%PDF-fake'.codeUnits);

/// Los comprobantes que se pidieron mostrar en pantalla, en orden.
final List<WithholdingVoucher> _rendered = [];

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  FiscalDocument? document,
  List<WithholdingDocumentState>? states,
  bool agent = true,
  CertificateStatus certificate = CertificateStatus.active,
  List<FiscalDocument> received = const [],
  Size size = const Size(400, 4000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(
    () => _documents.document('doc-1'),
  ).thenAnswer((_) async => Success(document ?? fullDoc()));
  when(
    () => _documents.documents(
      direction: any(named: 'direction'),
      type: any(named: 'type'),
    ),
  ).thenAnswer((_) async => Success(received));
  when(() => _documents.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J000000011',
        certificateStatus: certificate,
        actions: const {},
      ),
    ),
  );
  when(() => _withholdings.documentStates()).thenAnswer(
    (_) async => agent
        ? Success(
            states ?? [withholdingState('doc-1', WithholdingStatus.pending)],
          )
        : const Error(
            ValidationFailure(message: 'x', code: notWithholdingAgentCode),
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
      withholdingRepositoryProvider.overrideWithValue(_withholdings),
      invoicingAccountProvider.overrideWithValue(_account),
      biometricServiceProvider.overrideWithValue(biometrics),
      fileShareServiceProvider.overrideWithValue(_share),
      // El visor nativo no existe en un test: una pagina fija.
      withholdingPdfRendererProvider.overrideWithValue((voucher) async {
        _rendered.add(voucher);
        return [fakeInvoicePdfPage];
      }),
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
        home: screen,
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

const _screen = WithholdingScreen(documentId: 'doc-1', pdfBuilder: _fakePdf);

void main() {
  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(DocumentDirection.issued);
  });

  setUp(() {
    _documents = _MockDocuments();
    _withholdings = MockWithholdingRepository();
    _share = FakeFileShareService();
    _rendered.clear();
  });

  group('WithholdingScreen', () {
    testWidgets('firma con la clave, sube a 100 y muestra el comprobante', (
      tester,
    ) async {
      when(
        () => _withholdings.issue(
          documentId: any(named: 'documentId'),
          percentage: any(named: 'percentage'),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => Success(sampleWithholdingVoucher(percentage: 100)),
      );
      await _pump(tester, _screen);

      expect(find.byKey(const Key('withholding_document')), findsOneWidget);
      await _tap(tester, 'withholding_full');
      await _tap(tester, 'withholding_sign');
      await _tap(tester, 'sign_sheet_start');
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await _tap(tester, 'sign_sheet_confirm');

      expect(find.byKey(const Key('withholding_issued_banner')), findsOne);
      expect(find.byKey(const Key('withholding_voucher_pdf')), findsOne);
      expect(_rendered.last.number, '20261200000001');
      final percentage = verify(
        () => _withholdings.issue(
          documentId: 'doc-1',
          percentage: captureAny(named: 'percentage'),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).captured.single;
      expect(percentage, 100);
    });

    testWidgets('avisa el plazo de entrega de la quincena', (
      tester,
    ) async {
      await _pump(
        tester,
        WithholdingScreen(
          documentId: 'doc-1',
          pdfBuilder: _fakePdf,
          now: DateTime.parse('2026-11-02T10:00:00-04:00'),
        ),
      );
      expect(find.textContaining('hasta el 03/11/2026'), findsOneWidget);
      expect(find.text('Fuera de plazo'), findsNothing);
    });

    testWidgets('pasado el plazo lo marca y deja emitir igual', (tester) async {
      await _pump(
        tester,
        WithholdingScreen(
          documentId: 'doc-1',
          pdfBuilder: _fakePdf,
          now: DateTime.parse('2026-11-05T10:00:00-04:00'),
        ),
      );
      expect(find.text('Fuera de plazo'), findsOneWidget);
      // Se puede emitir igual.
      expect(find.byKey(const Key('withholding_sign')), findsOneWidget);
    });

    testWidgets('en una nota no se elige porcentaje', (tester) async {
      await _pump(
        tester,
        _screen,
        document: fullDoc(type: FiscalDocumentType.creditNote),
      );

      expect(find.byKey(const Key('withholding_full')), findsNothing);
      expect(find.text('El de la factura que ajusta'), findsOneWidget);
      expect(find.byKey(const Key('withholding_sign')), findsOneWidget);
    });

    testWidgets('ESPERA_FACTURA bloquea la firma', (tester) async {
      await _pump(
        tester,
        _screen,
        states: [withholdingState('doc-1', WithholdingStatus.awaitingInvoice)],
      );

      expect(
        find.byKey(const Key('withholding_blocked_awaitingInvoice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('withholding_sign')), findsNothing);
    });

    testWidgets('sin certificado activo lleva al certificado', (tester) async {
      await _pump(tester, _screen, certificate: CertificateStatus.inProcess);

      expect(find.byKey(const Key('withholding_no_certificate')), findsOne);
      expect(find.byKey(const Key('withholding_sign')), findsNothing);
    });

    testWidgets('si no es agente lo dice con su texto', (tester) async {
      await _pump(tester, _screen, agent: false);

      expect(find.text(notWithholdingAgentMessage), findsOneWidget);
      expect(find.byKey(const Key('withholding_retry')), findsOneWidget);
    });

    testWidgets('ya emitido muestra el comprobante y descarga el PDF', (
      tester,
    ) async {
      when(
        () => _withholdings.voucher('c1'),
      ).thenAnswer((_) async => Success(sampleWithholdingVoucher()));
      await _pump(
        tester,
        _screen,
        states: [
          withholdingState('doc-1', WithholdingStatus.issued, voucherId: 'c1'),
        ],
      );

      expect(find.byKey(const Key('withholding_issued_banner')), findsNothing);
      await _tap(tester, 'withholding_pdf_button');

      expect(
        _share.files.single.$1,
        'comprobante-retencion-20261200000001.pdf',
      );
    });
  });

  group('WithholdingBatchScreen', () {
    testWidgets('lista los pendientes y abre el listo', (tester) async {
      String? opened;
      await _pump(
        tester,
        WithholdingBatchScreen(onWithholding: (id) => opened = id),
        states: [
          withholdingState('doc-1', WithholdingStatus.pending),
          withholdingState('doc-2', WithholdingStatus.awaitingInvoice),
        ],
        received: [
          fiscalDoc(id: 'doc-1'),
          fiscalDoc(id: 'doc-2', type: FiscalDocumentType.creditNote),
        ],
      );

      expect(find.byKey(const Key('withholding_batch_doc-2')), findsOne);
      final button = find.descendant(
        of: find.byKey(const Key('withholding_batch_doc-1')),
        matching: find.text('Emitir comprobante'),
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(opened, 'doc-1');
    });

    testWidgets('sin pendientes muestra el vacio', (tester) async {
      await _pump(tester, const WithholdingBatchScreen(), states: []);

      expect(find.byKey(const Key('withholding_batch_empty')), findsOne);
    });

    testWidgets('si no es agente lo avisa', (tester) async {
      await _pump(tester, const WithholdingBatchScreen(), agent: false);

      expect(find.byKey(const Key('withholding_batch_not_agent')), findsOne);
    });
  });

  group('WithholdingVoucherScreen', () {
    testWidgets('muestra el comprobante y baja el XML', (tester) async {
      when(
        () => _withholdings.voucher('c1'),
      ).thenAnswer((_) async => Success(sampleWithholdingVoucher()));
      when(
        () => _withholdings.voucherXml(any()),
      ).thenAnswer((_) async => const Success('<xml/>'));
      await _pump(
        tester,
        const WithholdingVoucherScreen(voucherId: 'c1', pdfBuilder: _fakePdf),
      );

      // En pantalla va el mismo PDF que se descarga (14/12).
      expect(find.byType(InvoicePdfView), findsOneWidget);
      expect(find.byKey(const Key('invoice_pdf_page_0')), findsOneWidget);
      expect(_rendered.single.number, '20261200000001');
      expect(_rendered.single.voucherControlNumber, '00-00000077');
      await _tap(tester, 'withholding_xml_button');

      expect(_share.files.single, (
        'comprobante-retencion-20261200000001.xml',
        '<xml/>',
      ));
    });

    testWidgets('el PDF se descarga desde la vista previa', (tester) async {
      when(
        () => _withholdings.voucher('c1'),
      ).thenAnswer((_) async => Success(sampleWithholdingVoucher()));
      await _pump(
        tester,
        const WithholdingVoucherScreen(voucherId: 'c1', pdfBuilder: _fakePdf),
      );

      expect(find.byKey(const Key('withholding_voucher_pdf')), findsOne);
      await _tap(tester, 'withholding_pdf_button');

      expect(
        _share.files.single.$1,
        'comprobante-retencion-20261200000001.pdf',
      );
    });
  });

  group('responsive', () {
    testWidgets('el comprobante cabe en 320px con texto al 160%', (
      tester,
    ) async {
      when(
        () => _withholdings.voucher('c1'),
      ).thenAnswer((_) async => Success(sampleWithholdingVoucher()));
      await _pump(
        tester,
        _screen,
        states: [
          withholdingState('doc-1', WithholdingStatus.issued, voucherId: 'c1'),
        ],
        size: const Size(320, 9000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('la firma cabe en 320px con texto al 160%', (tester) async {
      await _pump(
        tester,
        _screen,
        size: const Size(320, 9000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('el lote cabe en 320px con texto al 160%', (tester) async {
      await _pump(
        tester,
        const WithholdingBatchScreen(),
        received: [fiscalDoc(id: 'doc-1')],
        size: const Size(320, 9000),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
