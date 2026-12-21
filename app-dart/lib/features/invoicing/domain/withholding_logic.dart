/// Logica pura de los comprobantes de retencion de IVA: el texto que firma
/// el telefono, los porcentajes que se ofrecen, los textos por estado y por
/// codigo de error, y los cruces entre documentos y comprobantes.
///
/// Reglas del core-facturador (`GUIA_INTEGRACION_FRONT.md` §10): el core
/// decide 75 % o 100 % segun el padron; el agente solo puede subir a 100. En
/// una nota manda el porcentaje del comprobante de su factura.
library;

import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// Codigo del core cuando el RIF del token no es agente de retencion.
const notWithholdingAgentCode = 'NO_ES_AGENTE_RETENCION';

/// Lo que se muestra cuando la cuenta no es agente de retencion.
const notWithholdingAgentMessage =
    'Tu RIF no está registrado como agente de retención de IVA.';

/// El texto que firma el telefono para emitir un comprobante
/// (`IntencionRetencion` del core), en UTF-8 y sin salto final:
///
/// ```text
/// RETENCION_IVA
/// documento=<id del documento>
/// porcentaje=<75, 100 o vacio>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva la llave: una firma capturada no sirve para otra emision.
String withholdingSigningIntent({
  required String documentId,
  required int? percentage,
  required String idempotencyKey,
}) => [
  'RETENCION_IVA',
  'documento=$documentId',
  'porcentaje=${percentage ?? ''}',
  'llave=$idempotencyKey',
].join('\n');

/// Los porcentajes que puede pedir el agente sobre un documento de [type]:
/// `null` es «el que corresponde» (lo decide el core). En una factura se
/// puede subir a 100; en una nota no se elige: va el de su factura.
List<int?> withholdingPercentageChoices(FiscalDocumentType type) =>
    type == FiscalDocumentType.invoice ? const [null, 100] : const [null];

/// El texto de una opcion de [withholdingPercentageChoices].
String withholdingPercentageLabel(int? percentage, {required bool note}) {
  if (percentage != null) return 'Retener el $percentage %';
  return note
      ? 'El de la factura que ajusta'
      : 'El que corresponde: 75 % si el proveedor está activo en el RIF; '
            'si no, 100 %';
}

/// Por que no se puede emitir el comprobante en [status], o `null` si se
/// puede (`pending`) o ya esta emitido (`issued`).
String? withholdingBlockedMessage(WithholdingStatus status) => switch (status) {
  WithholdingStatus.pending || WithholdingStatus.issued => null,
  WithholdingStatus.notApplicable =>
    'Este documento no tiene IVA, así que no lleva retención.',
  WithholdingStatus.awaitingInvoice =>
    'Esta nota ajusta una factura que todavía no tiene comprobante. '
        'Emite primero el comprobante de la factura y vuelve aquí.',
};

/// El texto para mostrar de un fallo al emitir o consultar un comprobante.
///
/// Los codigos que piden un paso del usuario llevan un texto propio; el
/// resto usa el `detail` del core, que ya viene en español.
String withholdingFailureMessage(Failure failure) => switch (failure.code) {
  'FACTURA_SIN_RETENCION' => withholdingBlockedMessage(
    WithholdingStatus.awaitingInvoice,
  )!,
  notWithholdingAgentCode => notWithholdingAgentMessage,
  'CERTIFICADO_REQUERIDO' =>
    'Necesitas tu certificado de facturación activo para firmar el '
        'comprobante.',
  _ => failure.message,
};

/// Si la cuenta es agente de retencion, segun la respuesta de
/// `GET /retenciones/documentos`: `true` si respondio, `false` si el core
/// dijo `NO_ES_AGENTE_RETENCION`, `null` si no se pudo saber.
///
/// Se usa la respuesta del core y no la marca `indAgenteRet` de la sesion:
/// el core decide con `vatWithholdingAgent` de tax-payer, y las dos fuentes
/// no tienen por que coincidir.
bool? withholdingAgentFrom(Result<Object?> result) => switch (result) {
  Success() => true,
  Error(:final failure) when failure.code == notWithholdingAgentCode => false,
  Error() => null,
};

