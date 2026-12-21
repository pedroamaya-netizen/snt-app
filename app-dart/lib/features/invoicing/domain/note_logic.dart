/// Reglas de las notas de credito y de debito.
library;

import 'dart:math';

import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';

/// Lo que ya se acredito de [invoice]: la suma del total de las notas de
/// credito de [issued] que la referencian y no estan anuladas.
int creditedCents(FiscalDocument invoice, List<FiscalDocument> issued) {
  var sum = 0;
  for (final d in issued) {
    if (d.type == FiscalDocumentType.creditNote &&
        d.reference?.id == invoice.id &&
        d.status != FiscalDocumentStatus.annulled) {
      sum += d.totals.total;
    }
  }
  return sum;
}

/// Lo que todavia se puede acreditar de [invoice]: nunca negativo.
int availableCreditCents(FiscalDocument invoice, List<FiscalDocument> issued) =>
    max(0, invoice.totals.total - creditedCents(invoice, issued));

/// Las lineas de [invoice] que una nota puede ajustar: las que tienen una
/// alicuota que la app conoce (`G`, `R`, `E`). La nota no inventa conceptos:
/// ajusta los de la factura (decision del 23/11).
List<FiscalDocumentLine> noteSelectableLines(FiscalDocument invoice) => [
  for (final line in invoice.lines)
    if (VatRate.fromCode(line.rateCode) != null) line,
];

/// La cantidad mas alta que una nota de credito puede devolver de [line]: la
/// facturada, sin decimales y nunca menos de 1 (una linea de 0,5 kg se
/// acredita como 1 unidad por el valor que corresponda). En debito no hay
/// tope fuera de [noteMaxQuantity].
int noteLineMaxQuantity(NoteKind kind, FiscalDocumentLine line) =>
    kind == NoteKind.credit ? max(1, line.quantity.floor()) : noteMaxQuantity;

/// La cantidad y el precio de cada uno con que se acredita [line] entera:
/// su monto **neto**, ya rebajada la promocion o regalo (10/12; el core no
/// acepta descuento en una nota y solo topa el total con el saldo). Si el
/// neto en centimos se reparte exacto entre la cantidad facturada (entera),
/// es esa cantidad por neto / cantidad; si no, 1 por el neto. Sin descuento
/// da la cantidad y el precio de la factura. Es la misma regla de la web.
(int quantity, int priceCents) noteLineCreditSplit(FiscalDocumentLine line) {
  final net = line.netCents;
  final q = line.quantity;
  if (q < 1 || q != q.truncateToDouble()) return (1, net);
  final whole = q.toInt();
  return net % whole == 0 ? (whole, net ~/ whole) : (1, net);
}

/// La cantidad con que arranca una linea al elegirla. En credito, la de
/// [noteLineCreditSplit] (lo mas comun es devolver todo: 2 camisas son 2
/// por su precio; si el neto no se reparte exacto, 1 por el neto). En
/// debito, 1.
int noteLineDefaultQuantity(NoteKind kind, FiscalDocumentLine line) =>
    kind == NoteKind.credit ? noteLineCreditSplit(line).$1 : 1;

/// El precio de cada uno (sin IVA, en centimos) con que arranca una linea:
/// en credito, el de [noteLineCreditSplit] (el neto de la linea, ya
/// rebajado el descuento, entre la cantidad); en debito, vacio, porque lo
/// que se cobra de mas no sale de la factura.
int noteLineDefaultPriceCents(NoteKind kind, FiscalDocumentLine line) =>
    kind == NoteKind.credit ? noteLineCreditSplit(line).$2 : 0;

/// Por que [quantity] no sirve como cantidad de [line] en una nota [kind], o
/// `null` si sirve. En credito no pasa de [noteLineMaxQuantity].
String? noteLineQuantityError(
  NoteKind kind,
  FiscalDocumentLine line,
  int quantity,
) {
  if (quantity < 1) return 'Indica la cantidad.';
  final cap = noteLineMaxQuantity(kind, line);
  if (quantity > cap) {
    return kind == NoteKind.credit
        ? 'No puede pasar de $cap, la cantidad facturada.'
        : 'No puede pasar de $cap.';
  }
  return null;
}

/// Por que [priceCents] (precio de cada uno, sin IVA) no sirve para
/// [quantity] unidades de [line] en una nota [kind], o `null` si sirve. En
/// credito cantidad por precio no puede pasar del monto neto de la linea
/// (ya rebajada su promocion o regalo).
String? noteLinePriceError(
  NoteKind kind,
  FiscalDocumentLine line,
  int quantity,
  int priceCents,
) {
  if (priceCents <= 0) return 'Indica el precio.';
  if (kind == NoteKind.credit && quantity * priceCents > line.netCents) {
    return 'No puede pasar de ${formatCents(line.netCents)}, el valor '
        'de esta línea en la factura.';
  }
  return null;
}

