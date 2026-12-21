/// Prefijo del QR de "Mi codigo para facturas".
const _prefix = 'SENIAT:RIF:';

/// Lo que se le dice a quien escanea un codigo que no es de la app: el texto
/// del prototipo.
const invoiceQrRejection =
    'No reconocemos ese código. Pídele al cliente que abra «Mi código para '
    'facturas» en su app.';

final _bareRif = RegExp(r'^[VEJGPC]-?\d{6,9}-?\d?$', caseSensitive: false);

String _normalize(String rif) => rif.replaceAll('-', '').trim().toUpperCase();

/// Texto del QR con el que un contribuyente pide que le facturen: el prefijo
/// `SENIAT:RIF:` y su [rif] sin guiones y en mayusculas.
///
/// Solo lleva el RIF; los datos fiscales se consultan al leerlo. Sin
/// backend: el codigo se arma en el telefono.
String invoiceQrCode(String rif) => '$_prefix${_normalize(rif)}';

/// El RIF (sin guiones, en mayusculas) que trae el texto de un QR, o `null`
/// si [text] no es un codigo para facturas.
///
/// Acepta el codigo completo (`SENIAT:RIF:V123456789`, el prefijo sin
/// distinguir mayusculas) y tambien un RIF suelto (`J-00000002-2`). Cualquier
/// otro texto, como el QR del certificado `seniat://app/certificado?...`,
/// da `null`.
String? rifFromInvoiceQr(String text) {
  final value = text.trim();
  if (value.toUpperCase().startsWith(_prefix)) {
    final rif = _normalize(value.substring(_prefix.length));
    return rif.isEmpty ? null : rif;
  }
  return _bareRif.hasMatch(value) ? _normalize(value) : null;
}
