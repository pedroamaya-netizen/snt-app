import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/contingency_api.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

import '../../../support/fixtures.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _json(String name) =>
    Map<String, dynamic>.from(fixture('invoicing/$name') as Map);

Response<T> _ok<T>(T data, String path) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
);

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _problem(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      statusCode: status,
      requestOptions: options,
      data: {'status': status, ...body},
    ),
  );
  return exception.copyWith(error: failureFrom(exception));
}

const _photo = PhotoReference(name: 'hoja.jpg', size: 2048, sha256: 'ab12');

const _request = ContingencyRequest(
  issuerTaxId: 'J000000022',
  number: '000451',
  control: '00-000451',
  date: '2026-10-26',
  receiverTaxId: 'J401234567',
  receiverName: 'COMERCIAL LOS ANDES C.A.',
  items: [
    ContingencyItem(
      description: 'Honorarios',
      quantity: 2,
      priceCents: 1850050,
      vat: VatRate.general,
    ),
  ],
  photo: _photo,
  paperTotalCents: 4292116,
  corrected: 2,
  reason: ContingencyReason.noSystem,
);

void main() {
  late _MockDio dio;
  late ContingencyApi api;

  setUp(() {
    dio = _MockDio();
    api = ContingencyApi(dio);
  });

  group('muestras', () {
    test('lee la muestra con su svg, huella y lectura', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          '/api/v1/contingencias/muestras/dificil',
          queryParameters: {'emisorRif': 'J000000022'},
        ),
      ).thenAnswer(
        (_) async => _ok(_json('contingency_sample_hard.json'), '/m'),
      );

      final result = await api.sample('J000000022', 'dificil');

      final sample = (result as Success<ContingencySample>).value;
      expect(sample.id, 'dificil');
      expect(sample.svg, startsWith('<svg'));
      expect(sample.photo.sha256, hasLength(64));
      expect(sample.reading.control.confidence, 0.64);
      expect(sample.reading.items[1].priceCents, 542000);
      expect(
        isDoubtful(
          sample.reading.control.confidence,
          threshold: sample.reading.threshold,
        ),
        isTrue,
      );
    });
  });

  group('lecturas', () {
    test(
      'envia solo nombre, tamano y sha256 de la foto, nunca bytes',
      () async {
        when(
          () => dio.post<Map<String, dynamic>>(
            '/api/v1/contingencias/lecturas',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => _ok(_json('contingency_reading_duplicate.json'), '/l'),
        );

        final result = await api.read('J000000022', _photo, sampleId: 'clara');

        final captured =
            verify(
                  () => dio.post<Map<String, dynamic>>(
                    '/api/v1/contingencias/lecturas',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(captured, {
          'emisorRif': 'J000000022',
          'foto': {'nombre': 'hoja.jpg', 'tamano': 2048, 'sha256': 'ab12'},
          'muestra': 'clara',
        });
        final foto = captured['foto'] as Map<String, dynamic>;
        expect(foto.keys, unorderedEquals(['nombre', 'tamano', 'sha256']));
        expect(foto.values.any((v) => v is List || v is Map), isFalse);

        final value = (result as Success<PaperReadingResult>).value;
        expect(value.duplicate?.reason, DuplicateReason.photo);
        expect(
          value.duplicate?.documentId,
          '8688895e-2d5b-4595-bb99-b22b46bb50fb',
        );
        expect(value.reading.number.value, '000450');
        expect(value.reading.paperTotal.value, 2900000);
      },
    );

    test('sin muestra no manda la clave', () async {
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => _ok(_json('contingency_reading_illegible.json'), '/l'),
      );

      final result = await api.read('J000000022', _photo);

      final captured =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  any(),
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(captured.containsKey('muestra'), isFalse);
      final value = (result as Success<PaperReadingResult>).value;
      expect(value.reading.legible, isFalse);
      expect(value.duplicate, isNull);
    });

    test('un RIF mal formado no llama al servidor', () async {
      final result = await api.read('xx', _photo);
      expect(result, isA<Error<PaperReadingResult>>());
      verifyNever(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      );
    });
  });

  group('lista', () {
    test('lee las contingencias registradas', () async {
      when(
        () => dio.get<List<dynamic>>(
          '/api/v1/contingencias',
          queryParameters: {'emisorRif': 'J000000022'},
        ),
      ).thenAnswer(
        (_) async =>
            _ok(fixture('invoicing/contingency_list.json') as List, '/c'),
      );

      final result = await api.registered('J000000022');

      final docs = (result as Success<List<FiscalDocument>>).value;
      expect(docs, hasLength(1));
      final doc = docs.single;
      expect(doc.number, '000450');
      expect(doc.contingency, isNotNull);
    });

    test('la foto de la ultima registrada sale de su contingencia', () async {
      when(
        () => dio.get<List<dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async =>
            _ok(fixture('invoicing/contingency_list.json') as List, '/c'),
      );

      final result = await api.lastRegisteredPhoto('J000000022');

      final photo = (result as Success<PhotoReference?>).value!;
      expect(photo.name, 'factura-000450.jpg');
      expect(photo.size, 7440);
      expect(photo.sha256, startsWith('dc34ed2e'));
    });

    test('sin registradas no hay foto', () async {
      when(
        () => dio.get<List<dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok(<dynamic>[], '/c'));

      final result = await api.lastRegisteredPhoto('J000000022');

      expect((result as Success<PhotoReference?>).value, isNull);
    });
  });

  group('firma', () {
    test('abre REGISTRAR_CONTINGENCIA con el cuerpo del contrato', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          '/api/v1/firmas',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => _ok({
          'id': 'f-1',
          'estado': 'PENDIENTE',
          'resumen': {
            'tipo': 'CONTINGENCIA',
            'receptorNombre': 'COMERCIAL LOS ANDES C.A.',
            'receptorRif': 'J401234567',
            'totalPagar': 42921.16,
            'numero': '000451',
            'numeroControl': '00-000451',
          },
        }, '/f'),
      );

      final result = await api.startSignature(_request);

      final body =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  '/api/v1/firmas',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body['operacion'], 'REGISTRAR_CONTINGENCIA');
      final solicitud = body['solicitud'] as Map<String, dynamic>;
      expect(solicitud['emisorRif'], 'J000000022');
      expect(solicitud['numero'], '000451');
      expect(solicitud['control'], '00-000451');
      expect(solicitud['fecha'], '2026-10-26');
      expect(solicitud['receptor'], {
        'rif': 'J401234567',
        'nombre': 'COMERCIAL LOS ANDES C.A.',
      });
      expect(solicitud['items'], [
        {
          'descripcion': 'Honorarios',
          'cantidad': 2,
          'precio': 18500.5,
          'alicuota': 'G',
        },
      ]);
      expect(solicitud['foto'], {
        'nombre': 'hoja.jpg',
        'tamano': 2048,
        'sha256': 'ab12',
      });
      expect(solicitud['totalPapel'], 42921.16);
      expect(solicitud['corregidos'], 2);
      expect(solicitud['motivo'], 'sin-sistema');

      final signature = (result as Success<ContingencySignature>).value;
      expect(signature.id, 'f-1');
      expect(signature.totalCents, 4292116);
      expect(signature.control, '00-000451');
    });

    test('confirma con la clave y devuelve la factura creada', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          '/api/v1/firmas/f-1/confirmacion-pin',
          data: {'pin': 'Fact#2026x'},
        ),
      ).thenAnswer(
        (_) async => _ok({
          'id': 'f-1',
          'estado': 'CONFIRMADA',
          'documentoId': 'doc-9',
          'resumen': {'numero': '000451', 'numeroControl': '00-000451'},
        }, '/f'),
      );

      final result = await api.confirmWithPin('f-1', 'Fact#2026x');

      final registered = (result as Success<ContingencyRegistered>).value;
      expect(registered.documentId, 'doc-9');
      expect(registered.number, '000451');
    });

    test('un id de firma raro no llama al servidor', () async {
      final result = await api.confirmWithPin('../x', 'Fact#2026x');
      expect(result, isA<Error<ContingencyRegistered>>());
      verifyNever(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      );
    });
  });

  group('errores', () {
    Future<Failure> failWith(DioException e) async {
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenThrow(e);
      final result = await api.confirmWithPin('f-1', 'Wrong#2026x');
      return (result as Error<ContingencyRegistered>).failure;
    }

    test('CONTINGENCIA_DUPLICADA trae el motivo y el documento', () async {
      final failure = await failWith(
        _problem(422, {
          'codigo': 'CONTINGENCIA_DUPLICADA',
          'detail': 'Ese número de control ya está registrado.',
          'motivo': 'control',
          'documentoId': 'doc-7',
        }),
      );

      expect(failure.code, 'CONTINGENCIA_DUPLICADA');
      expect(failure.message, 'Ese número de control ya está registrado.');
      final duplicate = contingencyErrorDetail(failure.cause)!.duplicate!;
      expect(duplicate.reason, DuplicateReason.control);
      expect(duplicate.documentId, 'doc-7');
    });

    test('PIN_INVALIDO trae los intentos que quedan', () async {
      final failure = await failWith(
        _problem(422, {
          'codigo': 'PIN_INVALIDO',
          'detail': 'La clave no es correcta.',
          'intentosRestantes': 3,
        }),
      );

      expect(failure.code, 'PIN_INVALIDO');
      expect(contingencyErrorDetail(failure.cause)!.attemptsLeft, 3);
    });

    test('PIN_BLOQUEADO (423) trae hasta cuando', () async {
      final failure = await failWith(
        _problem(423, {
          'codigo': 'PIN_BLOQUEADO',
          'detail': 'Firma bloqueada.',
          'bloqueadoHasta': '2026-11-16T15:45:00-04:00',
        }),
      );

      expect(failure.code, 'PIN_BLOQUEADO');
      expect(
        contingencyErrorDetail(failure.cause)!.lockedUntil,
        DateTime.parse('2026-11-16T15:45:00-04:00'),
      );
    });

    test('otro codigo conserva el mensaje del facturador', () async {
      final failure = await failWith(
        _problem(422, {
          'codigo': 'TOTAL_NO_CUADRA',
          'detail': 'No cuadra: los ítems suman 10,00.',
        }),
      );

      expect(failure.code, 'TOTAL_NO_CUADRA');
      expect(failure.message, 'No cuadra: los ítems suman 10,00.');
      expect(contingencyErrorDetail(failure.cause), isNull);
    });
  });
}
