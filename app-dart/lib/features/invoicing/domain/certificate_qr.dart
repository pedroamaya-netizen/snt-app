import 'package:seniat/core/router/routes.dart';

/// Ubicacion de la app a la que lleva el QR del portal, o `null` si [raw] no
/// es un codigo de solicitud de certificado.
///
/// El QR es `seniat://app/certificado?rif=<RIF>` o
/// `seniat://app/certificado?solicitud=<id>`: esquema `seniat`, host `app`,
/// ruta `/certificado` y exactamente uno de los dos parametros con valor. El
/// resultado es la ruta [Routes.certificateRequest] con ese mismo parametro.
///
/// No valida el formato del RIF: eso lo hace la ruta contra la sesion.
Uri? certificateQrTarget(String raw) {
  try {
    final uri = Uri.parse(raw.trim());
    if (uri.scheme != 'seniat' ||
        uri.host != 'app' ||
        uri.path != '/certificado') {
      return null;
    }
    final params = uri.queryParametersAll;
    final present = {
      for (final key in const [
        Routes.certificateRequestRifParam,
        Routes.certificateRequestParam,
      ])
        if (params[key] case [final value] when value.isNotEmpty) key: value,
    };
    if (present.length != 1) return null;
    return Uri(path: Routes.certificateRequest, queryParameters: present);
  } on FormatException {
    return null;
  }
}
