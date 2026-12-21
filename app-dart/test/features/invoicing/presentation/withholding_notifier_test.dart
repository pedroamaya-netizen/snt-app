import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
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
import 'package:seniat/features/invoicing/presentation/withholding_notifier.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/fiscal_documents.dart';
import '../withholding_test_support.dart';

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'AGENTE DE RETENCIÓN, C.A.',
);

const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';

void main() {
  late _MockDocuments documents;
  late MockWithholdingRepository withholdings;
  late FakeSigningKeyService keys;
  late ProviderContainer container;
  final calls = <Invocation>[];
  var hasDevice = false;

  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(DocumentDirection.issued);
  });

  void statesAre(List<WithholdingDocumentState> states) {
    when(
      () => withholdings.documentStates(),
    ).thenAnswer((_) async => Success(states));
  }

  setUp(() {
    documents = _MockDocuments();
    withholdings = MockWithholdingRepository();
    keys = FakeSigningKeyService();
    hasDevice = false;
    calls.clear();
    when(
      () => documents.document('doc-1'),
    ).thenAnswer((_) async => Success(fullDoc()));
    when(() => documents.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.active,
          actions: {},
        ),
      ),
    );
    statesAre([withholdingState('doc-1', WithholdingStatus.pending)]);
    container = ProviderContainer(
      overrides: [
        hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
        signingKeyServiceProvider.overrideWithValue(keys),
        deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
        biometricServiceProvider.overrideWithValue(CountingBiometrics()),
        fiscalDocumentsRepositoryProvider.overrideWithValue(documents),
        withholdingRepositoryProvider.overrideWithValue(withholdings),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
    container.listen(withholdingProvider('doc-1'), (_, _) {});
  });

  void issueAnswers(List<Result<WithholdingVoucher>> results) {
    final queue = [...results];
    when(
      () => withholdings.issue(
        documentId: any(named: 'documentId'),
        percentage: any(named: 'percentage'),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((invocation) async {
      calls.add(invocation);
      return queue.removeAt(0);
    });
  }

  Object? argOf(int call, String name) =>
      calls[call].namedArguments[Symbol(name)];

  Future<SignResult> issue({int? percentage, String key = 'Clave-123'}) =>
      container
          .read(withholdingProvider('doc-1').notifier)
          .issue(percentage: percentage, key: key);

  test('build carga el documento, su estado y el certificado', () async {
    final data = await container.read(withholdingProvider('doc-1').future);

    expect(data.document.id, 'doc-1');
    expect(data.status, WithholdingStatus.pending);
    expect(data.voucher, isNull);
    expect(data.certificateActive, isTrue);
  });

  test('si ya esta emitido trae el comprobante', () async {
    statesAre([
      withholdingState('doc-1', WithholdingStatus.issued, voucherId: 'c1'),
    ]);
    when(
      () => withholdings.voucher('c1'),
    ).thenAnswer((_) async => Success(sampleWithholdingVoucher()));
    container.invalidate(withholdingProvider('doc-1'));

    final data = await container.read(withholdingProvider('doc-1').future);

    expect(data.voucher?.number, '20261200000001');
  });

  test('si no es agente, el build falla con el texto propio', () async {
    when(() => withholdings.documentStates()).thenAnswer(
      (_) async => const Error(
        ValidationFailure(message: 'x', code: notWithholdingAgentCode),
      ),
    );
    container.invalidate(withholdingProvider('doc-1'));

    await expectLater(
      container.read(withholdingProvider('doc-1').future),
      throwsA(
        isA<FailureException>().having(
          (e) => e.failure.message,
          'message',
          notWithholdingAgentMessage,
        ),
      ),
    );
  });

  test('un documento sin estado no se puede retener', () async {
    statesAre([]);
    container.invalidate(withholdingProvider('doc-1'));

    await expectLater(
      container.read(withholdingProvider('doc-1').future),
      throwsA(isA<FailureException>()),
    );
  });

  test('emitir con clave deja el comprobante en el estado', () async {
    await container.read(withholdingProvider('doc-1').future);
    issueAnswers([Success(sampleWithholdingVoucher())]);

    final result = await issue(percentage: 100);

    expect(result, isA<SignAccepted>());
    expect(argOf(0, 'percentage'), 100);
    expect(
      argOf(0, 'authorization'),
      const ConversionAuthorization.key('Clave-123'),
    );
    final data = container.read(withholdingProvider('doc-1')).value!;
    expect(data.status, WithholdingStatus.issued);
    expect(data.justIssued, isTrue);
    expect(data.voucher?.number, '20261200000001');
  });

  test('con el certificado del telefono firma la intencion', () async {
    hasDevice = true;
    await container.read(withholdingProvider('doc-1').future);
    issueAnswers([Success(sampleWithholdingVoucher())]);

    final result = await issue(key: '');

    expect(result, isA<SignAccepted>());
    expect(argOf(0, 'percentage'), isNull);
    expect(
      argOf(0, 'authorization'),
      ConversionAuthorization.device(
        base64Encode(FakeSigningKeyService.fakeSignature),
      ),
    );
    final intent = withholdingSigningIntent(
      documentId: 'doc-1',
      percentage: null,
      idempotencyKey: argOf(0, 'idempotencyKey')! as String,
    );
    expect(keys.signed.single, Uint8List.fromList(utf8.encode(intent)));
    expect(keys.prompts.single.title, 'Firmar el comprobante de retención');
  });

  test('un reintento reusa la llave; otro porcentaje estrena otra', () async {
    await container.read(withholdingProvider('doc-1').future);
    const wrong = ValidationFailure(
      message: 'PIN incorrecto.',
      code: 'PIN_INVALIDO',
      cause: SigningErrorDetail(attemptsLeft: 2),
    );
    issueAnswers([
      const Error(wrong),
      const Error(wrong),
      const Error(wrong),
    ]);

    final first = await issue();
    await issue();
    await issue(percentage: 100);

    expect(first, isA<SignWrongKey>());
    expect((first as SignWrongKey).attemptsLeft, 2);
    final usedKeys = [
      for (var i = 0; i < calls.length; i++) argOf(i, 'idempotencyKey'),
    ];
    expect(usedKeys[0], usedKeys[1]);
    expect(usedKeys[2], isNot(usedKeys[0]));
  });

  test('FACTURA_SIN_RETENCION se explica en palabras del agente', () async {
    await container.read(withholdingProvider('doc-1').future);
    issueAnswers([
      const Error(
        ValidationFailure(message: 'x', code: 'FACTURA_SIN_RETENCION'),
      ),
    ]);

    final result = await issue();

    expect(
      (result as SignFailed).message,
      withholdingBlockedMessage(WithholdingStatus.awaitingInvoice),
    );
  });

  group('withholdingBatch', () {
    test('cruza los estados con los recibidos', () async {
      statesAre([
        withholdingState('doc-1', WithholdingStatus.pending),
        withholdingState('doc-2', WithholdingStatus.issued),
      ]);
      when(
        () => documents.documents(
          direction: DocumentDirection.received,
          type: any(named: 'type'),
        ),
      ).thenAnswer(
        (_) async => Success([fiscalDoc(id: 'doc-1'), fiscalDoc(id: 'doc-2')]),
      );

      final pending = await container.read(withholdingBatchProvider.future);

      expect(pending!.map((p) => p.document.id), ['doc-1']);
    });

    test('si no es agente devuelve null', () async {
      when(() => withholdings.documentStates()).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'x', code: notWithholdingAgentCode),
        ),
      );
      when(
        () => documents.documents(
          direction: any(named: 'direction'),
          type: any(named: 'type'),
        ),
      ).thenAnswer((_) async => const Success([]));

      expect(await container.read(withholdingBatchProvider.future), isNull);
    });
  });
}
