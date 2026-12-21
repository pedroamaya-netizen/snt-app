/// Documentos fiscales del facturador: facturas, notas y proformas.
///
/// Todos los montos de dinero van en **centimos** (`int`): el core manda
/// numeros con dos decimales y sumar `double` acumula error de redondeo, que
/// en un documento fiscal no se tolera. Para mostrarlos, [formatCents].
library;

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';

// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Tipo de documento fiscal.
enum FiscalDocumentType {
  /// Factura.
  invoice('FACTURA'),

  /// Nota de credito.
  creditNote('NOTA_CREDITO'),

  /// Nota de debito.
  debitNote('NOTA_DEBITO'),

  /// Proforma (todavia no es un documento fiscal).
  proforma('PROFORMA');

  const FiscalDocumentType(this.code);

  /// Codigo que usa el facturador en `tipo`.
  final String code;

  /// El tipo de [code], o `null` si el facturador manda uno que no conocemos.
  static FiscalDocumentType? fromCode(String code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// Estado de un documento fiscal.
enum FiscalDocumentStatus {
  /// Emitido y firmado.
  issued('EMITIDO'),

  /// Anulado por una nota de credito.
  annulled('ANULADO'),

  /// Proforma vigente: todavia se puede convertir en factura.
  proformaOpen('PROFORMA_VIGENTE'),

  /// Proforma ya convertida en factura.
  proformaConverted('PROFORMA_CONVERTIDA'),

  /// Proforma vencida.
  proformaExpired('PROFORMA_VENCIDA'),

  /// Un estado que esta version no conoce.
  unknown('');

  const FiscalDocumentStatus(this.code);

  /// Codigo que usa el facturador en `estado`.
  final String code;

  /// El estado de [code]; cualquier otro valor da [unknown], nunca lanza.
  static FiscalDocumentStatus fromCode(String code) {
    for (final status in values) {
      if (status != unknown && status.code == code) return status;
    }
    return unknown;
  }
}

/// Desde que lado se consultan los documentos del contribuyente.
enum DocumentDirection {
  /// Los que emitio el contribuyente (consulta `emisorRif`).
  issued,

  /// Los que recibio de un proveedor (consulta `receptorRif`).
  received,
}

/// Condicion del emisor ante el IVA, segun su RIF en el padron del SENIAT
/// (`emisor.condicionIva`). El core la guarda al emitir; la app nunca la
/// elige ni la envia.
enum IssuerVatCondition {
  /// `ORDINARIO`.
  ordinary('ORDINARIO'),

  /// `FORMAL`: sus documentos no dan derecho a credito fiscal y llevan la
  /// leyenda «CONTRIBUYENTE FORMAL · SIN DERECHO A CRÉDITO FISCAL».
  formal('FORMAL');

  const IssuerVatCondition(this.code);

  /// Codigo del core.
  final String code;

  /// La condicion de [code], o `null` si no viene o no se conoce (el padron
  /// no respondio al emitir).
  static IssuerVatCondition? fromCode(String? code) {
    for (final c in values) {
      if (c.code == code) return c;
    }
    return null;
  }
}

/// Una parte del documento (emisor o receptor); tambien sirve como entrada
/// del directorio de contribuyentes.
class FiscalParty {
  /// Crea la parte.
  const FiscalParty({
    required this.taxId,
    required this.name,
    this.address,
    this.email,
    this.phone,
    this.special,
    this.vatCondition,
  });

  /// RIF tal como lo manda el servidor (el mock local lo trae con guiones).
  final String taxId;

  /// Razon social o nombre.
  final String name;

  /// Domicilio fiscal.
  final String? address;

  /// Correo de contacto.
  final String? email;

  /// Telefono de contacto.
  final String? phone;

  /// Si es contribuyente especial, cuando el servidor lo dice.
  final bool? special;

  /// Condicion ante el IVA del emisor (solo en `emisor`); `null` sin dato.
  final IssuerVatCondition? vatCondition;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalParty &&
          other.taxId == taxId &&
          other.name == name &&
          other.address == address &&
          other.email == email &&
          other.phone == phone &&
          other.special == special &&
          other.vatCondition == vatCondition;

  @override
  int get hashCode =>
      Object.hash(taxId, name, address, email, phone, special, vatCondition);
}

/// Una linea del documento.
class FiscalDocumentLine {
  /// Crea la linea.
  const FiscalDocumentLine({
    required this.line,
    required this.description,
    required this.quantity,
    required this.unitPriceCents,
    required this.rateCode,
    required this.rateLabel,
    required this.amountCents,
    this.discountCents,
    this.discountDescription,
  });

  /// Numero de linea, desde 1.
  final int line;

  /// Descripcion del bien o servicio.
  final String description;

  /// Cantidad (admite decimales).
  final double quantity;

  /// Precio unitario en centimos.
  final int unitPriceCents;

  /// Codigo de alicuota: `G`, `R`, `E`...
  final String rateCode;

  /// Texto de la alicuota para mostrar: «16 % (general)».
  final String rateLabel;

  /// Monto de la linea en centimos, sin rebajar el descuento.
  final int amountCents;

  /// Promocion o regalo de la linea (10/12), en centimos; `null` sin
  /// descuento y en los documentos anteriores.
  final int? discountCents;

  /// Texto con que sale el descuento; `null` sin descuento.
  final String? discountDescription;

  /// El monto de la linea ya rebajado el descuento.
  int get netCents => amountCents - (discountCents ?? 0);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalDocumentLine &&
          other.line == line &&
          other.description == description &&
          other.quantity == quantity &&
          other.unitPriceCents == unitPriceCents &&
          other.rateCode == rateCode &&
          other.rateLabel == rateLabel &&
          other.amountCents == amountCents &&
          other.discountCents == discountCents &&
          other.discountDescription == discountDescription;

  @override
  int get hashCode => Object.hash(
    line,
    description,
    quantity,
    unitPriceCents,
    rateCode,
    rateLabel,
    amountCents,
    discountCents,
    discountDescription,
  );
}

/// Totales del documento; todo en centimos.
class FiscalDocumentTotals {
  /// Crea los totales.
  const FiscalDocumentTotals({
    required this.generalBase,
    required this.reducedBase,
    required this.exempt,
    required this.generalVat,
    required this.reducedVat,
    required this.totalVat,
    required this.subtotal,
    required this.total,
    required this.igtf,
    required this.totalToPay,
    this.additionalBase = 0,
    this.additionalVat = 0,
    this.discount = 0,
    this.promotions = 0,
  });

  /// Base imponible a la alicuota general.
  final int generalBase;

  /// Base imponible a la alicuota reducida.
  final int reducedBase;

  /// Monto exento.
  final int exempt;

  /// IVA de la alicuota general.
  final int generalVat;

  /// IVA de la alicuota reducida.
  final int reducedVat;

  /// IVA total.
  final int totalVat;

  /// Subtotal antes del IVA.
  final int subtotal;

  /// Total con IVA, ya sin las promociones y regalos ([promotions]).
  final int total;

  /// Impuesto a las grandes transacciones financieras.
  final int igtf;

  /// Total a pagar (total mas IGTF).
  final int totalToPay;

  /// Base imponible a la alicuota adicional (`A`, 31 %). Cero si el
  /// documento no la usa, tambien en los emitidos antes del 24-nov-2026.
  final int additionalBase;

  /// IVA de la alicuota adicional: el 16 % general mas el 15 % adicional.
  final int additionalVat;

  /// Suma de los descuentos por linea (10/12, el contrato anterior): las
  /// bases, el subtotal, el IVA y el total ya vienen rebajados. Cero sin
  /// descuentos y en los documentos de ahora, que usan [promotions].
  final int discount;

  /// Suma de las promociones y regalos como lineas en negativo (18/12): el
  /// subtotal y el IVA no se rebajan y [total] ya viene sin ellas, o sea
  /// subtotal mas IVA menos esto. Cero sin promociones.
  final int promotions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalDocumentTotals &&
          other.generalBase == generalBase &&
          other.reducedBase == reducedBase &&
          other.exempt == exempt &&
          other.generalVat == generalVat &&
          other.reducedVat == reducedVat &&
          other.totalVat == totalVat &&
          other.subtotal == subtotal &&
          other.total == total &&
          other.igtf == igtf &&
          other.totalToPay == totalToPay &&
          other.additionalBase == additionalBase &&
          other.additionalVat == additionalVat &&
          other.discount == discount &&
          other.promotions == promotions;

  @override
  int get hashCode => Object.hash(
    generalBase,
    reducedBase,
    exempt,
    generalVat,
    reducedVat,
    totalVat,
    subtotal,
    total,
    igtf,
    totalToPay,
    additionalBase,
    additionalVat,
    discount,
    promotions,
  );
}

/// Referencia de una nota a la factura que corrige.
class FiscalDocumentReference {
  /// Crea la referencia.
  const FiscalDocumentReference({
    required this.id,
    required this.type,
    required this.number,
    required this.controlNumber,
    required this.issuedAt,
    this.totalCents,
  });

  /// Id del documento referenciado.
  final String id;

  /// Su tipo, o `null` si no lo conocemos.
  final FiscalDocumentType? type;

  /// Su numero.
  final String number;

  /// Su numero de control, si lo tiene.
  final String? controlNumber;

  /// Cuando se emitio.
  final DateTime issuedAt;

  /// Su total en centimos (con IVA, sin IGTF), para mostrarlo junto al numero
  /// en la nota. `null` si el facturador no lo manda (version anterior).
  final int? totalCents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalDocumentReference &&
          other.id == id &&
          other.type == type &&
          other.number == number &&
          other.controlNumber == controlNumber &&
          other.issuedAt == issuedAt &&
          other.totalCents == totalCents;

  @override
  int get hashCode =>
      Object.hash(id, type, number, controlNumber, issuedAt, totalCents);
}

/// La firma electronica del documento.
class FiscalDocumentSignature {
  /// Crea la firma.
  const FiscalDocumentSignature({
    required this.certificateSerial,
    required this.signer,
    required this.method,
    required this.signedAt,
  });

  /// Serie del certificado con que se firmo.
  final String certificateSerial;

  /// Quien firmo.
  final String signer;

  /// Metodo de firma: `PIN`, `BIOMETRIA`...
  final String method;

  /// Momento de la firma.
  final DateTime signedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalDocumentSignature &&
          other.certificateSerial == certificateSerial &&
          other.signer == signer &&
          other.method == method &&
          other.signedAt == signedAt;

  @override
  int get hashCode => Object.hash(certificateSerial, signer, method, signedAt);
}

/// Datos de una factura de contingencia: emitida en papel y registrada
/// despues en el sistema.
class FiscalDocumentContingency {
  /// Crea los datos de contingencia.
  const FiscalDocumentContingency({
    required this.paperDate,
    required this.registeredAt,
  });

  /// Fecha del talonario de papel, `AAAA-MM-DD`.
  final String paperDate;

  /// Cuando se registro en el sistema.
  final DateTime registeredAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiscalDocumentContingency &&
          other.paperDate == paperDate &&
          other.registeredAt == registeredAt;

  @override
  int get hashCode => Object.hash(paperDate, registeredAt);
}

/// El equivalente del documento en su moneda de referencia (11/12): la que
/// eligio el emisor, con la tasa BCV y la fecha valor que guardo el core al
/// emitir. No cambia ningun monto: el documento sigue en bolivares.
class CurrencyEquivalent {
  /// Crea el equivalente.
  const CurrencyEquivalent({
    required this.currency,
    required this.rate,
    required this.valueDate,
    required this.totalCents,
    required this.totalToPayCents,
  });

  /// Codigo de la moneda (`monedaReferencia`): `EUR`.
  final String currency;

  /// Bolivares por unidad de la moneda (`tasaReferencia`).
  final double rate;

  /// Fecha valor de la tasa (`fechaValorReferencia`), de calendario.
  final DateTime valueDate;

  /// `total` en la moneda, en centimos (`totalReferencia`).
  final int totalCents;

  /// `totalPagar` en la moneda, en centimos (`totalPagarReferencia`).
  final int totalToPayCents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CurrencyEquivalent &&
          other.currency == currency &&
          other.rate == rate &&
          other.valueDate == valueDate &&
          other.totalCents == totalCents &&
          other.totalToPayCents == totalToPayCents;

  @override
  int get hashCode =>
      Object.hash(currency, rate, valueDate, totalCents, totalToPayCents);
}

/// Un documento fiscal completo, como lo devuelve el facturador.
///
/// Es de solo lectura. Se escribe a mano, con `==` que compara las lineas
/// elemento a elemento: freezed 3.2.5 falla con colecciones (CLAUDE.md,
/// seccion 7).
class FiscalDocument {
  /// Crea el documento.
  const FiscalDocument({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.number,
    required this.status,
    required this.issuedAt,
    required this.issuer,
    required this.receiver,
    required this.lines,
    required this.pricesIncludeVat,
    required this.totals,
    this.controlNumber,
    this.controlLegend,
    this.place,
    this.paymentForm,
    this.paymentCondition,
    this.creditDays,
    this.bcvRate,
    this.foreignEquivalentCents,
    this.foreignPaidCents,
    this.validityDays,
    this.expiresAt,
    this.paymentDueAt,
    this.currencyEquivalent,
    this.reference,
    this.reason,
    this.adjustmentType,
    this.proformaId,
    this.invoiceId,
    this.signature,
    this.fingerprint,
    this.qrUrl,
    this.receiptId,
    this.receiptStatus,
    this.contingency,
    this.controlRangeFrom,
    this.controlRangeTo,
    this.controlAssignedAt,
    this.legends = const [],
    this.promotions = const [],
    this.dispatchGuide,
  });

  /// Identificador del documento.
  final String id;

  /// Tipo del documento.
  final FiscalDocumentType type;

  /// Nombre del tipo para mostrar: «Factura».
  final String typeLabel;

  /// Numero del documento.
  final String number;

  /// Numero de control (solo los fiscales).
  final String? controlNumber;

  /// Leyenda con el numero de control, lista para imprimir.
  final String? controlLegend;

  /// Estado del documento.
  final FiscalDocumentStatus status;

  /// Fecha y hora de emision.
  final DateTime issuedAt;

  /// Lugar de emision.
  final String? place;

  /// Quien emite.
  final FiscalParty issuer;

  /// Quien recibe.
  final FiscalParty receiver;

  /// Lineas del documento.
  final List<FiscalDocumentLine> lines;

  /// Si los precios ya incluyen el IVA.
  final bool pricesIncludeVat;

  /// Forma de pago (`BOLIVARES`, `DIVISAS`...).
  final String? paymentForm;

  /// Condicion de pago (`CONTADO`, `CREDITO`).
  final String? paymentCondition;

  /// Dias de credito, si la condicion es a credito.
  final int? creditDays;

  /// Tasa BCV usada para el equivalente en divisas.
  final double? bcvRate;

  /// Equivalente en divisas, en centimos de la divisa.
  final int? foreignEquivalentCents;

  /// Solo en pago mixto: lo que se paga en divisas, en centimos de dolar
  /// (`montoDivisas`). El IGTF se calcula sobre esa parte.
  final int? foreignPaidCents;

  /// Dias de vigencia (proformas).
  final int? validityDays;

  /// Cuando vence la proforma (`venceEl`): solo su vigencia, nunca el
  /// vencimiento de un pago.
  final DateTime? expiresAt;

  /// Cuando vence el pago de un documento a credito (`vencePagoEl`, desde el
  /// 11/12: emision mas `diasCredito`). `null` de contado y en documentos de
  /// un core anterior.
  final DateTime? paymentDueAt;

  /// El equivalente en la moneda de referencia; `null` en los documentos
  /// anteriores al 11/12 o sin tasa.
  final CurrencyEquivalent? currencyEquivalent;

  /// Totales en centimos.
  final FiscalDocumentTotals totals;

  /// Documento que corrige (notas de credito y debito).
  final FiscalDocumentReference? reference;

  /// Motivo de la nota.
  final String? reason;

  /// Tipo de ajuste de una nota de credito (`tipoAjuste`). `null` en la de
  /// debito, en las anteriores al 10/12 y si el core manda uno que no
  /// conocemos.
  final NoteAdjustmentType? adjustmentType;

  /// Proforma de la que salio esta factura.
  final String? proformaId;

  /// Factura en la que se convirtio esta proforma.
  final String? invoiceId;

  /// Firma electronica; las proformas no la tienen.
  final FiscalDocumentSignature? signature;

  /// Huella (hash) del documento firmado.
  final String? fingerprint;

  /// URL de verificacion que lleva el QR.
  final String? qrUrl;

  /// Id del acuse de recibo.
  final String? receiptId;

  /// Estado del acuse de recibo.
  final String? receiptStatus;

  /// Datos de contingencia; `null` si no es una factura de contingencia.
  final FiscalDocumentContingency? contingency;

  /// Primer numero de control del bloque asignado al emisor; `null` en las
  /// proformas.
  final String? controlRangeFrom;

  /// Ultimo numero de control del bloque asignado al emisor.
  final String? controlRangeTo;

  /// Cuando se asigno el numero de control (va en la representacion
  /// impresa); `null` en las proformas.
  final DateTime? controlAssignedAt;

  /// Parrafos del pie (IGTF, providencia, rango de control), en el orden en
  /// que el core los manda y para imprimirlos tal cual. Vacia en proformas.
  final List<String> legends;

  /// Las promociones y regalos como lineas en negativo (`promociones`,
  /// 18/12); vacia sin ellas y en los documentos anteriores.
  final List<DocumentPromotion> promotions;

  /// El despacho (orden o guia) que cita la proforma o la factura
  /// (`guiaReferida`, con su `tipo` desde el flujo unico); `null` si no
  /// cita ninguno.
  final DispatchDocumentRef? dispatchGuide;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FiscalDocument) return false;
    if (other.lines.length != lines.length) return false;
    for (var i = 0; i < lines.length; i++) {
      if (other.lines[i] != lines[i]) return false;
    }
    if (other.promotions.length != promotions.length) return false;
    for (var i = 0; i < promotions.length; i++) {
      if (other.promotions[i] != promotions[i]) return false;
    }
    if (other.legends.length != legends.length) return false;
    for (var i = 0; i < legends.length; i++) {
      if (other.legends[i] != legends[i]) return false;
    }
    return other.id == id &&
        other.type == type &&
        other.typeLabel == typeLabel &&
        other.number == number &&
        other.controlNumber == controlNumber &&
        other.controlLegend == controlLegend &&
        other.status == status &&
        other.issuedAt == issuedAt &&
        other.place == place &&
        other.issuer == issuer &&
        other.receiver == receiver &&
        other.pricesIncludeVat == pricesIncludeVat &&
        other.paymentForm == paymentForm &&
        other.paymentCondition == paymentCondition &&
        other.creditDays == creditDays &&
        other.bcvRate == bcvRate &&
        other.foreignEquivalentCents == foreignEquivalentCents &&
        other.foreignPaidCents == foreignPaidCents &&
        other.validityDays == validityDays &&
        other.expiresAt == expiresAt &&
        other.paymentDueAt == paymentDueAt &&
        other.currencyEquivalent == currencyEquivalent &&
        other.totals == totals &&
        other.reference == reference &&
        other.reason == reason &&
        other.adjustmentType == adjustmentType &&
        other.proformaId == proformaId &&
        other.invoiceId == invoiceId &&
        other.signature == signature &&
        other.fingerprint == fingerprint &&
        other.qrUrl == qrUrl &&
        other.receiptId == receiptId &&
        other.receiptStatus == receiptStatus &&
        other.contingency == contingency &&
        other.controlRangeFrom == controlRangeFrom &&
        other.controlRangeTo == controlRangeTo &&
        other.controlAssignedAt == controlAssignedAt &&
        other.dispatchGuide == dispatchGuide;
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    typeLabel,
    number,
    controlNumber,
    controlLegend,
    status,
    issuedAt,
    place,
    issuer,
    receiver,
    Object.hashAll(lines),
    pricesIncludeVat,
    paymentForm,
    paymentCondition,
    creditDays,
    bcvRate,
    foreignEquivalentCents,
    foreignPaidCents,
    validityDays,
    expiresAt,
    paymentDueAt,
    currencyEquivalent,
    totals,
    reference,
    reason,
    adjustmentType,
    proformaId,
    invoiceId,
    signature,
    fingerprint,
    qrUrl,
    receiptId,
    receiptStatus,
    contingency,
    controlRangeFrom,
    controlRangeTo,
    controlAssignedAt,
    Object.hashAll(legends),
    Object.hashAll(promotions),
    dispatchGuide,
  ]);
}

