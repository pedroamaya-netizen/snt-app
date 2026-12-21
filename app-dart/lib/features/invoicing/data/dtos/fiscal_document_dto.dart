import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';

/// Pasa un monto del core (numero con dos decimales) a centimos.
///
/// El core ya aplico HALF_UP a dos decimales, asi que `round` solo absorbe el
/// error binario de `double` (218.37 * 100 = 21836.999...). Truncar daria un
/// centimo de menos.
int _cents(Object? value) => ((value! as num) * 100).round();

int? _centsOrNull(Object? value) => value == null ? null : _cents(value);

DateTime? _dateOrNull(Object? value) =>
    value is String ? DateTime.parse(value) : null;

String? _stringOrNull(Object? value) => value is String ? value : null;

/// Una parte del documento (`emisor`, `receptor`) o un contribuyente del
/// directorio, con los nombres del JSON del facturador.
class FiscalPartyDto {
  /// Crea el DTO.
  const FiscalPartyDto({
    required this.rif,
    required this.nombre,
    this.domicilio,
    this.correo,
    this.telefono,
    this.especial,
    this.condicionIva,
  });

  /// Lee el JSON; `rif` y `nombre` son obligatorios.
  factory FiscalPartyDto.fromJson(Map<String, dynamic> json) => FiscalPartyDto(
    rif: json['rif'] as String,
    nombre: json['nombre'] as String,
    domicilio: _stringOrNull(json['domicilio']),
    correo: _stringOrNull(json['correo']),
    telefono: _stringOrNull(json['telefono']),
    especial: json['especial'] is bool ? json['especial'] as bool : null,
    condicionIva: _stringOrNull(json['condicionIva']),
  );

  /// RIF, tal como viene.
  final String rif;

  /// Razon social.
  final String nombre;

  /// Domicilio fiscal.
  final String? domicilio;

  /// Correo.
  final String? correo;

  /// Telefono.
  final String? telefono;

  /// Contribuyente especial.
  final bool? especial;

  /// `ORDINARIO`, `FORMAL` o `null` (solo en `emisor`, 11/12).
  final String? condicionIva;

  /// Pasa al modelo de negocio.
  FiscalParty toEntity() => FiscalParty(
    taxId: rif,
    name: nombre,
    address: domicilio,
    email: correo,
    phone: telefono,
    special: especial,
    vatCondition: IssuerVatCondition.fromCode(condicionIva),
  );
}

/// DTO de los datos de facturacion de un contribuyente
/// (`GET /api/taxpayers/billing-parties/{rif}` de tax-payer).
class BillingPartyDto {
  /// Crea el DTO.
  const BillingPartyDto({
    required this.rif,
    required this.name,
    this.namePrefix,
    this.addressLine,
    this.phone,
    this.email,
  });

  /// Lee el JSON; `rif` y `name` son obligatorios y `fiscalAddress` puede
  /// faltar.
  factory BillingPartyDto.fromJson(Map<String, dynamic> json) {
    final address = json['fiscalAddress'];
    return BillingPartyDto(
      rif: json['rif'] as String,
      name: json['name'] as String,
      namePrefix: _stringOrNull(json['namePrefix']),
      addressLine: address is Map<String, dynamic>
          ? _stringOrNull(address['line'])
          : null,
      phone: _stringOrNull(json['phone']),
      email: _stringOrNull(json['email']),
    );
  }

  /// RIF, sin guiones.
  final String rif;

  /// Nombre, sin el prefijo.
  final String name;

  /// Prefijo del nombre (por ejemplo una razon social abreviada), si hay.
  final String? namePrefix;

  /// Linea del domicilio fiscal.
  final String? addressLine;

  /// Telefono.
  final String? phone;

  /// Correo.
  final String? email;

  /// El nombre para mostrar: `namePrefix != null ? "$namePrefix $name" : name`.
  String get displayName => namePrefix != null ? '$namePrefix $name' : name;

  /// Pasa al modelo de negocio.
  FiscalParty toEntity() => FiscalParty(
    taxId: rif,
    name: displayName,
    address: addressLine,
    email: email,
    phone: phone,
  );
}

/// DTO de un documento fiscal (`DocumentoResponse` del facturador).
class FiscalDocumentDto {
  /// Crea el DTO con el JSON ya validado.
  const FiscalDocumentDto._(this._json);

  /// Envuelve el JSON. Un campo obligatorio ausente hace que [toEntity]
  /// lance `TypeError` o `FormatException`: el repositorio lo traduce a
  /// `UnknownFailure`.
  factory FiscalDocumentDto.fromJson(Map<String, dynamic> json) =>
      FiscalDocumentDto._(json);

