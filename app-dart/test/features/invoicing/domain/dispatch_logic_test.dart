import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

import '../../../support/document_detail_fixtures.dart';
import '../dispatch_test_support.dart';

final _guide = DispatchDocumentRef(
  id: 'g1',
  number: '000001',
  controlNumber: '00-00000002',
  issuedAt: DateTime.parse('2026-12-11T09:30:00-04:00'),
);

FiscalDocument _invoiceCiting(
  String? guideId, {
  String id = 'f1',
  DispatchType? type,
}) {
  final base = fullDoc();
  return FiscalDocument(
    id: id,
    type: FiscalDocumentType.invoice,
    typeLabel: base.typeLabel,
    number: base.number,
    status: FiscalDocumentStatus.issued,
    issuedAt: base.issuedAt,
    issuer: base.issuer,
    receiver: base.receiver,
    lines: base.lines,
    pricesIncludeVat: false,
    totals: base.totals,
    dispatchGuide: guideId == null
        ? null
        : DispatchDocumentRef(
            id: guideId,
            number: '000001',
            issuedAt: base.issuedAt,
            dispatchType: type,
          ),
  );
}

const _invoiceJson = {
  'id': 'f1',
  'numero': '000009',
  'numeroControl': '00-00000003',
  'fechaEmision': '2026-12-12T10:00:00-04:00',
};