/// Un documento recibido que espera su comprobante.
class PendingWithholding {
  /// Crea el pendiente.
  const PendingWithholding({required this.document, required this.status});

  /// El documento recibido.
  final FiscalDocument document;

  /// `pending` (se puede emitir) o `awaitingInvoice` (espera la factura).
  final WithholdingStatus status;

  /// Si se puede emitir ya.
  bool get ready => status == WithholdingStatus.pending;
}

/// Los documentos de [received] que esperan comprobante segun [states]:
/// primero los que se pueden emitir y despues los que esperan su factura,
/// cada grupo del mas antiguo al mas nuevo (asi la factura sale antes que
/// sus notas). Un estado sin su documento en [received] se omite.
List<PendingWithholding> pendingWithholdings(
  List<WithholdingDocumentState> states,
  List<FiscalDocument> received,
) {
  final byId = {for (final d in received) d.id: d};
  final items = [
    for (final state in states)
      if (state.status == WithholdingStatus.pending ||
          state.status == WithholdingStatus.awaitingInvoice)
        if (byId[state.documentId] case final document?)
          PendingWithholding(document: document, status: state.status),
  ];
  return items..sort((a, b) {
    if (a.ready != b.ready) return a.ready ? -1 : 1;
    return a.document.issuedAt.compareTo(b.document.issuedAt);
  });
}

/// El estado de [documentId] en [states], o `null` si no esta.
WithholdingDocumentState? withholdingStateOf(
  List<WithholdingDocumentState> states,
  String documentId,
) {
  for (final state in states) {
    if (state.documentId == documentId) return state;
  }
  return null;
}

/// El comprobante de [vouchers] que retiene [documentId], o `null`. El core
/// emite uno por documento.
WithholdingVoucher? voucherForDocument(
  List<WithholdingVoucher> vouchers,
  String documentId,
) {
  for (final voucher in vouchers) {
    if (voucher.documentId == documentId) return voucher;
  }
  return null;
}

/// Si un documento de [type] puede llevar comprobante (facturas y notas).
bool withholdableType(FiscalDocumentType type) =>
    type != FiscalDocumentType.proforma;

/// `16 %`, `8 %` o `31 %`: el porcentaje sin decimales sobrantes.
String formatRatePercent(double percent) {
  final rounded = percent.roundToDouble();
  if (rounded == percent) return '${rounded.toInt()} %';
  return '${percent.toStringAsFixed(2).replaceAll('.', ',')} %';
}

/// El plazo orientativo para entregar el comprobante de IVA al proveedor
/// (18/12, como la web y V2): **2 dias habiles** despues de terminar la
/// quincena en que cae [documentDate] (dias 1 a 15 o 16 a fin de mes). Va
/// como el dia de Caracas a las 00:00 en UTC, listo para [formatShortDate].
///
/// Orientativo: no considera feriados. La regla es de la providencia
/// SNAT/2015/0049 y esta por validar con el Equipo Tributario; el core no
/// la publica.
DateTime withholdingDeadline(DateTime documentDate) {
  final day = caracasDate(documentDate);
  // El fin de la quincena: el 15, o el ultimo dia del mes.
  var end = DateTime.utc(day.year, day.month, day.day <= 15 ? 15 : 0);
  if (day.day > 15) end = DateTime.utc(day.year, day.month + 1, 0);
  var left = 2;
  while (left > 0) {
    end = end.add(const Duration(days: 1));
    if (end.weekday != DateTime.saturday && end.weekday != DateTime.sunday) {
      left--;
    }
  }
  return DateTime.utc(end.year, end.month, end.day, 4);
}

/// Si [on] (el dia en que se emite o se mira el comprobante) ya paso del
/// [deadline] de [withholdingDeadline]: se compara el dia de Caracas.
bool withholdingOverdue(DateTime deadline, DateTime on) {
  final d = caracasDate(deadline);
  final o = caracasDate(on);
  return DateTime.utc(o.year, o.month, o.day).isAfter(
    DateTime.utc(d.year, d.month, d.day),
  );
}