  final Map<String, dynamic> _json;

  /// Pasa al modelo de negocio. No lanza por un `tipo` desconocido: cae en
  /// factura; el repositorio ya descarto esos documentos antes de mapear.
  FiscalDocument toEntity() {
    final j = _json;
    final totals = j['totales']! as Map<String, dynamic>;
    final firma = j['firma'];
    final referencia = j['referencia'];
    final acuse = j['acuse'];
    final contingencia = j['contingencia'];
    final rango = j['rangoControl'];
    final leyendas = j['leyendas'];
    final guia = j['guiaReferida'];
    final code = j['tipo']! as String;
    // Un tipo desconocido no se disfraza de factura: el listado ya los
    // descarta, y el detalle lo reporta como respuesta malformada.
    final tipo =
        FiscalDocumentType.fromCode(code) ??
        (throw FormatException('Tipo de documento desconocido: $code'));
    return FiscalDocument(
      id: j['id']! as String,
      type: tipo,
      typeLabel: _stringOrNull(j['tipoEtiqueta']) ?? '',
      number: j['numero']! as String,
      controlNumber: _stringOrNull(j['numeroControl']),
      controlLegend: _stringOrNull(j['leyendaControl']),
      status: FiscalDocumentStatus.fromCode(j['estado']! as String),
      issuedAt: DateTime.parse(j['fechaEmision']! as String),
      place: _stringOrNull(j['lugarEmision']),
      issuer: FiscalPartyDto.fromJson(
        j['emisor']! as Map<String, dynamic>,
      ).toEntity(),
      receiver: FiscalPartyDto.fromJson(
        j['receptor']! as Map<String, dynamic>,
      ).toEntity(),
      lines: [
        for (final item in j['items']! as List<dynamic>)
          _line(item as Map<String, dynamic>),
      ],
      promotions: [
        // Promociones y regalos como lineas en negativo (18/12): los
        // documentos anteriores no las traen.
        if (j['promociones'] case final List<dynamic> list)
          for (final p in list)
            if (p is Map<String, dynamic>) _promotion(p),
      ],
      pricesIncludeVat: j['preciosIncluyenIva'] == true,
      paymentForm: _stringOrNull(j['formaPago']),
      paymentCondition: _stringOrNull(j['condicionPago']),
      creditDays: (j['diasCredito'] as num?)?.toInt(),
      bcvRate: (j['tasaBcv'] as num?)?.toDouble(),
      foreignEquivalentCents: _centsOrNull(j['equivalenteDivisas']),
      foreignPaidCents: _centsOrNull(j['montoDivisas']),
      validityDays: (j['vigenciaDias'] as num?)?.toInt(),
      expiresAt: _dateOrNull(j['venceEl']),
      paymentDueAt: _dateOrNull(j['vencePagoEl']),
      currencyEquivalent: _currencyEquivalent(j),
      totals: FiscalDocumentTotals(
        generalBase: _cents(totals['baseGeneral']),
        reducedBase: _cents(totals['baseReducida']),
        exempt: _cents(totals['montoExento']),
        generalVat: _cents(totals['ivaGeneral']),
        reducedVat: _cents(totals['ivaReducida']),
        totalVat: _cents(totals['ivaTotal']),
        subtotal: _cents(totals['subtotal']),
        // Con promociones (18/12) el total neto es `totalNeto`; sin ellas
        // (y en los documentos anteriores) es `total`.
        total: _centsOrNull(totals['totalNeto']) ?? _cents(totals['total']),
        igtf: _cents(totals['igtf']),
        totalToPay: _cents(totals['totalPagar']),
        // Los documentos anteriores a la alicuota A (24-nov) no los traen.
        additionalBase: _centsOrNull(totals['baseAdicional']) ?? 0,
        additionalVat: _centsOrNull(totals['ivaAdicional']) ?? 0,
        // Promociones y regalos (10/12): los anteriores no lo traen.
        discount: _centsOrNull(totals['descuento']) ?? 0,
        promotions: _centsOrNull(totals['promociones']) ?? 0,
      ),
      reference: referencia is Map<String, dynamic>
          ? _reference(referencia)
          : null,
      reason: _stringOrNull(j['motivo']),
      adjustmentType: NoteAdjustmentType.fromCode(
        _stringOrNull(j['tipoAjuste']),
      ),
      proformaId: _stringOrNull(j['proformaId']),
      invoiceId: _stringOrNull(j['facturaId']),
      signature: firma is Map<String, dynamic> ? _signature(firma) : null,
      fingerprint: _stringOrNull(j['huella']),
      qrUrl: _stringOrNull(j['qrUrl']),
      receiptId: acuse is Map<String, dynamic>
          ? _stringOrNull(acuse['id'])
          : null,
      receiptStatus: acuse is Map<String, dynamic>
          ? _stringOrNull(acuse['estado'])
          : null,
      controlRangeFrom: rango is Map<String, dynamic>
          ? _stringOrNull(rango['desde'])
          : null,
      controlAssignedAt: _dateOrNull(j['fechaAsignacionControl']),
      controlRangeTo: rango is Map<String, dynamic>
          ? _stringOrNull(rango['hasta'])
          : null,
      legends: leyendas is List<dynamic>
          ? [
              for (final l in leyendas)
                if (l is String && l.isNotEmpty) l,
            ]
          : const [],
      dispatchGuide: guia is Map<String, dynamic> ? _guide(guia) : null,
      contingency: contingencia is Map<String, dynamic>
          ? FiscalDocumentContingency(
              paperDate: contingencia['fechaPapel']! as String,
              registeredAt: DateTime.parse(
                contingencia['registradaEl']! as String,
              ),
            )
          : null,
    );
  }

