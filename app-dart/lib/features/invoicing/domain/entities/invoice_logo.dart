import 'dart:typed_data';

/// El logo que el contribuyente carga una vez y sale en todos sus
/// documentos, debajo del logo del SENIAT (Personalizacion, 11/12).
///
/// No se compara por valor: el notifier lo reemplaza entero.
class InvoiceLogo {
  /// Crea el logo.
  const InvoiceLogo({required this.bytes, required this.contentType});

  /// Los bytes de la imagen, tal como los guardo el core.
  final Uint8List bytes;

  /// `image/png`, `image/jpeg` o `image/webp`.
  final String contentType;
}
