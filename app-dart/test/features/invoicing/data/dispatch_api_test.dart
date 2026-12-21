import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/dispatch_api.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../../../support/fixtures.dart';
import '../dispatch_test_support.dart';

class _MockDio extends Mock implements Dio {}

Response<T> _ok<T>(T data, String path) => Response<T>(
  data: data,
  statusCode: 200,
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

const _request = DispatchRequest(
  type: DispatchType.deliveryOrder,
  invoiceId: dispatchInvoiceId,
  destination: 'Calle 2, Valencia',
  transport: DispatchTransport(
    plate: 'AB123CD',
    driverId: 'V12345678',
    driverName: 'PEDRO PÉREZ',
  ),
  lines: [DispatchRequestLine(invoiceLine: 1, quantity: 4000000, unit: 'UND')],
);

Map<String, dynamic> _invoiceJson() => Map<String, dynamic>.of(
  fixture('invoicing/document_invoice.json') as Map<String, dynamic>,
);

void main() {
  group('DispatchDto', () {
    test('mapea la guia con cantidades en millonesimas', () {
      final d = DispatchDto.dispatch(dispatchJson());

      expect(d.type, DispatchType.dispatchGuide);
      expect(d.status, DispatchStatus.pendingInvoice);
      expect(d.number, '000001');
      expect(d.controlNumber, '00-00000002');
      expect(d.controlRangeTo, '00-00001000');
      expect(d.transferDate, '2026-12-11');
      expect(d.recipient.name, 'MANUFACTURAS ARAGUA C.A.');
      expect(d.issuer.address, 'Av. Principal, Caracas');
      expect(d.reason, DispatchReason.consignment);
      expect(d.reasonText, 'Consignación');
      expect(d.transport.vehicle, 'Camión NPR blanco');
      expect(d.lines.map((l) => l.quantity), [10000000, 2500000]);
      expect(d.lines.first.invoiceLine, isNull);
      expect(d.invoice, isNull);
      expect(d.signature?.method, 'DISPOSITIVO');
      expect(d.legends, hasLength(3));
    });

    test('la orden trae su factura y la linea de factura', () {
      final order = sampleOrder();

      expect(order.invoice?.number, '000007');
      expect(order.lines.single.invoiceLine, 1);
    });

    test('un tipo desconocido rompe el detalle y se descarta del listado', () {
      expect(
        () => DispatchDto.dispatch(dispatchJson(type: 'OTRO')),
        throwsFormatException,
      );
      final list = DispatchDto.dispatches([
        dispatchJson(),
        dispatchJson(id: 'x', status: 'ANULADA'),
      ]);
      expect(list, hasLength(1));
    });

    test('mapea lo pendiente por linea de una factura', () {
      final deliveries = sampleDeliveries(
        orders: [dispatchJson(type: 'ORDEN_ENTREGA', status: 'ENTREGADA')],
      );

      expect(deliveries.status, DeliveryStatus.partial);
      expect(deliveries.lines.first.pending, 6000000);
      expect(deliveries.lines.last.pending, 0);
      expect(deliveries.orders.single.type, DispatchType.deliveryOrder);
    });

    test('flujo unico: vigencia, facturacion, entrega, precios y pesos', () {
      final d = saleDispatch(deliveredAt: '2026-12-12T14:00:00-04:00');

      expect(d.validity, DispatchValidity.issued);
      expect(d.billing, DispatchBilling.pending);
      expect(d.deliveredAt, DateTime.parse('2026-12-12T14:00:00-04:00'));
      expect(d.isDelivered, isTrue);
      expect(d.withPrices, isTrue);
      expect(d.referenceTotalCents, 50500);
      expect(d.totalWeightGrams, 24000);
      final first = d.lines.first;
      expect(first.unitPriceCents, 2550);
      expect(first.subtotalCents, 25500);
      expect(first.unitWeightGrams, 1200);
      expect(first.totalWeightGrams, isNull);
      expect(first.weightGrams, 12000);
      expect(d.lines.last.totalWeightGrams, 12000);
      expect(d.lines.last.unitWeightGrams, isNull);
    });

    test('el anulado trae fecha y motivo', () {
      final d = saleDispatch(
        validity: 'ANULADA',
        extra: {
          'anuladaEn': '2026-12-13T09:00:00-04:00',
          'motivoAnulacion': 'Pedido cancelado',
        },
      );

      expect(d.isVoided, isTrue);
      expect(d.voidedAt, DateTime.parse('2026-12-13T09:00:00-04:00'));
      expect(d.voidReason, 'Pedido cancelado');
    });

    test('un core anterior sin facturacion la deduce del estado', () {
      expect(sampleDispatch().billing, DispatchBilling.pending);
      expect(sampleDispatch().validity, DispatchValidity.issued);
      expect(sampleOrder().withPrices, isFalse);
      expect(sampleOrder().referenceTotalCents, isNull);
    });

    test('la cantidad del cuerpo es entera si no tiene decimales', () {
      expect(DispatchDto.quantityJson(4000000), 4);
      expect(DispatchDto.quantityJson(4000000), isA<int>());
      expect(DispatchDto.quantityJson(2500000), 2.5);
    });
  });

  group('guiaReferida en la factura y la proforma', () {
    test('el documento trae la guia resuelta', () {
      final json = _invoiceJson()
        ..['guiaReferida'] = {
          'id': 'g1',
          'numero': '000001',
          'numeroControl': '00-00000002',
          'fechaEmision': '2026-12-11T09:30:00-04:00',
        };

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.dispatchGuide?.id, 'g1');
      expect(doc.dispatchGuide?.number, '000001');
      expect(doc.dispatchGuide?.controlNumber, '00-00000002');
      expect(doc.dispatchGuide?.dispatchType, isNull);
    });

    test('el despacho citado trae su tipo (orden o guia)', () {
      final json = _invoiceJson()
        ..['guiaReferida'] = {
          'id': 'o1',
          'tipo': 'ORDEN_ENTREGA',
          'numero': '000003',
          'fechaEmision': '2026-12-11T09:30:00-04:00',
        };

      final doc = FiscalDocumentDto.fromJson(json).toEntity();

      expect(doc.dispatchGuide?.dispatchType, DispatchType.deliveryOrder);
    });

    test('la proforma manda solo el id como guiaReferida', () {
      final guide = DispatchDocumentRef(
        id: 'g1',
        number: '000001',
        issuedAt: DateTime.parse('2026-12-11T09:30:00-04:00'),
      );
      ProformaRequest request({DispatchDocumentRef? dispatchGuide}) =>
          ProformaRequest(
            issuer: const FiscalParty(taxId: 'J000000011', name: 'EMISOR'),
            receiver: const FiscalParty(taxId: 'J403456789', name: 'CLIENTE'),
            place: 'Caracas',
            items: const [],
            form: PaymentForm.bolivares,
            condition: PaymentCondition.cash,
            dispatchGuide: dispatchGuide,
          );

      expect(request(dispatchGuide: guide).toJson()['guiaReferida'], 'g1');
      expect(
        request(dispatchGuide: guide).toJson()['despachoReferido'],
        'g1',
      );
      expect(request().toJson().containsKey('guiaReferida'), isFalse);
      expect(request().toJson().containsKey('despachoReferido'), isFalse);
      expect(
        draftDocument(
          request(dispatchGuide: guide),
          proforma: true,
          now: DateTime(2026, 12, 12),
        ).dispatchGuide,
        guide,
      );
    });

    test('sin guia queda nula', () {
      final doc = FiscalDocumentDto.fromJson(_invoiceJson()).toEntity();

      expect(doc.dispatchGuide, isNull);
    });
  });

  group('DispatchApi', () {
    late _MockDio dio;
    late DispatchApi api;

    setUp(() {
      dio = _MockDio();
      api = DispatchApi(dio);
    });

    test('el listado manda los filtros por query', () async {
      when(
        () => dio.get<List<dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok<List<dynamic>>([dispatchJson()], '/x'));

      final list = _valueOf(
        await api.dispatches(
          type: DispatchType.dispatchGuide,
          status: DispatchStatus.pendingInvoice,
        ),
      );

      expect(list, hasLength(1));
      verify(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/dispatches',
          queryParameters: {
            'tipo': 'GUIA_DESPACHO',
            'estado': 'PENDIENTE_FACTURAR',
          },
        ),
      ).called(1);
    });

    test('filtra por facturacion pendiente', () async {
      when(
        () => dio.get<List<dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok<List<dynamic>>([], '/x'));

      await api.dispatches(billing: DispatchBilling.pending);

      verify(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/dispatches',
          queryParameters: {'facturacion': 'PENDIENTE'},
        ),
      ).called(1);
    });

    test('anular manda el motivo a /void', () async {
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenAnswer(
        (_) async => _ok<Map<String, dynamic>>(
          saleDispatchJson(validity: 'ANULADA'),
          '/x',
        ),
      );

      final d = _valueOf(await api.voidDispatch('g1', reason: 'Cancelado'));

      expect(d.isVoided, isTrue);
      verify(
        () => dio.post<Map<String, dynamic>>(
          '/api/invoicing/dispatches/g1/void',
          data: {'motivo': 'Cancelado'},
        ),
      ).called(1);
    });

    test('MOTIVO_ANULACION_REQUERIDO usa el texto propio', () async {
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenThrow(
        _error(422, {'detail': 'x', 'codigo': 'MOTIVO_ANULACION_REQUERIDO'}),
      );

      final failure = _failureOf(await api.voidDispatch('g1', reason: ' '));

      expect(failure.code, 'MOTIVO_ANULACION_REQUERIDO');
      expect(failure.message, 'Escribe el motivo de la anulación.');
    });

    test('sin filtros no manda query', () async {
      when(
        () => dio.get<List<dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok<List<dynamic>>([], '/x'));

      await api.dispatches();

      verify(
        () => dio.get<List<dynamic>>(
          '/api/invoicing/dispatches',
          queryParameters: <String, dynamic>{},
        ),
      ).called(1);
    });

    test('emitir manda el cuerpo y la Idempotency-Key', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => _ok<Map<String, dynamic>>(
          dispatchJson(type: 'ORDEN_ENTREGA', status: 'ENTREGADA'),
          '/x',
        ),
      );

      final issued = _valueOf(
        await api.issue(
          _request,
          authorization: const ConversionAuthorization.device('ZmlybWE='),
          idempotencyKey: 'abc123',
        ),
      );

      expect(issued.status, DispatchStatus.delivered);
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          '/api/invoicing/dispatches',
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      final body = captured[0] as Map<String, dynamic>;
      final options = captured[1] as Options;
      expect(body['firmaDispositivo'], 'ZmlybWE=');
      expect(body['facturaId'], dispatchInvoiceId);
      expect(options.headers?['Idempotency-Key'], 'abc123');
    });

    test('ENTREGA_EXCEDE_PENDIENTE conserva el detail del core', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        _error(422, {
          'detail': 'La línea 1 excede lo pendiente: pendiente 6 de 10',
          'codigo': 'ENTREGA_EXCEDE_PENDIENTE',
        }),
      );

      final failure = _failureOf(
        await api.issue(
          _request,
          authorization: const ConversionAuthorization.key('k'),
          idempotencyKey: 'abc123',
        ),
      );

      expect(failure.code, 'ENTREGA_EXCEDE_PENDIENTE');
      expect(failure.message, contains('pendiente 6 de 10'));
    });

    test('PIN_INVALIDO conserva los intentos', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        _error(422, {
          'detail': 'PIN incorrecto.',
          'codigo': 'PIN_INVALIDO',
          'intentosRestantes': 2,
        }),
      );

      final failure = _failureOf(
        await api.issue(
          _request,
          authorization: const ConversionAuthorization.key('k'),
          idempotencyKey: 'abc123',
        ),
      );

      expect(failure.message, 'PIN incorrecto.');
      expect(signingErrorDetail(failure.cause)?.attemptsLeft, 2);
    });

    test(
      'registrar la factura manda su id; el error usa el texto propio',
      () async {
        when(
          () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
        ).thenThrow(
          _error(422, {'detail': 'x', 'codigo': 'FACTURA_NO_CITA_GUIA'}),
        );

        final failure = _failureOf(
          await api.registerInvoice('g1', invoiceId: 'f1'),
        );

        expect(failure.code, 'FACTURA_NO_CITA_GUIA');
        expect(
          failure.message,
          startsWith('Esa factura no cita este despacho'),
        );
        verify(
          () => dio.post<Map<String, dynamic>>(
            '/api/invoicing/dispatches/g1/invoice',
            data: {'facturaId': 'f1'},
          ),
        ).called(1);
      },
    );

    test('marcar entregada va a /delivery', () async {
      when(() => dio.post<Map<String, dynamic>>(any())).thenAnswer(
        (_) async =>
            _ok<Map<String, dynamic>>(dispatchJson(status: 'ENTREGADA'), '/x'),
      );

      final d = _valueOf(await api.markDelivered('g1'));

      expect(d.status, DispatchStatus.delivered);
      verify(
        () => dio.post<Map<String, dynamic>>(
          '/api/invoicing/dispatches/g1/delivery',
        ),
      ).called(1);
    });

    test(
      'lo pendiente de una factura va a documents/{id}/dispatches',
      () async {
        when(() => dio.get<Map<String, dynamic>>(any())).thenAnswer(
          (_) async => _ok<Map<String, dynamic>>(deliveriesJson(), '/x'),
        );

        final deliveries = _valueOf(await api.invoiceDeliveries('f1'));

        expect(deliveries.status, DeliveryStatus.partial);
        verify(
          () => dio.get<Map<String, dynamic>>(
            '/api/invoicing/documents/f1/dispatches',
          ),
        ).called(1);
      },
    );

    test('un id con caracteres raros no sale a la red', () async {
      final failure = _failureOf(await api.dispatch('../x'));

      expect(failure, isA<ValidationFailure>());
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });
  });
}