  /// La moneda de referencia (11/12), solo si vienen la moneda, la tasa, la
  /// fecha valor y el total a pagar; los documentos anteriores la traen nula.
  static CurrencyEquivalent? _currencyEquivalent(Map<String, dynamic> j) {
    final currency = _stringOrNull(j['monedaReferencia']);
    final rate = j['tasaReferencia'];
    final valueDate = _stringOrNull(j['fechaValorReferencia']);
    final toPay = j['totalPagarReferencia'];
    if (currency == null || rate is! num || rate <= 0) return null;
    if (valueDate == null || toPay is! num) return null;
    final toPayCents = _cents(toPay);
    return CurrencyEquivalent(
      currency: currency,
      rate: rate.toDouble(),
      valueDate: DateTime.parse(valueDate),
      totalCents: _centsOrNull(j['totalReferencia']) ?? toPayCents,
      totalToPayCents: toPayCents,
    );
  }

  static DocumentPromotion _promotion(Map<String, dynamic> p) =>
      DocumentPromotion(
        description: _stringOrNull(p['descripcion']) ?? '',
        amountCents: _cents(p['monto']),
        giftLine: (p['lineaRegalo'] as num?)?.toInt() ?? 0,
      );

  static FiscalDocumentLine _line(Map<String, dynamic> item) =>
      FiscalDocumentLine(
        line: (item['linea']! as num).toInt(),
        description: item['descripcion']! as String,
        quantity: (item['cantidad']! as num).toDouble(),
        unitPriceCents: _cents(item['precio']),
        rateCode: item['alicuota']! as String,
        rateLabel: _stringOrNull(item['alicuotaEtiqueta']) ?? '',
        amountCents: _cents(item['monto']),
        discountCents: _centsOrNull(item['descuento']),
        discountDescription: _stringOrNull(item['descuentoDescripcion']),
      );

  static FiscalDocumentReference _reference(Map<String, dynamic> ref) {
    final tipo = ref['tipo'];
    return FiscalDocumentReference(
      id: ref['id']! as String,
      type: tipo is String ? FiscalDocumentType.fromCode(tipo) : null,
      number: ref['numero']! as String,
      controlNumber: _stringOrNull(ref['numeroControl']),
      issuedAt: DateTime.parse(ref['fechaEmision']! as String),
      totalCents: _centsOrNull(ref['total']),
    );
  }

  /// El despacho citado (`guiaReferida`, con `tipo` desde el flujo unico).
  /// La proforma lo manda resuelto; si solo trae el id, el numero queda
  /// vacio. Sin `tipo` (core anterior) queda `null`: era una guia.
  static DispatchDocumentRef _guide(Map<String, dynamic> guia) =>
      DispatchDocumentRef(
        id: guia['id']! as String,
        number: _stringOrNull(guia['numero']) ?? '',
        controlNumber: _stringOrNull(guia['numeroControl']),
        issuedAt: DateTime.parse(guia['fechaEmision']! as String),
        dispatchType: DispatchType.fromCode(_stringOrNull(guia['tipo'])),
      );

  static FiscalDocumentSignature _signature(Map<String, dynamic> firma) =>
      FiscalDocumentSignature(
        certificateSerial: firma['certificado']! as String,
        signer: firma['firmante']! as String,
        method: firma['metodo']! as String,
        signedAt: DateTime.parse(firma['fecha']! as String),
      );
}
