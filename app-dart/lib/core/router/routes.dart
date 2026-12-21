/// Rutas de la app, en un solo lugar.
///
/// Se usan estas constantes en vez de strings literales para que renombrar una
/// ruta sea un cambio de compilacion y no una caceria de strings.
abstract final class Routes {
  /// Splash. Decide destino segun haya o no sesion persistida.
  static const splash = '/';

  /// Bienvenida v5 «En perspectiva»: cinco laminas antes del login. Se
  /// muestra una vez por telefono, sin sesion (ver
  /// `AppPreferences.hasSeenWelcome`), y se puede volver a ver desde la
  /// Ayuda.
  static const welcome = '/bienvenida';

  /// Login. Es la entrada sin sesion una vez vista la [welcome].
  static const login = '/login';

  /// Mi RIF desde el ingreso vinculado, sin sesion ni senal (Vercel
  /// `rif-escanear`).
  static const savedRif = '/acceso/mi-rif';

  /// Comprobante del RIF guardado, sin «Actualizar RIF» (Vercel
  /// `rif-comprobante`).
  static const savedRifReceipt = '/acceso/mi-rif/comprobante';

  /// Crear o activar la cuenta digital.
  static const activate = '/activate';

  /// "Olvidé mi contraseña" del login. Las pantallas del flujo cuelgan de
  /// esta ruta (ver `RecoveryRoutes`).
  static const forgotPassword = '/forgot-password';

  /// "Olvidé mi información" del login. Las pantallas del flujo cuelgan de
  /// esta ruta (ver `RecoveryRoutes`).
  static const forgotInfo = '/forgot-info';

  /// Aviso de que esta copia de la app no es la oficial. Sin sesion, la
  /// activacion y las recuperaciones de datos terminan aca.
  static const unofficialApp = '/copia-no-oficial';

  /// Aviso de que el entorno de ejecucion no es seguro (SEG-APP-003-01). Sin
  /// sesion, la activacion y las recuperaciones de datos terminan aca si el
  /// entorno bloquea.
  static const unsafeEnvironment = '/entorno-no-seguro';

  /// «Actualiza la app»: esta version ya no puede usarse. El guard manda aca
  /// desde cualquier ruta mientras `UpdateGate.updateRequired` sea `true`, y
  /// saca de aca cuando no. No esta en [publicRoutes]: el guard la resuelve
  /// antes de mirar la sesion, y sin bloqueo no se puede visitar.
  static const updateRequired = '/actualizar';

  /// Centro de ayuda.
  static const help = '/help';

  /// Terminos y privacidad.
  static const privacy = '/privacy';

  /// Alta de notificaciones. Requiere sesion y se muestra una sola vez.
  static const notificationSetup = '/notifications/setup';

  /// Vincular este telefono con biometria tras iniciar sesion con clave
  /// (Vercel `#vincular-telefono`, 27/11).
  static const linkPhone = '/vincular-telefono';

  /// Pantalla principal, requiere sesion. Rama 0 del shell del Inicio.
  static const home = '/home';

  /// Cartelera fiscal. Rama 1 del shell, compartida por los dos perfiles.
  static const homePortfolio = '/home/cartelera';

  /// Calendario. Rama 2 del shell, en los dos perfiles.
  static const homeCalendar = '/home/calendario';

  /// Servicios. Rama 3 del shell: los de la persona o el menu de la empresa,
  /// segun el perfil.
  static const homeServices = '/home/servicios';

  /// Perfil y ajustes. Rama 4 del shell.
  static const homeProfile = '/home/perfil';

  /// Facturacion. Fuera de la barra: esta oculta detras del interruptor.
  static const invoices = '/facturas';

  /// Crear la clave del certificado de facturacion. La abre el enlace del QR
  /// de la web, `seniat://app/certificado?solicitud=<id>` (flujo del mock
  /// local) o `seniat://app/certificado?rif=<RIF>` (demo contra el core);
  /// requiere sesion y el interruptor de facturacion.
  static const certificateRequest = '/certificado';

  /// Parametro del enlace con el id de la solicitud.
  static const certificateRequestParam = 'solicitud';

  /// Parametro del enlace con el RIF del titular (sin guiones, en mayusculas).
  /// Alternativa a [certificateRequestParam]: no consulta ningun servidor.
  static const certificateRequestRifParam = 'rif';

  /// Firmar una proforma que armo la web. La abre el enlace del QR que
  /// muestra la web, `seniat://app/factura?proforma=<id>`; requiere sesion y
  /// el interruptor de facturacion. No lleva RIF: se firma con la cuenta de
  /// la sesion.
  static const signProforma = '/factura';

  /// Parametro del enlace con el id (UUID) de la proforma.
  static const signProformaParam = 'proforma';

  /// Firmar una nota de credito o de debito que armo la web. La abre el
  /// enlace del QR, `seniat://app/nota?d=<base64url del JSON>`; requiere
  /// sesion y el interruptor de facturacion. Ver `parseNoteQr`.
  static const signNote = '/nota';

  /// Parametro del enlace con la nota codificada.
  static const signNoteParam = 'd';

  /// Firmar una orden de entrega o una guia de despacho que armo la web. La
  /// abre el enlace del QR, `seniat://app/despacho?d=<base64url del JSON>`;
  /// requiere sesion y el interruptor de facturacion. Ver `parseDispatchQr`.
  static const signDispatch = '/despacho';

  /// Parametro del enlace con el despacho codificado.
  static const signDispatchParam = 'd';

  /// Estado de la solicitud de acceso a una empresa. Se apila sobre el shell.
  static const accessRequestStatus = '/solicitud-acceso';

  /// Rutas alcanzables **sin** sesion.
  ///
  /// El guard usa este conjunto y no una comparacion contra una sola ruta:
  /// agregar una pantalla publica es sumarla aca, sin riesgo de que quede
  /// inalcanzable por olvido. La contraparte es que toda ruta que **no** este
  /// aca queda protegida por defecto, que es el default seguro.
  static const Set<String> publicRoutes = {
    welcome,
    login,
    savedRif,
    activate,
    forgotPassword,
    forgotInfo,
    unofficialApp,
    unsafeEnvironment,
    help,
    privacy,
  };

  /// `true` si [location] se puede visitar sin sesion.
  ///
  /// El flujo de activacion son mas de veinte pantallas colgando de
  /// [activate], y enumerarlas una por una en [publicRoutes] garantizaba que
  /// tarde o temprano una quedara afuera: el sintoma habria sido un salto
  /// inexplicable al login en mitad del tramite. Por eso todo el
  /// subarbol se evalua por prefijo.
  ///
  /// El prefijo se compara con la barra incluida para que una futura ruta
  /// `/activateSomething` no quede publica sin querer.
  static bool isPublic(String location) =>
      publicRoutes.contains(location) ||
      _publicPrefixes.any((prefix) => location.startsWith('$prefix/'));

  /// Subarboles publicos: la activacion, la ayuda y las dos recuperaciones de
  /// datos, que se recorren sin sesion.
  static const List<String> _publicPrefixes = [
    savedRif,
    activate,
    help,
    forgotPassword,
    forgotInfo,
  ];
}
