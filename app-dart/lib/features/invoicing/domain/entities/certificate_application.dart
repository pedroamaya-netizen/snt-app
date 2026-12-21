import 'dart:typed_data';

/// Lo que la app manda al core para pedir el certificado de facturacion.
///
/// Es el alta del core (`POST /api/invoicing/certificate/requests`): la
/// cedula, la clave de firma y la aceptacion de la custodia. El RIF sale del
/// token y el resto de los datos del contribuyente (nombre, correo, telefono,
/// comprobante de RIF) los toma el core del padron. La solicitud va sin fe de
/// vida (decision del 18-nov): esta entidad no lleva ninguna foto de ella.
class CertificateApplication {
  /// Crea la solicitud.
  const CertificateApplication({
    required this.idDocument,
    required this.pin,
    required this.acceptsCustody,
    this.deviceCsrPem,
  });

  /// Tope de la foto de la cedula: el core la rechaza con 4 MB o mas.
  static const int maxIdDocumentBytes = 4 * 1024 * 1024;

  /// Foto del frente de la cedula, en JPEG. Vive en memoria hasta el envio.
  final Uint8List idDocument;

  /// Clave de firma: de 8 a 64 caracteres (reglas de `ReglasPin` del core,
  /// ver `CertificateKeyRule`). Protege la llave que el SENIAT custodia en
  /// su HSM. El core no la guarda en claro ni la devuelve. El campo se llama
  /// `pin` por el contrato.
  final String pin;

  /// La persona acepta que su llave quede custodiada en el HSM del SENIAT.
  /// El core exige `true`.
  final bool acceptsCustody;

  /// CSR PKCS#10 en PEM de la llave que nacio en el telefono
  /// (`csrDispositivo`). Sin el, el core emite un solo certificado.
  final String? deviceCsrPem;

  /// Esta misma solicitud con el CSR del telefono.
  CertificateApplication withDeviceCsr(String csrPem) => CertificateApplication(
    idDocument: idDocument,
    pin: pin,
    acceptsCustody: acceptsCustody,
    deviceCsrPem: csrPem,
  );
}
