/// Enlace que abrio la app antes de que hubiera sesion.
///
/// El QR del certificado abre `seniat://app/certificado?solicitud=...` y el de
/// firma de una proforma, `seniat://app/factura?proforma=...`; el boton de
/// revocar de la web, `seniat://app/facturas/certificado`. Si la app
/// arranca en frio o sin sesion, el guard manda al splash o al login y el
/// enlace se perderia: aca se guarda para llevar a la persona a el apenas
/// tenga sesion. Solo se recuerda un destino de [_rememberable], para que un
/// enlace no pueda dejar a nadie en una pantalla arbitraria despues del login.
class PendingDeepLink {
  /// Prefijos de las rutas que vale la pena recordar:
  /// - `/certificado`: QR del certificado desde la web;
  /// - `/factura`: QR de firma de una proforma desde la web;
  /// - `/nota`: QR de firma de una nota de credito o debito desde la web;
  /// - `/despacho`: QR de firma de una orden de entrega o guia de despacho
  ///   desde la web (11/12);
  /// - `/facturas/nueva`: acceso rapido «Facturar» desde el ingreso vinculado
  ///   (Vercel, 26/11);
  /// - `/facturas/certificado`: la web manda a revocar el certificado en la
  ///   app (`seniat://app/facturas/certificado`, 11/12): la revocacion solo
  ///   la hace el SDK de Apacuana, que vive en la app.
  static const List<String> _rememberable = [
    '/certificado',
    '/factura',
    '/nota',
    '/despacho',
    '/facturas/nueva',
    '/facturas/certificado',
  ];

  String? _location;

  /// Guarda [location] si es un destino recordable; si no, no hace nada.
  void remember(Uri location) {
    if (_rememberable.contains(location.path)) _location = location.toString();
  }

  /// `true` si hay un destino guardado.
  bool get hasPending => _location != null;

  /// Devuelve el destino guardado y lo olvida: se usa una sola vez.
  String? take() {
    final location = _location;
    _location = null;
    return location;
  }

  /// Descarta cualquier destino pendiente (por ejemplo si se cancela el acceso
  /// rapido «Facturar» desde el login vinculado).
  void clear() => _location = null;
}
