import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/fiscal_documents_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../../../support/fixtures.dart';

class _MockDio extends Mock implements Dio {}

Response<T> _ok<T>(T data, String path) => Response<T>(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
);

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _problem(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(statusCode: status, requestOptions: options, data: body),
  );
  return exception.copyWith(error: failureFrom(exception));
}

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Error(:final failure) => failure,
  Success() => fail('se esperaba un fallo'),
};

T _valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => fail('se esperaba exito: $failure'),
};

void main() {
  late _MockDio dio;
  late FiscalDocumentsRepositoryImpl repository;

  setUp(() {
    dio = _MockDio();
    repository = FiscalDocumentsRepositoryImpl(dio);
  });

  Map<String, dynamic> invoice() => Map<String, dynamic>.from(
    fixture('invoicing/document_invoice.json') as Map,
  );

  group('FiscalDocumentsRepositoryImpl', () {
    test('module calls /api/invoicing/module without any RIF', () async {
      const path = '/api/invoicing/module';
      when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => _ok(
          Map<String, dynamic>.from(
            fixture('invoicing/module_active.json') as Map,
          ),
          path,
        ),
      );

      final result = await repository.module();

      expect(_valueOf(result).certificateSerial, 'FE-2026-9C41D7E2');
      verify(() => dio.get<Map<String, dynamic>>(path)).called(1);
    });

    group('exchangeRate', () {
      const path = '/api/invoicing/exchange-rate';

      test('maps the rate the core publishes', () async {
        when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
          (_) async => _ok({
            'moneda': 'USD',
            'tasa': 918.7662,
            'fechaValor': '2026-11-20',
            'fuente': 'dolarapi',
            'consultadaEn': '2026-11-23T10:05:00-04:00',
          }, path),
        );

        final rate = _valueOf(await repository.exchangeRate())!;

        expect(rate.rate, 918.7662);
        expect(rate.valueDateText, '20/11/2026');
        expect(rate.source, 'dolarapi');
      });

      test('no rate published today is a success without rate', () async {
        when(() => dio.get<Map<String, dynamic>>(path)).thenThrow(
          _problem(422, {
            'status': 422,
            'detail': 'Hoy no hay tasa BCV publicada.',
            'codigo': 'TASA_BCV_NO_DISPONIBLE',
          }),
        );

        expect(_valueOf(await repository.exchangeRate()), isNull);
      });

      test('any other failure stays a failure', () async {
        when(
          () => dio.get<Map<String, dynamic>>(path),
        ).thenThrow(_problem(500, null));

        expect(await repository.exchangeRate(), isA<Error<ExchangeRate?>>());
      });
    });

    group('exchangeRates (11/12)', () {
      const path = '/api/invoicing/exchange-rates';

      test('maps every rate with its currency and name', () async {
        when(() => dio.get<List<dynamic>>(path)).thenAnswer(
          (_) async => _ok<List<dynamic>>([
            {
              'moneda': 'USD',
              'nombre': 'Dólar estadounidense',
              'tasa': 939.3233,
              'fechaValor': '2026-12-11',
              'fuente': 'bcv',
            },
            {
              'moneda': 'EUR',
              'nombre': 'Euro',
              'tasa': 1014.0371,
              'fechaValor': '2026-12-11',
              'fuente': 'bcv',
            },
          ], path),
        );

        final rates = _valueOf(await repository.exchangeRates());

        expect([for (final r in rates) r.currency], ['USD', 'EUR']);
        expect(rates[1].name, 'Euro');
        expect(rates[1].rate, 1014.0371);
        expect(rates[1].valueDateText, '11/12/2026');
      });

      test('an empty list is a success', () async {
        when(
          () => dio.get<List<dynamic>>(path),
        ).thenAnswer((_) async => _ok<List<dynamic>>([], path));

        expect(_valueOf(await repository.exchangeRates()), isEmpty);
      });

      test('a failure stays a failure', () async {
        when(
          () => dio.get<List<dynamic>>(path),
        ).thenThrow(_problem(500, null));

        expect(
          await repository.exchangeRates(),
          isA<Error<List<ExchangeRate>>>(),
        );
      });
    });

    test('certificate calls /api/invoicing/certificate without RIF', () async {
      const path = '/api/invoicing/certificate';
      when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => _ok({
          'rif': 'V123456789',
          'estado': 'ACTIVO',
          'titular': 'JUAN PEREZ',
        }, path),
      );

      final result = await repository.certificate();

      expect(_valueOf(result).holderName, 'JUAN PEREZ');
      verify(() => dio.get<Map<String, dynamic>>(path)).called(1);
    });

    test('syncCertificate posts /api/invoicing/certificate/sync', () async {
      const path = '/api/invoicing/certificate/sync';
      when(() => dio.post<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => _ok({'rif': 'V123456789', 'estado': 'EN_TRAMITE'}, path),
      );

      final result = await repository.syncCertificate();

      expect(_valueOf(result).status, CertificateEnrollmentStatus.inProcess);
      verify(() => dio.post<Map<String, dynamic>>(path)).called(1);
    });

    test('documents issued sends rol EMITIDOS and tipo', () async {
      when(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _ok(
          fixture('invoicing/documents_issued.json') as List<dynamic>,
          '/api/invoicing/documents',
        ),
      );

      final result = await repository.documents(
        direction: DocumentDirection.issued,
        type: FiscalDocumentType.invoice,
      );

      expect(_valueOf(result), hasLength(6));
      verify(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: {'rol': 'EMITIDOS', 'tipo': 'FACTURA'},
        ),
      ).called(1);
    });

    test('documents received sends rol RECIBIDOS without tipo', () async {
      when(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _ok(
          fixture('invoicing/documents_received.json') as List<dynamic>,
          '/api/invoicing/documents',
        ),
      );

      final result = await repository.documents(
        direction: DocumentDirection.received,
      );

      expect(_valueOf(result), hasLength(2));
      verify(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: {'rol': 'RECIBIDOS'},
        ),
      ).called(1);
    });

    test('documents drops items with an unknown tipo', () async {
      final list = List<Map<String, dynamic>>.from(
        (fixture('invoicing/documents_issued.json') as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
      list[1]['tipo'] = 'RECIBO_X';
      when(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _ok<List<dynamic>>(list, '/api/invoicing/documents'),
      );

      final result = await repository.documents(
        direction: DocumentDirection.issued,
      );

      expect(_valueOf(result), hasLength(5));
    });

    test('document returns the mapped entity', () async {
      const id = '4cb08de2-0a74-4db2-b5e8-73e1812d9734';
      when(
        () => dio.get<Map<String, dynamic>>('/api/invoicing/documents/$id'),
      ).thenAnswer((_) async => _ok(invoice(), '/api/invoicing/documents/$id'));

      final doc = _valueOf(await repository.document(id));

      expect(doc.number, '000040');
      expect(doc.totals.total, 14194000);
    });

    test(
      'taxpayer calls billing-parties with the RIF without dashes',
      () async {
        const path = '/api/taxpayers/billing-parties/J304567891';
        when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
          (_) async => _ok({
            'taxpayerId': 'abc',
            'rif': 'J304567891',
            'personhood': {'code': 'J', 'description': 'Juridica'},
            'namePrefix': null,
            'name': 'COMERCIAL LOS ANDES C.A.',
            'fiscalAddress': {'line': 'AV. LAS AMERICAS, MERIDA'},
            'phone': '02745559215',
            'email': 'facturacion@example.test',
          }, path),
        );

        final party = _valueOf(await repository.taxpayer('J-30456789-1'));

        expect(party.taxId, 'J304567891');
        expect(party.name, 'COMERCIAL LOS ANDES C.A.');
        expect(party.address, 'AV. LAS AMERICAS, MERIDA');
        expect(party.phone, '02745559215');
        verify(() => dio.get<Map<String, dynamic>>(path)).called(1);
      },
    );

    test('taxpayer composes the name with namePrefix when it comes', () async {
      const path = '/api/taxpayers/billing-parties/V123456789';
      when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => _ok({
          'rif': 'V123456789',
          'namePrefix': 'FIRMA PERSONAL',
          'name': 'JUAN PEREZ',
          'fiscalAddress': null,
        }, path),
      );

      final party = _valueOf(await repository.taxpayer('V123456789'));

      expect(party.name, 'FIRMA PERSONAL JUAN PEREZ');
      expect(party.address, isNull);
    });

    test('documentAcknowledgement calls the acknowledgement path', () async {
      const id = '4cb08de2-0a74-4db2-b5e8-73e1812d9734';
      const path = '/api/invoicing/documents/$id/acknowledgement';
      when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => _ok({'id': 'AC-1', 'estado': 'ACEPTADO'}, path),
      );

      final ack = _valueOf(await repository.documentAcknowledgement(id));

      expect(ack['estado'], 'ACEPTADO');
      verify(() => dio.get<Map<String, dynamic>>(path)).called(1);
    });

    test('invalid RIF fails without calling the server', () async {
      final result = await repository.taxpayer('J123');

      expect(_failureOf(result), isA<ValidationFailure>());
      expect(_failureOf(result).message, 'El RIF no tiene un formato válido.');
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });

    test('invalid document id fails without calling the server', () async {
      final result = await repository.document('a/b');

      expect(_failureOf(result).message, 'El documento no es válido.');
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });

    test(
      'core 404 becomes NotFoundFailure with the core detail and codigo',
      () async {
        when(() => dio.get<Map<String, dynamic>>(any())).thenThrow(
          _problem(404, fixture('invoicing/error_not_found.json')),
        );

        final failure = _failureOf(await repository.taxpayer('J000000011'));

        expect(failure, isA<NotFoundFailure>());
        expect(
          failure.message,
          'No encontramos un contribuyente con el RIF J000000011.',
        );
        expect(failure.code, 'NO_ENCONTRADO');
      },
    );

    test(
      'core 422 becomes ValidationFailure with codigo RIF_INVALIDO',
      () async {
        when(() => dio.get<Map<String, dynamic>>(any())).thenThrow(
          _problem(422, fixture('invoicing/error_invalid_rif.json')),
        );

        final failure = _failureOf(await repository.taxpayer('J000000011'));

        expect(failure, isA<ValidationFailure>());
        expect(failure.code, 'RIF_INVALIDO');
      },
    );

    test('malformed body becomes UnknownFailure', () async {
      final list = List<Map<String, dynamic>>.from(
        (fixture('invoicing/documents_issued.json') as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
      list[0].remove('id');
      when(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/documents',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _ok<List<dynamic>>(list, '/api/invoicing/documents'),
      );

      final result = await repository.documents(
        direction: DocumentDirection.issued,
      );

      expect(_failureOf(result), isA<UnknownFailure>());
    });

    group('documentXml', () {
      const id = '4cb08de2-0a74-4db2-b5e8-73e1812d9734';
      const path = '/api/invoicing/documents/$id/xml';

      test('asks for a plain body and returns the XML as is', () async {
        const xml = '<?xml version="1.0"?><Factura>ñ</Factura>';
        when(
          () => dio.get<String>(path, options: any(named: 'options')),
        ).thenAnswer((_) async => _ok(xml, path));

        final result = await repository.documentXml(id);

        expect(_valueOf(result), xml);
        final options =
            verify(
                  () => dio.get<String>(
                    path,
                    options: captureAny(named: 'options'),
                  ),
                ).captured.single
                as Options;
        expect(options.responseType, ResponseType.plain);
      });

      test('an invalid id never reaches the server', () async {
        final result = await repository.documentXml('a/b');

        expect(_failureOf(result).message, 'El documento no es válido.');
        verifyNever(
          () => dio.get<String>(any(), options: any(named: 'options')),
        );
      });

      test('a 404 becomes NotFoundFailure', () async {
        when(
          () => dio.get<String>(path, options: any(named: 'options')),
        ).thenThrow(_problem(404, null));

        expect(
          _failureOf(await repository.documentXml(id)),
          isA<NotFoundFailure>(),
        );
      });
    });

    group('issueNote', () {
      const id = '4cb08de2-0a74-4db2-b5e8-73e1812d9734';
      const items = [
        ContingencyItem(
          description: 'Descuento — factura Nº 000040',
          quantity: 2,
          priceCents: 5000,
          vat: VatRate.general,
        ),
      ];

      Future<Result<FiscalDocument>> issue(NoteKind kind, {String i = id}) =>
          repository.issueNote(
            invoiceId: i,
            kind: kind,
            reason: kind == NoteKind.credit
                ? 'Se cobró la tarifa vieja'
                : kind.reasons.first,
            adjustmentType: kind == NoteKind.credit
                ? NoteAdjustmentType.priceError
                : null,
            items: items,
            authorization: const ConversionAuthorization.key('Clave-123'),
            idempotencyKey: 'idem-1',
          );

      void answers(String path) => when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok(invoice(), path));

      void fails(String path, Object error) => when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(error);

      test('issueNote posts the credit note to the gateway', () async {
        const path = '/api/invoicing/invoices/$id/credit-notes';
        answers(path);

        final result = await issue(NoteKind.credit);

        expect(_valueOf(result).id, id);
        final captured = verify(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: captureAny(named: 'data'),
            options: captureAny(named: 'options'),
          ),
        ).captured;
        expect(captured[0], {
          'tipoAjuste': 'ERROR_PRECIO',
          'motivo': 'Se cobró la tarifa vieja',
          'items': [
            {
              'descripcion': 'Descuento — factura Nº 000040',
              'cantidad': 2,
              'precio': 50.0,
              'alicuota': 'G',
            },
          ],
          'preciosIncluyenIva': false,
          'pin': 'Clave-123',
        });
        expect(
          (captured[1] as Options).headers,
          containsPair('Idempotency-Key', 'idem-1'),
        );
      });

      test(
        'a note signed by the phone sends firmaDispositivo, no pin',
        () async {
          const path = '/api/invoicing/invoices/$id/credit-notes';
          answers(path);

          await repository.issueNote(
            invoiceId: id,
            kind: NoteKind.credit,
            reason: 'Devolvió la camisa',
            adjustmentType: NoteAdjustmentType.returned,
            items: items,
            authorization: const ConversionAuthorization.device('ZmlybWE='),
            idempotencyKey: 'idem-1',
          );

          final body =
              verify(
                    () => dio.post<Map<String, dynamic>>(
                      path,
                      data: captureAny(named: 'data'),
                      options: any(named: 'options'),
                    ),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(body['firmaDispositivo'], 'ZmlybWE=');
          expect(body['tipoAjuste'], 'DEVOLUCION');
          expect(body, isNot(contains('pin')));
        },
      );

      test('issueNote uses debit-notes for a debit note', () async {
        const path = '/api/invoicing/invoices/$id/debit-notes';
        answers(path);

        await issue(NoteKind.debit);

        final body =
            verify(
                  () => dio.post<Map<String, dynamic>>(
                    path,
                    data: captureAny(named: 'data'),
                    options: any(named: 'options'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        // La de debito no lleva tipo de ajuste: el core la rechazaria.
        expect(body, isNot(contains('tipoAjuste')));
        expect(body['motivo'], NoteKind.debit.reasons.first);
      });

      test('issueNote maps PIN_INVALIDO with the attempts left', () async {
        fails(
          '/api/invoicing/invoices/$id/credit-notes',
          _problem(422, {
            'detail': 'PIN incorrecto.',
            'codigo': 'PIN_INVALIDO',
            'intentosRestantes': 3,
          }),
        );

        final failure = _failureOf(await issue(NoteKind.credit));

        expect(failure.code, 'PIN_INVALIDO');
        expect(failure.message, 'PIN incorrecto.');
        expect(signingErrorDetail(failure.cause)?.attemptsLeft, 3);
      });

      test('issueNote maps PIN_BLOQUEADO with the lock time', () async {
        fails(
          '/api/invoicing/invoices/$id/credit-notes',
          _problem(423, {
            'detail': 'Firma bloqueada.',
            'codigo': 'PIN_BLOQUEADO',
            'bloqueadoHasta': '2026-11-18T15:45:00Z',
          }),
        );

        final failure = _failureOf(await issue(NoteKind.credit));

        expect(failure.code, 'PIN_BLOQUEADO');
        expect(
          signingErrorDetail(failure.cause)?.lockedUntil,
          DateTime.utc(2026, 11, 18, 15, 45),
        );
      });

      test('issueNote rejects an invalid invoice id without calling the '
          'server', () async {
        final result = await issue(NoteKind.credit, i: 'a/b');

        expect(_failureOf(result), isA<ValidationFailure>());
        verifyNever(
          () => dio.post<Map<String, dynamic>>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        );
      });
    });

    group('proformas', () {
      const id = '4cb08de2-0a74-4db2-b5e8-73e1812d9734';
      const issuer = FiscalParty(
        taxId: 'J000000011',
        name: 'COMERCIALIZADORA HORIZONTE, C.A.',
        address: 'AV. URDANETA, CARACAS',
        email: 'emisor@example.test',
      );
      const receiver = FiscalParty(
        taxId: 'J-40345678-9',
        name: 'EDITORIAL CARABOBO C.A.',
        address: 'CALLE 5, VALENCIA',
      );
      const items = [
        ContingencyItem(
          description: 'Consultoría',
          quantity: 2,
          priceCents: 150050,
          vat: VatRate.general,
        ),
      ];

      ProformaRequest request({
        PaymentCondition condition = PaymentCondition.cash,
        int? creditDays,
        ExchangeRate? reference,
      }) => ProformaRequest(
        issuer: issuer,
        receiver: receiver,
        place: 'Caracas',
        items: items,
        form: PaymentForm.bolivares,
        condition: condition,
        creditDays: creditDays,
        validityDays: 15,
        bcvRate: 650,
        reference: reference,
      );

      Future<Result<FiscalDocument>> create(ProformaRequest r) =>
          repository.createProforma(r, idempotencyKey: 'idem-1');

      void answers(String path) => when(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok(invoice(), path));

      Future<List<dynamic>> postedTo(String path) async => verify(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;

      test('createProforma posts the draft to the gateway', () async {
        const path = '/api/invoicing/proformas';
        answers(path);

        final result = await create(request());

        expect(_valueOf(result).id, isNotEmpty);
        final captured = await postedTo(path);
        expect(captured[0], {
          'emisor': {
            'nombre': 'COMERCIALIZADORA HORIZONTE, C.A.',
            'domicilio': 'AV. URDANETA, CARACAS',
            'correo': 'emisor@example.test',
          },
          'receptor': {
            'rif': 'J403456789',
            'nombre': 'EDITORIAL CARABOBO C.A.',
            // 08/12: el domicilio viaja solo del cliente persona juridica.
            'domicilio': 'CALLE 5, VALENCIA',
            'especial': false,
          },
          'lugarEmision': 'Caracas',
          'items': [
            {
              'descripcion': 'Consultoría',
              'cantidad': 2,
              'precio': 1500.5,
              'alicuota': 'G',
            },
          ],
          'preciosIncluyenIva': false,
          'formaPago': 'BOLIVARES',
          'condicionPago': 'CONTADO',
          'tasaBcv': 650,
          'vigenciaDias': 15,
        });
        expect((captured[0] as Map)['emisor'], isNot(contains('rif')));
        expect(
          (captured[1] as Options).headers,
          containsPair('Idempotency-Key', 'idem-1'),
        );
      });

      test('createProforma sends the reference currency (11/12)', () async {
        const path = '/api/invoicing/proformas';
        answers(path);

        await create(
          request(
            reference: ExchangeRate(
              currency: 'EUR',
              rate: 1014.0371,
              valueDate: DateTime(2026, 12, 11),
            ),
          ),
        );
        await create(request());

        final calls = await postedTo(path);
        final withReference = calls[0] as Map;
        expect(withReference['monedaReferencia'], 'EUR');
        expect(withReference['tasaReferencia'], 1014.0371);
        // La tasa del dolar no cambia.
        expect(withReference['tasaBcv'], 650);
        expect(calls[2] as Map, isNot(contains('monedaReferencia')));
      });

      test('TASA_REFERENCIA_NO_DISPONIBLE reads the app message', () async {
        const path = '/api/invoicing/proformas';
        when(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          _problem(422, {
            'status': 422,
            'detail': 'No hay tasa vigente de EUR.',
            'codigo': 'TASA_REFERENCIA_NO_DISPONIBLE',
          }),
        );

        final failure = _failureOf(await create(request()));

        expect(failure.code, 'TASA_REFERENCIA_NO_DISPONIBLE');
        expect(failure.message, contains('Moneda de referencia'));
      });

      test('createProforma sends diasCredito only on credit', () async {
        const path = '/api/invoicing/proformas';
        answers(path);

        await create(
          request(condition: PaymentCondition.credit, creditDays: 45),
        );
        await create(request(creditDays: 45));

        final calls = await postedTo(path);
        final credit = calls[0] as Map;
        final cash = calls[2] as Map;
        expect(credit['condicionPago'], 'CREDITO');
        expect(credit['diasCredito'], 45);
        expect(cash['condicionPago'], 'CONTADO');
        expect(cash, isNot(contains('diasCredito')));
      });

      test('convertProforma posts the key with an idempotency key', () async {
        const path = '/api/invoicing/proformas/$id/conversion';
        answers(path);

        final result = await repository.convertProforma(
          id,
          authorization: const ConversionAuthorization.key('Clave-123'),
          idempotencyKey: 'idem-2',
        );

        expect(_valueOf(result).id, isNotEmpty);
        final captured = await postedTo(path);
        expect(captured[0], {'pin': 'Clave-123'});
        expect(
          (captured[1] as Options).headers,
          containsPair('Idempotency-Key', 'idem-2'),
        );
      });

      test(
        'convertProforma maps PIN_INVALIDO with the attempts left',
        () async {
          when(
            () => dio.post<Map<String, dynamic>>(
              any(),
              data: any(named: 'data'),
              options: any(named: 'options'),
            ),
          ).thenThrow(
            _problem(422, {
              'detail': 'PIN incorrecto.',
              'codigo': 'PIN_INVALIDO',
              'intentosRestantes': 2,
            }),
          );

          final failure = _failureOf(
            await repository.convertProforma(
              id,
              authorization: const ConversionAuthorization.key('mala'),
              idempotencyKey: 'idem-2',
            ),
          );

          expect(failure.code, 'PIN_INVALIDO');
          expect(signingErrorDetail(failure.cause)?.attemptsLeft, 2);
        },
      );

      test(
        'convertProforma posts firmaDispositivo and never the pin for a '
        'device authorization',
        () async {
          const path = '/api/invoicing/proformas/$id/conversion';
          answers(path);

          final result = await repository.convertProforma(
            id,
            authorization: const ConversionAuthorization.device('MEUCIQ=='),
            idempotencyKey: 'idem-3',
          );

          expect(_valueOf(result).id, isNotEmpty);
          final captured = await postedTo(path);
          expect(captured[0], {'firmaDispositivo': 'MEUCIQ=='});
          expect(captured[0], isNot(contains('pin')));
          expect(
            (captured[1] as Options).headers,
            containsPair('Idempotency-Key', 'idem-3'),
          );
        },
      );

      for (final (code, detail) in const [
        (
          'FIRMA_DISPOSITIVO_INVALIDA',
          'La firma del teléfono no es válida. Inténtalo de nuevo.',
        ),
        (
          'FIRMA_DISPOSITIVO_REQUERIDA',
          'Firma con tu teléfono para emitir la factura.',
        ),
        (
          'CERTIFICADO_DISPOSITIVO_NO_ACTIVO',
          'Tu certificado del teléfono no está activo.',
        ),
      ]) {
        test('convertProforma maps $code with the core detail', () async {
          when(
            () => dio.post<Map<String, dynamic>>(
              any(),
              data: any(named: 'data'),
              options: any(named: 'options'),
            ),
          ).thenThrow(_problem(422, {'detail': detail, 'codigo': code}));

          final failure = _failureOf(
            await repository.convertProforma(
              id,
              authorization: const ConversionAuthorization.device('MEUCIQ=='),
              idempotencyKey: 'idem-3',
            ),
          );

          expect(failure.code, code);
          expect(failure.message, detail);
          expect(failure.cause, isNot(isA<SigningErrorDetail>()));
        });
      }

      test('convertProforma rejects an invalid id without calling', () async {
        final result = await repository.convertProforma(
          'a/b',
          authorization: const ConversionAuthorization.key('Clave-123'),
          idempotencyKey: 'idem-2',
        );

        expect(_failureOf(result), isA<ValidationFailure>());
        verifyNever(
          () => dio.post<Map<String, dynamic>>(
            any(),
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        );
      });
    });
  });

  group('revision del certificado', () {
    Map<String, dynamic> enrollment() => {
      'rif': 'V123456789',
      'estado': 'EN_TRAMITE',
      'revision': {'feDeVida': 'ENVIADA'},
    };

    test('markLiveness avisa el registro con su uso', () async {
      const path = '/api/invoicing/certificate/liveness';
      when(
        () => dio.post<Map<String, dynamic>>(path, data: any(named: 'data')),
      ).thenAnswer((_) async => _ok(enrollment(), path));

      final result = await repository.markLiveness(RegistryUse.device);

      expect(_valueOf(result).review?.liveness, RegistryLiveness.sent);
      verify(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: {'uso': 'DISPOSITIVO'},
        ),
      ).called(1);
    });

    test(
      'correctCertificate manda la cedula en multipart y sin reintento',
      () async {
        const path = '/api/invoicing/certificate/correction';
        when(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((_) async => _ok(enrollment(), path));

        final result = await repository.correctCertificate(
          Uint8List.fromList([1, 2, 3]),
        );

        expect(result, isA<Success<CertificateEnrollment>>());
        final captured = verify(
          () => dio.post<Map<String, dynamic>>(
            path,
            data: captureAny(named: 'data'),
            options: captureAny(named: 'options'),
          ),
        ).captured;
        final form = captured[0] as FormData;
        expect(form.files.single.key, 'cedula');
        expect((captured[1] as Options).sendTimeout, kUploadSendTimeout);
        expect(
          (captured[1] as Options).extra?[RetryInterceptor.noRetryFlag],
          isTrue,
        );
      },
    );

    test('requestRevocation manda el motivo', () async {
      const path = '/api/invoicing/certificate/revocation';
      when(
        () => dio.post<Map<String, dynamic>>(path, data: any(named: 'data')),
      ).thenAnswer((_) async => _ok(enrollment(), path));

      await repository.requestRevocation('Pérdida del teléfono');

      verify(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: {'motivo': 'Pérdida del teléfono'},
        ),
      ).called(1);
    });
  });
}
