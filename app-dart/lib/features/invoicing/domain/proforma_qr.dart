import 'package:seniat/core/router/routes.dart';

final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// El id de proforma de [raw] en minusculas, o `null` si no es un UUID.
///
/// El core usa UUID y los devuelve en minusculas: el enlace puede traerlo en
/// mayusculas (un QR alfanumerico lo permite) y se normaliza para que sea
/// el mismo id que el de la proforma. No se acepta nada mas que el UUID: ni
/// espacios, ni ids cortos, ni rutas.
String? proformaIdFrom(String? raw) {
  if (raw == null || !_uuid.hasMatch(raw)) return null;
  return raw.toLowerCase();
}

/// Ubicacion de la app a la que lleva el QR de firma de una proforma, o
/// `null` si [raw] no es ese codigo.
///
/// El QR que muestra la web es `seniat://app/factura?proforma=<id>`: esquema
/// `seniat`, host `app`, ruta `/factura` y **un solo** parametro `proforma`
/// con un UUID. No lleva el RIF: la app firma con el de su sesion, y el core
/// responde 404 si la proforma no es de esa cuenta. El resultado es la ruta
/// [Routes.signProforma] con el id en minusculas.
///
/// Hermano de `certificateQrTarget`: los dos QR de la web son del mismo
/// esquema, y el lector prueba uno y luego el otro.
Uri? proformaQrTarget(String raw) {
  try {
    final uri = Uri.parse(raw.trim());
    if (uri.scheme != 'seniat' ||
        uri.host != 'app' ||
        uri.path != Routes.signProforma) {
      return null;
    }
    final params = uri.queryParametersAll;
    if (params.length != 1) return null;
    if (params[Routes.signProformaParam] case [final value]) {
      final id = proformaIdFrom(value);
      if (id != null) {
        return Uri(
          path: Routes.signProforma,
          queryParameters: {Routes.signProformaParam: id},
        );
      }
    }
    return null;
  } on FormatException {
    return null;
  }
}
