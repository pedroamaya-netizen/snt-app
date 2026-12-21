import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/note_notifier.dart';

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

const _data = NoteQrData(
  kind: NoteKind.credit,
  invoiceId: _invoiceId,
  reason: 'Error en el precio (facturé de más)',
  adjustmentType: NoteAdjustmentType.priceError,
  key: _qrKey,
  totalCents: 23200000,
  lines: [NoteQrLine(line: 1, cents: 20000000)],
);

void main() {
  late _MockRepository repository;
  late ProviderContainer container;
  late FiscalDocument invoice;
  late FakeSigningKeyService keys;
  late NoteQrItemsOk review;
  var deviceBuilds = 0;

  setUpAll(() {
    registerFallbackValue(NoteKind.credit);
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(DocumentDirection.issued);
  });

  setUp(() {
    repository = _MockRepository();
    keys = FakeSigningKeyService();
    deviceBuilds = 0;
    invoice = fullDoc(
      id: _invoiceId,
      issuerTaxId: 'J-00000001-1',
      receiverTaxId: 'J-40345678-9',
    );
    review = noteItemsFromQr(invoice, _data) as NoteQrItemsOk;
    when(
      () => repository.document(_invoiceId),
    ).thenAnswer((_) async => Success(invoice));
    when(
      () => repository.documents(
        direction: any(named: 'direction'),
        type: any(named: 'type'),
      ),
    ).thenAnswer((_) async => const Success([]));
    when(() => repository.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.active,
          deviceCertificateStatus: CertificateStatus.active,
          actions: {},
        ),
      ),
    );
    container = ProviderContainer(
      overrides: [
        hasDeviceCertificateProvider.overrideWith((ref) async {
          deviceBuilds++;
          return true;
        }),
        signingKeyServiceProvider.overrideWithValue(keys),
        deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
        biometricServiceProvider.overrideWithValue(CountingBiometrics()),
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
    container.listen(noteProvider(_invoiceId), (_, _) {});
  });

  FiscalDocument note({
    String reference = _invoiceId,
    FiscalDocumentType type = FiscalDocumentType.creditNote,
    int? total,
  }) {
    final base = fullDoc(
      id: 'nc-1',
      type: type,
      number: '000012',
    );
    return FiscalDocument(
      id: base.id,
      type: base.type,
      typeLabel: base.typeLabel,
      number: base.number,
      controlNumber: base.controlNumber,
      status: base.status,
      issuedAt: base.issuedAt,
      place: base.place,
      issuer: base.issuer,
      receiver: base.receiver,
      lines: base.lines,
      pricesIncludeVat: false,
      paymentForm: base.paymentForm,
      paymentCondition: base.paymentCondition,
      bcvRate: base.bcvRate,
      reference: FiscalDocumentReference(
        id: reference,
        type: FiscalDocumentType.invoice,
        number: '000086',
        controlNumber: '00000086',
        issuedAt: base.issuedAt,
        totalCents: 23200000,
      ),
      totals: total == null
          ? base.totals
          : FiscalDocumentTotals(
              generalBase: total,
              reducedBase: 0,
              exempt: 0,
              generalVat: 0,
              reducedVat: 0,
              totalVat: 0,
              subtotal: total,
              total: total,
              igtf: 0,
              totalToPay: total,
            ),
    );
  }

  void answers(List<Result<FiscalDocument>> results) {
    final queue = [...results];
    when(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
      ),
    ).thenAnswer((_) async => queue.removeAt(0));
  }

  List<dynamic> sent() => verify(
    () => repository.issueNote(
      invoiceId: captureAny(named: 'invoiceId'),
      kind: any(named: 'kind'),
      reason: any(named: 'reason'),
      adjustmentType: captureAny(named: 'adjustmentType'),
      items: any(named: 'items'),
      authorization: captureAny(named: 'authorization'),
      idempotencyKey: captureAny(named: 'idempotencyKey'),
      pricesIncludeVat: captureAny(named: 'pricesIncludeVat'),
    ),
  ).captured;

  Future<SignResult> issue() => container
      .read(noteProvider(_invoiceId).notifier)
      .issueFromQr(data: _data, review: review);

  Failure core(String code, String message) =>
      ValidationFailure(message: message, code: code);

  test('signs with the phone key over the intent that carries the QR key '
      'and posts with that same key', () async {
    answers([Success(note())]);

    final result = await issue();

    expect(result, isA<SignDone>());
    final captured = sent();
    expect(captured[0], _invoiceId);
    expect(
      captured[1],
      ConversionAuthorization.device(
        base64Encode(FakeSigningKeyService.fakeSignature),
      ),
    );
    expect(captured[2], _qrKey);
    expect(captured[3], isFalse);
    // La credito del QR manda el tipo deducido del motivo heredado.
    expect(captured[4], NoteAdjustmentType.priceError);
    final intent = noteSigningIntent(
      kind: NoteKind.credit,
      invoiceId: _invoiceId,
      reason: _data.reason,
      adjustmentType: NoteAdjustmentType.priceError,
      items: review.items,
      idempotencyKey: _qrKey,
    );
    expect(keys.signed.single, Uint8List.fromList(utf8.encode(intent)));
    expect(keys.signedAliases.single, _deviceKey);
    expect(keys.prompts.single.title, 'Firmar la nota de crédito');
  });

  test('the key is never sent, not even when the account has no phone '
      'certificate', () async {
    container = ProviderContainer(
      overrides: [
        hasDeviceCertificateProvider.overrideWith((ref) async => false),
        signingKeyServiceProvider.overrideWithValue(keys),
        deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
        biometricServiceProvider.overrideWithValue(CountingBiometrics()),
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
    answers([Success(note())]);

    final result = await container
        .read(noteProvider(_invoiceId).notifier)
        .issueFromQr(data: _data, review: review);

    expect(result, isA<SignFailed>());
    verifyNever(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
      ),
    );
  });

  test('a retry after an ambiguous failure reuses the QR key, and so does '
      'a retry after success', () async {
    answers([
      const Error(NetworkFailure()),
      Success(note()),
      Success(note()),
    ]);

    final first = await issue();
    final second = await issue();
    final third = await issue();

    expect(first, isA<SignFailed>());
    expect(second, isA<SignDone>());
    expect(third, isA<SignDone>());
    final used = sent();
    expect(used[2], _qrKey);
    expect(used[7], _qrKey);
    expect(used[12], _qrKey);
  });

  test('the core errors are shown with their message', () async {
    answers([
      Error(core('REVOCACION_EN_CURSO', 'Hay una revocación en curso.')),
      Error(core('MOTIVO_INVALIDO', 'El motivo no es válido.')),
      Error(core('NOTA_CREDITO_EXCEDE_SALDO', 'La nota excede el saldo.')),
    ]);

    final messages = [
      for (var i = 0; i < 3; i++) ((await issue()) as SignFailed).message,
    ];

    expect(messages, [
      'Hay una revocación en curso.',
      'El motivo no es válido.',
      'La nota excede el saldo.',
    ]);
  });

  test('a 404 on the invoice fails the load with NotFoundFailure', () async {
    when(() => repository.document(_invoiceId)).thenAnswer(
      (_) async => const Error(NotFoundFailure(message: 'No existe.')),
    );
    container.invalidate(noteProvider(_invoiceId));

    await expectLater(
      container.read(noteProvider(_invoiceId).future),
      throwsA(
        isA<FailureException>().having(
          (e) => e.failure,
          'failure',
          isA<NotFoundFailure>(),
        ),
      ),
    );
  });

  test('the load carries the phone certificate status', () async {
    final data = await container.read(noteProvider(_invoiceId).future);

    expect(data.deviceCertificateStatus, CertificateStatus.active);
    expect(data.ownInvoice, isTrue);
  });

  test('a note of another invoice is not taken as issued', () async {
    answers([Success(note(reference: 'otra-factura'))]);

    final result = await issue();

    expect(result, isA<SignFailed>());
    expect((result as SignFailed).message, noteQrIssuedMismatchMessage);
  });

  test('a note of another type or total is not taken as issued', () async {
    answers([
      Success(note(type: FiscalDocumentType.debitNote)),
      Success(note(total: 100)),
    ]);

    expect(await issue(), isA<SignFailed>());
    expect(await issue(), isA<SignFailed>());
  });

  test('FIRMA_DISPOSITIVO_REQUERIDA invalidates the phone-key mode', () async {
    answers([
      Error(core('FIRMA_DISPOSITIVO_REQUERIDA', 'Falta la firma.')),
    ]);
    await container.read(hasDeviceCertificateProvider.future);
    expect(deviceBuilds, 1);

    final result = await issue();
    await container.read(hasDeviceCertificateProvider.future);

    expect((result as SignFailed).message, 'Falta la firma.');
    expect(deviceBuilds, 2);
  });

  test('the phone key mode asks for no extra biometrics before signing', () {
    final notifier = container.read(noteProvider(_invoiceId).notifier);
    expect(notifier.confirmBiometrics(NoteKind.credit), completion(isNull));
  });
}
