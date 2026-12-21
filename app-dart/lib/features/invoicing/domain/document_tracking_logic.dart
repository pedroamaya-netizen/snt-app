import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Cada cuanto se vuelve a pedir el seguimiento mientras el aviso al
/// receptor sigue en cola. El core lo despacha cada 30 s.
const trackingRefreshInterval = Duration(seconds: 10);

/// Tope de esas consultas (2 minutos a 10 s): el correo puede tardar mas;
/// al volver a entrar se consulta de nuevo.
const trackingMaxRefreshes = 12;

/// Si vale la pena volver a pedir el seguimiento: el aviso por correo al
/// receptor sigue `PENDIENTE`. La retencion pendiente no cuenta: depende del
/// receptor y puede tardar dias.
bool isReceiverNoticePending(DocumentTracking? tracking) =>
    tracking?.eventOf(DocumentTrackingType.receiverNotice)?.state ==
    DocumentTrackingState.pending;

/// Tono del aviso al receptor en el resultado de la emision.
enum ReceiverNoticeTone {
  /// El correo salio.
  success,

  /// En cola, o el receptor no tiene correo (no es un error).
  info,

  /// El correo no salio.
  warning,
}

/// El estado del aviso al receptor para el resultado de la emision.
class ReceiverNotice {
  /// Crea el aviso.
  const ReceiverNotice(this.tone, this.text);

  /// Como se pinta.
  final ReceiverNoticeTone tone;

  /// Lo que se lee.
  final String text;
}

/// El aviso al receptor de [tracking] para el resultado de la emision, o
/// `null` si no hay aviso (documento a «Cliente», o el seguimiento no
/// respondio). [noun] es el documento con su articulo: «la factura», «la
/// nota de crédito».
ReceiverNotice? receiverNoticeOf(
  DocumentTracking? tracking, {
  String noun = 'la factura',
}) {
  final event = tracking?.eventOf(DocumentTrackingType.receiverNotice);
  if (event == null) return null;
  return switch (event.state) {
    DocumentTrackingState.sent => ReceiverNotice(
      ReceiverNoticeTone.success,
      event.destination == null
          ? 'Enviada al correo del receptor'
          : 'Enviada al correo del receptor ${event.destination}',
    ),
    DocumentTrackingState.pending => const ReceiverNotice(
      ReceiverNoticeTone.info,
      'Enviando aviso al receptor…',
    ),
    DocumentTrackingState.noEmail => ReceiverNotice(
      ReceiverNoticeTone.info,
      'El receptor no tiene correo registrado: verá $noun en sus recibidas',
    ),
    DocumentTrackingState.failed => ReceiverNotice(
      ReceiverNoticeTone.warning,
      'No se pudo avisar por correo; el receptor verá $noun en sus '
      'recibidas',
    ),
    _ => null,
  };
}

/// El documento de [type] con su articulo, en minusculas: «la factura».
String documentNounOf(FiscalDocumentType type) =>
    'la ${documentKindName(type).toLowerCase()}';

/// Los pasos del seguimiento de [detail] con los eventos del core.
///
/// Sin [tracking], o sin eventos (proforma, o el seguimiento no respondio),
/// quedan los pasos que se deducen del documento ([trackingEvents]). Con
/// eventos, la emision, el aviso y la retencion salen del core; la
/// contingencia y la anulacion siguen saliendo del documento, que es quien
/// las conoce.
List<TrackingEvent> trackingEventsWith(
  DocumentDetail detail,
  DocumentTracking? tracking,
) {
  final d = detail.document;
  if (tracking == null ||
      tracking.events.isEmpty ||
      d.type == FiscalDocumentType.proforma) {
    return trackingEvents(detail);
  }
  final annulled = d.status == FiscalDocumentStatus.annulled;
  final issued = tracking.eventOf(DocumentTrackingType.issued);
  final notice = tracking.eventOf(DocumentTrackingType.receiverNotice);
  final withholding = tracking.eventOf(DocumentTrackingType.vatWithholding);
  return [
    if (d.contingency != null)
      ...contingencyTrackingEvents(d)
    else if (issued != null)
      ?_issuedStep(issued, d),
    if (notice != null) ?_noticeStep(notice),
    if (annulled) annulledTrackingEvent,
    if (!annulled)
      if (withholding != null)
        ?_withholdingStep(withholding, received: detail.received)
      else
        ?withholdingTrackingEvent(detail),
  ];
}

String? _when(DocumentTrackingEvent event) =>
    event.at == null ? null : formatDateTimeLabel(event.at!);

String? _joined(List<String> parts) => parts.isEmpty ? null : parts.join(' · ');

String _attempts(int? n) => n != null && n > 1 ? ' · $n intentos' : '';

TrackingEvent? _issuedStep(DocumentTrackingEvent e, FiscalDocument d) {
  if (e.state != DocumentTrackingState.done) return null;
  return TrackingEvent(
    title: '${documentKindName(d.type)} firmada y emitida',
    detail: [
      'Nº de control ${d.controlNumber ?? '—'}',
      ?_when(e),
    ].join(' · '),
  );
}

TrackingEvent? _noticeStep(DocumentTrackingEvent e) {
  final to = e.destination;
  return switch (e.state) {
    DocumentTrackingState.sent => TrackingEvent(
      title: 'Aviso enviado al receptor',
      detail: _joined([if (to != null) 'Al correo $to', ?_when(e)]),
    ),
    DocumentTrackingState.pending => TrackingEvent(
      title: 'Enviando aviso al receptor',
      detail:
          '${to == null ? 'Por correo' : 'Al correo $to'}'
          '${_attempts(e.attempts)}. Puede tardar unos minutos.',
      done: false,
    ),
    DocumentTrackingState.noEmail => const TrackingEvent(
      title: 'Sin aviso por correo',
      detail:
          'El receptor no tiene correo registrado: lo verá en sus '
          'recibidas.',
    ),
    DocumentTrackingState.failed => TrackingEvent(
      title: 'No se pudo avisar por correo',
      detail: [
        'El receptor lo verá en sus recibidas${_attempts(e.attempts)}',
        ?_when(e),
      ].join(' · '),
      done: false,
      failed: true,
    ),
    // Un estado que esta version no conoce no se inventa: no se muestra.
    _ => null,
  };
}

TrackingEvent? _withholdingStep(
  DocumentTrackingEvent e, {
  required bool received,
}) => switch (e.state) {
  DocumentTrackingState.pending =>
    received
        ? const TrackingEvent(
            title: 'Falta la retención del IVA',
            detail: 'Como agente de retención, emite el comprobante.',
            done: false,
          )
        : const TrackingEvent(
            title: 'Retención de IVA pendiente',
            detail:
                'El receptor es agente de retención: retiene el IVA y '
                'emite el comprobante de retención.',
            done: false,
          ),
  DocumentTrackingState.withheld => TrackingEvent(
    title: 'Comprobante de retención emitido',
    detail: _joined([
      if (e.voucherNumber case final n?) 'Nº $n',
      ?_when(e),
    ]),
    voucherId: e.voucherId,
  ),
  _ => null,
};