/// Los digitos de [cents] con separador de miles y dos decimales:
/// `141.940,00`. Siempre del valor absoluto: el signo lo pone quien pinta.
///
/// Se escribe a mano para no sumar `intl` por un solo formato; la
/// diferencia con un formato de enteros es que aca los decimales son reales.
String formatCentsDigits(int cents) {
  final abs = cents.abs();
  final digits = (abs ~/ 100).toString();
  final decimals = (abs % 100).toString().padLeft(2, '0');
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '$buffer,$decimals';
}

/// Formatea [cents] en bolivares: `Bs. 1.419,40`; un negativo lleva el signo
/// tras el simbolo: `Bs. -5,00`.
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  return 'Bs. $sign${formatCentsDigits(cents)}';
}

/// El [instant] en hora de Caracas (UTC-4, sin horario de verano), como un
/// `DateTime` en UTC cuyos campos de año, mes, dia y hora son los de Caracas.
///
/// Las fechas de los documentos se muestran siempre asi, sin depender de la
/// zona del telefono: una factura emitida a las 22:00 en Caracas no cambia de
/// dia en un telefono con otra zona.
DateTime caracasDate(DateTime instant) =>
    instant.toUtc().subtract(const Duration(hours: 4));

/// Un dia `yyyy-MM-dd` sin hora (como los manda el core en los libros) como el
/// instante de su medianoche en Caracas. `DateTime.parse` lo tomaria como
/// medianoche en la zona del telefono, y [caracasDate] lo mostraria un dia
/// antes en cualquier zona al este de Caracas (UTC incluida). Un valor con
/// hora se lee tal cual.
DateTime parseCaracasDay(String value) {
  final day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (day == null) return DateTime.parse(value);
  return DateTime.utc(
    int.parse(day[1]!),
    int.parse(day[2]!),
    int.parse(day[3]!),
    4,
  );
}

/// El [instant] como `dd/MM/yyyy` en hora de Caracas.
String formatShortDate(DateTime instant) {
  final date = caracasDate(instant);
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year.toString().padLeft(4, '0')}';
}
