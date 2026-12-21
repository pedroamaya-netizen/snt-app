import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/withholding_dto.dart';
import 'package:seniat/features/invoicing/data/withholding_api.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../withholding_test_support.dart';

class _MockDio extends Mock implements Dio {}

Response<T> _ok<T>(T data, String path, {Headers? headers}) => Response<T>(
  data: data,
  statusCode: 200,
  headers: headers,
  requestOptions: RequestOptions(path: path),
);

DioException _error(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(statusCode: status, requestOptions: options, data: body),
  );
  return exception.copyWith(error: failureFrom(exception));
}

T _valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => fail('se esperaba exito: $failure'),
};

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Success() => fail('se esperaba un error'),
  Error(:final failure) => failure,
};

void main() {
  group('WithholdingDto', () {
    test('mapea los estados y descarta los desconocidos', () {
      final states = WithholdingDto.states([
        {
          'documentoId': 'a',
          'estado': 'EMITIDO',
          'comprobanteId': 'c1',
          'numeroComprobante': '20261200000001',
        },
        {'documentoId': 'b', 'estado': 'ESPERA_FACTURA'},
        {'documentoId': 'c', 'estado': 'OTRO'},
      ]);

      expect(states, hasLength(2));
      expect(states.first.status, WithholdingStatus.issued);
      expect(states.first.voucherNumber, '20261200000001');
      expect(states.last.status, WithholdingStatus.awaitingInvoice);
      expect(states.last.voucherId, isNull);
    });

    test('mapea el comprobante a centimos', () {
      final voucher = WithholdingDto.voucher(withholdingVoucherJson());

      expect(voucher.number, '20261200000001');
      expect(voucher.agent.taxId, 'J000000011');
      expect(voucher.supplier.name, 'PROVEEDOR DE PRUEBA');
      expect(voucher.documentKind, WithholdingDocumentKind.invoice);
      expect(voucher.isAdjustment, isFalse);
      expect(voucher.documentTotalCents, 116000);
      expect(voucher.percentage, 75);
      expect(voucher.lines.single.rateCode, 'G');
      expect(voucher.lines.single.ratePercent, 16);
      expect(voucher.lines.single.withheldCents, 12000);
      expect(voucher.taxTotalCents, 16000);
      expect(voucher.withheldTotalCents, 12000);
    });

    test('mapea el control propio, el QR, el rango y el pie (14/12)', () {
      final voucher = WithholdingDto.voucher(withholdingVoucherJson());

      expect(voucher.voucherControlNumber, '00-00000077');
      expect(voucher.controlNumber, '00-00000010');
      expect(voucher.qrUrl, 'https://snfe.seniat.gob.ve/verificar/c0000000');
      expect(voucher.controlRangeFrom, '00-00000001');
      expect(voucher.controlRangeTo, '00-00100000');
      expect(
        voucher.controlAssignedAt,
        DateTime.parse('2026-12-01T08:00:00-04:00'),
      );
      expect(voucher.legends, hasLength(3));
      expect(voucher.legends.first, contains('SNAT/2026/00093'));
    });

    test('un comprobante viejo no trae control, QR, rango ni pie', () {
      final voucher = WithholdingDto.voucher(
        withholdingVoucherJson(legacy: true),
      );

      expect(voucher.voucherControlNumber, isNull);
      expect(voucher.qrUrl, isNull);
      expect(voucher.controlRangeFrom, isNull);
      expect(voucher.controlAssignedAt, isNull);
      expect(voucher.legends, isEmpty);
    });

    test('rangoControl y leyendas nulos no rompen el mapeo', () {
      final voucher = WithholdingDto.voucher({
        ...withholdingVoucherJson(),
        'rangoControl': null,
        'leyendas': null,
        'qrUrl': null,
      });

      expect(voucher.controlRangeTo, isNull);
      expect(voucher.legends, isEmpty);
      expect(voucher.qrUrl, isNull);
    });

    test('una nota de credito es un ajuste con su factura afectada', () {
      final voucher = WithholdingDto.voucher(
        withholdingVoucherJson(
          kind: '03',
          affectedInvoice: '00000009',
          affectedVoucher: '20261200000001',
        ),
      );

      expect(voucher.documentKind, WithholdingDocumentKind.creditNote);
      expect(voucher.isAdjustment, isTrue);
      expect(voucher.affectedInvoice, '00000009');
      expect(voucher.affectedVoucher, '20261200000001');
    });

    test('un tipo de documento desconocido es un FormatException', () {
      expect(
        () => WithholdingDto.voucher(withholdingVoucherJson(kind: '99')),
        throwsFormatException,
      );
    });
  });

  group('attachmentFileName', () {
    test('saca el nombre sin ruta del Content-Disposition', () {
      expect(
        attachmentFileName('attachment; filename="ret-202612.txt"'),
        'ret-202612.txt',
      );
      expect(attachmentFileName('attachment; filename=../a/b.txt'), 'b.txt');
      expect(attachmentFileName('attachment'), isNull);
      expect(attachmentFileName(null), isNull);
    });
  });

  group('WithholdingApi', () {
    late _MockDio dio;
    late WithholdingApi api;

    setUp(() {
      dio = _MockDio();
      api = WithholdingApi(dio);
    });

    test('los estados se piden a la ruta de documentos', () async {
      when(
        () => dio.get<List<dynamic>>(WithholdingPaths.documents),
      ).thenAnswer(
        (_) async => _ok<List<dynamic>>([
          {'documentoId': 'a', 'estado': 'PENDIENTE'},
        ], WithholdingPaths.documents),
      );

      final states = _valueOf(await api.documentStates());

      expect(states.single.status, WithholdingStatus.pending);
    });

    test('NO_ES_AGENTE_RETENCION llega con su codigo', () async {
      when(() => dio.get<List<dynamic>>(WithholdingPaths.documents)).thenThrow(
        _error(422, {
          'detail': 'No es agente.',
          'codigo': 'NO_ES_AGENTE_RETENCION',
        }),
      );

      final failure = _failureOf(await api.documentStates());

      expect(failure.code, 'NO_ES_AGENTE_RETENCION');
    });

    test('los comprobantes se filtran por rol', () async {
      when(
        () => dio.get<List<dynamic>>(
          WithholdingPaths.vouchers,
          queryParameters: {'rol': 'RECIBIDOS'},
        ),
      ).thenAnswer(
        (_) async => _ok<List<dynamic>>([
          withholdingVoucherJson(),
        ], WithholdingPaths.vouchers),
      );

      final vouchers = _valueOf(await api.vouchers(WithholdingRole.received));

      expect(vouchers.single.documentId, 'doc-1');
    });

    group('issue', () {
      Map<String, dynamic>? sentBody;
      Options? sentOptions;

      void answerIssue() {
        when(
          () => dio.post<Map<String, dynamic>>(
            WithholdingPaths.vouchers,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer((invocation) async {
          sentBody = invocation.namedArguments[#data] as Map<String, dynamic>?;
          sentOptions = invocation.namedArguments[#options] as Options?;
          return _ok(withholdingVoucherJson(), WithholdingPaths.vouchers);
        });
      }

      setUp(() {
        sentBody = null;
        sentOptions = null;
      });

      test('manda la firma del telefono, el 100 y la llave', () async {
        answerIssue();

        final voucher = _valueOf(
          await api.issue(
            documentId: 'doc-1',
            percentage: 100,
            authorization: const DeviceAuthorization('firma'),
            idempotencyKey: 'k-1',
          ),
        );

        expect(voucher.number, '20261200000001');
        expect(sentBody, {
          'documentoId': 'doc-1',
          'porcentaje': 100,
          'firmaDispositivo': 'firma',
        });
        expect(sentOptions!.headers, {'Idempotency-Key': 'k-1'});
      });

      test('sin porcentaje no lo manda; con clave va el pin', () async {
        answerIssue();

        await api.issue(
          documentId: 'doc-1',
          percentage: null,
          authorization: const KeyAuthorization('1234'),
          idempotencyKey: 'k-2',
        );

        expect(sentBody, {'documentoId': 'doc-1', 'pin': '1234'});
      });

      test('un id invalido no llama al servidor', () async {
        final result = await api.issue(
          documentId: '../x',
          percentage: null,
          authorization: const KeyAuthorization('1234'),
          idempotencyKey: 'k',
        );

        expect(_failureOf(result), isA<ValidationFailure>());
        verifyZeroInteractions(dio);
      });

      test('FACTURA_SIN_RETENCION conserva el codigo', () async {
        when(
          () => dio.post<Map<String, dynamic>>(
            WithholdingPaths.vouchers,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          _error(422, {
            'detail': 'La factura no tiene comprobante.',
            'codigo': 'FACTURA_SIN_RETENCION',
          }),
        );

        final failure = _failureOf(
          await api.issue(
            documentId: 'doc-1',
            percentage: null,
            authorization: const KeyAuthorization('1234'),
            idempotencyKey: 'k',
          ),
        );

        expect(failure.code, 'FACTURA_SIN_RETENCION');
      });
    });

    test('un comprobante que no existe es NotFoundFailure', () async {
      when(
        () => dio.get<Map<String, dynamic>>(WithholdingPaths.voucher('c1')),
      ).thenThrow(_error(404, {'detail': 'No existe.', 'codigo': 'NO_ENC'}));

      final failure = _failureOf(await api.voucher('c1'));

      expect(failure, isA<NotFoundFailure>());
    });

    group('form35Txt', () {
      test('pide los bytes con la quincena y usa el nombre del core', () async {
        when(
          () => dio.get<List<int>>(
            WithholdingPaths.txt,
            queryParameters: {'periodo': '202612', 'quincena': 1},
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => _ok<List<int>>(
            utf8.encode('linea\n'),
            WithholdingPaths.txt,
            headers: Headers.fromMap({
              'content-disposition': [
                'attachment; filename="J000000011-202612-q1.txt"',
              ],
            }),
          ),
        );

        final file = _valueOf(
          await api.form35Txt(period: '202612', fortnight: Fortnight.first),
        );

        expect(file.fileName, 'J000000011-202612-q1.txt');
        expect(utf8.decode(file.bytes), 'linea\n');
      });

      test('sin Content-Disposition usa el nombre propio', () async {
        when(
          () => dio.get<List<int>>(
            WithholdingPaths.txt,
            queryParameters: {'periodo': '202612'},
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => _ok<List<int>>(utf8.encode('x'), WithholdingPaths.txt),
        );

        final file = _valueOf(await api.form35Txt(period: '202612'));

        expect(file.fileName, 'retenciones-202612.txt');
      });

      test('el error en bytes se decodifica con su codigo', () async {
        when(
          () => dio.get<List<int>>(
            WithholdingPaths.txt,
            queryParameters: {'periodo': '202612'},
            options: any(named: 'options'),
          ),
        ).thenThrow(
          _error(
            422,
            utf8.encode(
              jsonEncode({
                'detail': 'No es agente.',
                'codigo': 'NO_ES_AGENTE_RETENCION',
              }),
            ),
          ),
        );

        final failure = _failureOf(await api.form35Txt(period: '202612'));

        expect(failure.code, 'NO_ES_AGENTE_RETENCION');
        expect(failure.message, 'No es agente.');
      });

      test('un mes invalido no llama al servidor', () async {
        final failure = _failureOf(await api.form35Txt(period: '202613'));

        expect(failure, isA<ValidationFailure>());
        verifyZeroInteractions(dio);
      });
    });
  });
}
