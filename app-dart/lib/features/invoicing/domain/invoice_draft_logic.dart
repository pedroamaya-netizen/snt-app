/// Reglas de la factura y la proforma nuevas: puerto de `invoiceDraft.ts` y
/// `invoiceModel.ts` de la web contra el mismo core.
library;

import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';

/// El `codigo` con que el core dice que hoy no hay tasa BCV: no se puede
/// emitir en divisas.
const exchangeRateUnavailableCode = 'TASA_BCV_NO_DISPONIBLE';

/// El `codigo` con que el core rechaza una `tasaBcv` que ya no es la vigente.
const exchangeRateOutdatedCode = 'TASA_BCV_DESACTUALIZADA';

/// La tasa para mostrarla: `918,7662` (4 decimales, coma decimal y punto de
/// miles).
String formatExchangeRate(double rate) {
  final fixed = rate.toStringAsFixed(4).split('.');
  final digits = fixed[0];
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '$buffer,${fixed[1]}';
}

/// El lugar de emision que se propone.
const defaultPlace = 'Caracas';

/// Los plazos de credito que acepta el core, en dias.
const creditTerms = [15, 30, 45, 60];

/// Plazo de credito que se propone.
const defaultCreditDays = 30;

/// Las vigencias de una proforma que acepta el core, en dias.
const validities = [7, 15, 30, 60];

/// Vigencia que se propone.
const defaultValidityDays = 15;

/// El IGTF: 3 % con redondeo half-up. En divisas, de [totalCents]; en el
/// pago mixto, solo de la parte en divisas ya en bolivares
/// ([foreignBolivarCents], ver [bolivarCentsOfUsd]); en bolivares, cero.
int igtfCents(
  int totalCents,
  PaymentForm form, {
  int foreignBolivarCents = 0,
}) => switch (form) {
  PaymentForm.foreign => _threePercent(totalCents),
  PaymentForm.mixed => _threePercent(foreignBolivarCents),
  PaymentForm.bolivares => 0,
};

int _threePercent(int cents) => (cents * 3 + 50) ~/ 100;

/// [usdCents] en centimos de bolivar a la tasa [rate], con redondeo half-up
/// a dos decimales, como el core (`CalculadoraTotales.enBolivares`). La tasa
/// trae cuatro decimales: se pasa a entero para no arrastrar errores de
/// punto flotante.
int bolivarCentsOfUsd(int usdCents, double rate) {
  final rate4 = (rate * 10000).round();
  return (usdCents * rate4 + 5000) ~/ 10000;
}

/// Los centimos de dolar escritos en [text] (`10`, `10,5`, `1.250,75`), o
/// `null` si no es un monto con dos decimales como maximo.
int? usdCentsOf(String text) {
  final raw = text.trim().replaceAll(' ', '');
  if (raw.isEmpty) return null;
  // Con coma decimal, los puntos son de miles; sin coma, el punto decimal.
  final normalized = raw.contains(',')
      ? raw.replaceAll('.', '').replaceAll(',', '.')
      : raw;
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(normalized);
  if (match == null) return null;
  final decimals = (match.group(2) ?? '').padRight(2, '0');
  return int.parse(match.group(1)!) * 100 + int.parse(decimals);
}

/// Lo que dice el campo «¿Cuánto paga en divisas?» del pago mixto, o `null`
/// si se puede cobrar. La parte en divisas tiene que ser mayor que cero y,
/// en bolivares, menor que [totalCents]: si lo cubre todo, es pago en
/// divisas (`MONTO_DIVISAS_EXCEDE_TOTAL` del core).
String? mixedAmountProblem({
  required int? usdCents,
  required int totalCents,
  required double? rate,
}) {
  if (rate == null) {
    return 'Hoy no hay tasa BCV publicada: elige bolívares para seguir.';
  }
  if (usdCents == null || usdCents <= 0) {
    return 'Escribe cuánto paga en divisas.';
  }
  if (bolivarCentsOfUsd(usdCents, rate) >= totalCents) {
    return 'Eso cubre todo el total: elige Divisas.';
  }
  return null;
}

/// El IGTF de [request] sobre [totalCents].
int requestIgtfCents(ProformaRequest request, int totalCents) => igtfCents(
  totalCents,
  request.form,
  foreignBolivarCents:
      request.form == PaymentForm.mixed &&
          request.bcvRate != null &&
          request.foreignPaidCents != null
      ? bolivarCentsOfUsd(request.foreignPaidCents!, request.bcvRate!)
      : 0,
);

/// El equivalente en centimos de dolar de [bolivarCents] a la tasa [rate]
/// (bolivares por dolar).
int foreignEquivalentOf(int bolivarCents, double rate) =>
    (bolivarCents / rate).round();

