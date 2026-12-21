/// Error de dominio, ya traducido desde la capa de datos.
///
/// Un [Failure] es un **valor que se devuelve**, no algo que se lanza: viaja
/// dentro de un `Result`. Las excepciones de `dio` mueren en la capa `data` y
/// se convierten aca (ver `mapDioException`).
///
/// Es una `sealed class`: agregar una variante hace que el compilador marque
/// todos los `switch` que quedaron incompletos. Eso es deseado, no un estorbo.
///
/// Estas clases no definen `==` a proposito. Comparar failures por valor
/// invitaria a tests atados al texto del mensaje, que es contenido de UI y va a
/// cambiar. Los tests comparan el tipo (`isA<NetworkFailure>()`) y los campos
/// que importan (`statusCode`, `fieldErrors`).
sealed class Failure {
  /// Crea un failure con un mensaje presentable al usuario.
  const Failure({
    required this.message,
    this.cause,
    this.code,
    this.captchaRequired = false,
  });

  /// Mensaje en lenguaje natural, apto para mostrar en la UI.
  final String message;

  /// Codigo estable del servidor (`code` del cuerpo de error), en ingles y
  /// `UPPER_SNAKE`: `BOARD_REGISTRY_INCOMPLETE`, `USER_INCORRECT_PASSWORD`…
  ///
  /// Lo mandan auth-service y tax-account-service desde 2026-11-15 (rama
  /// `feat/integration-daniel`), y tax-payer desde 2026-11-17 (`f7264be4`,
  /// el nombre de su `MessageKey`). **Para decidir, mirar esto y no
  /// [message]**, que puede cambiar. `null` si el servidor no lo manda: el
  /// gateway (`problem+json`), un servicio que todavia no lo tiene, o un
  /// fallo sin respuesta.
  final String? code;

  /// `true` si el error trae `captchaRequired: true`: el backend pide el
  /// captcha **antes del proximo intento** (captcha por riesgo, auth-service
  /// 2026-11-23). De lo que usa la app lo mandan `signin`,
  /// `password-recovery/identify`, `onboarding/process`,
  /// `onboarding/process/new-person` y, desde el 2026-11-24, `recovery/open`,
  /// y solo en errores. Lo recoge `CaptchaGate`.
  final bool captchaRequired;

  /// Causa tecnica original (excepcion, respuesta cruda). Solo para logging:
  /// nunca se muestra al usuario.
  final Object? cause;
}

/// No se pudo hablar con el servidor: sin conexion, DNS caido, timeout o
/// certificado invalido. Reintentable.
final class NetworkFailure extends Failure {
  /// Crea un [NetworkFailure].
  const NetworkFailure({
    super.message = 'No pudimos conectarnos. Revisa tu conexión a internet.',
    super.cause,
  });

  // Literal y no runtimeType: las builds de release van con --obfuscate y
  // runtimeType.toString() devolveria un nombre mangleado en los logs.
  @override
  String toString() => 'NetworkFailure($message)';
}

/// El servidor respondio pero fallo (5xx). No es culpa del cliente.
final class ServerFailure extends Failure {
  /// Crea un [ServerFailure] con el codigo HTTP recibido.
  const ServerFailure({
    required this.statusCode,
    super.message = 'El servidor tuvo un problema. Intenta de nuevo más tarde.',
    super.cause,
    super.code,
    super.captchaRequired,
    this.serverMessage,
  });

  /// Codigo HTTP devuelto por el backend.
  final int statusCode;

  /// El `message` del cuerpo, cuando el servicio lo manda.
  ///
  /// Va aparte de [message] a proposito: un 5xx sigue mostrando el texto
  /// generico, y solo la pantalla cuyo contrato promete un texto para el
  /// usuario lo lee (el 503 del carrusel de Inicio). Asi un 500 con un
  /// mensaje tecnico no llega a la pantalla.
  final String? serverMessage;

  @override
  String toString() => 'ServerFailure($statusCode, $message)';
}

/// La sesion no es valida o no alcanza para la operacion (401 / 403).
///
/// Cuando llega un 401 el `AuthInterceptor` ya intento refrescar el token; si
/// esta failure sale hacia arriba es porque el refresh tambien fallo.
final class UnauthorizedFailure extends Failure {
  /// Crea un [UnauthorizedFailure].
  const UnauthorizedFailure({
    super.message = 'Tu sesión expiró. Inicia sesión de nuevo.',
    super.cause,
    super.code,
    super.captchaRequired,
  });

  @override
  String toString() => 'UnauthorizedFailure($message)';
}

/// El backend rechazo los datos enviados (400 / 422).
///
/// [fieldErrors] mapea nombre de campo a la lista de mensajes de ese campo, tal
/// como viene en `details` del contrato de error. Sirve para pintar los errores
/// bajo cada input del formulario.
final class ValidationFailure extends Failure {
  /// Crea un [ValidationFailure].
  const ValidationFailure({
    super.message = 'Revisa los datos ingresados.',
    this.fieldErrors = const {},
    this.remainingAttempts,
    super.cause,
    super.code,
    super.captchaRequired,
  });

