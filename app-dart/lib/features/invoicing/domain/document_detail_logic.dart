import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// El [instant] en hora de Caracas: `30/10/2026, 07:31 a. m.`; con
/// [withSeconds], `30/10/2026 07:31:00 a. m.` (como en la firma del
/// documento).
String formatDateTimeLabel(DateTime instant, {bool withSeconds = false}) {
  final c = caracasDate(instant);
  final hour = c.hour % 12 == 0 ? 12 : c.hour % 12;
  final suffix = c.hour < 12 ? 'a. m.' : 'p. m.';
  final time = withSeconds
      ? '${_two(hour)}:${_two(c.minute)}:${_two(c.second)}'
      : '${_two(hour)}:${_two(c.minute)}';
  return '${formatShortDate(instant)}${withSeconds ? ' ' : ', '}$time $suffix';
}

/// El [instant] en hora de Caracas partido en fecha y hora, como los pide el
/// encabezado de la factura: (`30/10/2026`, `07:31:00 a. m.`).
(String, String) formatDateAndTime(DateTime instant) {
  final label = formatDateTimeLabel(instant, withSeconds: true);
  final space = label.indexOf(' ');
  return space < 0
      ? (label, '')
      : (label.substring(0, space), label.substring(space + 1));
}

/// Nombre del tipo de documento: `Nota de crédito`.
String documentKindName(FiscalDocumentType type) => switch (type) {
  FiscalDocumentType.invoice => 'Factura',
  FiscalDocumentType.creditNote => 'Nota de crédito',
  FiscalDocumentType.debitNote => 'Nota de débito',
  FiscalDocumentType.proforma => 'Proforma',
};

/// Titulo del documento en su detalle: `Factura Nº 000086`,
/// `Proforma PF-000039`.
String documentTitle(FiscalDocument d) => d.type == FiscalDocumentType.proforma
    ? 'Proforma ${d.number}'
    : '${documentKindName(d.type)} Nº ${d.number}';

/// Nombre del archivo XML del documento: `nota-de-credito-000012.xml`.
String documentXmlFileName(FiscalDocument d) {
  final kind = switch (d.type) {
    FiscalDocumentType.invoice => 'factura',
    FiscalDocumentType.creditNote => 'nota-de-credito',
    FiscalDocumentType.debitNote => 'nota-de-debito',
    FiscalDocumentType.proforma => 'proforma',
  };
  final number = d.number.replaceAll(RegExp('[^A-Za-z0-9-]'), '');
  return '$kind-$number.xml';
}

/// Nombre del PDF del documento: `factura-000086.pdf`. Mismo criterio que
/// [documentXmlFileName].
String documentPdfFileName(FiscalDocument d) =>
    documentXmlFileName(d).replaceFirst(RegExp(r'\.xml$'), '.pdf');

/// Las condiciones de la operacion como pares rotulo-valor, en el orden en
/// que se muestran (hoja del documento y PDF).
List<(String, String)> documentConditionFacts(FiscalDocument d) => [
  if (d.place != null) ('Lugar de emisión', d.place!),
  if (d.paymentCondition != null)
    (
      'Condición de pago',
      d.paymentCondition == 'CREDITO'
          ? 'Crédito a ${d.creditDays ?? 0} días'
          : 'Contado',
    ),
  if (creditDueDate(d) case final due?) ('Vence el', formatShortDate(due)),
  if (d.paymentForm != null) ('Forma de pago', paymentFormText(d)),
  if (d.bcvRate != null)
    (
      'Tasa BCV',
      'Bs. ${formatCentsDigits((d.bcvRate! * 100).round())} por US\$',
    ),
  // El despacho que cita la factura o la proforma, segun su tipo (U21):
  // «Ref. Orden de entrega» o «Ref. Guía de despacho».
  if (d.dispatchGuide case final guide?)
    (citedDispatchLabel(guide), citedGuideText(guide)),
];

