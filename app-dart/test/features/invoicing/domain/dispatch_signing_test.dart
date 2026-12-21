import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/dispatch_signing.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../dispatch_test_support.dart';

/// Vector `guiaV2` del core (`IntencionDespachoTest`, flujo unico 15/12):
/// venta con precios, peso unitario en una linea y total en la otra, y un
/// `|` en la descripcion.
const _guideRequest = DispatchRequest(
  type: DispatchType.dispatchGuide,
  recipient: DispatchParty(
    taxId: 'J412345678',
    name: 'MANUFACTURAS ARAGUA C.A.',
  ),
  destination: 'Zona Industrial San Vicente, galpón 3, Maracay',
  reason: DispatchReason.sale,
  transferDate: '2026-12-11',
  transport: DispatchTransport(
    plate: 'AB123CD',
    vehicle: 'Camión NPR blanco',
    driverId: 'V12345678',
    driverName: 'PEDRO PÉREZ',
  ),
  withPrices: true,
  lines: [
    DispatchRequestLine(
      quantity: 10000000,
      unit: 'UND',
      description: 'Silla plástica | blanca',
      unitPriceCents: 2550,
      unitWeightGrams: 1200,
    ),
    DispatchRequestLine(
      quantity: 2500000,
      unit: 'CAJA',
      description: 'Tornillos',
      unitPriceCents: 10000,
      totalWeightGrams: 12000,
    ),
  ],
);

/// Vector `ordenV2`: orden parcial de la linea 1 de la factura, solo lo
/// minimo (sin `conPrecios` declarado: va `false`).
const _orderRequest = DispatchRequest(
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

const _guideVector =
    'v2\n'
    'GUIA_DESPACHO\n'
    'factura=\n'
    'motivo=VENTA\n'
    'motivoDescripcion=\n'
    'destinatarioRif=J412345678\n'
    'destinatarioNombre=MANUFACTURAS ARAGUA C.A.\n'
    'destino=Zona Industrial San Vicente, galpón 3, Maracay\n'
    'fechaTraslado=2026-12-11\n'
    'placa=AB123CD\n'
    'vehiculo=Camión NPR blanco\n'
    'conductorCedula=V12345678\n'
    'conductorNombre=PEDRO PÉREZ\n'
    'conPrecios=true\n'
    'item=|10|3:UND|23:Silla plástica | blanca|25.5|1.2|\n'
    'item=|2.5|4:CAJA|9:Tornillos|100||12\n'
    'llave=abc123';

const _orderVector =
    'v2\n'
    'ORDEN_ENTREGA\n'
    'factura=3fa85f64-5717-4562-b3fc-2c963f66afa6\n'
    'motivo=\n'
    'motivoDescripcion=\n'
    'destinatarioRif=\n'
    'destinatarioNombre=\n'
    'destino=Calle 2, Valencia\n'
    'fechaTraslado=\n'
    'placa=AB123CD\n'
    'vehiculo=\n'
    'conductorCedula=V12345678\n'
    'conductorNombre=PEDRO PÉREZ\n'
    'conPrecios=false\n'
    'item=1|4|3:UND|0:|||\n'
    'llave=abc123';

void main() {
  group('dispatchSigningIntent (vectores del core)', () {
    test('guiaV2, guia de venta con precio y peso, byte a byte', () {
      final intent = dispatchSigningIntent(_guideRequest, 'abc123');

      expect(intent, _guideVector);
      expect(utf8.encode(intent), utf8.encode(_guideVector));
      expect(intent.endsWith('\n'), isFalse);
    });

    test('ordenV2, orden parcial de una factura, byte a byte', () {
      final intent = dispatchSigningIntent(_orderRequest, 'abc123');

      expect(utf8.encode(intent), utf8.encode(_orderVector));
    });

    test('lo firmado es lo mismo que viaja en el cuerpo', () {
      final body = DispatchDto.requestBody(
        _guideRequest,
        const ConversionAuthorization.device('firma'),
      );
      final transport = body['transporte'] as Map<String, dynamic>;
      final recipient = body['destinatario'] as Map<String, dynamic>;
      final lines = body['lineas'] as List<dynamic>;

      expect(body['tipo'], 'GUIA_DESPACHO');
      expect(body.containsKey('facturaId'), isFalse);
      expect(body['motivo'], 'VENTA');
      expect(body['conPrecios'], isTrue);
      expect(body['fechaTraslado'], '2026-12-11');
      expect(recipient, {
        'rif': 'J412345678',
        'nombre': 'MANUFACTURAS ARAGUA C.A.',
      });
      expect(transport['vehiculo'], 'Camión NPR blanco');
      expect(lines.first, {
        'cantidad': 10,
        'unidad': 'UND',
        'descripcion': 'Silla plástica | blanca',
        'precioUnitario': 25.5,
        'pesoUnitarioKg': 1.2,
      });
      expect(lines.last, {
        'cantidad': 2.5,
        'unidad': 'CAJA',
        'descripcion': 'Tornillos',
        'precioUnitario': 100,
        'pesoTotalKg': 12,
      });
      expect(
        DispatchDto.requestBody(
          _orderRequest,
          const ConversionAuthorization.device('firma'),
        ).containsKey('conPrecios'),
        isFalse,
        reason: 'sin declarar no viaja',
      );
      expect((lines.last as Map<String, dynamic>)['cantidad'], 2.5);
      expect(body['firmaDispositivo'], 'firma');
      expect(body.containsKey('pin'), isFalse);
    });

    test('la orden minima no manda lo que el core completa', () {
      final body = DispatchDto.requestBody(
        _orderRequest,
        const ConversionAuthorization.key('Clave-1'),
      );

      expect(body['facturaId'], dispatchInvoiceId);
      for (final key in [
        'motivo',
        'motivoDescripcion',
        'destinatario',
        'fechaTraslado',
        'emisor',
      ]) {
        expect(body.containsKey(key), isFalse, reason: key);
      }
      expect((body['transporte'] as Map).containsKey('vehiculo'), isFalse);
      expect(body['lineas'], [
        {'lineaFactura': 1, 'cantidad': 4, 'unidad': 'UND'},
      ]);
      expect(body['pin'], 'Clave-1');
    });
  });

  group('quantityAsDecimal', () {
    test('sin ceros sobrantes ni exponente, como el core', () {
      expect(quantityAsDecimal(2500000), '2.5');
      expect(quantityAsDecimal(10000000), '10');
      expect(quantityAsDecimal(1), '0.000001');
      expect(quantityAsDecimal(123456789), '123.456789');
      expect(quantityAsDecimal(100000000), '100');
    });
  });
}
