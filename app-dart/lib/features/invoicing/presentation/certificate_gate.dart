import 'package:seniat/features/invoicing/presentation/document_draft_notifier.dart';

/// El titulo, el subtitulo y el texto del boton de la pantalla que bloquea
/// una factura o proforma sin certificado activo (los del prototipo).
///
/// La comparten el asistente y «Facturar con QR» para no repetir las
/// variantes: en revision, empresa y persona natural. El core exige el
/// certificado activo tambien para crear una proforma, asi que ella tampoco
/// lleva el «Mientras tanto puedes hacer proformas» del prototipo.
({String title, String subtitle, String button}) certificateGateTexts(
  DraftContext context, {
  required bool proforma,
}) {
  final inReview = context.certificateInReview;
  final String subtitle;
  if (inReview) {
    subtitle = proforma
        ? 'Cuando lo aprueben podrás hacer proformas y facturas.'
        : 'Cuando lo aprueben podrás firmar facturas.';
  } else if (RegExp('^[JGC]', caseSensitive: false).hasMatch(
    context.ownTaxId,
  )) {
    subtitle =
        'Es el de la empresa y sirve para firmar sus facturas, notas y '
        'comprobantes.';
  } else {
    subtitle =
        'Con él firmas facturas, notas y comprobantes. Se pide una sola '
        'vez.';
  }
  return (
    title: inReview
        ? 'Tu certificado está en revisión'
        : 'Primero solicita tu certificado',
    subtitle: subtitle,
    button: inReview ? 'Ver el estado' : 'Solicitar el certificado',
  );
}