/// El aviso del plazo: el texto y si va en alerta. `documentDate` es la
/// fecha del documento que se retiene y [on] el dia en que se emite (o se
/// emitio) el comprobante.
({String text, bool late}) withholdingDeadlineNotice(
  DateTime documentDate,
  DateTime on,
) {
  final deadline = withholdingDeadline(documentDate);
  final late = withholdingOverdue(deadline, on);
  final until = formatShortDate(deadline);
  return (
    text: late
        ? 'El plazo para entregarlo al proveedor era hasta el $until: '
              '2 días hábiles después de terminar la quincena del documento.'
        : 'Plazo para entregarlo al proveedor: hasta el $until, 2 días '
              'hábiles después de terminar la quincena del documento.',
    late: late,
  );
}

/// El nombre del PDF del comprobante.
String withholdingPdfFileName(WithholdingVoucher voucher) =>
    'comprobante-retencion-${voucher.number}.pdf';

/// El nombre del XML del comprobante.
String withholdingXmlFileName(WithholdingVoucher voucher) =>
    'comprobante-retencion-${voucher.number}.xml';

/// El nombre del TXT cuando el core no manda `Content-Disposition`: el
/// mismo patron que usa el core, sin el RIF.
String form35FallbackFileName(String period, Fortnight? fortnight) =>
    'retenciones-$period${fortnight == null ? '' : '-q${fortnight.value}'}'
    '.txt';

/// El periodo fiscal del comprobante: `Diciembre 2026`, como en la web. Sale
/// del numero (`AAAAMM` + correlativo), que es el periodo en que se declara;
/// si el numero no tiene esa forma, del mes de emision en Caracas.
String withholdingFiscalPeriod(WithholdingVoucher v) {
  final match = RegExp(r'^(\d{4})(0[1-9]|1[0-2])\d').firstMatch(v.number);
  final date = caracasDate(v.issuedAt);
  final period = match != null
      ? '${match[2]}/${match[1]}'
      : '${date.month.toString().padLeft(2, '0')}/${date.year}';
  final text = formatFiscalPeriod(period) ?? period;
  return text[0].toUpperCase() + text.substring(1);
}

/// El texto que firma el telefono para emitir un comprobante de retencion de
/// ISLR, en UTF-8 y sin salto final:
///
/// ```text
/// RETENCION_ISLR
/// documento=<id del documento>
/// concepto=<codigo del concepto>
/// porcentaje=<1, 2, 3, 5...>
/// retenido=<lo retenido en centimos>
/// llave=<Idempotency-Key>
/// ```
///
/// Lleva lo retenido: lo firmado es lo que se vio, y si el calculo del core
/// cambio mientras tanto, el core rechaza.
String islrWithholdingSigningIntent({
  required String documentId,
  required String concept,
  required int percentage,
  required int withheldCents,
  required String idempotencyKey,
}) => [
  'RETENCION_ISLR',
  'documento=$documentId',
  'concepto=$concept',
  'porcentaje=$percentage',
  'retenido=$withheldCents',
  'llave=$idempotencyKey',
].join('\n');

/// Codigo del core cuando la cuenta no retiene ISLR.
const notIslrAgentCode = 'NO_ES_AGENTE_RETENCION_ISLR';

/// El texto para el contribuyente de un fallo de la retencion de ISLR. Los
/// codigos que piden un paso llevan texto propio; los de la firma salen como
/// en [withholdingFailureMessage].
String islrWithholdingFailureMessage(Failure failure) => switch (failure.code) {
  notIslrAgentCode => 'Tu cuenta no está designada para retener ISLR.',
  'RETENCION_YA_EMITIDA' =>
    'Este documento ya tiene un comprobante de retención de ISLR.',
  'MONTO_DESACTUALIZADO' =>
    'El cálculo cambió mientras revisabas. Vuelve a elegir el concepto y '
        'revisa lo retenido.',
  'CONCEPTO_NO_VALIDO' => 'Ese concepto o porcentaje no está permitido.',
  _ => withholdingFailureMessage(failure),
};