/// Cuando vence el pago de una factura a credito: el `vencePagoEl` del core
/// y, si no viene (documentos de un core anterior al 11/12), la fecha de
/// emision mas los dias de credito (`diasCredito`), la misma cuenta que hace
/// el core. `null` si no es una factura a credito.
///
/// Nunca usa `venceEl`: es la vigencia de la proforma, no el pago.
DateTime? creditDueDate(FiscalDocument d) {
  if (d.type != FiscalDocumentType.invoice || d.paymentCondition != 'CREDITO') {
    return null;
  }
  final days = d.creditDays;
  return d.paymentDueAt ??
      (days == null || days <= 0 ? null : d.issuedAt.add(Duration(days: days)));
}

/// La forma de pago para leerla: en el mixto dice cuanto se pago en
/// divisas (`Mixto: US\$ 10,00 en divisas`).
String paymentFormText(FiscalDocument d) => switch (d.paymentForm) {
  'DIVISAS' => 'Divisas',
  'MIXTO' => switch (d.foreignPaidCents) {
    final usd? => 'Mixto: ${formatForeignCents(usd)} en divisas',
    null => 'Mixto',
  },
  _ => 'Bolívares',
};

String _noPeriod(String text) => text.replaceAll(RegExp(r'\.$'), '');

/// El nombre sin el punto final de una razon social (`EDITORIAL C.A.` pasa
/// a `EDITORIAL C.A`), para meterlo en una frase.
String nameForSentence(String name) => _noPeriod(name);

/// Texto que se comparte para verificar el documento.
///
/// Sin enlace de verificacion se comparte solo el resumen.
String documentShareText(FiscalDocument d) {
  final base =
      '${documentTitle(d)} de ${nameForSentence(d.issuer.name)} '
      'por ${formatCents(d.totals.totalToPay)}.';
  final url = d.qrUrl;
  return url == null ? base : '$base Verifícala en $url';
}

/// El monto equivalente en divisas: `US$ 325,08`.
String formatForeignCents(int cents) => 'US\$ ${formatCentsDigits(cents)}';

/// Linea del IVA bajo el monto del resumen: `IVA Bs. 29.145,12, equivale a
/// US$ 325,08`. Sin IVA, solo el equivalente (`Equivale a US$ 325,08`); sin
/// ninguno de los dos, `null`.
String? vatSummaryLine(FiscalDocument d) {
  final vat = d.totals.totalVat;
  final foreign = d.foreignEquivalentCents;
  final foreignText = foreign == null ? null : formatForeignCents(foreign);
  if (vat > 0 && foreignText != null) {
    return 'IVA ${formatCents(vat)}, equivale a $foreignText';
  }
  if (vat > 0) return 'IVA ${formatCents(vat)}';
  if (foreignText != null) return 'Equivale a $foreignText';
  return null;
}

/// Las filas de bases e impuestos del documento: solo las que no son cero,
/// con el monto en centimos. Exento y descuento primero, luego cada base con
/// su IVA, las promociones y regalos (en negativo, 18/12) y el IGTF al final. El IVA de la alicuota adicional va partido en
/// su parte general y su parte adicional ([vatRowsOf]).
List<(String, int)> taxRows(FiscalDocumentTotals t) => [
  if (t.exempt > 0) ('Exento', t.exempt),
  if (t.discount > 0) ('Descuento', t.discount),
  if (t.generalBase > 0) ('Base imponible 16 %', t.generalBase),
  if (t.generalVat > 0) ('I.V.A. 16 %', t.generalVat),
  if (t.reducedBase > 0) ('Base imponible 8 %', t.reducedBase),
  if (t.reducedVat > 0) ('I.V.A. 8 %', t.reducedVat),
  if (t.additionalBase > 0)
    (baseRowLabel(VatRate.additional), t.additionalBase),
  if (t.additionalVat > 0)
    ...vatRowsOf(VatRate.additional, t.additionalBase, t.additionalVat),
  if (t.promotions > 0) ('Promociones y regalos', -t.promotions),
  if (t.igtf > 0) ('IGTF 3 %', t.igtf),
];

/// La cantidad de una linea: `1`, `2,5`.
String formatQuantity(double quantity) {
  final micros = (quantity * 1000000).round();
  final fraction = (micros % 1000000)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  final whole = micros ~/ 1000000;
  return fraction.isEmpty ? '$whole' : '$whole,$fraction';
}