  /// Errores por campo, en el formato `{ 'email': ['ya esta en uso'] }`.
  final Map<String, List<String>> fieldErrors;

  /// Intentos que le quedan al codigo de confirmacion (`remainingAttempts`),
  /// o `null` si el servidor no lo manda. Solo viene con `OTP_INVALID`; en 0
  /// el codigo ya no sirve.
  final int? remainingAttempts;

  @override
  String toString() => 'ValidationFailure($message, $fieldErrors)';
}

/// El recurso no existe, o el backend no quiere decir si existe (404).
///
/// Separado de [UnknownFailure] porque hay flujos que dependen de el: abrir la
/// sesion de onboarding responde 404 cuando la cedula todavia no paso por la
/// verificacion facial, y eso manda a la camara, no a un error.
final class NotFoundFailure extends Failure {
  /// Crea un [NotFoundFailure].
  const NotFoundFailure({
    super.message = 'No encontramos lo que buscabas.',
    super.cause,
    super.code,
    super.captchaRequired,
  });

  @override
  String toString() => 'NotFoundFailure($message)';
}

/// Demasiados intentos en poco tiempo (429), o el usuario bloqueado por
/// claves erradas (423 `USER_ACCOUNT_LOCKED` de `signin`, 2026-11-25).
///
/// No se reintenta solo: el tope lo pone el servidor y reintentar lo agrava.
final class RateLimitedFailure extends Failure {
  /// Crea un [RateLimitedFailure].
  const RateLimitedFailure({
    super.message =
        'Hiciste demasiados intentos. Vuelve a intentarlo más tarde.',
    super.cause,
    super.code,
    super.captchaRequired,
    this.retryAfter,
  });

  /// Cuanto falta para poder intentar de nuevo, segun el servidor
  /// (`Retry-After`, o `retryAvailableAt` si la cabecera no sirve). `null` si
  /// no lo dijo.
  final Duration? retryAfter;

  @override
  String toString() => 'RateLimitedFailure($message)';
}

/// Por que no se pudo usar la llave del telefono.
enum DeviceKeyFailureReason {
  /// Este telefono no puede tener la llave: sin implementacion nativa (iOS
  /// por ahora) o sin bloqueo de pantalla.
  unsupported,

  /// La llave pide que el usuario se autentique y no lo hizo a tiempo.
  notAuthenticated,

  /// La persona cerro el dialogo biometrico sin confirmar.
  canceled,

  /// La llave quedo invalidada: se registro una huella o un rostro nuevo
  /// despues de crearla (`KeyPermanentlyInvalidatedException`).
  invalidated,

  /// No hay llave con ese alias en este telefono.
  notFound,

  /// Cualquier otro fallo del almacen de llaves del sistema.
  failed,
}

/// La llave de firma del telefono no estuvo disponible.
final class DeviceKeyFailure extends Failure {
  /// Crea un [DeviceKeyFailure].
  const DeviceKeyFailure({
    required this.reason,
    super.message = 'No pudimos usar la llave de seguridad de tu teléfono.',
    super.cause,
    super.code,
  });

  /// Que paso, para decidir sin mirar el mensaje.
  final DeviceKeyFailureReason reason;

  @override
  String toString() => 'DeviceKeyFailure($reason)';
}

/// Cualquier cosa que no encaje en las anteriores.
///
/// Si esta variante empieza a aparecer seguido en los logs, es señal de que
/// falta una traduccion en `mapDioException`, no de que haya que ignorarla.
final class UnknownFailure extends Failure {
  /// Crea un [UnknownFailure].
  const UnknownFailure({
    super.message = 'Ocurrió un error inesperado.',
    super.cause,
    super.code,
    super.captchaRequired,
  });

  @override
  String toString() => 'UnknownFailure($message)';
}

/// Envoltorio para *lanzar* un [Failure] donde el framework lo exige.
///
/// Los `Failure` son valores que se devuelven, no excepciones, y por eso no
/// extienden `Exception`. Pero hay un lugar donde hay que lanzar: el `build()`
/// de un `AsyncNotifier`, cuya unica forma de terminar en `AsyncError` es
/// lanzando. Para eso existe esta clase, y solo para eso.
///
/// Quien lee el error usa [failureOf], que desenvuelve tanto un [Failure]
/// suelto (el caso de `AsyncValue.error(failure)`) como este envoltorio.
final class FailureException implements Exception {
  /// Envuelve [failure].
  const FailureException(this.failure);

  /// El error de dominio transportado.
  final Failure failure;

  @override
  String toString() => 'FailureException($failure)';
}

/// Extrae el [Failure] de un objeto de error de `AsyncValue`.
///
/// Acepta un [Failure] directo, un [FailureException], o cualquier otra cosa
/// (que degrada a [UnknownFailure] en vez de reventar en la UI).
Failure failureOf(Object error) => switch (error) {
  final Failure failure => failure,
  final FailureException wrapped => wrapped.failure,
  _ => UnknownFailure(cause: error),
};
