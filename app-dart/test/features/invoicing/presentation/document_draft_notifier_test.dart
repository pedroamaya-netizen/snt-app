import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/document_draft_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
);

const _issuer = FiscalParty(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
  address: 'AV. URDANETA, CARACAS',
);

const _request = ProformaRequest(
  issuer: _issuer,
  receiver: FiscalParty(taxId: 'J403456789', name: 'CLIENTE C.A.'),
  place: 'Caracas',
  items: [
    ContingencyItem(
      description: 'Consultoría',
      quantity: 1,
      priceCents: 10000,
      vat: VatRate.general,
    ),
  ],
  form: PaymentForm.bolivares,
  condition: PaymentCondition.cash,
);

void main() {
  late _MockRepository repository;
  late ProviderContainer container;
  late FakeSigningKeyService keys;
  late CountingBiometrics biometrics;
  var hasDevice = false;
  var modeReads = 0;
  Exception? modeError;
  String? deviceKey = _deviceKey;

  setUp(() {
    repository = _MockRepository();
    keys = FakeSigningKeyService();
    biometrics = CountingBiometrics();
    hasDevice = false;
    modeReads = 0;
    modeError = null;
    deviceKey = _deviceKey;
    when(() => repository.exchangeRates()).thenAnswer(
      (_) async => const Success(<ExchangeRate>[]),
    );
    when(() => repository.exchangeRate()).thenAnswer(
      (_) async => Success(
        ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 20)),
      ),
    );
    when(() => repository.module()).thenAnswer(
      (_) async => const Success(
        InvoicingModule(
          taxId: 'J000000011',
          certificateStatus: CertificateStatus.active,
          actions: {},
        ),
      ),
    );
    when(
      () => repository.taxpayer('J000000011'),
    ).thenAnswer((_) async => const Success(_issuer));
    when(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => Success(
        fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma),
      ),
    );
    container = ProviderContainer(
      overrides: [
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(_account),
        signingKeyServiceProvider.overrideWithValue(keys),
        hasDeviceCertificateProvider.overrideWith((ref) async {
          modeReads++;
          if (modeError case final error?) throw error;
          return hasDevice;
        }),
        deviceSigningKeyProvider.overrideWith((ref) async => deviceKey),
        biometricServiceProvider.overrideWithValue(biometrics),
      ],
    );
    addTearDown(container.dispose);
    container.listen(documentDraftProvider(false), (_, _) {});
  });

  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key(''));
    registerFallbackValue(_request);
  });

  void convertAnswers(List<Result<FiscalDocument>> results) {
    final queue = [...results];
    when(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => queue.removeAt(0));
  }

  Future<SignResult> sign(String key) async {
    await container.read(documentDraftProvider(false).future);
    return container
        .read(documentDraftProvider(false).notifier)
        .signInvoice(_request, key);
  }

  test('build loads the certificate state and the issuer', () async {
    final data = await container.read(documentDraftProvider(false).future);

    expect(data.certificateActive, isTrue);
    expect(data.issuer.address, 'AV. URDANETA, CARACAS');
    expect(data.issuer.vatCondition, isNull);
  });

  test(
    'the issuer takes condicionIva from the module for the preview',
    () async {
      when(() => repository.module()).thenAnswer(
        (_) async => const Success(
          InvoicingModule(
            taxId: 'J000000011',
            certificateStatus: CertificateStatus.active,
            actions: {},
            vatCondition: IssuerVatCondition.formal,
          ),
        ),
      );
      // El setUp ya cargo el asistente con el modulo ordinario.
      container.read(invoicingModuleCacheProvider).invalidate();
      container.invalidate(documentDraftProvider(false));

      final data = await container.read(documentDraftProvider(false).future);

      expect(data.issuer.vatCondition, IssuerVatCondition.formal);
      expect(data.issuer.name, _issuer.name);
      expect(data.issuer.address, _issuer.address);
    },
  );

  test('signing creates the proforma once and converts it', () async {
    convertAnswers([Success(fullDoc(id: 'inv-1'))]);

    final result = await sign('Clave-123');

    expect(result, isA<SignDone>());
    expect((result as SignDone).document.id, 'inv-1');
    verify(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(1);
    verify(
      () => repository.convertProforma(
        'prof-1',
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(1);
  });

  test('a retry after a wrong key converts the same proforma with the same '
      'key', () async {
    convertAnswers([
      const Error(
        ValidationFailure(
          message: 'PIN incorrecto.',
          code: 'PIN_INVALIDO',
          cause: SigningErrorDetail(attemptsLeft: 2),
        ),
      ),
      Success(fullDoc(id: 'inv-1')),
    ]);

    final first = await sign('mala');
    final second = await sign('Clave-123');

    expect(first, isA<SignWrongKey>());
    expect((first as SignWrongKey).attemptsLeft, 2);
    expect(second, isA<SignDone>());
    verify(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(1);
    final keys = verify(
      () => repository.convertProforma(
        'prof-1',
        authorization: any(named: 'authorization'),
        idempotencyKey: captureAny(named: 'idempotencyKey'),
      ),
    ).captured;
    expect(keys, hasLength(2));
    expect(keys[0], keys[1]);
  });

  test('after SignDone the next invoice creates a new proforma', () async {
    convertAnswers([
      Success(fullDoc(id: 'inv-1')),
      Success(fullDoc(id: 'inv-2')),
    ]);

    await sign('Clave-123');
    await sign('Clave-123');

    verify(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(2);
  });

  test('a locked key is reported with the lock time', () async {
    convertAnswers([
      Error(
        ValidationFailure(
          message: 'Firma bloqueada.',
          code: 'PIN_BLOQUEADO',
          cause: SigningErrorDetail(lockedUntil: DateTime.utc(2026, 11, 18)),
        ),
      ),
    ]);

    final result = await sign('Clave-123');

    expect(result, isA<SignLocked>());
    expect((result as SignLocked).until, DateTime.utc(2026, 11, 18));
  });

  test(
    'build loads the BCV rate; without one foreign is not allowed',
    () async {
      final data = await container.read(documentDraftProvider(false).future);
      expect(data.exchangeRate?.rate, 650);
      expect(data.canChargeForeign, isTrue);

      when(
        () => repository.exchangeRate(),
      ).thenAnswer((_) async => const Success(null));
      container.invalidate(documentDraftProvider(false));
      final without = await container.read(documentDraftProvider(false).future);

      expect(without.exchangeRate, isNull);
      expect(without.canChargeForeign, isFalse);
    },
  );

  test('TASA_BCV_DESACTUALIZADA reloads the rate for the next try', () async {
    await container.read(documentDraftProvider(false).future);
    when(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => const Error(
        ValidationFailure(
          message: 'La tasa BCV vigente es 918.7662 Bs. por dólar.',
          code: 'TASA_BCV_DESACTUALIZADA',
        ),
      ),
    );
    when(() => repository.exchangeRate()).thenAnswer(
      (_) async => Success(
        ExchangeRate(rate: 918.7662, valueDate: DateTime(2026, 11, 20)),
      ),
    );

    final result = await container
        .read(documentDraftProvider(false).notifier)
        .saveProforma(_request);

    expect(result, isA<Error<FiscalDocument>>());
    final data = container.read(documentDraftProvider(false)).value!;
    expect(data.exchangeRate?.rate, 918.7662);
  });

  test('build loads the reference rates; a failure leaves only USD', () async {
    final eur = ExchangeRate(
      currency: 'EUR',
      rate: 700,
      valueDate: DateTime(2026, 11, 20),
    );
    when(
      () => repository.exchangeRates(),
    ).thenAnswer((_) async => Success([eur]));
    container.invalidate(documentDraftProvider(false));
    final data = await container.read(documentDraftProvider(false).future);
    expect(
      [for (final r in data.referenceChoices) r.currency],
      [
        'USD',
        'EUR',
      ],
    );

    when(
      () => repository.exchangeRates(),
    ).thenAnswer((_) async => const Error(ServerFailure(statusCode: 500)));
    container.invalidate(documentDraftProvider(false));
    final without = await container.read(documentDraftProvider(false).future);
    expect(without.referenceRates, isNull);
    expect([for (final r in without.referenceChoices) r.currency], ['USD']);
  });

  test('TASA_REFERENCIA_NO_DISPONIBLE reloads the reference rates', () async {
    final eur = ExchangeRate(
      currency: 'EUR',
      rate: 700,
      valueDate: DateTime(2026, 11, 20),
    );
    when(
      () => repository.exchangeRates(),
    ).thenAnswer((_) async => Success([eur]));
    container.invalidate(documentDraftProvider(false));
    await container.read(documentDraftProvider(false).future);
    when(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => const Error(
        ValidationFailure(
          message: 'Sin tasa de EUR.',
          code: 'TASA_REFERENCIA_NO_DISPONIBLE',
        ),
      ),
    );
    when(
      () => repository.exchangeRates(),
    ).thenAnswer((_) async => const Success(<ExchangeRate>[]));

    await container
        .read(documentDraftProvider(false).notifier)
        .saveProforma(_request);

    final data = container.read(documentDraftProvider(false)).value!;
    expect(data.referenceRates, isEmpty);
  });

  test('a failure creating the proforma is a SignFailed', () async {
    when(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => const Error(
        ValidationFailure(
          message: 'Tu domicilio fiscal no está registrado.',
          code: 'DOMICILIO_EMISOR_REQUERIDO',
        ),
      ),
    );

    final result = await sign('Clave-123');

    expect(result, isA<SignFailed>());
    verifyNever(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  group('with a device certificate', () {
    const fingerprint = 'HUELLA|2026-11-18|J000000011|100,00';
    final expectedSignature = base64Encode(FakeSigningKeyService.fakeSignature);

    setUp(() {
      hasDevice = true;
      when(
        () => repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => Success(
          fullDoc(
            id: 'prof-1',
            type: FiscalDocumentType.proforma,
            fingerprint: fingerprint,
          ),
        ),
      );
    });

    test('signs the fingerprint bytes and converts with the base64 '
        'signature, never the key', () async {
      convertAnswers([Success(fullDoc(id: 'inv-1'))]);

      final result = await sign('');

      expect(result, isA<SignDone>());
      expect(keys.signed, hasLength(1));
      expect(keys.signed.single, Uint8List.fromList(utf8.encode(fingerprint)));
      expect(keys.signedAliases.single, _deviceKey);
      expect(keys.prompts.single.title, 'Firmar la factura');
      verify(
        () => repository.convertProforma(
          'prof-1',
          authorization: ConversionAuthorization.device(expectedSignature),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });

    test('a retry re-signs the same proforma and reuses the conversion '
        'key', () async {
      convertAnswers([
        const Error(
          ValidationFailure(
            message: 'La firma del teléfono no es válida.',
            code: 'FIRMA_DISPOSITIVO_INVALIDA',
          ),
        ),
        Success(fullDoc(id: 'inv-1')),
      ]);

      final first = await sign('');
      final second = await sign('');

      expect(first, isA<SignFailed>());
      expect(
        (first as SignFailed).message,
        'La firma del teléfono no es válida.',
      );
      expect(second, isA<SignDone>());
      verify(
        () => repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      expect(keys.signed, hasLength(2));
      expect(keys.signed[1], keys.signed[0]);
      final idem = verify(
        () => repository.convertProforma(
          'prof-1',
          authorization: any(named: 'authorization'),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      expect(idem, hasLength(2));
      expect(idem[0], idem[1]);
    });

    test('a key that needs a new biometric confirmation asks for it and '
        'the retry reuses the proforma', () async {
      keys.failure = const DeviceKeyFailure(
        reason: DeviceKeyFailureReason.notAuthenticated,
        code: 'NOT_AUTHENTICATED',
      );
      biometrics.ok = false;
      convertAnswers([Success(fullDoc(id: 'inv-1'))]);

      final first = await sign('');
      expect(biometrics.prompts, 1, reason: 'Android 8: local_auth');
      keys.failure = null;
      final second = await sign('');

      expect(first, isA<SignFailed>());
      expect(
        (first as SignFailed).message,
        'Vuelve a confirmar con tu huella o tu rostro.',
      );
      expect(second, isA<SignDone>());
      verify(
        () => repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      verify(
        () => repository.convertProforma(
          'prof-1',
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });

    test(
      'another key failure is a SignFailed and nothing is converted',
      () async {
        keys.failure = unsupportedKeyFailure;

        final result = await sign('');

        expect(result, isA<SignFailed>());
        verifyNever(
          () => repository.convertProforma(
            any(),
            authorization: any(named: 'authorization'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        );
      },
    );

    test('the core requires the phone but this phone has no key: the new '
        'message, nothing signed and no key sent', () async {
      deviceKey = null;
      convertAnswers([Success(fullDoc(id: 'inv-1'))]);

      final result = await sign('Clave-123');

      expect((result as SignFailed).message, missingDeviceKeyMessage);
      expect(
        missingDeviceKeyMessage,
        'Este teléfono no tiene la llave del certificado. Revócalo en '
        'Certificado de facturación y solicítalo de nuevo desde este teléfono.',
      );
      expect(keys.signed, isEmpty);
      verifyNever(
        () => repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });

    for (final reason in [
      DeviceKeyFailureReason.invalidated,
      DeviceKeyFailureReason.notFound,
    ]) {
      test('a $reason key shows the lost-key message and never falls back '
          'to the key', () async {
        keys.signFailures.add(DeviceKeyFailure(reason: reason));
        convertAnswers([Success(fullDoc(id: 'inv-1'))]);

        final result = await sign('Clave-123');

        expect((result as SignFailed).message, lostDeviceKeyMessage);
        expect(lostDeviceKeyMessage, startsWith('Este teléfono ya no tiene'));
        verifyNever(
          () => repository.convertProforma(
            any(),
            authorization: any(named: 'authorization'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        );
      });
    }

    test('confirmBiometrics does not ask local_auth: the native prompt '
        'covers it', () async {
      await container.read(documentDraftProvider(false).future);

      final problem = await container
          .read(documentDraftProvider(false).notifier)
          .confirmBiometrics();

      expect(problem, isNull);
      expect(biometrics.prompts, 0);
    });

    test('FIRMA_DISPOSITIVO_REQUERIDA shows the core detail and re-reads '
        'the mode', () async {
      convertAnswers([
        const Error(
          ValidationFailure(
            message: 'Confirme la factura en la app.',
            code: 'FIRMA_DISPOSITIVO_REQUERIDA',
          ),
        ),
      ]);

      final result = await sign('');
      final before = modeReads;
      await container.read(hasDeviceCertificateProvider.future);

      expect((result as SignFailed).message, 'Confirme la factura en la app.');
      expect(modeReads, before + 1);
    });

    test('a proforma without fingerprint is a SignFailed', () async {
      when(
        () => repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => Success(
          fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma),
        ),
      );

      final result = await sign('');

      expect(result, isA<SignFailed>());
      expect((result as SignFailed).message, missingFingerprintMessage);
      expect(keys.signed, isEmpty);
      verifyNever(
        () => repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });
  });

  test('in key mode confirmBiometrics asks local_auth', () async {
    await container.read(documentDraftProvider(false).future);

    await container
        .read(documentDraftProvider(false).notifier)
        .confirmBiometrics();

    expect(biometrics.prompts, 1);
  });

  test('if it is unknown whether the core requires the phone, nothing is '
      'sent (no key either)', () async {
    modeError = const FailureException(NetworkFailure());

    final result = await sign('Clave-123');

    expect((result as SignFailed).message, deviceModeUnknownMessage);
    expect(modeReads, 2, reason: 'descarta el fallo y pregunta otra vez');
    verifyNever(
      () => repository.convertProforma(
        any(),
        authorization: any(named: 'authorization'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  test('without a device certificate the key flow never touches the phone '
      'key', () async {
    convertAnswers([Success(fullDoc(id: 'inv-1'))]);

    final result = await sign('Clave-123');

    expect(result, isA<SignDone>());
    expect(keys.signed, isEmpty);
    verify(
      () => repository.convertProforma(
        'prof-1',
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(1);
  });

  group('ambiguous conversion', () {
    final edited = ProformaRequest(
      issuer: _request.issuer,
      receiver: _request.receiver,
      place: _request.place,
      items: const [
        ContingencyItem(
          description: 'Consultoría',
          quantity: 2,
          priceCents: 10000,
          vat: VatRate.general,
        ),
      ],
      form: _request.form,
      condition: _request.condition,
    );

    Future<SignResult> signRequest(ProformaRequest request) async {
      await container.read(documentDraftProvider(false).future);
      return container
          .read(documentDraftProvider(false).notifier)
          .signInvoice(request, 'Clave-123');
    }

    void createdCount(int times) => verify(
      () => repository.createProforma(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).called(times);

    void convertedProforma() {
      when(() => repository.document('prof-1')).thenAnswer(
        (_) async => Success(
          fullDoc(
            id: 'prof-1',
            type: FiscalDocumentType.proforma,
            status: FiscalDocumentStatus.proformaConverted,
            invoiceId: 'inv-7',
          ),
        ),
      );
      when(
        () => repository.document('inv-7'),
      ).thenAnswer((_) async => Success(fullDoc(id: 'inv-7')));
    }

    test('a timed out conversion that the core did issue is recovered, '
        'never issued twice', () async {
      convertAnswers([const Error(NetworkFailure())]);
      convertedProforma();

      final first = await sign('Clave-123');
      final second = await sign('Clave-123');

      expect(first, isA<SignFailed>());
      expect(second, isA<SignDone>());
      expect((second as SignDone).document.id, 'inv-7');
      createdCount(1);
      verify(
        () => repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });

    test('an ambiguous failure whose proforma is not converted retries '
        'the same proforma with the same key', () async {
      convertAnswers([
        const Error(ServerFailure(statusCode: 504)),
        Success(fullDoc(id: 'inv-1')),
      ]);
      when(() => repository.document('prof-1')).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );

      await sign('Clave-123');
      final second = await sign('Clave-123');

      expect(second, isA<SignDone>());
      createdCount(1);
      final keys = verify(
        () => repository.convertProforma(
          'prof-1',
          authorization: any(named: 'authorization'),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      expect(keys, hasLength(2));
      expect(keys[0], keys[1]);
    });

    test('an edit after an ambiguous failure checks the proforma first and '
        'recovers the invoice', () async {
      convertAnswers([const Error(NetworkFailure())]);
      convertedProforma();

      await signRequest(_request);
      final second = await signRequest(edited);

      expect(second, isA<SignDone>());
      createdCount(1);
    });

    test('when the proforma cannot be checked nothing is issued', () async {
      convertAnswers([const Error(NetworkFailure())]);
      when(
        () => repository.document('prof-1'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      await sign('Clave-123');
      final second = await sign('Clave-123');

      expect(second, isA<SignFailed>());
      createdCount(1);
      verify(
        () => repository.convertProforma(
          any(),
          authorization: any(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });

    test('a definite business error then an edit creates a new proforma '
        'with a new key', () async {
      convertAnswers([
        const Error(
          ValidationFailure(message: 'Vencida.', code: 'PROFORMA_VENCIDA'),
        ),
        Success(fullDoc(id: 'inv-1')),
      ]);

      await signRequest(_request);
      final second = await signRequest(edited);

      expect(second, isA<SignDone>());
      final keys = verify(
        () => repository.createProforma(
          any(),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      expect(keys, hasLength(2));
      expect(keys[0], isNot(keys[1]));
      verifyNever(() => repository.document(any()));
    });

    test('an unchanged request after a definite error reuses the '
        'proforma', () async {
      convertAnswers([
        const Error(
          ValidationFailure(message: 'Vencida.', code: 'PROFORMA_VENCIDA'),
        ),
        Success(fullDoc(id: 'inv-1')),
      ]);

      await signRequest(_request);
      await signRequest(_request);

      createdCount(1);
    });
  });

  test('looking up the own RIF is refused', () async {
    await container.read(documentDraftProvider(false).future);
    final notifier = container.read(documentDraftProvider(false).notifier);

    final result = await notifier.lookupClient('j-00000001-1');

    expect(result, isA<Error<FiscalParty>>());
    expect(
      (result as Error<FiscalParty>).failure.message,
      'Es tu propio RIF. No puedes facturarte a ti mismo.',
    );
    // Solo la llamada de build: el emisor.
    verify(() => repository.taxpayer('J000000011')).called(1);
  });
}

const _deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1';