/// El primer problema de [line] con [quantity] unidades a [priceCents] cada
/// una, o `null` si la linea esta lista.
String? noteLineError(
  NoteKind kind,
  FiscalDocumentLine line,
  int quantity,
  int priceCents,
) =>
    noteLineQuantityError(kind, line, quantity) ??
    noteLinePriceError(kind, line, quantity, priceCents);

/// El item de la nota que ajusta [line]: [quantity] unidades a
/// [priceCents] cada una (sin IVA). La descripcion y la alicuota son las de
/// la factura. `null` si la alicuota no es una que la app conoce (ver
/// [noteSelectableLines]).
ContingencyItem? noteItemOf(
  FiscalDocumentLine line, {
  required int quantity,
  required int priceCents,
}) {
  final vat = VatRate.fromCode(line.rateCode);
  if (vat == null) return null;
  return ContingencyItem(
    description: line.description,
    quantity: quantity.toDouble(),
    priceCents: priceCents,
    vat: vat,
  );
}

/// Una llave de idempotencia nueva: 32 caracteres hexadecimales (128 bits)
/// de `Random.secure()`, dentro del limite de 100 del core.
String newIdempotencyKey([Random? random]) {
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// La nota tal como quedaria sobre [invoice], sin numero ni firma, para la
/// vista previa de «Revisa y firma» (la `HojaDocumento ... vistaPrevia` del
/// prototipo). Toma de la factura las partes, el lugar y la tasa BCV. El pago
/// es el que emite el core, como el prototipo: bolivares, medio por defecto,
/// de contado y sin IGTF, sea cual sea el pago de la factura.
///
/// [issuerVatCondition] es la condicion del emisor que da hoy el padron: la
/// nota toma la vigente al emitirla, no la de la factura, y con `FORMAL` la
/// vista previa lleva la leyenda del formal.
FiscalDocument noteDraftDocument({
  required FiscalDocument invoice,
  required NoteKind kind,
  required String reason,
  required List<ContingencyItem> items,
  required DateTime now,
  required IssuerVatCondition? issuerVatCondition,
  NoteAdjustmentType? adjustmentType,
}) {
  final base = <VatRate, int>{for (final r in VatRate.values) r: 0};
  for (final item in items) {
    base[item.vat] = base[item.vat]! + item.amountCents;
  }
  int vatOf(VatRate rate) => (base[rate]! * rate.percent + 50) ~/ 100;
  final totals = computeTotals(items);
  return FiscalDocument(
    id: 'draft',
    type: kind == NoteKind.credit
        ? FiscalDocumentType.creditNote
        : FiscalDocumentType.debitNote,
    typeLabel: kind.title,
    number: '',
    status: FiscalDocumentStatus.issued,
    issuedAt: now,
    place: invoice.place,
    issuer: issuerWithCondition(invoice.issuer, issuerVatCondition),
    receiver: invoice.receiver,
    lines: [
      for (final (i, item) in items.indexed)
        FiscalDocumentLine(
          line: i + 1,
          description: item.description,
          quantity: item.quantity,
          unitPriceCents: item.priceCents,
          rateCode: item.vat.code,
          rateLabel: lineRateText(item.vat.code),
          amountCents: item.amountCents,
        ),
    ],
    pricesIncludeVat: false,
    paymentForm: PaymentForm.bolivares.code,
    paymentCondition: PaymentCondition.cash.code,
    bcvRate: invoice.bcvRate,
    reason: reason,
    adjustmentType: adjustmentType,
    reference: FiscalDocumentReference(
      id: invoice.id,
      type: invoice.type,
      number: invoice.number,
      controlNumber: invoice.controlNumber,
      issuedAt: invoice.issuedAt,
      totalCents: invoice.totals.total,
    ),
    totals: FiscalDocumentTotals(
      generalBase: base[VatRate.general]!,
      reducedBase: base[VatRate.reduced]!,
      exempt: base[VatRate.exempt]!,
      generalVat: vatOf(VatRate.general),
      reducedVat: vatOf(VatRate.reduced),
      additionalBase: base[VatRate.additional]!,
      additionalVat: vatOf(VatRate.additional),
      totalVat: totals.vatCents,
      subtotal: totals.baseCents,
      total: totals.totalCents,
      igtf: 0,
      totalToPay: totals.totalCents,
    ),
  );
}

/// Las filas «dato, valor» del resumen de una nota: exento, base e IVA por
/// alicuota y el total. [credit] elige el texto del total.
List<(String, String)> noteSummaryRows(
  List<ContingencyItem> items, {
  required bool credit,
}) {
  final totals = computeDraftTotals(items);
  final exempt = totals.baseOf(VatRate.exempt);
  return [
    if (exempt > 0) ('Exento', formatCents(exempt)),
    for (final rate in [VatRate.general, VatRate.reduced, VatRate.additional])
      if (totals.baseOf(rate) > 0) ...[
        (baseRowLabel(rate), formatCents(totals.baseOf(rate))),
        for (final (label, cents) in vatRowsOf(
          rate,
          totals.baseOf(rate),
          totals.vatOf(rate),
        ))
          (label, formatCents(cents)),
      ],
    (
      credit ? 'Se acredita al cliente' : 'Se cobra al cliente',
      formatCents(totals.total),
    ),
  ];
}

/// El mensaje cuando lo que dice el QR no cuadra con la factura.
const String noteQrMismatchMessage = 'El código no coincide con la factura.';

/// El mensaje cuando la anulacion trae cantidades con decimales: la app no
/// las maneja y no firma algo que no puede armar igual que el core.
const String noteQrFractionalMessage =
    'Esta anulación incluye cantidades con decimales, que la app todavía no '
    'puede firmar.';

/// Lo que sale de cruzar un QR de nota con la factura.
sealed class NoteQrItems {
  const NoteQrItems();
}

/// Los items listos para firmar.
class NoteQrItemsOk extends NoteQrItems {
  /// Crea el resultado.
  const NoteQrItemsOk({
    required this.items,
    required this.pricesIncludeVat,
    required this.totalCents,
  });

  /// Los items de la nota, en el orden del QR (o de la factura).
  final List<ContingencyItem> items;

  /// El `preciosIncluyenIva` que se firma y se manda: el de la factura solo
  /// en la anulacion; en el resto, `false` (los montos van sin IVA).
  final bool pricesIncludeVat;

  /// El total con IVA recalculado, en centimos.
  final int totalCents;
}

/// El QR no sirve contra esta factura: [message] es lo que se muestra.
class NoteQrItemsRejected extends NoteQrItems {
  /// Crea el rechazo.
  const NoteQrItemsRejected(this.message);

  /// Texto para mostrar.
  final String message;
}

/// Los items de la nota del QR [data] sobre [invoice].
///
/// Cada item es la linea de la factura con la cantidad y el precio de cada
/// uno del QR; la descripcion y la alicuota (solo `G`, `R`, `E`) salen de la
/// factura. En la anulacion son **todas** las lineas tal cual (cantidad y
/// precio unitario), salvo las que tienen promocion o regalo, que van por
/// su neto ([noteLineCreditSplit]); una regalada entera se omite. Se
/// rechaza si una linea no existe, si no cumple las reglas de
/// [noteLineError] (en credito: la cantidad facturada y el monto neto de la
/// linea) o si el total recalculado no es el `c` del QR.
NoteQrItems noteItemsFromQr(FiscalDocument invoice, NoteQrData data) {
  const mismatch = NoteQrItemsRejected(noteQrMismatchMessage);
  final items = <ContingencyItem>[];
  if (data.annulment) {
    if (invoice.lines.isEmpty) return mismatch;
    for (final line in invoice.lines) {
      final vat = VatRate.fromCode(line.rateCode);
      if (vat == null) return mismatch;
      if ((line.discountCents ?? 0) > 0) {
        // Con descuento se acredita el neto de la linea
        // ([noteLineCreditSplit]); una linea regalada entera (neto 0) no
        // va: el core no admite precio 0 y no cambia el total.
        final (quantity, price) = noteLineCreditSplit(line);
        if (price > 0) {
          items.add(
            ContingencyItem(
              description: line.description,
              quantity: quantity.toDouble(),
              priceCents: price,
              vat: vat,
            ),
          );
        }
        continue;
      }
      // Sin descuento, la linea tal cual, como antes.
      if (line.quantity != line.quantity.truncateToDouble() ||
          line.quantity < 1) {
        return const NoteQrItemsRejected(noteQrFractionalMessage);
      }
      items.add(
        ContingencyItem(
          description: line.description,
          quantity: line.quantity,
          priceCents: line.unitPriceCents,
          vat: vat,
        ),
      );
    }
    if (items.isEmpty) return mismatch;
  } else {
    final byNumber = {for (final l in invoice.lines) l.line: l};
    for (final entry in data.lines) {
      final line = byNumber[entry.line];
      if (line == null) return mismatch;
      if (noteLineError(data.kind, line, entry.quantity, entry.cents) != null) {
        return mismatch;
      }
      final item = noteItemOf(
        line,
        quantity: entry.quantity,
        priceCents: entry.cents,
      );
      if (item == null) return mismatch;
      items.add(item);
    }
  }
  final includes = data.annulment && invoice.pricesIncludeVat;
  // Con precios con IVA incluido el total de la anulacion es el de la
  // factura; si no, se recalcula como el core.
  final total = includes
      ? invoice.totals.total
      : computeTotals(items).totalCents;
  if (total != data.totalCents) return mismatch;
  return NoteQrItemsOk(
    items: items,
    pricesIncludeVat: includes,
    totalCents: total,
  );
}