/// La alicuota de una linea: `IVA 16 %`, `Exento`.
String lineRateText(String rateCode) => switch (rateCode) {
  'G' => 'IVA 16 %',
  'R' => 'IVA 8 %',
  'A' => 'IVA 16 % + 15 % (adicional suntuario)',
  'E' => 'Exento',
  'X' => 'Exonerado',
  'N' => 'No sujeto',
  _ => rateCode,
};

/// La marca que va junto a la descripcion de una linea sin IVA: `(E)`.
String? lineRateMark(String rateCode) => switch (rateCode) {
  'E' => '(E)',
  'X' => '(EX)',
  'N' => '(NS)',
  _ => null,
};

/// `2026-10-30` como `30/10/2026`; si no tiene ese formato, tal cual.
String formatPaperDate(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// Lo que se puede hacer con una proforma, segun quien la mira y cuando.
sealed class ProformaSignState {
  const ProformaSignState();
}

/// Es de la cuenta, esta vigente y todavia no se convirtio: se puede firmar.
final class ProformaSignable extends ProformaSignState {
  /// Crea el estado.
  const ProformaSignable();
}

/// La cuenta es el receptor: puede leerla, no firmarla.
final class ProformaReceived extends ProformaSignState {
  /// Crea el estado.
  const ProformaReceived();
}

/// Ya se convirtio en factura. [invoiceId] es la factura, si el core la dijo.
final class ProformaConverted extends ProformaSignState {
  /// Crea el estado.
  const ProformaConverted(this.invoiceId);

  /// Id de la factura nueva; `null` si el core no lo trajo.
  final String? invoiceId;
}

/// Paso su fecha de vencimiento, o el core ya la marco vencida.
final class ProformaExpired extends ProformaSignState {
  /// Crea el estado.
  const ProformaExpired();
}

/// Que se puede hacer con la proforma de [detail] en el instante [now], o
/// `null` si el documento no es una proforma.
///
/// El receptor manda sobre el resto: una proforma ajena no se firma ni se
/// abre su factura. Una proforma vigente cuyo `venceEl` ya paso cuenta como
/// vencida aunque el core todavia no haya cambiado su estado: la pantalla no
/// ofrece firmar algo que el core va a rechazar. [now] se inyecta para que
/// el calculo sea puro.
ProformaSignState? proformaSignState(
  DocumentDetail detail, {
  required DateTime now,
}) {
  final d = detail.document;
  if (d.type != FiscalDocumentType.proforma) return null;
  if (detail.received) return const ProformaReceived();
  switch (d.status) {
    case FiscalDocumentStatus.proformaConverted:
      return ProformaConverted(d.invoiceId);
    case FiscalDocumentStatus.proformaExpired:
      return const ProformaExpired();
    case FiscalDocumentStatus.proformaOpen:
      final expiresAt = d.expiresAt;
      return expiresAt != null && !expiresAt.isAfter(now)
          ? const ProformaExpired()
          : const ProformaSignable();
    case FiscalDocumentStatus.issued:
    case FiscalDocumentStatus.annulled:
    case FiscalDocumentStatus.unknown:
      return null;
  }
}

/// Un paso del seguimiento del documento.
class TrackingEvent {
  /// Crea el paso.
  const TrackingEvent({
    required this.title,
    this.detail,
    this.done = true,
    this.failed = false,
    this.voucherId,
  });

  /// Que paso.
  final String title;

  /// Dato de apoyo bajo el titulo.
  final String? detail;

  /// Si ya ocurrio; si no, se dibuja como pendiente.
  final bool done;

  /// Si termino mal (el aviso por correo que no salio). Gana sobre [done].
  final bool failed;

  /// El comprobante de retencion al que enlaza el paso, si lo hay.
  final String? voucherId;
}

/// Los pasos del seguimiento de [detail], en orden.
///
/// Se derivan del documento: la firma, el acuse de recibo y la retencion
/// del IVA (ver [withholdingTrackingEvent]).
List<TrackingEvent> trackingEvents(DocumentDetail detail) {
  final d = detail.document;
  final kind = documentKindName(d.type);
  if (d.type == FiscalDocumentType.proforma) return _proformaEvents(d);
  final sentTo = (d.receiver.email ?? '').isNotEmpty
      ? 'Por correo y en su cuenta'
      : 'Notificación en su cuenta';
  final signature = d.signature;
  final annulled = d.status == FiscalDocumentStatus.annulled;
  return [
    if (d.contingency != null)
      ...contingencyTrackingEvents(d)
    else if (signature != null)
      TrackingEvent(
        title: '$kind firmada y emitida',
        detail: d.controlNumber == null
            ? null
            : 'Nº de control ${d.controlNumber}',
      ),
    if (d.receiptId != null)
      TrackingEvent(title: 'Enviada al receptor', detail: sentTo),
    if (annulled) annulledTrackingEvent,
    if (!annulled) ?withholdingTrackingEvent(detail),
  ];
}

/// Los dos primeros pasos de un documento de contingencia: el papel y su
/// registro en el sistema. Vacio si [d] no es de contingencia.
List<TrackingEvent> contingencyTrackingEvents(FiscalDocument d) {
  final contingency = d.contingency;
  if (contingency == null) return const [];
  return [
    TrackingEvent(
      title: 'Emitida en papel',
      detail:
          'Nº ${d.number}, control ${d.controlNumber ?? '—'}, '
          '${formatPaperDate(contingency.paperDate)}',
    ),
    TrackingEvent(
      title: 'Registrada en el sistema',
      detail: [
        ?d.signature?.signer,
        formatDateTimeLabel(contingency.registeredAt, withSeconds: true),
      ].join(', '),
    ),
  ];
}

/// El paso de una factura anulada.
const annulledTrackingEvent = TrackingEvent(
  title: 'Anulada por el emisor',
  detail:
      'La nota de crédito por el total deja el neto en cero. El '
      'número y el control no se vuelven a usar.',
);

/// El paso de la retencion del IVA de [detail], o `null` si no hay nada que
/// decir. Recibido (lo ve el agente): su estado. Emitido (lo ve el
/// proveedor): solo si el cliente ya emitio el comprobante; el core no le
/// dice al proveedor si su cliente es agente, asi que no se anuncia una
/// retencion pendiente.
TrackingEvent? withholdingTrackingEvent(DocumentDetail detail) {
  final number = detail.withholdingVoucherNumber;
  if (!detail.received) {
    return number == null
        ? null
        : TrackingEvent(
            title: 'Retención: comprobante Nº $number',
            detail:
                '${nameForSentence(detail.document.receiver.name)} te '
                'retuvo el IVA como agente de retención.',
          );
  }
  return switch (detail.withholding) {
    null => null,
    WithholdingStatus.issued => TrackingEvent(
      title: 'Comprobante de retención emitido',
      detail: number == null ? null : 'Nº $number',
    ),
    WithholdingStatus.pending => const TrackingEvent(
      title: 'Falta la retención del IVA',
      detail: 'Como agente de retención, emite el comprobante.',
      done: false,
    ),
    WithholdingStatus.notApplicable => const TrackingEvent(
      title: 'Sin retención del IVA',
      detail: 'El documento no tiene IVA.',
    ),
    WithholdingStatus.awaitingInvoice => const TrackingEvent(
      title: 'Retención en espera',
      detail:
          'Primero se emite el comprobante de la factura que esta nota '
          'ajusta.',
      done: false,
    ),
  };
}

List<TrackingEvent> _proformaEvents(FiscalDocument d) {
  final signature = d.signature;
  final signedAt = formatDateTimeLabel(
    signature?.signedAt ?? d.issuedAt,
    withSeconds: true,
  );
  final expiresAt = d.expiresAt;
  return [
    TrackingEvent(
      title: 'Proforma firmada',
      detail: signature == null ? signedAt : '${signature.signer}, $signedAt',
    ),
    TrackingEvent(
      title: 'Enviada al cliente',
      detail: expiresAt == null
          ? null
          : 'Válida hasta el ${formatShortDate(expiresAt)}',
    ),
    if (d.status == FiscalDocumentStatus.proformaConverted)
      const TrackingEvent(title: 'Convertida en factura')
    else
      const TrackingEvent(
        title: 'Falta convertirla en factura',
        detail: 'Cuando se concrete la operación.',
        done: false,
      ),
  ];
}
