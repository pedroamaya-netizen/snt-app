import 'dart:typed_data';

import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Lectura de los documentos fiscales y del modulo de facturacion.
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)`. Los mensajes de los
/// fallos vienen en español y se pueden mostrar tal cual.
abstract interface class FiscalDocumentsRepository {
  /// El modulo de facturacion de la sesion: estado del certificado y
  /// acciones. El RIF sale del token, no se manda
  /// (`GET /api/invoicing/module`).
  Future<Result<InvoicingModule>> module();

  /// La tasa BCV vigente (`GET /api/invoicing/exchange-rate`). `null` si hoy
  /// no hay una (`TASA_BCV_NO_DISPONIBLE`): entonces no se emite en divisas.
  Future<Result<ExchangeRate?>> exchangeRate();

  /// Las tasas BCV vigentes de las monedas de referencia
  /// (`GET /api/invoicing/exchange-rates`, 11/12), en el orden del core
  /// (USD, EUR, CNY, TRY, RUB). Una moneda sin tasa vigente no viene; la
  /// lista puede venir vacia.
  Future<Result<List<ExchangeRate>>> exchangeRates();

  /// El certificado de la sesion, activo o en tramite
  /// (`GET /api/invoicing/certificate`).
  Future<Result<CertificateEnrollment>> certificate();

  /// Pide al core que consulte al ente certificador el estado del
  /// certificado de la sesion (`POST /api/invoicing/certificate/sync`) y
  /// devuelve el estado que deja.
  Future<Result<CertificateEnrollment>> syncCertificate();

  /// La fe de vida del registro [use] termino con exito en la app (SDK de
  /// Apacuana): deja de estar pendiente
  /// (`POST /api/invoicing/certificate/liveness`).
  Future<Result<CertificateEnrollment>> markLiveness(RegistryUse use);

  /// Responde a «datos solicitados»: reenvia los dos registros con otra foto
  /// de la cedula (`POST /api/invoicing/certificate/correction`, multipart).
  Future<Result<CertificateEnrollment>> correctCertificate(
    Uint8List idDocument,
  );

  /// La app ya pidio con el SDK la revocacion de los dos certificados: el
  /// core la sigue hasta que el ente certificador la confirme
  /// (`POST /api/invoicing/certificate/revocation`).
  Future<Result<CertificateEnrollment>> requestRevocation(String reason);

  /// Los documentos de la sesion vistos desde [direction], opcionalmente de
  /// un solo [type] (`GET /api/invoicing/documents?rol=...`).
  ///
  /// Los de un tipo que esta version no conoce se descartan.
  Future<Result<List<FiscalDocument>>> documents({
    required DocumentDirection direction,
    FiscalDocumentType? type,
  });

  /// El documento [id] completo.
  Future<Result<FiscalDocument>> document(String id);

  /// El seguimiento del documento [id]: emision, aviso por correo al
  /// receptor y retencion del IVA
  /// (`GET /api/invoicing/documents/{id}/tracking`). La proforma trae la
  /// lista vacia; un documento ajeno, 404 `NO_ENCONTRADO`.
  Future<Result<DocumentTracking>> tracking(String id);

  /// El XML firmado del documento [id], tal como lo guarda el core.
  Future<Result<String>> documentXml(String id);

  /// El acuse de recibo del documento [id], tal como lo devuelve el core
  /// (`GET /api/invoicing/documents/{id}/acknowledgement`).
  Future<Result<Map<String, dynamic>>> documentAcknowledgement(String id);

  /// Los datos de facturacion del contribuyente [taxId] (para elegir un
  /// receptor): `GET /api/taxpayers/billing-parties/{rif}` de tax-payer, con
  /// el RIF sin guiones.
  Future<Result<FiscalParty>> taxpayer(String taxId);

  /// Emite una nota de credito o de debito sobre la factura [invoiceId]
  /// (`POST /api/invoicing/invoices/{id}/credit-notes` o `debit-notes`) y
  /// devuelve el documento emitido.
  ///
  /// En la de debito, [reason] es uno de `kind.reasons` y no va
  /// [adjustmentType]. En la de credito, [adjustmentType] va como
  /// `tipoAjuste` y [reason] es texto libre (hasta `noteReasonMaxLength`).
  /// [authorization] es la clave
  /// del certificado (`pin`, que este metodo **nunca registra ni guarda**) o,
  /// con certificado del telefono, su firma sobre el texto de la nota
  /// (`firmaDispositivo`, ver `noteSigningIntent`).
  /// [idempotencyKey] (hasta 100 caracteres) va en `Idempotency-Key`: el
  /// core solo repite los documentos emitidos con exito, asi que reusarla
  /// tras una clave equivocada es seguro.
  ///
  /// Una clave equivocada o bloqueada vuelve como `Error` con codigo
  /// `PIN_INVALIDO` o `PIN_BLOQUEADO` y un `SigningErrorDetail` en `cause`.
  Future<Result<FiscalDocument>> issueNote({
    required String invoiceId,
    required NoteKind kind,
    required String reason,
    required List<ContingencyItem> items,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
    NoteAdjustmentType? adjustmentType,
    bool pricesIncludeVat = false,
  });

  /// Crea una proforma (`POST /api/invoicing/proformas`) y devuelve el
  /// documento creado. El RIF del emisor sale del token.
  ///
  /// Crearla no pide la clave de firma. [idempotencyKey] va en
  /// `Idempotency-Key`: un reintento con la misma llave no la duplica.
  Future<Result<FiscalDocument>> createProforma(
    ProformaRequest request, {
    required String idempotencyKey,
  });

  /// Convierte la proforma [proformaId] en factura firmada
  /// (`POST /api/invoicing/proformas/{id}/conversion`) y devuelve la factura.
  ///
  /// [authorization] es la clave de firma del certificado (`pin` en el
  /// cuerpo) o la firma del telefono (`firmaDispositivo`); este metodo nunca
  /// registra ninguna. Los errores de clave vuelven como en [issueNote]; los
  /// de la firma del telefono (`CERTIFICADO_DISPOSITIVO_NO_ACTIVO`,
  /// `FIRMA_DISPOSITIVO_REQUERIDA`, `FIRMA_DISPOSITIVO_INVALIDA`) traen el
  /// texto del core. Reusar [idempotencyKey] tras un fallo es seguro: el
  /// core solo repite las facturas emitidas con exito.
  Future<Result<FiscalDocument>> convertProforma(
    String proformaId, {
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });
}
