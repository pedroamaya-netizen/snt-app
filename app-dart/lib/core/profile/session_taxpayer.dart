import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

part 'session_taxpayer.g.dart';

/// Contribuyente de la sesion activa, o `null` si no hay sesion.
///
/// **`core` declara, `bootstrap.dart` implementa.** La identidad sale de
/// `GET /api/auth/me`, que es de la feature de auth, y `core` no puede
/// importarla (regla 7 de CLAUDE.md). Es el mismo patron que
/// `sessionRevokerProvider`: aca vive el contrato con un default inofensivo, y
/// la raiz de composicion lo sobreescribe con el valor real.
///
/// El default `null` es exactamente "la app todavia no sabe quien es el
/// contribuyente": todo lo que depende de esto se comporta como antes de que
/// existiera. Es lo que ven los tests que no lo sobreescriben.
@Riverpod(keepAlive: true)
TaxpayerIdentity? sessionTaxpayer(Ref ref) => null;

/// Usuario con el que se inicio sesion, o `null` si no se sabe.
///
/// **No siempre es el RIF:** en las cuentas viejas es el usuario del portal.
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.
@Riverpod(keepAlive: true)
String? sessionUsername(Ref ref) => null;

/// Mensaje cuando hay sesion pero no se sabe quien es el contribuyente.
///
/// Lo usan el Inicio y las pantallas de identidad (Perfil, RIF) en vez de
/// caer en los datos de demostracion.
const sessionTaxpayerUnavailableMessage =
    'No pudimos confirmar quién inició sesión. Revisa tu conexión e intenta '
    'de nuevo.';

/// En que punto esta la identidad del contribuyente de la sesion.
///
/// [sessionTaxpayer] solo puede decir `null` para cuatro situaciones distintas;
/// esto las separa, que es lo que necesitan las pantallas para no mostrar
/// datos de demostracion —o los de otra cuenta— en lugar de los reales.
enum SessionTaxpayerStatus {
  /// No hay sesion. Tambien es el default cuando nadie inyecta el estado real,
  /// que es lo que ven los tests: todo se comporta como antes de la identidad.
  signedOut,

  /// Hay sesion pero todavia no llego `GET /api/auth/me`.
  resolving,

  /// Hay sesion y `GET /api/auth/me` fallo. Se ofrece reintentar.
  failed,

  /// Hay sesion y se sabe quien es el contribuyente.
  ready,
}

/// Estado de la identidad de la sesion.
///
/// Mismo patron que [sessionTaxpayer]: default inofensivo aca, valor real
/// inyectado desde `bootstrap.dart`.
@Riverpod(keepAlive: true)
SessionTaxpayerStatus sessionTaxpayerStatus(Ref ref) =>
    SessionTaxpayerStatus.signedOut;

/// Vuelve a pedir la identidad cuando quedo en
/// [SessionTaxpayerStatus.failed].
///
/// `core` no conoce a quien la pide; `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.
@Riverpod(keepAlive: true)
void Function() sessionTaxpayerRetry(Ref ref) => () {};

/// Vuelve a leer las empresas de la sesion y devuelve si se pudo.
///
/// `auth/me` lee las empresas de la base en cada llamada: tras aceptar una
/// invitacion basta releerlo para que aparezca. `core` no conoce a auth;
/// `bootstrap.dart` inyecta la accion real.
/// El default no hace nada.
@Riverpod(keepAlive: true)
Future<bool> Function() sessionLinksReload(Ref ref) =>
    () async => false;

/// Empresas y origen de la sesion activa.
///
/// Mismo patron que [sessionTaxpayer]: `core` declara un default inofensivo y
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.
@Riverpod(keepAlive: true)
SessionLinks sessionLinks(Ref ref) => SessionLinks.none;
