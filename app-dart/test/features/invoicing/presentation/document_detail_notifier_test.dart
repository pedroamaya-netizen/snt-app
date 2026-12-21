import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/document_detail_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../withholding_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _identity = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'COMERCIALIZADORA HORIZONTE, C.A.',
  personhood: Personhood.legal,
);

void main() {
  late _MockRepository repository;
  late MockWithholdingRepository withholdings;

  /// Una factura que emitio la cuenta activa (`J-00000001-1`).
  FiscalDocument issuedDoc({
    String id = 'doc-1',
    FiscalDocumentType type = FiscalDocumentType.invoice,
    String issuedAt = '2026-10-28T10:00:00-04:00',
  }) => fullDoc(
    id: id,
    type: type,
    issuedAt: issuedAt,
    issuerTaxId: 'J-00000001-1',
    receiverTaxId: 'J-40345678-9',
  );

  ProviderContainer containerFor({
    TaxpayerIdentity? identity = _identity,
    bool hasDevice = false,
    FakeSigningKeyService? keys,
    String? deviceKey = 'seniat_invoicing_J000000011_0123456789abcdef_k1',
    CountingBiometrics? biometrics,
    GuideInvoiceLinker? linker,
  }) {
    final container = ProviderContainer(
      overrides: [
        if (linker != null)
          guideInvoiceLinkerProvider.overrideWithValue(linker),
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        withholdingRepositoryProvider.overrideWithValue(withholdings),
        sessionTaxpayerProvider.overrideWithValue(identity),
        hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
        deviceSigningKeyProvider.overrideWith((ref) async => deviceKey),
        biometricServiceProvider.overrideWithValue(
          biometrics ?? CountingBiometrics(ok: false),
        ),
        signingKeyServiceProvider.overrideWithValue(
          keys ?? FakeSigningKeyService(),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  void documentIs(FiscalDocument doc) => when(
    () => repository.document(doc.id),
  ).thenAnswer((_) async => Success(doc));

  setUpAll(() => registerFallbackValue(WithholdingRole.issued));

  setUp(() {
    repository = _MockRepository();
    withholdings = withholdingRepositoryWith(
      states: [withholdingState('doc-1', WithholdingStatus.pending)],
    );
  });

  group('DocumentDetailNotifier', () {
    test('a document issued by the active RIF is not received', () async {
      documentIs(issuedDoc());

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.received, isFalse);
      expect(detail.accountName, 'COMERCIALIZADORA HORIZONTE, C.A.');
    });

    test('a document issued by another RIF is received', () async {
      documentIs(fullDoc());

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.received, isTrue);
      expect(detail.withholding, WithholdingStatus.pending);
    });

    test(
      'received detection ignores dashes and case in the issuer RIF',
      () async {
        documentIs(issuedDoc().copyIssuer('j00000001-1'));

        final detail = await containerFor().read(
          documentDetailProvider('doc-1').future,
        );

        expect(detail.received, isFalse);
      },
    );

    test('a withholding failure leaves it null and still loads', () async {
      documentIs(fullDoc());
      when(withholdings.documentStates).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.withholding, isNull);
      expect(detail.document.id, 'doc-1');
    });

    test('a proforma does not ask for the withholding', () async {
      documentIs(issuedDoc(type: FiscalDocumentType.proforma));

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.withholding, isNull);
      verifyNever(withholdings.documentStates);
      verifyNever(() => withholdings.vouchers(any()));
    });

    test('a received note carries its state and voucher', () async {
      documentIs(fullDoc(type: FiscalDocumentType.creditNote));
      when(withholdings.documentStates).thenAnswer(
        (_) async => Success([
          withholdingState(
            'doc-1',
            WithholdingStatus.issued,
            voucherId: 'v-1',
            voucherNumber: '20261200000002',
          ),
        ]),
      );

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.withholding, WithholdingStatus.issued);
      expect(detail.withholdingVoucherId, 'v-1');
      expect(detail.withholdingVoucherNumber, '20261200000002');
    });

    test('an issued document finds the voucher its client issued', () async {
      documentIs(issuedDoc());
      withholdings = withholdingRepositoryWith(
        received: [
          sampleWithholdingVoucher(id: 'v-9', number: '20261200000009'),
          sampleWithholdingVoucher(id: 'v-8', documentId: 'other'),
        ],
      );

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.withholding, WithholdingStatus.issued);
      expect(detail.withholdingVoucherId, 'v-9');
      expect(detail.withholdingVoucherNumber, '20261200000009');
      verifyNever(withholdings.documentStates);
    });

    test('an issued document without a voucher has no notice', () async {
      documentIs(issuedDoc());

      final detail = await containerFor().read(
        documentDetailProvider('doc-1').future,
      );

      expect(detail.withholding, isNull);
      expect(detail.withholdingVoucherNumber, isNull);
    });

    test('a document failure is an error of the screen', () async {
      when(() => repository.document(any())).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      await expectLater(
        containerFor().read(documentDetailProvider('doc-1').future),
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );
    });

    test('a 404 says the document was not found', () async {
      when(() => repository.document(any())).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(
            message: 'No existe el documento x.',
            code: 'NO_ENCONTRADO',
          ),
        ),
      );

      await expectLater(
        containerFor().read(documentDetailProvider('doc-1').future),
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure.message,
            'message',
            'No encontramos ese documento.',
          ),
        ),
      );
    });

    group('convert', () {
      const fingerprint = 'HUELLA|2026-11-18|J000000011|100,00';

      FiscalDocument proforma({String? fp = fingerprint}) => fullDoc(
        id: 'prof-1',
        type: FiscalDocumentType.proforma,
        issuerTaxId: 'J-00000001-1',
        fingerprint: fp,
      );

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

      setUpAll(() {
        registerFallbackValue(const ConversionAuthorization.key(''));
      });

      test('with a device certificate signs the loaded fingerprint and '
          'converts with the base64 signature', () async {
        documentIs(proforma());
        convertAnswers([Success(fullDoc(id: 'inv-1'))]);
        final keys = FakeSigningKeyService();
        final container = containerFor(hasDevice: true, keys: keys);
        await container.read(documentDetailProvider('prof-1').future);

        final result = await container
            .read(documentDetailProvider('prof-1').notifier)
            .convert('');

        expect(result, isA<SignDone>());
        expect(
          keys.signed.single,
          Uint8List.fromList(utf8.encode(fingerprint)),
        );
        verify(
          () => repository.convertProforma(
            'prof-1',
            authorization: ConversionAuthorization.device(
              base64Encode(FakeSigningKeyService.fakeSignature),
            ),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        ).called(1);
      });

      test('the core requires the phone and this phone has no key: the new '
          'message and nothing is sent', () async {
        documentIs(proforma());
        final keys = FakeSigningKeyService();
        final container = containerFor(
          hasDevice: true,
          keys: keys,
          deviceKey: null,
        );
        await container.read(documentDetailProvider('prof-1').future);

        final result = await container
            .read(documentDetailProvider('prof-1').notifier)
            .convert('Clave-123');

        expect((result as SignFailed).message, missingDeviceKeyMessage);
        expect(keys.signed, isEmpty);
        verifyNever(
          () => repository.convertProforma(
            any(),
            authorization: any(named: 'authorization'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        );
      });

      test(
        'in device mode confirmBiometrics does not ask local_auth',
        () async {
          documentIs(proforma());
          final biometrics = CountingBiometrics();
          final container = containerFor(
            hasDevice: true,
            biometrics: biometrics,
          );
          await container.read(documentDetailProvider('prof-1').future);

          final problem = await container
              .read(documentDetailProvider('prof-1').notifier)
              .confirmBiometrics();

          expect(problem, isNull);
          expect(biometrics.prompts, 0);
        },
      );

      group('a proforma that cites a dispatch guide (14/12)', () {
        FiscalDocument citing(FiscalDocument d) => FiscalDocument(
          id: d.id,
          type: d.type,
          typeLabel: d.typeLabel,
          number: d.number,
          status: d.status,
          issuedAt: d.issuedAt,
          issuer: d.issuer,
          receiver: d.receiver,
          lines: d.lines,
          pricesIncludeVat: d.pricesIncludeVat,
          totals: d.totals,
          fingerprint: d.fingerprint,
          dispatchGuide: DispatchDocumentRef(
            id: 'guide-1',
            number: '000001',
            issuedAt: d.issuedAt,
          ),
        );

        test('registers the new invoice in the guide', () async {
          documentIs(citing(proforma()));
          convertAnswers([Success(fullDoc(id: 'inv-1'))]);
          final links = <(String, String)>[];
          final container = containerFor(
            linker: ({required guideId, required invoiceId}) async {
              links.add((guideId, invoiceId));
              return true;
            },
          );
          await container.read(documentDetailProvider('prof-1').future);

          final result = await container
              .read(documentDetailProvider('prof-1').notifier)
              .convert('Clave-123');

          expect(result, isA<SignDone>());
          expect(links, [('guide-1', 'inv-1')]);
        });

        test('a failed link does not change the result', () async {
          documentIs(citing(proforma()));
          convertAnswers([Success(fullDoc(id: 'inv-1'))]);
          final container = containerFor(
            linker: ({required guideId, required invoiceId}) async => false,
          );
          await container.read(documentDetailProvider('prof-1').future);

          final result = await container
              .read(documentDetailProvider('prof-1').notifier)
              .convert('Clave-123');

          expect((result as SignDone).document.id, 'inv-1');
        });

        test('without a guide nothing is linked', () async {
          documentIs(proforma());
          convertAnswers([Success(fullDoc(id: 'inv-1'))]);
          var calls = 0;
          final container = containerFor(
            linker: ({required guideId, required invoiceId}) async {
              calls++;
              return true;
            },
          );
          await container.read(documentDetailProvider('prof-1').future);

          await container
              .read(documentDetailProvider('prof-1').notifier)
              .convert('Clave-123');

          expect(calls, 0);
        });
      });

      test('in key mode confirmBiometrics asks local_auth', () async {
        documentIs(proforma());
        final biometrics = CountingBiometrics();
        final container = containerFor(biometrics: biometrics);
        await container.read(documentDetailProvider('prof-1').future);

        await container
            .read(documentDetailProvider('prof-1').notifier)
            .confirmBiometrics();

        expect(biometrics.prompts, 1);
      });

      // QA 2026-12-07: un bloqueo por intentos no es «inténtalo de nuevo».
      test('in key mode a lockout explains how to unlock', () async {
        documentIs(proforma());
        final container = containerFor(
          biometrics: CountingBiometrics(
            result: const BiometricLockedOut(untilDeviceUnlock: true),
          ),
        );
        await container.read(documentDetailProvider('prof-1').future);

        final problem = await container
            .read(documentDetailProvider('prof-1').notifier)
            .confirmBiometrics();

        expect(problem, BiometricAuthResult.lockedUntilUnlockMessage);
      });

      test('in key mode a cancel keeps the generic retry text', () async {
        documentIs(proforma());
        final container = containerFor(
          biometrics: CountingBiometrics(ok: false),
        );
        await container.read(documentDetailProvider('prof-1').future);

        final problem = await container
            .read(documentDetailProvider('prof-1').notifier)
            .confirmBiometrics();

        expect(
          problem,
          'No pudimos confirmar tu biometría. Inténtalo de nuevo.',
        );
      });

      group('PROFORMA_YA_CONVERTIDA', () {
        const alreadyConverted = Error<FiscalDocument>(
          ValidationFailure(
            message: 'La proforma ya fue convertida.',
            code: 'PROFORMA_YA_CONVERTIDA',
          ),
        );

        Future<SignResult> convertAfterRace({String? invoiceId}) async {
          documentIs(proforma());
          convertAnswers([alreadyConverted]);
          final container = containerFor(hasDevice: true);
          await container.read(documentDetailProvider('prof-1').future);
          // Entre cargar y firmar, la proforma se convirtio.
          documentIs(
            fullDoc(
              id: 'prof-1',
              type: FiscalDocumentType.proforma,
              status: FiscalDocumentStatus.proformaConverted,
              issuerTaxId: 'J-00000001-1',
              invoiceId: invoiceId,
            ),
          );
          documentIs(fullDoc(id: 'inv-1'));
          return container
              .read(documentDetailProvider('prof-1').notifier)
              .convert('');
        }

        test('recovers the invoice instead of showing an error', () async {
          final result = await convertAfterRace(invoiceId: 'inv-1');

          expect((result as SignDone).document.id, 'inv-1');
        });

        test('without the invoice id it keeps the core message', () async {
          final result = await convertAfterRace();

          expect(
            (result as SignFailed).message,
            'La proforma ya fue convertida.',
          );
        });
      });

      test('PROFORMA_VENCIDA shows the core message', () async {
        documentIs(proforma());
        convertAnswers([
          const Error(
            ValidationFailure(
              message: 'La proforma venció.',
              code: 'PROFORMA_VENCIDA',
            ),
          ),
        ]);
        final container = containerFor(hasDevice: true);
        await container.read(documentDetailProvider('prof-1').future);

        final result = await container
            .read(documentDetailProvider('prof-1').notifier)
            .convert('');

        expect((result as SignFailed).message, 'La proforma venció.');
      });

      test('a retry after a failure reuses the idempotency key', () async {
        documentIs(proforma());
        convertAnswers([
          const Error(
            ValidationFailure(
              message: 'La firma del teléfono no es válida.',
              code: 'FIRMA_DISPOSITIVO_INVALIDA',
            ),
          ),
          Success(fullDoc(id: 'inv-1')),
        ]);
        final container = containerFor(hasDevice: true);
        await container.read(documentDetailProvider('prof-1').future);
        final notifier = container.read(
          documentDetailProvider('prof-1').notifier,
        );

        final first = await notifier.convert('');
        final second = await notifier.convert('');

        expect((first as SignFailed).message, contains('no es válida'));
        expect(second, isA<SignDone>());
        final idem = verify(
          () => repository.convertProforma(
            'prof-1',
            authorization: any(named: 'authorization'),
            idempotencyKey: captureAny(named: 'idempotencyKey'),
          ),
        ).captured;
        expect(idem[0], idem[1]);
      });

      test(
        'NOT_AUTHENTICATED asks to confirm again and converts nothing',
        () async {
          documentIs(proforma());
          final keys = FakeSigningKeyService(
            failure: const DeviceKeyFailure(
              reason: DeviceKeyFailureReason.notAuthenticated,
              code: 'NOT_AUTHENTICATED',
            ),
          );
          final container = containerFor(hasDevice: true, keys: keys);
          await container.read(documentDetailProvider('prof-1').future);

          final result = await container
              .read(documentDetailProvider('prof-1').notifier)
              .convert('');

          expect(
            (result as SignFailed).message,
            'Vuelve a confirmar con tu huella o tu rostro.',
          );
          verifyNever(
            () => repository.convertProforma(
              any(),
              authorization: any(named: 'authorization'),
              idempotencyKey: any(named: 'idempotencyKey'),
            ),
          );
        },
      );

      test('a proforma without fingerprint is a SignFailed', () async {
        documentIs(proforma(fp: null));
        final keys = FakeSigningKeyService();
        final container = containerFor(hasDevice: true, keys: keys);
        await container.read(documentDetailProvider('prof-1').future);

        final result = await container
            .read(documentDetailProvider('prof-1').notifier)
            .convert('');

        expect((result as SignFailed).message, missingFingerprintMessage);
        expect(keys.signed, isEmpty);
      });

      test('without a device certificate it converts with the key', () async {
        documentIs(proforma());
        convertAnswers([Success(fullDoc(id: 'inv-1'))]);
        final keys = FakeSigningKeyService();
        final container = containerFor(keys: keys);
        await container.read(documentDetailProvider('prof-1').future);

        await container
            .read(documentDetailProvider('prof-1').notifier)
            .convert('Clave-123');

        expect(keys.signed, isEmpty);
        verify(
          () => repository.convertProforma(
            'prof-1',
            authorization: const ConversionAuthorization.key('Clave-123'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        ).called(1);
      });
    });

    test('without an identity the RIF cannot be resolved', () async {
      await expectLater(
        containerFor(identity: null).read(
          documentDetailProvider('doc-1').future,
        ),
        throwsA(
          isA<FailureException>().having(
            (e) => e.failure.message,
            'message',
            contains('No pudimos identificar tu RIF'),
          ),
        ),
      );
    });
  });
}

extension on FiscalDocument {
  /// El mismo documento con otro RIF de emisor.
  FiscalDocument copyIssuer(String taxId) => fullDoc(
    id: id,
    issuerTaxId: taxId,
    receiverTaxId: receiver.taxId,
  );
}
