import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Mapeo de `DespachoResponse` (flujo unico: `vigencia`, `facturacion`,
/// precios y pesos) y `EntregasFacturaResponse` del
/// core-facturador a las entidades, y del cuerpo de `POST /despachos`. Se
/// escribe a mano: las listas no van con freezed 3.2.5.
abstract final class DispatchDto {
  /// Un despacho. Un `tipo` o `estado` desconocido es un `FormatException`:
  /// sin ellos no se sabe que acciones ofrecer.
  static Dispatch dispatch(Map<String, dynamic> json) {
    final typeCode = json['tipo'] as String?;
    final type =
        DispatchType.fromCode(typeCode) ??
        (throw FormatException('tipo de despacho desconocido: $typeCode'));
    final statusCode = json['estado'] as String?;
    final status =
        DispatchStatus.fromCode(statusCode) ??
        (throw FormatException('estado de despacho desconocido: $statusCode'));
    final range = json['rangoControl'];
    final invoice = json['factura'];
    final signature = json['firma'];
    final legends = json['leyendas'];
    final reasonCode = _string(json['motivo']);
    final lines = [
      for (final line in json['lineas']! as List<dynamic>)
        _line(line as Map<String, dynamic>),
    ];
    final invoiceRef = invoice is Map<String, dynamic>
        ? reference(invoice)
        : null;
    return Dispatch(
      id: json['id']! as String,
      type: type,
      typeLabel: _string(json['tipoEtiqueta']),
      number: json['numero']! as String,
      controlNumber: _string(json['numeroControl']),
      controlLegend: _string(json['leyendaControl']),
      controlRangeFrom: range is Map<String, dynamic>
          ? _string(range['desde'])
          : null,
      controlRangeTo: range is Map<String, dynamic>
          ? _string(range['hasta'])
          : null,
      controlAssignedAt: range is Map<String, dynamic>
          ? _date(range['generadoEn'])
          : null,
      status: status,
      validity:
          DispatchValidity.fromCode(_string(json['vigencia'])) ??
          DispatchValidity.issued,
      billing:
          DispatchBilling.fromCode(_string(json['facturacion'])) ??
          _legacyBilling(status, invoiceRef),
      issuedAt: DateTime.parse(json['fechaEmision']! as String),
      transferDate: _string(json['fechaTraslado']),
      issuer: _party(json['emisor']! as Map<String, dynamic>),
      recipient: _party(json['destinatario']! as Map<String, dynamic>),
      destination: _string(json['direccionDestino']) ?? '',
      reason: DispatchReason.fromCode(reasonCode),
      reasonLabel: _string(json['motivoEtiqueta']),
      reasonDescription: _string(json['motivoDescripcion']),
      transport: _transport(json['transporte']! as Map<String, dynamic>),
      lines: lines,
      invoice: invoiceRef,
      invoicedAt: _date(json['facturadaEn']),
      deliveredAt: _date(json['entregadaEn']),
      voidedAt: _date(json['anuladaEn']),
      voidReason: _string(json['motivoAnulacion']),
      withPrices:
          json['conPrecios'] == true ||
          lines.any((l) => l.unitPriceCents != null),
      referenceTotalCents: _cents(json['totalReferencial']),
      totalWeightGrams: _grams(json['pesoTotalKg']),
      signature: signature is Map<String, dynamic>
          ? DispatchSignature(
              certificateSerial: _string(signature['certificado']) ?? '',
              signer: _string(signature['firmante']) ?? '',
              method: _string(signature['metodo']) ?? '',
              signedAt: DateTime.parse(signature['fecha']! as String),
            )
          : null,
      fingerprint: _string(json['huella']),
      legends: legends is List<dynamic>
          ? [
              for (final l in legends)
                if (l is String && l.isNotEmpty) l,
            ]
          : const [],
    );
  }

  /// Una lista de despachos. Los de tipo o estado desconocido se descartan:
  /// el resto de la lista sigue sirviendo.
  static List<Dispatch> dispatches(List<dynamic> json) => [
    for (final item in json)
      if (_known(item as Map<String, dynamic>)) dispatch(item),
  ];

  /// La facturacion de un core anterior al flujo unico (sin `facturacion`):
  /// la guia pendiente espera factura; lo que tiene factura esta facturado;
  /// lo demas (el traslado interno) no se factura.
  static DispatchBilling _legacyBilling(
    DispatchStatus status,
    DispatchDocumentRef? invoice,
  ) {
    if (status == DispatchStatus.pendingInvoice) return DispatchBilling.pending;
    return invoice == null
        ? DispatchBilling.notApplicable
        : DispatchBilling.invoiced;
  }

  static bool _known(Map<String, dynamic> json) =>
      DispatchType.fromCode(json['tipo'] as String?) != null &&
      DispatchStatus.fromCode(json['estado'] as String?) != null;

  /// La seccion de despachos de una factura. Un `estado` desconocido es un
  /// `FormatException`.
  static InvoiceDeliveries deliveries(Map<String, dynamic> json) {
    final code = json['estado'] as String?;
    final status =
        DeliveryStatus.fromCode(code) ??
        (throw FormatException('estado de entrega desconocido: $code'));
    return InvoiceDeliveries(
      invoiceId: json['facturaId']! as String,
      number: _string(json['numero']) ?? '',
      controlNumber: _string(json['numeroControl']),
      status: status,
      lines: [
        for (final item in json['lineas']! as List<dynamic>)
          _deliveryLine(item as Map<String, dynamic>),
      ],
      orders: dispatches(json['ordenes'] as List<dynamic>? ?? const []),
    );
  }

  /// Una factura o despacho citado: `{id, numero, numeroControl,
  /// fechaEmision}` y, en el despacho que cita una factura, `tipo`
  /// (`guiaReferida.tipo`, flujo unico).
  static DispatchDocumentRef reference(Map<String, dynamic> json) =>
      DispatchDocumentRef(
        id: json['id']! as String,
        number: _string(json['numero']) ?? '',
        controlNumber: _string(json['numeroControl']),
        issuedAt: DateTime.parse(json['fechaEmision']! as String),
        dispatchType: DispatchType.fromCode(_string(json['tipo'])),
      );

  /// El cuerpo de `POST /despachos`. Los textos van tal cual (son los mismos
  /// que firma el telefono); lo que es `null` no viaja. La cantidad, el
  /// precio y los pesos van como numero: entero si no tiene decimales.
  /// `conPrecios` viaja siempre.
  static Map<String, dynamic> requestBody(
    DispatchRequest request,
    ConversionAuthorization authorization,
  ) {
    final transport = request.transport;
    return {
      'tipo': request.type.code,
      'facturaId': ?request.invoiceId,
      if (request.issuer case final issuer?)
        'emisor': {'nombre': issuer.name, 'domicilio': ?issuer.address},
      if (request.recipient case final recipient?)
        'destinatario': {'rif': recipient.taxId, 'nombre': recipient.name},
      'direccionDestino': request.destination,
      'motivo': ?request.reason?.code,
      'motivoDescripcion': ?request.reasonDescription,
      'fechaTraslado': ?request.transferDate,
      'conPrecios': ?request.withPrices,
      'transporte': {
        'placa': transport.plate,
        'vehiculo': ?transport.vehicle,
        'tipoVehiculo': ?transport.vehicleType?.code,
        'marca': ?transport.vehicleBrand,
        'modelo': ?transport.vehicleModel,
        'numeroTransporte': ?transport.transportNumber,
        'conductorCedula': transport.driverId,
        'conductorNombre': transport.driverName,
        // La licencia sale del tipo de vehiculo; el core la vuelve a fijar.
        'licencia':
            ?(transport.vehicleType?.license ?? transport.driverLicense),
        'contacto': ?transport.driverContact,
      },
      'lineas': [
        for (final line in request.lines)
          {
            'lineaFactura': ?line.invoiceLine,
            'cantidad': quantityJson(line.quantity),
            'unidad': ?line.unit,
            'descripcion': ?line.description,
            'precioUnitario': ?_scaledJson(line.unitPriceCents, 100),
            'pesoUnitarioKg': ?_scaledJson(line.unitWeightGrams, gramsPerKg),
            'pesoTotalKg': ?_scaledJson(line.totalWeightGrams, gramsPerKg),
          },
      ],
      ...switch (authorization) {
        KeyAuthorization(:final key) => {'pin': key},
        DeviceAuthorization(:final signature) => {
          'firmaDispositivo': signature,
        },
      },
    };
  }

  /// [micros] como numero del JSON: `10` o `2.5`.
  static num quantityJson(QuantityMicros micros) => micros % quantityScale == 0
      ? micros ~/ quantityScale
      : micros / quantityScale;

  static num? _scaledJson(int? value, int scale) {
    if (value == null) return null;
    return value % scale == 0 ? value ~/ scale : value / scale;
  }

  static int? _cents(Object? value) =>
      value is num ? (value * 100).round() : null;

  static int? _grams(Object? value) =>
      value is num ? (value * gramsPerKg).round() : null;

  static DispatchParty _party(Map<String, dynamic> json) => DispatchParty(
    taxId: _string(json['rif']) ?? '',
    name: _string(json['nombre']) ?? '',
    address: _string(json['domicilio']),
  );

  static DispatchTransport _transport(Map<String, dynamic> json) =>
      DispatchTransport(
        plate: _string(json['placa']) ?? '',
        vehicle: _string(json['vehiculo']),
        vehicleType: VehicleType.fromCode(_string(json['tipoVehiculo'])),
        vehicleBrand: _string(json['marca']),
        vehicleModel: _string(json['modelo']),
        transportNumber: _string(json['numeroTransporte']),
        driverId: _string(json['conductorCedula']) ?? '',
        driverName: _string(json['conductorNombre']) ?? '',
        driverLicense: _string(json['licencia']),
        driverContact: _string(json['contacto']),
      );

  static DispatchLine _line(Map<String, dynamic> json) => DispatchLine(
    line: (json['linea']! as num).toInt(),
    invoiceLine: (json['lineaFactura'] as num?)?.toInt(),
    quantity: quantityFromJson(json['cantidad']! as num),
    unit: _string(json['unidad']) ?? '',
    description: _string(json['descripcion']) ?? '',
    unitPriceCents: _cents(json['precioUnitario']),
    subtotalCents: _cents(json['subtotal']),
    unitWeightGrams: _grams(json['pesoUnitarioKg']),
    totalWeightGrams: _grams(json['pesoTotalKg']),
    weightGrams: _grams(json['pesoKg']),
  );

  static InvoiceDeliveryLine _deliveryLine(Map<String, dynamic> json) =>
      InvoiceDeliveryLine(
        line: (json['linea']! as num).toInt(),
        description: _string(json['descripcion']) ?? '',
        invoiced: quantityFromJson(json['facturado']! as num),
        delivered: quantityFromJson(json['entregado']! as num),
        pending: quantityFromJson(json['pendiente']! as num),
      );

  static String? _string(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.parse(value) : null;
}