/// El RIF que se busca con lo escrito en el campo del cliente: [type] es la
/// letra y [digits] los numeros.
///
/// Con nueve digitos es el RIF tal cual. Con V o E y de uno a ocho digitos es
/// una cedula: se le agrega el digito verificador ([personRifOf]), porque la
/// persona natural no siempre se sabe su RIF. Cualquier otra cosa vuelve tal
/// cual, para que [taxIdProblem] diga que esta mal.
String clientTaxIdOf(String type, String digits) {
  final number = digits.trim();
  final isDocument =
      (type == 'V' || type == 'E') && RegExp(r'^\d{1,8}$').hasMatch(number);
  final rif = isDocument ? personRifOf('$type-$number') : null;
  return normalizeTaxId(rif ?? '$type$number');
}

/// Lo que dice el campo del RIF si [raw] no se puede buscar, o `null`.
String? taxIdProblem(String raw) {
  final rif = normalizeTaxId(raw);
  if (rif.isEmpty) return 'Escribe el RIF o la cédula del cliente.';
  if (!isValidTaxId(rif)) {
    return 'Revisa el RIF (la letra y los nueve dígitos) o la cédula.';
  }
  return null;
}

/// Si [party] tiene un domicilio escrito (el core lo exige del emisor).
bool hasAddress(FiscalParty party) => (party.address ?? '').trim().isNotEmpty;

/// Lo que dice el campo del domicilio del cliente si no se puede seguir, o
/// `null`. Solo la persona juridica lo necesita (08/12).
String? receiverAddressProblem(String rif, String address) =>
    isLegalEntityRif(rif) && address.trim().isEmpty
    ? 'Escribe el domicilio fiscal del cliente: es obligatorio para una '
          'persona jurídica.'
    : null;

/// [receiver] con el domicilio escrito en el paso del cliente: el de una
/// persona juridica, sin espacios a los lados; una persona natural queda sin
/// domicilio.
FiscalParty receiverWithAddress(FiscalParty receiver, String address) =>
    FiscalParty(
      taxId: receiver.taxId,
      name: receiver.name,
      address: isLegalEntityRif(receiver.taxId) && address.trim().isNotEmpty
          ? address.trim()
          : null,
      email: receiver.email,
      phone: receiver.phone,
      special: receiver.special,
    );

/// El documento tal como quedaria con [request], sin numero ni firma, para
/// la vista previa de la revision.
FiscalDocument draftDocument(
  ProformaRequest request, {
  required bool proforma,
  required DateTime now,
}) {
  final totals = computeDraftTotals(
    request.items,
    promotions: request.promotions,
  );
  final igtf = requestIgtfCents(request, totals.total);
  final foreign = request.form != PaymentForm.bolivares;
  return FiscalDocument(
    id: 'draft',
    type: proforma ? FiscalDocumentType.proforma : FiscalDocumentType.invoice,
    typeLabel: '',
    number: '',
    status: proforma
        ? FiscalDocumentStatus.proformaOpen
        : FiscalDocumentStatus.issued,
    issuedAt: now,
    place: request.place,
    issuer: request.issuer,
    receiver: request.receiver,
    lines: [
      for (final (i, item) in request.items.indexed)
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
    promotions: request.promotions,
    pricesIncludeVat: false,
    paymentForm: request.form.code,
    paymentCondition: request.condition.code,
    creditDays: request.creditDays,
    bcvRate: request.bcvRate,
    foreignEquivalentCents: foreign && request.bcvRate != null
        ? foreignEquivalentOf(totals.total + igtf, request.bcvRate!)
        : null,
    foreignPaidCents: request.form == PaymentForm.mixed
        ? request.foreignPaidCents
        : null,
    currencyEquivalent: draftCurrencyEquivalent(
      totals.total,
      totals.total + igtf,
      request.reference,
    ),
    validityDays: request.validityDays,
    dispatchGuide: request.dispatchGuide,
    totals: FiscalDocumentTotals(
      generalBase: totals.baseOf(VatRate.general),
      reducedBase: totals.baseOf(VatRate.reduced),
      exempt: totals.baseOf(VatRate.exempt),
      generalVat: totals.vatOf(VatRate.general),
      reducedVat: totals.vatOf(VatRate.reduced),
      additionalBase: totals.baseOf(VatRate.additional),
      additionalVat: totals.vatOf(VatRate.additional),
      totalVat: totals.totalVat,
      subtotal: totals.subtotal,
      total: totals.total,
      igtf: igtf,
      totalToPay: totals.total + igtf,
      promotions: totals.promotions,
    ),
  );
}
