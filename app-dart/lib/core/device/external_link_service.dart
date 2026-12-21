import 'package:url_launcher/url_launcher.dart';

/// Abre fuera de la app una pagina web o el marcador del telefono.
///
/// La usan los avisos del carrusel de Inicio con enlace `EXTERNAL`, «Cómo
/// llegar» de Oficinas y «Llamar» de Ayuda y soporte. Existe como
/// abstraccion para que los tests no dependan del canal nativo.
abstract interface class ExternalLinkService {
  /// Abre [uri]. Devuelve `false` si el sistema no pudo abrirla.
  ///
  /// Solo acepta `https`: cualquier otro esquema devuelve `false` sin
  /// llamar al sistema, aunque quien llama ya lo haya filtrado.
  Future<bool> open(Uri uri);

  /// Abre el marcador con [number] (`tel:`). Devuelve `false` si el
  /// telefono no puede llamar (una tableta, un simulador).
  Future<bool> dial(String number);
}

/// [ExternalLinkService] sobre `url_launcher`.
///
/// Con el modo por defecto, iOS abre la pagina dentro de la app
/// (`SFSafariViewController`) y Android en el navegador.
class PlatformExternalLinkService implements ExternalLinkService {
  /// Crea el servicio.
  const PlatformExternalLinkService();

  @override
  Future<bool> open(Uri uri) async {
    if (!uri.isScheme('https') || uri.host.isEmpty) return false;
    try {
      return await launchUrl(uri);
    } on Object {
      // Sin navegador instalado, o una URL que el sistema rechaza: para quien
      // toco el boton es lo mismo que no poder abrirla.
      return false;
    }
  }

  @override
  Future<bool> dial(String number) async {
    final digits = number.replaceAll(RegExp('[^0-9+]'), '');
    if (digits.isEmpty) return false;
    try {
      return await launchUrl(Uri(scheme: 'tel', path: digits));
    } on Object {
      return false;
    }
  }
}