void main() {
  group('parseQuantity', () {
    test('acepta coma o punto y hasta 6 decimales', () {
      expect(parseQuantity('10'), 10000000);
      expect(parseQuantity('2,5'), 2500000);
      expect(parseQuantity('2.50'), 2500000);
      expect(parseQuantity(' 0,000001 '), 1);
    });

    test('rechaza cero, negativos, mas de 6 decimales y texto', () {
      for (final text in ['0', '0,0', '-1', '1,1234567', 'a', '', '1.000,5']) {
        expect(parseQuantity(text), isNull, reason: text);
      }
    });
  });

  test('formatDispatchQuantity separa miles y quita ceros', () {
    expect(formatDispatchQuantity(2500000), '2,5');
    expect(formatDispatchQuantity(10000000), '10');
    expect(formatDispatchQuantity(1250750000), '1.250,75');
  });

  group('dispatchQuantityError (pendiente y exceso)', () {
    test('sin pendiente solo pide un numero valido', () {
      expect(dispatchQuantityError(''), 'Escribe la cantidad.');
      expect(dispatchQuantityError('0'), isNotNull);
      expect(dispatchQuantityError('3'), isNull);
    });

    test('hasta lo pendiente pasa; un poco mas no', () {
      expect(dispatchQuantityError('6', pending: 6000000), isNull);
      expect(dispatchQuantityError('5,5', pending: 6000000), isNull);
      expect(
        dispatchQuantityError('6,000001', pending: 6000000),
        'Quedan 6 por entregar.',
      );
    });
  });

  group('transiciones del flujo unico (orden y guia igual)', () {
    test('se factura desde el documento la venta pendiente, orden o guia', () {
      expect(canInvoiceDispatch(saleDispatch()), isTrue);
      expect(canInvoiceDispatch(saleDispatch(type: 'ORDEN_ENTREGA')), isTrue);
      expect(
        canInvoiceDispatch(saleDispatch(billing: 'FACTURADA')),
        isFalse,
      );
      expect(
        canInvoiceDispatch(saleDispatch(billing: 'NO_APLICA')),
        isFalse,
        reason: 'consignacion y traslados no se facturan desde aqui (U19)',
      );
      expect(
        canInvoiceDispatch(saleDispatch(validity: 'ANULADA')),
        isFalse,
      );
      // Entregada antes de facturar: se sigue pudiendo facturar.
      expect(
        canInvoiceDispatch(saleDispatch(deliveredAt: '2026-12-12T10:00:00Z')),
        isTrue,
      );
    });

    test('invoiceDispatchLabel segun el tipo', () {
      expect(
        invoiceDispatchLabel(DispatchType.deliveryOrder),
        'Facturar esta orden',
      );
      expect(
        invoiceDispatchLabel(DispatchType.dispatchGuide),
        'Facturar esta guía',
      );
    });

    test('se marca entregado en cualquier facturacion, no anulado', () {
      for (final billing in ['PENDIENTE', 'FACTURADA', 'NO_APLICA']) {
        expect(canMarkDelivered(saleDispatch(billing: billing)), isTrue);
      }
      expect(canMarkDelivered(saleDispatch(type: 'ORDEN_ENTREGA')), isTrue);
      expect(
        canMarkDelivered(saleDispatch(deliveredAt: '2026-12-12T10:00:00Z')),
        isFalse,
      );
      expect(canMarkDelivered(saleDispatch(validity: 'ANULADA')), isFalse);
      // Un core anterior manda la orden entregada sin `entregadaEn`.
      expect(canMarkDelivered(sampleOrder()), isFalse);
    });

    test('se anula solo cuando el core lo permitiria (U23)', () {
      expect(canVoidDispatch(saleDispatch()), isTrue, reason: 'pendiente');
      expect(canVoidDispatch(saleDispatch(billing: 'NO_APLICA')), isTrue);
      expect(
        canVoidDispatch(
          saleDispatch(billing: 'FACTURADA', invoice: _invoiceJson),
        ),
        isFalse,
        reason: 'venta facturada despues por una factura vigente',
      );
      final bornFromInvoice = sampleDispatch(
        status: 'FACTURADA',
        invoice: _invoiceJson,
        lines: [
          {
            'linea': 1,
            'lineaFactura': 1,
            'cantidad': 4,
            'unidad': 'UND',
            'descripcion': 'Silla',
          },
        ],
        extra: {'facturacion': 'FACTURADA'},
      );
      expect(bornFromInvoice.bornFromInvoice, isTrue);
      expect(canVoidDispatch(bornFromInvoice), isTrue);
      expect(
        canVoidDispatch(saleDispatch(deliveredAt: '2026-12-12T10:00:00Z')),
        isFalse,
      );
      expect(canVoidDispatch(saleDispatch(validity: 'ANULADA')), isFalse);
    });

    test('pickInvoiceableDispatches deja las vigentes pendientes', () {
      final picked = pickInvoiceableDispatches([
        saleDispatch(id: 'a'),
        saleDispatch(id: 'b', type: 'ORDEN_ENTREGA'),
        saleDispatch(id: 'c', billing: 'FACTURADA'),
        saleDispatch(id: 'd', validity: 'ANULADA'),
        saleDispatch(id: 'e', billing: 'NO_APLICA'),
      ]);

      expect([for (final d in picked) d.id], ['a', 'b']);
    });
  });

  group('estado con tres datos', () {
    test('dispatchStateFacts y la etiqueta', () {
      final voided = saleDispatch(
        validity: 'ANULADA',
        extra: {
          'anuladaEn': '2026-12-13T09:00:00-04:00',
          'motivoAnulacion': 'Se canceló el pedido',
        },
      );
      expect(dispatchStateFacts(voided), [
        ('Vigencia', 'Anulada'),
        ('Anulada el', '13/12/2026'),
        ('Motivo de la anulación', 'Se canceló el pedido'),
        ('Facturación', 'No se factura'),
        ('Entrega', 'No se entrega'),
      ]);
      expect(dispatchInvoiceLegend(voided), 'No aplica (documento anulado)');
      expect(dispatchStateLabel(voided), 'Anulada');
      expect(dispatchStateLabel(saleDispatch()), 'Pendiente de facturar');
      expect(
        dispatchStateLabel(saleDispatch(billing: 'NO_APLICA')),
        'Emitida',
      );
      expect(
        dispatchStateLabel(
          saleDispatch(deliveredAt: '2026-12-12T14:00:00Z'),
        ),
        'Entregada',
      );
      expect(
        dispatchStateFacts(saleDispatch(), assumeDelivered: true).last,
        ('Entrega', 'Entregada'),
      );
    });
  });

  group('precio y peso', () {
    test('parseWeight y parseDispatchPrice', () {
      expect(parseWeight('1,2'), 1200);
      expect(parseWeight('12.000'), 12000);
      expect(parseWeight('0,001'), 1);
      for (final text in ['0', '1,2345', 'a', '']) {
        expect(parseWeight(text), isNull, reason: text);
      }
      expect(parseDispatchPrice('25,50'), 2550);
      expect(parseDispatchPrice('100'), 10000);
      for (final text in ['0', '1,234', '-1', '']) {
        expect(parseDispatchPrice(text), isNull, reason: text);
      }
    });

    test('formatWeight y el texto del campo', () {
      expect(formatWeight(1200), '1,2 kg');
      expect(formatWeight(1000000), '1.000 kg');
      expect(weightFieldText(1000000), '1000');
      expect(weightFieldText(1000), '1');
    });

    test('el peso es obligatorio si la unidad no es de medida', () {
      for (final unit in ['UND', 'CAJA', 'BULTO', 'PAQ', 'DOC', 'PAR']) {
        expect(dispatchWeightRequired(unit), isTrue, reason: unit);
      }
      for (final unit in ['KG', 'TON', 'LT', 'M3', ' kg ']) {
        expect(dispatchWeightRequired(unit), isFalse, reason: unit);
      }
      expect(dispatchUnitWeightPreset('KG'), 1000);
      expect(dispatchUnitWeightPreset('TON'), 1000000);
      expect(dispatchUnitWeightPreset('LT'), isNull);
      expect(
        dispatchWeightError(unit: 'UND', unitWeight: '', totalWeight: ''),
        isNotNull,
      );
      expect(
        dispatchWeightError(unit: 'UND', unitWeight: '', totalWeight: '12'),
        isNull,
      );
      expect(
        dispatchWeightError(unit: 'KG', unitWeight: '', totalWeight: ''),
        isNull,
      );
      expect(
        dispatchWeightError(unit: 'KG', unitWeight: '0', totalWeight: ''),
        isNotNull,
      );
    });

    test('el precio segun el motivo', () {
      expect(
        dispatchPriceMode(DispatchReason.sale, withInvoice: false),
        DispatchPriceMode.required,
      );
      expect(
        dispatchPriceMode(DispatchReason.warehouseTransfer, withInvoice: false),
        DispatchPriceMode.none,
      );
      for (final reason in [
        DispatchReason.consignment,
        DispatchReason.repair,
        DispatchReason.giveBack,
        DispatchReason.other,
      ]) {
        expect(
          dispatchPriceMode(reason, withInvoice: false),
          DispatchPriceMode.optional,
        );
      }
      expect(
        dispatchPriceMode(DispatchReason.sale, withInvoice: true),
        DispatchPriceMode.fromInvoice,
      );
      expect(dispatchPriceError(''), contains('Incluir precios'));
      expect(dispatchPriceError('25,5'), isNull);
    });

    test('el peso efectivo y el subtotal de una linea de la solicitud', () {
      const line = DispatchRequestLine(
        quantity: 2500000,
        unitPriceCents: 2550,
        unitWeightGrams: 1235,
      );
      expect(line.weightGrams, 3088, reason: '2,5 x 1,235 = 3,0875');
      expect(line.subtotalCents, 6375);
      const scale = DispatchRequestLine(
        quantity: 2500000,
        unitWeightGrams: 1000,
        totalWeightGrams: 12000,
      );
      expect(scale.weightGrams, 12000, reason: 'el total manda');
    });

    test('los totales y el detalle de una linea emitida', () {
      final d = saleDispatch();
      expect(dispatchTotalsFacts(d), [
        ('Total referencial (sin IVA)', 'Bs. 505,00'),
        ('Peso total', '24 kg'),
      ]);
      expect(
        dispatchLineDetail(d.lines.first),
        '10 UND · Bs. 25,50 c/u · subtotal Bs. 255,00 · 12 kg',
      );
      expect(dispatchTotalsFacts(sampleDispatch()), isEmpty);
    });
  });

  group('la factura que nace del despacho (1:1)', () {
    test('copia todas las lineas con su precio', () {
      expect(guideInvoiceItems(saleDispatch()), [
        (
          description: 'Silla plástica | blanca',
          quantity: '10',
          priceCents: 2550,
        ),
        (description: 'Tornillos', quantity: '2,5', priceCents: 10000),
      ]);
    });
  });

  group('despacho citado', () {
    test('citedGuideText', () {
      expect(
        citedGuideText(_guide),
        'Nº 000001 · control 00-00000002 · '
        '11/12/2026',
      );
    });

    test('la factura lo muestra con la referencia de su tipo (U21)', () {
      final guideFacts = documentConditionFacts(_invoiceCiting('g1'));
      expect(
        guideFacts.where((f) => f.$1 == 'Ref. Guía de despacho').single.$2,
        startsWith('Nº 000001'),
        reason: 'sin tipo (core anterior) es una guia',
      );
      final orderFacts = documentConditionFacts(
        _invoiceCiting('o1', type: DispatchType.deliveryOrder),
      );
      expect(
        orderFacts.map((f) => f.$1),
        contains('Ref. Orden de entrega'),
      );
      expect(
        documentConditionFacts(_invoiceCiting(null)).map((f) => f.$1),
        isNot(contains('Ref. Guía de despacho')),
      );
    });
  });

  test('dispatchFacts explica lo que no se factura', () {
    final guide = dispatchFacts(sampleDispatch());
    final labels = [for (final (l, _) in guide) l];

    expect(labels, contains('Motivo'));
    expect(labels, contains('Dirección de destino'));
    expect(
      dispatchFacts(
        sampleDispatch(
          type: 'ORDEN_ENTREGA',
          status: 'FACTURADA',
          extra: {'facturacion': 'NO_APLICA'},
        ),
      ).firstWhere((f) => f.$1 == 'Factura').$2,
      'No aplica (traslado sin venta)',
    );
  });

  group('vehículo y conductor en tres líneas (18/12)', () {
    const full = DispatchTransport(
      plate: 'AB123CD',
      vehicle: 'Camión NPR blanco',
      vehicleBrand: 'Chevrolet',
      vehicleModel: 'NPR',
      transportNumber: 'TR-0045',
      driverId: 'V12345678',
      driverName: 'Pedro Pérez',
      driverLicense: '5.ª',
      driverContact: '0414-1234567',
    );

    test('con todos los datos, tres líneas cada uno en el orden pedido', () {
      final lines = dispatchTransportLines(full);

      expect(lines.vehicle, [
        [('Vehículo', 'Camión NPR blanco')],
        [('Marca', 'Chevrolet'), ('Modelo', 'NPR')],
        [('Placa', 'AB123CD'), ('Nº de transporte', 'TR-0045')],
      ]);
      expect(lines.driver, [
        [('Nombre', 'Pedro Pérez')],
        [('Identificación', 'V12345678'), ('Tipo de licencia', '5.ª')],
        [('Nro. de contacto', '0414-1234567')],
      ]);
    });

    test(
      'el tipo de vehículo va en la primera línea y la licencia sale de él',
      () {
        final lines = dispatchTransportLines(
          const DispatchTransport(
            plate: 'AB123CD',
            vehicle: 'Camión NPR blanco',
            vehicleType: VehicleType.lightTruck,
            driverId: 'V12345678',
            driverName: 'Pedro Pérez',
          ),
        );

        expect(lines.vehicle, [
          [
            ('Tipo de vehículo', 'Camión ligero (2.500 a 6.000 kg)'),
            ('Vehículo', 'Camión NPR blanco'),
          ],
          [('Placa', 'AB123CD')],
        ]);
        expect(lines.driver, [
          [('Nombre', 'Pedro Pérez')],
          [
            ('Identificación', 'V12345678'),
            ('Tipo de licencia', '4TA · 4.º grado'),
          ],
        ]);
        expect(dispatchLicenseText('5.ª'), '5.ª');
      },
    );

    test('un despacho de antes (placa y conductor) no deja líneas vacías', () {
      const old = DispatchTransport(
        plate: 'AB123CD',
        driverId: 'V12345678',
        driverName: 'Pedro Pérez',
      );
      final lines = dispatchTransportLines(old);

      expect(lines.vehicle, [
        [('Placa', 'AB123CD')],
      ]);
      expect(lines.driver, [
        [('Nombre', 'Pedro Pérez')],
        [('Identificación', 'V12345678')],
      ]);
    });

    test('un dato en blanco no sale', () {
      const blank = DispatchTransport(
        plate: 'AB123CD',
        vehicle: '  ',
        vehicleBrand: 'Chevrolet',
        transportNumber: '',
        driverId: 'V12345678',
        driverName: 'Pedro Pérez',
      );

      expect(dispatchTransportLines(blank).vehicle, [
        [('Marca', 'Chevrolet')],
        [('Placa', 'AB123CD')],
      ]);
    });

    test('la lista plana va el vehículo y luego el conductor', () {
      expect(dispatchTransportFacts(full).map((f) => f.$1), [
        'Vehículo',
        'Marca',
        'Modelo',
        'Placa',
        'Nº de transporte',
        'Nombre',
        'Identificación',
        'Tipo de licencia',
        'Nro. de contacto',
      ]);
    });
  });

  group('el motivo en blanco no sale', () {
    test('sin motivo no hay rótulo vacío', () {
      final noReason = sampleDispatch(
        extra: const {'motivo': null, 'motivoEtiqueta': null},
      );
      expect(
        dispatchFacts(noReason).map((f) => f.$1),
        isNot(contains('Motivo')),
      );
      expect(
        dispatchFacts(sampleDispatch()).map((f) => f.$1),
        contains('Motivo'),
      );
    });
  });

  group('una sola guía por factura (18/12)', () {
    test('una guía vigente cuenta; la anulada y las órdenes no', () {
      final guide = dispatchJson(
        id: 'g1',
        status: 'FACTURADA',
      );
      final voided = dispatchJson(
        id: 'g2',
        extra: const {'vigencia': 'ANULADA'},
      );
      final order = dispatchJson(id: 'o1', type: 'ORDEN_ENTREGA');

      expect(activeGuideOf(sampleDeliveries(orders: [order])), isNull);
      expect(activeGuideOf(sampleDeliveries(orders: [voided])), isNull);
      expect(
        activeGuideOf(sampleDeliveries(orders: [order, guide]))?.id,
        'g1',
      );
    });
  });

  group('dispatchInvoiceLegend (leyenda del documento de origen)', () {
    const invoice = {
      'id': 'f1',
      'numero': '000009',
      'numeroControl': '00-00000003',
      'fechaEmision': '2026-12-12T10:00:00-04:00',
    };

    test('la que nacio de una factura dice que factura entrega', () {
      expect(
        dispatchInvoiceLegend(sampleOrder()),
        'Entrega de la factura Nº 000007 · control 00-00000001 · '
        '10/12/2026',
      );
      expect(
        dispatchInvoiceLegend(
          sampleDispatch(
            type: 'ORDEN_ENTREGA',
            status: 'FACTURADA',
            extra: {'facturacion': 'NO_APLICA'},
          ),
        ),
        'No aplica (traslado sin venta)',
      );
    });

    test('la que se facturo despues dice en que factura o que la citara', () {
      final invoiced = sampleDispatch(status: 'FACTURADA', invoice: invoice);
      expect(
        dispatchInvoiceLegend(invoiced),
        'Facturada en la factura Nº 000009 · control 00-00000003 · '
        '12/12/2026',
      );
      expect(
        dispatchInvoiceLegend(sampleDispatch()),
        'Pendiente: la factura debe indicar el número y la fecha de este '
        'documento',
      );
      expect(
        dispatchInvoiceLegend(sampleDispatch(), pdf: true),
        'Pendiente de facturar (la factura indicará el número y la fecha de '
        'este documento)',
      );
      expect(
        dispatchFacts(invoiced, pdf: true),
        contains((
          'Factura',
          'Facturada en la factura Nº 000009 · control 00-00000003 · '
              '12/12/2026',
        )),
      );
    });
  });

  group('dispatchErrorText (§14.4)', () {
    test('cada codigo del core tiene texto propio', () {
      const codes = [
        'TIPO_DESPACHO_REQUERIDO',
        'MOTIVO_DESPACHO_REQUERIDO',
        'MOTIVO_DESPACHO_INVALIDO',
        'MOTIVO_DESCRIPCION_REQUERIDA',
        'REFERENCIA_NO_ES_FACTURA',
        'EMISOR_REQUERIDO',
        'DOMICILIO_EMISOR_REQUERIDO',
        'DESTINATARIO_REQUERIDO',
        'DIRECCION_DESTINO_REQUERIDA',
        'TRANSPORTE_REQUERIDO',
        'FECHA_TRASLADO_INVALIDA',
        'SIN_LINEAS',
        'CANTIDAD_INVALIDA',
        'UNIDAD_REQUERIDA',
        'DESCRIPCION_REQUERIDA',
        'DESPACHO_TEXTO_INVALIDO',
        'LINEA_FACTURA_REQUERIDA',
        'LINEA_FACTURA_INEXISTENTE',
        'LINEA_FACTURA_REPETIDA',
        'LINEA_FACTURA_NO_APLICA',
        'GUIA_YA_FACTURADA',
        'DESPACHO_YA_ENTREGADO',
        'DESPACHO_NO_FACTURABLE',
        'DESPACHO_ANULADO',
        'DESPACHO_YA_FACTURADO',
        'MOTIVO_ANULACION_REQUERIDO',
        'DESPACHO_ENTREGADO',
        'DESPACHO_FACTURADO',
        'PRECIO_REQUERIDO',
        'PRECIO_NO_APLICA',
        'PRECIO_INCOMPLETO',
        'PRECIO_INVALIDO',
        'UNIDAD_INVALIDA',
        'PESO_REQUERIDO',
        'PESO_INVALIDO',
        'FACTURA_NO_CITA_GUIA',
        'DESPACHO_MODIFICADO',
        'CERTIFICADO_REQUERIDO',
        'IDEMPOTENCY_KEY_REQUERIDA',
        'NO_ENCONTRADO',
      ];
      for (final code in codes) {
        final text = dispatchErrorText(code, 'detalle del core');
        expect(text, isNot('detalle del core'), reason: code);
        expect(text, isNotEmpty, reason: code);
      }
    });

    test('ENTREGA_EXCEDE_PENDIENTE conserva las cifras del core', () {
      expect(
        dispatchErrorText('ENTREGA_EXCEDE_PENDIENTE', 'pendiente 6 de 10'),
        'pendiente 6 de 10',
      );
      expect(dispatchErrorText('ENTREGA_EXCEDE_PENDIENTE', ''), isNotEmpty);
    });

    test('FACTURA_NO_COINCIDE_DESPACHO conserva que linea difiere', () {
      expect(
        dispatchErrorText('FACTURA_NO_COINCIDE_DESPACHO', 'La línea 2 …'),
        'La línea 2 …',
      );
      expect(
        dispatchErrorText('FACTURA_NO_COINCIDE_DESPACHO', ''),
        isNotEmpty,
      );
    });

    test('la clave y lo desconocido conservan el detail', () {
      expect(dispatchErrorText('PIN_INVALIDO', 'Clave mala'), 'Clave mala');
      expect(dispatchErrorText(null, 'Algo'), 'Algo');
    });
  });

  test('caracasTodayIso usa la hora de Caracas', () {
    expect(caracasTodayIso(DateTime.utc(2026, 12, 12, 2)), '2026-12-11');
    expect(formatIsoDate('2026-12-11'), '11/12/2026');
  });

  group('solicitud para revisar (QR de la web)', () {
    const transport = DispatchTransport(
      plate: 'AB123CD',
      driverId: 'V1',
      driverName: 'P',
    );

    test('la orden sin factura es un traslado interno', () {
      const request = DispatchRequest(
        type: DispatchType.deliveryOrder,
        destination: 'Almacén 2',
        transport: transport,
        lines: [],
      );

      expect(dispatchRequestTitle(request), 'Traslado interno');
      expect(dispatchRequestFacts(request), [
        ('Documento', 'Traslado interno'),
        ('Dirección de destino', 'Almacén 2'),
        ('Fecha del traslado', 'La de la emisión'),
      ]);
    });

    test('la orden de una factura muestra su numero', () {
      const request = DispatchRequest(
        type: DispatchType.deliveryOrder,
        invoiceId: 'f1',
        destination: 'X',
        transferDate: '2026-12-15',
        transport: transport,
        lines: [],
      );

      final facts = dispatchRequestFacts(request, invoiceNumber: '000007');

      expect(facts, contains(('Factura', 'Nº 000007')));
      expect(facts, contains(('Fecha del traslado', '15/12/2026')));
    });

    test('con precios suma el total referencial y el peso', () {
      const request = DispatchRequest(
        type: DispatchType.dispatchGuide,
        reason: DispatchReason.sale,
        destination: 'X',
        transport: transport,
        withPrices: true,
        lines: [
          DispatchRequestLine(
            quantity: 10000000,
            unitPriceCents: 2550,
            unitWeightGrams: 1200,
          ),
          DispatchRequestLine(
            quantity: 2500000,
            unitPriceCents: 10000,
            totalWeightGrams: 12000,
          ),
        ],
      );

      expect(dispatchRequestTitle(request), 'Guía de despacho');
      expect(dispatchRequestTotalsFacts(request), [
        ('Total referencial (sin IVA)', 'Bs. 505,00'),
        ('Peso total', '24 kg'),
      ]);
      expect(
        dispatchRequestLineText(request.lines.first),
        '10 · Bs. 25,50 c/u · 12 kg',
      );
    });

    test('la linea lleva cantidad, unidad y descripcion', () {
      expect(
        dispatchRequestLineText(
          const DispatchRequestLine(
            quantity: 2500000,
            unit: 'KG',
            description: 'Tornillos',
          ),
        ),
        '2,5 KG · Tornillos',
      );
      expect(
        dispatchRequestLineText(
          const DispatchRequestLine(
            invoiceLine: 1,
            quantity: 4000000,
            unit: 'UND',
          ),
          invoiceDescription: 'Silla',
        ),
        '4 UND · Silla · línea 1 de la factura',
      );
    });
  });
}
