// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Ordenes de entrega y guias de despacho (core-facturador, 11/12).
///
/// Amparan el traslado de mercancia, sin IVA. Desde el flujo unico (15/12)
/// la orden y la guia siguen las mismas reglas: el tipo solo cambia el
/// nombre y la serie del numero. Llevan precio referencial segun el motivo
/// y peso segun la unidad. Se escriben a mano, sin freezed, porque tienen
/// listas (freezed 3.2.5 no compila con colecciones).
library;

/// Que documento de despacho es (`tipo`).
enum DispatchType {
  /// Orden de entrega. Desde el flujo unico, las mismas reglas que la guia.
  deliveryOrder('ORDEN_ENTREGA', 'Orden de entrega'),

  /// Guia de despacho. Desde el flujo unico, las mismas reglas que la orden.
  dispatchGuide('GUIA_DESPACHO', 'Guía de despacho');

  const DispatchType(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// El tipo de [code], o `null` si esta version no lo conoce.
  static DispatchType? fromCode(String? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// El `estado` de antes del flujo unico, que el core sigue mandando
/// derivado: `ENTREGADA` si se entrego; si no, `PENDIENTE_FACTURAR` o
/// `FACTURADA` (tambien para lo que no se factura). Sirve para el filtro del
/// listado; el detalle lee [DispatchValidity], [DispatchBilling] y la fecha
/// de entrega.
enum DispatchStatus {
  /// Venta sin factura que espera su factura.
  pendingInvoice('PENDIENTE_FACTURAR', 'Pendiente de facturar'),

  /// Facturada, o sin venta que facturar, y sin entregar.
  invoiced('FACTURADA', 'Facturada'),

  /// La mercancia llego.
  delivered('ENTREGADA', 'Entregada');

  const DispatchStatus(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// El estado de [code], o `null` si esta version no lo conoce.
  static DispatchStatus? fromCode(String? code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}

/// Si el despacho sigue vigente (`vigencia`, flujo unico).
enum DispatchValidity {
  /// Emitido y vigente.
  issued('EMITIDA', 'Vigente'),

  /// Anulado: se conserva, pero ya no ampara nada.
  voided('ANULADA', 'Anulada');

  const DispatchValidity(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// La vigencia de [code], o `null` si esta version no la conoce.
  static DispatchValidity? fromCode(String? code) {
    for (final validity in values) {
      if (validity.code == code) return validity;
    }
    return null;
  }
}

/// Si el despacho se factura (`facturacion`, flujo unico): nace [invoiced]
/// con factura, [pending] en una venta sin factura y [notApplicable] con
/// cualquier otro motivo.
enum DispatchBilling {
  /// Sin venta: no se factura (traslado, consignacion, reparacion...).
  notApplicable('NO_APLICA', 'No aplica'),

  /// Venta sin factura: espera la factura que lo cite.
  pending('PENDIENTE', 'Pendiente de facturar'),

  /// Nacio de una factura o una factura ya lo cito.
  invoiced('FACTURADA', 'Facturada');

  const DispatchBilling(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// La facturacion de [code], o `null` si esta version no la conoce.
  static DispatchBilling? fromCode(String? code) {
    for (final billing in values) {
      if (billing.code == code) return billing;
    }
    return null;
  }
}

/// Por que se traslada la mercancia (`motivo`).
enum DispatchReason {
  /// Venta.
  sale('VENTA', 'Venta'),

  /// Consignacion.
  consignment('CONSIGNACION', 'Consignación'),

  /// Traslado entre almacenes.
  warehouseTransfer('TRASLADO_ALMACENES', 'Traslado entre almacenes'),

  /// Reparacion.
  repair('REPARACION', 'Reparación'),

  /// Devolucion.
  giveBack('DEVOLUCION', 'Devolución'),

  /// Otro: exige `motivoDescripcion`.
  other('OTRO', 'Otro');

  const DispatchReason(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// El motivo de [code], o `null` si esta version no lo conoce.
  static DispatchReason? fromCode(String? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// El tipo de vehiculo del traslado y el grado de licencia que exige (regla
/// recibida el 16/12/2026: Ley de Transporte Terrestre, art. 67 y su
/// Reglamento; cita sin verificar contra la Gaceta, por confirmar con
/// Tributario). El core valida el tipo y fija la licencia; la app la muestra
/// al elegir.
enum VehicleType {
  /// Moto.
  motorcycle('MOTO', 'Moto', '2DA'),

  /// Automovil.
  car('AUTOMOVIL', 'Automóvil', '3RA'),

  /// Camioneta o pick-up, hasta 2.500 kg.
  pickup('CAMIONETA', 'Camioneta / pick-up (hasta 2.500 kg)', '3RA'),

  /// Van o furgoneta, hasta 2.500 kg.
  van('VAN', 'Van / furgoneta (hasta 2.500 kg)', '3RA'),

  /// Camion ligero, de 2.500 a 6.000 kg.
  lightTruck('CAMION_LIGERO', 'Camión ligero (2.500 a 6.000 kg)', '4TA'),

  /// Camion pesado, mas de 6.000 kg.
  heavyTruck('CAMION', 'Camión pesado (más de 6.000 kg)', '5TA'),

  /// Gandola o tractocamion.
  semiTrailer('GANDOLA', 'Gandola / tractocamión', '5TA');

  const VehicleType(this.code, this.label, this.license);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// La licencia que exige: `2DA`, `3RA`, `4TA` o `5TA`.
  final String license;

  /// El tipo de [code], o `null` si esta version no lo conoce.
  static VehicleType? fromCode(String? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// Cuanto se entrego de una factura (`estado` de la seccion de despachos).
enum DeliveryStatus {
  /// Ninguna orden ni guia todavia.
  none('SIN_ENTREGAS', 'Sin entregas'),

  /// Parte de la mercancia ya salio.
  partial('PARCIAL', 'Entrega parcial'),

  /// Toda la mercancia facturada ya salio.
  complete('COMPLETA', 'Entrega completa');

  const DeliveryStatus(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// Como se lee en la app.
  final String label;

  /// El estado de [code], o `null` si esta version no lo conoce.
  static DeliveryStatus? fromCode(String? code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}

/// Una cantidad de mercancia con hasta seis decimales, como millonesimas
/// enteras: `2.5` es `2500000`. Asi se compara y se resta sin errores de
/// coma flotante.
typedef QuantityMicros = int;

/// Millonesimas en una unidad.
const QuantityMicros quantityScale = 1000000;

/// Un peso en gramos enteros: el core lo da en kg con hasta tres decimales,
/// asi que `1.2` kg es `1200`.
typedef WeightGrams = int;

/// Gramos en un kilogramo.
const WeightGrams gramsPerKg = 1000;

/// El emisor o el destinatario del despacho.
class DispatchParty {
  /// Crea la parte.
  const DispatchParty({required this.taxId, required this.name, this.address});

  /// RIF, tal cual lo manda el core.
  final String taxId;

  /// Nombre o razon social.
  final String name;

  /// Domicilio; solo el del emisor.
  final String? address;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchParty &&
          other.taxId == taxId &&
          other.name == name &&
          other.address == address;

  @override
  int get hashCode => Object.hash(taxId, name, address);
}

/// El transporte del traslado.
class DispatchTransport {
  /// Crea el transporte.
  const DispatchTransport({
    required this.plate,
    required this.driverId,
    required this.driverName,
    this.vehicle,
    this.vehicleType,
    this.vehicleBrand,
    this.vehicleModel,
    this.transportNumber,
    this.driverLicense,
    this.driverContact,
  });

  /// Placa del vehiculo.
  final String plate;

  /// Descripcion del vehiculo, opcional.
  final String? vehicle;

  /// Tipo de vehiculo: de el sale la licencia que se exige (21/12).
  final VehicleType? vehicleType;

  /// Marca del vehiculo, opcional (18/12).
  final String? vehicleBrand;

  /// Modelo del vehiculo, opcional (18/12).
  final String? vehicleModel;

  /// Numero de transporte, opcional (18/12).
  final String? transportNumber;

  /// Cedula del conductor.
  final String driverId;

  /// Nombre del conductor.
  final String driverName;

  /// Tipo de licencia del conductor, opcional (18/12).
  final String? driverLicense;

  /// Numero de contacto del conductor, opcional (18/12).
  final String? driverContact;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchTransport &&
          other.plate == plate &&
          other.vehicle == vehicle &&
          other.vehicleType == vehicleType &&
          other.vehicleBrand == vehicleBrand &&
          other.vehicleModel == vehicleModel &&
          other.transportNumber == transportNumber &&
          other.driverId == driverId &&
          other.driverName == driverName &&
          other.driverLicense == driverLicense &&
          other.driverContact == driverContact;

  @override
  int get hashCode => Object.hash(
    plate,
    vehicle,
    vehicleType,
    vehicleBrand,
    vehicleModel,
    transportNumber,
    driverId,
    driverName,
    driverLicense,
    driverContact,
  );
}

/// Una linea del despacho: cuanto, de que y en que unidad; el precio
/// referencial (sin IVA) si el documento lleva precios y el peso si se
/// informo.
class DispatchLine {
  /// Crea la linea.
  const DispatchLine({
    required this.line,
    required this.quantity,
    required this.unit,
    required this.description,
    this.invoiceLine,
    this.unitPriceCents,
    this.subtotalCents,
    this.unitWeightGrams,
    this.totalWeightGrams,
    this.weightGrams,
  });

  /// Numero de linea del despacho, desde 1.
  final int line;

  /// La linea de la factura que ampara; solo en el despacho que nace de una
  /// factura.
  final int? invoiceLine;

  /// Cantidad, en millonesimas.
  final QuantityMicros quantity;

  /// Unidad (`UND`, `KG`...).
  final String unit;

  /// Descripcion del bien.
  final String description;

  /// Precio unitario referencial en centimos de bolivar, sin IVA; `null` si
  /// el documento no lleva precios.
  final int? unitPriceCents;

  /// Cantidad por precio, en centimos (lo calcula el core).
  final int? subtotalCents;

  /// Peso unitario informado.
  final WeightGrams? unitWeightGrams;

  /// Peso total informado (bascula): si viene, manda.
  final WeightGrams? totalWeightGrams;

  /// Peso efectivo de la linea (`pesoKg`): el total, o cantidad por
  /// unitario; `null` sin peso.
  final WeightGrams? weightGrams;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchLine &&
          other.line == line &&
          other.invoiceLine == invoiceLine &&
          other.quantity == quantity &&
          other.unit == unit &&
          other.description == description &&
          other.unitPriceCents == unitPriceCents &&
          other.subtotalCents == subtotalCents &&
          other.unitWeightGrams == unitWeightGrams &&
          other.totalWeightGrams == totalWeightGrams &&
          other.weightGrams == weightGrams;

  @override
  int get hashCode => Object.hash(
    line,
    invoiceLine,
    quantity,
    unit,
    description,
    unitPriceCents,
    subtotalCents,
    unitWeightGrams,
    totalWeightGrams,
    weightGrams,
  );
}

/// Un documento citado por numero: la factura de un despacho o el despacho
/// (orden o guia) que cita una factura.
class DispatchDocumentRef {
  /// Crea la referencia.
  const DispatchDocumentRef({
    required this.id,
    required this.number,
    required this.issuedAt,
    this.controlNumber,
    this.dispatchType,
  });

  /// Id del documento en el core.
  final String id;

  /// Su numero.
  final String number;

  /// Su numero de control.
  final String? controlNumber;

  /// Cuando se emitio.
  final DateTime issuedAt;

  /// En el despacho que cita una factura, si es orden o guia
  /// (`guiaReferida.tipo`); `null` si el core no lo manda (antes del flujo
  /// unico solo se citaban guias).
  final DispatchType? dispatchType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchDocumentRef &&
          other.id == id &&
          other.number == number &&
          other.controlNumber == controlNumber &&
          other.issuedAt == issuedAt &&
          other.dispatchType == dispatchType;

  @override
  int get hashCode =>
      Object.hash(id, number, controlNumber, issuedAt, dispatchType);
}

/// La firma del despacho, como la de los demas documentos.
class DispatchSignature {
  /// Crea la firma.
  const DispatchSignature({
    required this.certificateSerial,
    required this.signer,
    required this.method,
    required this.signedAt,
  });

  /// Serie del certificado.
  final String certificateSerial;

  /// Quien firmo.
  final String signer;

  /// Metodo: `PIN` o `DISPOSITIVO`.
  final String method;

  /// Cuando.
  final DateTime signedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchSignature &&
          other.certificateSerial == certificateSerial &&
          other.signer == signer &&
          other.method == method &&
          other.signedAt == signedAt;

  @override
  int get hashCode => Object.hash(certificateSerial, signer, method, signedAt);
}

/// Una orden de entrega o guia de despacho emitida (`DespachoResponse`).
class Dispatch {
  /// Crea el despacho.
  const Dispatch({
    required this.id,
    required this.type,
    required this.number,
    required this.status,
    required this.billing,
    required this.issuedAt,
    required this.issuer,
    required this.recipient,
    required this.destination,
    required this.transport,
    required this.lines,
    this.validity = DispatchValidity.issued,
    this.typeLabel,
    this.controlNumber,
    this.controlLegend,
    this.controlRangeFrom,
    this.controlRangeTo,
    this.controlAssignedAt,
    this.transferDate,
    this.reason,
    this.reasonLabel,
    this.reasonDescription,
    this.invoice,
    this.invoicedAt,
    this.deliveredAt,
    this.voidedAt,
    this.voidReason,
    this.withPrices = false,
    this.referenceTotalCents,
    this.totalWeightGrams,
    this.signature,
    this.fingerprint,
    this.legends = const [],
  });

  /// Id en el core.
  final String id;

  /// Orden o guia.
  final DispatchType type;

  /// La etiqueta del core (`tipoEtiqueta`), si la manda.
  final String? typeLabel;

  /// Numero propio por tipo (`000001`).
  final String number;

  /// Numero de control, de la serie comun con facturas y notas.
  final String? controlNumber;

  /// El numero de control con su leyenda, como lo arma el core.
  final String? controlLegend;

  /// Primer numero de control del bloque del emisor.
  final String? controlRangeFrom;

  /// Ultimo numero de control del bloque.
  final String? controlRangeTo;

  /// Cuando se genero el bloque del numero de control.
  final DateTime? controlAssignedAt;

  /// El `estado` derivado de antes (para el filtro del listado).
  final DispatchStatus status;

  /// Si sigue vigente o se anulo.
  final DispatchValidity validity;

  /// Si se factura y en que va.
  final DispatchBilling billing;

  /// Cuando se emitio.
  final DateTime issuedAt;

  /// Fecha del traslado (`AAAA-MM-DD`), tal cual.
  final String? transferDate;

  /// Quien despacha.
  final DispatchParty issuer;

  /// A quien va.
  final DispatchParty recipient;

  /// Direccion de destino.
  final String destination;

  /// Motivo del traslado, o `null` si el core manda uno desconocido.
  final DispatchReason? reason;

  /// La etiqueta del motivo del core (`motivoEtiqueta`).
  final String? reasonLabel;

  /// Descripcion del motivo `OTRO`.
  final String? reasonDescription;

  /// Vehiculo y conductor.
  final DispatchTransport transport;

  /// Lo que se traslada.
  final List<DispatchLine> lines;

  /// La factura de la que nacio o la que lo cito; nula si no tiene.
  final DispatchDocumentRef? invoice;

  /// Cuando quedo facturado por la factura que lo cito.
  final DateTime? invoicedAt;

  /// Cuando se marco entregado.
  final DateTime? deliveredAt;

  /// Cuando se anulo.
  final DateTime? voidedAt;

  /// Por que se anulo.
  final String? voidReason;

  /// Si lleva precios referenciales (`conPrecios`).
  final bool withPrices;

  /// La suma de los subtotales, en centimos; `null` sin precios.
  final int? referenceTotalCents;

  /// La suma de los pesos efectivos; `null` si ninguna linea trae peso.
  final WeightGrams? totalWeightGrams;

  /// La firma.
  final DispatchSignature? signature;

  /// Huella del XML firmado.
  final String? fingerprint;

  /// El pie, en orden y tal cual (providencia, SENIAT, rango de control).
  final List<String> legends;

  /// El motivo para leer: la etiqueta del core o la del motivo conocido.
  String get reasonText => reasonLabel ?? reason?.label ?? '';

  /// Si nacio de una factura: sus lineas nombran la linea de la factura. El
  /// que una factura cito despues no las nombra.
  bool get bornFromInvoice => lines.any((l) => l.invoiceLine != null);

  /// Si esta anulado.
  bool get isVoided => validity == DispatchValidity.voided;

  /// Si ya se entrego.
  bool get isDelivered =>
      deliveredAt != null || status == DispatchStatus.delivered;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Dispatch) return false;
    return other.id == id &&
        other.type == type &&
        other.typeLabel == typeLabel &&
        other.number == number &&
        other.controlNumber == controlNumber &&
        other.controlLegend == controlLegend &&
        other.controlRangeFrom == controlRangeFrom &&
        other.controlRangeTo == controlRangeTo &&
        other.controlAssignedAt == controlAssignedAt &&
        other.status == status &&
        other.validity == validity &&
        other.billing == billing &&
        other.issuedAt == issuedAt &&
        other.transferDate == transferDate &&
        other.issuer == issuer &&
        other.recipient == recipient &&
        other.destination == destination &&
        other.reason == reason &&
        other.reasonLabel == reasonLabel &&
        other.reasonDescription == reasonDescription &&
        other.transport == transport &&
        _sameList(other.lines, lines) &&
        other.invoice == invoice &&
        other.invoicedAt == invoicedAt &&
        other.deliveredAt == deliveredAt &&
        other.voidedAt == voidedAt &&
        other.voidReason == voidReason &&
        other.withPrices == withPrices &&
        other.referenceTotalCents == referenceTotalCents &&
        other.totalWeightGrams == totalWeightGrams &&
        other.signature == signature &&
        other.fingerprint == fingerprint &&
        _sameList(other.legends, legends);
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    typeLabel,
    number,
    controlNumber,
    controlLegend,
    controlRangeFrom,
    controlRangeTo,
    controlAssignedAt,
    status,
    validity,
    billing,
    issuedAt,
    transferDate,
    issuer,
    recipient,
    destination,
    reason,
    reasonLabel,
    reasonDescription,
    transport,
    Object.hashAll(lines),
    invoice,
    invoicedAt,
    deliveredAt,
    voidedAt,
    voidReason,
    withPrices,
    referenceTotalCents,
    totalWeightGrams,
    signature,
    fingerprint,
    Object.hashAll(legends),
  ]);
}

/// Lo facturado, entregado y pendiente de una linea de la factura.
class InvoiceDeliveryLine {
  /// Crea la linea.
  const InvoiceDeliveryLine({
    required this.line,
    required this.description,
    required this.invoiced,
    required this.delivered,
    required this.pending,
  });

  /// Numero de linea de la factura.
  final int line;

  /// Descripcion de la linea.
  final String description;

  /// Cantidad facturada.
  final QuantityMicros invoiced;

  /// Lo que ya ampararon sus ordenes y guias.
  final QuantityMicros delivered;

  /// Lo que falta por entregar.
  final QuantityMicros pending;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceDeliveryLine &&
          other.line == line &&
          other.description == description &&
          other.invoiced == invoiced &&
          other.delivered == delivered &&
          other.pending == pending;

  @override
  int get hashCode =>
      Object.hash(line, description, invoiced, delivered, pending);
}

/// El despacho de la mercancia de una factura: lo pendiente por linea y sus
/// ordenes y guias (`GET /documentos/{id}/despachos`; el arreglo se sigue
/// llamando `ordenes` y trae las dos, tambien la que la factura cita).
class InvoiceDeliveries {
  /// Crea la seccion.
  const InvoiceDeliveries({
    required this.invoiceId,
    required this.number,
    required this.status,
    required this.lines,
    required this.orders,
    this.controlNumber,
  });

  /// Id de la factura.
  final String invoiceId;

  /// Numero de la factura.
  final String number;

  /// Numero de control de la factura.
  final String? controlNumber;

  /// Cuanto se entrego.
  final DeliveryStatus status;

  /// Lo pendiente de cada linea.
  final List<InvoiceDeliveryLine> lines;

  /// Las ordenes y guias de la factura.
  final List<Dispatch> orders;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceDeliveries &&
          other.invoiceId == invoiceId &&
          other.number == number &&
          other.controlNumber == controlNumber &&
          other.status == status &&
          _sameList(other.lines, lines) &&
          _sameList(other.orders, orders);

  @override
  int get hashCode => Object.hash(
    invoiceId,
    number,
    controlNumber,
    status,
    Object.hashAll(lines),
    Object.hashAll(orders),
  );
}

/// Una linea de la solicitud de despacho.
class DispatchRequestLine {
  /// Crea la linea.
  const DispatchRequestLine({
    required this.quantity,
    this.invoiceLine,
    this.unit,
    this.description,
    this.unitPriceCents,
    this.unitWeightGrams,
    this.totalWeightGrams,
  });

  /// La linea de la factura (solo en el despacho de una factura).
  final int? invoiceLine;

  /// Cantidad, en millonesimas; mayor que cero.
  final QuantityMicros quantity;

  /// Unidad; `null` no viaja.
  final String? unit;

  /// Descripcion; en el despacho de una factura la copia el core y puede ir
  /// `null`.
  final String? description;

  /// Precio unitario en centimos, sin IVA; `null` no viaja. Con factura el
  /// core lo copia de ella e ignora este.
  final int? unitPriceCents;

  /// Peso unitario; `null` no viaja.
  final WeightGrams? unitWeightGrams;

  /// Peso total de la linea (bascula); si viaja, manda.
  final WeightGrams? totalWeightGrams;

  /// El peso efectivo, como lo calcula el core: el total o, si no, cantidad
  /// por unitario (mitad hacia arriba). `null` sin peso.
  WeightGrams? get weightGrams {
    if (totalWeightGrams case final total?) return total;
    final unitWeight = unitWeightGrams;
    if (unitWeight == null) return null;
    return (quantity * unitWeight + quantityScale ~/ 2) ~/ quantityScale;
  }

  /// Cantidad por precio, en centimos (mitad hacia arriba); `null` sin
  /// precio.
  int? get subtotalCents {
    final price = unitPriceCents;
    if (price == null) return null;
    return (quantity * price + quantityScale ~/ 2) ~/ quantityScale;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchRequestLine &&
          other.invoiceLine == invoiceLine &&
          other.quantity == quantity &&
          other.unit == unit &&
          other.description == description &&
          other.unitPriceCents == unitPriceCents &&
          other.unitWeightGrams == unitWeightGrams &&
          other.totalWeightGrams == totalWeightGrams;

  @override
  int get hashCode => Object.hash(
    invoiceLine,
    quantity,
    unit,
    description,
    unitPriceCents,
    unitWeightGrams,
    totalWeightGrams,
  );
}

/// Lo que se pide al emitir un despacho (`POST /despachos`), sin la firma.
///
/// Los textos van tal cual se mandan: el mismo valor entra al cuerpo y al
/// texto que firma el telefono (`dispatchSigningIntent`). `null` es que el
/// campo no viaja (y en el texto firmado va vacio).
class DispatchRequest {
  /// Crea la solicitud.
  const DispatchRequest({
    required this.type,
    required this.destination,
    required this.transport,
    required this.lines,
    this.invoiceId,
    this.issuer,
    this.recipient,
    this.reason,
    this.reasonDescription,
    this.transferDate,
    this.withPrices,
  });

  /// Orden o guia.
  final DispatchType type;

  /// La factura de la que nace (orden o guia); `null` sin factura.
  final String? invoiceId;

  /// Nombre y domicilio del emisor: obligatorio sin factura (con factura el
  /// core los toma de ella). No entra en el texto firmado.
  final DispatchParty? issuer;

  /// Destinatario: obligatorio sin factura, salvo en el traslado entre
  /// almacenes (el core pone al emisor).
  final DispatchParty? recipient;

  /// Direccion de destino, hasta 250.
  final String destination;

  /// Motivo: obligatorio sin factura; con factura es la venta.
  final DispatchReason? reason;

  /// Descripcion del motivo `OTRO`.
  final String? reasonDescription;

  /// Fecha del traslado `AAAA-MM-DD`; sin ella el core pone hoy.
  final String? transferDate;

  /// Vehiculo y conductor.
  final DispatchTransport transport;

  /// Lo que se traslada, en orden.
  final List<DispatchRequestLine> lines;

  /// `conPrecios`: si las lineas llevan precio (todas o ninguna);
  /// `null` si no se declara (el QR sin `cp`, o el despacho de una factura,
  /// cuyo precio copia el core): no viaja en el cuerpo y en la intencion es
  /// `false`.
  final bool? withPrices;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DispatchRequest &&
          other.type == type &&
          other.invoiceId == invoiceId &&
          other.issuer == issuer &&
          other.recipient == recipient &&
          other.destination == destination &&
          other.reason == reason &&
          other.reasonDescription == reasonDescription &&
          other.transferDate == transferDate &&
          other.transport == transport &&
          _sameList(other.lines, lines) &&
          other.withPrices == withPrices;

  @override
  int get hashCode => Object.hash(
    type,
    invoiceId,
    issuer,
    recipient,
    destination,
    reason,
    reasonDescription,
    transferDate,
    transport,
    Object.hashAll(lines),
    withPrices,
  );
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
