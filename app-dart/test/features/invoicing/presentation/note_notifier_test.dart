import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/note_notifier.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_runtime_environment.dart';
import '../../../support/fake_signing_key_service.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
);

const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';

const _reason = 'Se cobró la tarifa vieja';

const _items = [
  ContingencyItem(
    description: 'Descuento',
    quantity: 1,
    priceCents: 5000,
    vat: VatRate.general,
  ),
];

void main() {
  late _MockRepository repository;
  late ProviderContainer container;
  late FiscalDocument invoice;
  late FakeSigningKeyService keys;
  late FakeRuntimeEnvironment runtime;
  var hasDevice = false;
  String? deviceKey = _deviceKey;

  setUpAll(() {
    registerFallbackValue(NoteKind.credit);
    registerFallbackValue(const ConversionAuthorization.key('x'));
    registerFallbackValue(DocumentDirection.issued);
  });

  setUp(() {
    repository = _MockRepository();
    keys = FakeSigningKeyService();
    runtime = FakeRuntimeEnvironment();
    hasDevice = false;
    deviceKey = _deviceKey;
    invoice = fullDoc(
      id: 'inv-1',
      issuerTaxId: 'J-00000001-1',
      receiverTaxId: 'J-40345678-9',
    );
    when(
      () => repository.document('inv-1'),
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
          actions: {},
        ),
      ),
    );
    container = ProviderContainer(
      overrides: [
        // Por omision sin certificado del telefono: se firma con la clave.
        hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
        signingKeyServiceProvider.overrideWithValue(keys),
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(
          FakeEnvironmentPrompter(),
        ),
        deviceSigningKeyProvider.overrideWith((ref) async => deviceKey),
        biometricServiceProvider.overrideWithValue(CountingBiometrics()),
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(_account),
      ],
    );
    addTearDown(container.dispose);
    container.listen(noteProvider('inv-1'), (_, _) {});
  });

  void issueAnswers(List<Result<FiscalDocument>> results) {
    final queue = [...results];
    when(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => queue.removeAt(0));
  }

  List<String> usedKeys() => verify(
    () => repository.issueNote(
      invoiceId: any(named: 'invoiceId'),
      kind: any(named: 'kind'),
      reason: any(named: 'reason'),
      adjustmentType: any(named: 'adjustmentType'),
      items: any(named: 'items'),
      authorization: any(named: 'authorization'),
      pricesIncludeVat: any(named: 'pricesIncludeVat'),
      idempotencyKey: captureAny(named: 'idempotencyKey'),
    ),
  ).captured.cast<String>();

  Future<SignResult> issue({
    String reason = _reason,
    NoteAdjustmentType? type = NoteAdjustmentType.priceError,
    NoteKind kind = NoteKind.credit,
    List<ContingencyItem>? items,
    String key = 'Clave-123',
  }) => container
      .read(noteProvider('inv-1').notifier)
      .issue(
        kind: kind,
        reason: reason,
        adjustmentType: type,
        items: items ?? _items,
        key: key,
      );

  Failure wrongKey() => const ValidationFailure(
    message: 'PIN incorrecto.',
    code: 'PIN_INVALIDO',
    cause: SigningErrorDetail(attemptsLeft: 2),
  );

  test('with the phone certificate the note is signed with the device key '
      'over its intent, never with the key', () async {
    hasDevice = true;
    issueAnswers([Success(fullDoc(id: 'nc-1'))]);

    final result = await issue(key: '');

    expect(result, isA<SignDone>());
    final captured = verify(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: captureAny(named: 'authorization'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
        idempotencyKey: captureAny(named: 'idempotencyKey'),
      ),
    ).captured;
    expect(
      captured[0],
      ConversionAuthorization.device(
        base64Encode(FakeSigningKeyService.fakeSignature),
      ),
    );
    final intent = noteSigningIntent(
      kind: NoteKind.credit,
      invoiceId: 'inv-1',
      reason: _reason,
      adjustmentType: NoteAdjustmentType.priceError,
      items: _items,
      idempotencyKey: captured[1] as String,
    );
    expect(intent, contains('\ntipoAjuste=ERROR_PRECIO\nmotivo=$_reason\n'));
    expect(keys.signed.single, Uint8List.fromList(utf8.encode(intent)));
    expect(keys.signedAliases.single, _deviceKey);
    expect(keys.prompts.single.title, 'Firmar la nota de crédito');
  });

  test('with a blocked environment the note is not sent and the state '
      'shows the stopped message', () async {
    hasDevice = true;
    runtime.signals = {EnvironmentSignal.hooking};
    issueAnswers([Success(fullDoc(id: 'nc-1'))]);

    final result = await issue(key: '');

    expect(result, isA<SignFailed>());
    expect((result as SignFailed).message, environmentStoppedMessage);
    expect(keys.signed, isEmpty);
    verifyNever(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  test('with the phone certificate but no key here nothing is sent', () async {
    hasDevice = true;
    deviceKey = null;
    issueAnswers([Success(fullDoc(id: 'nc-1'))]);

    final result = await issue(key: '');

    expect(result, isA<SignFailed>());
    expect((result as SignFailed).message, missingDeviceKeyMessage);
    verifyNever(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: any(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  test('build loads the invoice, the credit and the certificate', () async {
    final data = await container.read(noteProvider('inv-1').future);

    expect(data.ownInvoice, isTrue);
    expect(data.certificateActive, isTrue);
    expect(data.creditedCents, 0);
    expect(data.availableCents, invoice.totals.total);
  });

  test('the same idempotency key is reused after SignWrongKey', () async {
    await container.read(noteProvider('inv-1').future);
    issueAnswers([Error(wrongKey()), Error(wrongKey())]);

    final first = await issue();
    final second = await issue();

    expect(first, isA<SignWrongKey>());
    expect((first as SignWrongKey).attemptsLeft, 2);
    expect(second, isA<SignWrongKey>());
    final keys = usedKeys();
    expect(keys, hasLength(2));
    expect(keys[0], keys[1]);
  });

  test('notes are allowed with the server certificate active and the '
      'device one in process', () async {
    when(() => repository.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.inProcess,
          serverCertificateStatus: CertificateStatus.active,
          deviceCertificateStatus: CertificateStatus.inProcess,
          actions: {},
        ),
      ),
    );
    container.invalidate(noteProvider('inv-1'));

    final data = await container.read(noteProvider('inv-1').future);

    expect(data.certificateActive, isTrue);
  });

  test('without the server state the effective one decides', () async {
    when(() => repository.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.inProcess,
          actions: {},
        ),
      ),
    );
    // El modulo se comparte por unos segundos: sin descartarlo, la nota
    // veria el que ya se leyo.
    container.read(invoicingModuleCacheProvider).invalidate();
    container.invalidate(noteProvider('inv-1'));

    final data = await container.read(noteProvider('inv-1').future);

    expect(data.certificateActive, isFalse);
  });

  test('a plain retry after an ambiguous failure reuses the key and an '
      'edit renews it', () async {
    await container.read(noteProvider('inv-1').future);
    issueAnswers([
      const Error(NetworkFailure()),
      const Error(NetworkFailure()),
      const Error(NetworkFailure()),
    ]);

    await issue();
    await issue();
    await issue(reason: 'Otro motivo');

    final keys = usedKeys();
    expect(keys, hasLength(3));
    expect(keys[0], keys[1]);
    expect(keys[2], isNot(keys[0]));
  });

  test('editing the items renews the key', () async {
    await container.read(noteProvider('inv-1').future);
    issueAnswers([
      const Error(NetworkFailure()),
      const Error(NetworkFailure()),
    ]);

    await issue();
    await issue(
      items: const [
        ContingencyItem(
          description: 'Descuento',
          quantity: 2,
          priceCents: 5000,
          vat: VatRate.general,
        ),
      ],
    );

    final keys = usedKeys();
    expect(keys[0], isNot(keys[1]));
  });

  test('changing the adjustment type renews the key', () async {
    await container.read(noteProvider('inv-1').future);
    issueAnswers([
      const Error(NetworkFailure()),
      const Error(NetworkFailure()),
    ]);

    await issue();
    await issue(type: NoteAdjustmentType.returned);

    final keys = usedKeys();
    expect(keys[0], isNot(keys[1]));
  });

  test('the credit note sends its adjustment type, the debit none', () async {
    await container.read(noteProvider('inv-1').future);
    final note = fullDoc(id: 'nota-1', type: FiscalDocumentType.creditNote);
    issueAnswers([Success(note), Success(note)]);

    await issue(type: NoteAdjustmentType.returned);
    await issue(
      kind: NoteKind.debit,
      type: null,
      reason: NoteKind.debit.reasons.first,
    );

    final types = verify(
      () => repository.issueNote(
        invoiceId: any(named: 'invoiceId'),
        kind: any(named: 'kind'),
        reason: any(named: 'reason'),
        adjustmentType: captureAny(named: 'adjustmentType'),
        items: any(named: 'items'),
        authorization: any(named: 'authorization'),
        pricesIncludeVat: any(named: 'pricesIncludeVat'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).captured;
    expect(types, [NoteAdjustmentType.returned, null]);
  });

  test('a new idempotency key is used after SignDone', () async {
    await container.read(noteProvider('inv-1').future);
    final note = fullDoc(id: 'nota-1', type: FiscalDocumentType.creditNote);
    issueAnswers([Success(note), Success(note)]);

    final first = await issue();
    await issue();

    expect(first, isA<SignDone>());
    final keys = usedKeys();
    expect(keys, hasLength(2));
    expect(keys[0], isNot(keys[1]));
  });

  test('PIN_BLOQUEADO becomes SignLocked with the lock time', () async {
    await container.read(noteProvider('inv-1').future);
    final until = DateTime.utc(2026, 11, 18, 15, 45);
    issueAnswers([
      Error(
        ValidationFailure(
          message: 'Firma bloqueada.',
          code: 'PIN_BLOQUEADO',
          cause: SigningErrorDetail(lockedUntil: until),
        ),
      ),
    ]);

    final result = await issue();

    expect(result, isA<SignLocked>());
    expect((result as SignLocked).until, until);
  });

  test('any other failure becomes SignFailed with its message', () async {
    await container.read(noteProvider('inv-1').future);
    issueAnswers([
      const Error(
        ValidationFailure(message: 'Excede el saldo.', code: 'X'),
      ),
    ]);

    final result = await issue();

    expect(result, isA<SignFailed>());
    expect((result as SignFailed).message, 'Excede el saldo.');
  });
}
