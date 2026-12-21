import 'package:seniat/core/error/failure.dart';

/// Respuesta de un paso de la recuperacion de usuario y clave.
///
/// Es un sealed propio y no un `Result<T>` por dos razones. `Failure` es
/// `sealed` en `core`, asi que no admite variantes definidas en otra
/// libreria. Y los rechazos conocidos del backend no son fallos: "la respuesta
/// es incorrecta" se muestra en la misma pantalla, "la recuperacion vencio"
/// lleva a una pantalla final, y un error de red es otra cosa. Separarlos en el
/// tipo evita que la pantalla tenga que comparar textos.
sealed class RecoveryReply<T> {
  const RecoveryReply();

  /// `true` si el backend pide el captcha para el proximo intento (captcha
  /// por riesgo, 2026-11-23): el error traia `captchaRequired: true`. Solo
  /// puede pasar al identificar en «Olvidé mi contraseña» y al abrir el
  /// proceso de la reactivacion.
  bool get captchaRequired => false;
}

/// El paso salio bien.
final class RecoveryOk<T> extends RecoveryReply<T> {
  /// Crea la respuesta con [value].
  const RecoveryOk(this.value);

  /// Lo que devolvio el paso.
  final T value;
}

/// El backend rechazo el paso por un motivo que la app reconoce.
final class RecoveryRejected<T> extends RecoveryReply<T> {
  /// Crea el rechazo.
  const RecoveryRejected(
    this.reason,
    this.message, {
    this.captchaRequired = false,
    this.remainingAttempts,
  });

  /// Que rechazo fue.
  final RecoveryRejection reason;

  /// Texto para mostrar. Casi siempre es el del servidor, que ya esta
  /// escrito para el contribuyente.
  final String message;

  @override
  final bool captchaRequired;

  /// Intentos que le quedan al codigo, o `null` si el servidor no lo manda.
  /// Solo viene con `OTP_INVALID`; en 0 el codigo ya no sirve.
  final int? remainingAttempts;
}

/// El paso fallo por algo que no es un rechazo conocido: red, servidor caido
/// o un contrato que cambio.
final class RecoveryFailed<T> extends RecoveryReply<T> {
  /// Crea el fallo.
  const RecoveryFailed(this.failure);

  /// El error de dominio.
  final Failure failure;

  @override
  bool get captchaRequired => failure.captchaRequired;
}

/// Como termina la recuperacion cuando un rechazo no tiene arreglo dentro de
/// la misma sesion.
enum RecoveryEnd {
  /// La sesion vencio o se agotaron los intentos: hay que volver a empezar.
  expired,

  /// Se agoto el tope de codigos de la sesion: esperar no lo libera.
  tooManyCodes,

  /// Esta via no le sirve: tiene que ir al canal asistido.
  assistedChannel,
}

/// Motivos por los que un paso de la recuperacion se rechaza.
///
/// La mayoria salen del backend (los reconoce la capa `data` por su texto).
/// [companyAccount] lo decide la app antes de llamar.
enum RecoveryRejection {
  /// El captcha no coincide, vencio o ya se uso.
  captcha,

  /// Hace falta el captcha y no vino (`400 CAPTCHA_REQUIRED`, captcha por
  /// riesgo). No se ejecuto nada ni se conto el intento.
  captchaRequired,

  /// RIF de empresa: las empresas no tienen preguntas en el padron.
  companyAccount,

  /// El padron rechazo la identificacion. Es un mensaje unico a proposito.
  cannotStart,

  /// El contribuyente existe pero no tiene preguntas de seguridad.
  noQuestions,

  /// Alguna respuesta no coincide.
  wrongAnswers,

  /// No hay correo o celular registrado para el canal pedido.
  noContact,

  /// Paso menos de un minuto desde el codigo anterior.
  waitBeforeResend,

  /// Se pidieron demasiados codigos en la sesion.
  tooManyCodes,

  /// El envio de codigos esta apagado en el servidor.
  otpUnavailable,

  /// El proveedor no entrego el codigo. Se puede pedir otro de inmediato.
  deliveryFailed,

  /// El envio no respondio a tiempo: el codigo puede haber llegado o no.
  deliveryUncertain,

  /// Los seis digitos no coinciden.
  wrongCode,

  /// El codigo vencio, ya se uso o fue reemplazado: hay que pedir otro.
  codeExpired,

  /// El servidor no puede mostrar las cuentas (403 al validar el codigo).
  accountsUnavailable,

  /// La clave nueva es igual a la actual.
  sameAsCurrent,

  /// La sesion de recuperacion vencio o no llego a este paso.
  sessionExpired,

  /// Se agotaron los intentos de preguntas o de codigo.
  tooManyAttempts,

  /// El documento no esta registrado o no tiene usuario del portal.
  documentNotFound,

  /// La cedula tiene una inscripcion en curso o un cierre que se esta
  /// procesando (409 de la entrada unica, B-34). Se muestra el texto del
  /// servidor; reintentar mas tarde puede servir.
  processBusy,

  /// El padron rechazo el domicilio del proceso o no pudo escribirlo
  /// (`ONBOARDING_ADDRESS_*`, B-36). El texto del servidor dice si hay que
  /// corregir un dato o reintentar el mismo envio.
  addressRejected,

  /// El documento no tiene la forma de una cedula, o es un pasaporte sin
  /// cuenta del portal (entrada unica, B-34). Se corrige en el campo de la
  /// cedula.
  invalidDocument,

  /// La cuenta existe pero nunca hizo la inscripcion con verificacion de
  /// identidad: "Recuperar mis datos" no la atiende, tiene que reactivarla.
  needsReactivation,

  /// Se valido con un canal distinto del ultimo envio. No gasta intento.
  channelMismatch,

  /// El padron no tiene dos preguntas que se puedan responder.
  cannotVerifyIdentity,

  /// La clave nueva no cumple una regla. El servidor dice cual.
  passwordRules,

  /// La clave y su confirmacion no coinciden.
  passwordMismatch,

  /// El padron guardo la clave nueva y la base nueva no. Reintentar choca
  /// con "igual a la actual": hay que ir al canal asistido.
  credentialsDiverged,

  /// El padron rechazo la escritura de la clave por otro motivo.
  updateFailed,

  /// La cuenta elegida no es del contribuyente de la sesion.
  userNotOwned,

  /// La reactivacion ya se hizo: la persona entra con su RIF y su clave.
  alreadyActive,

  /// El cierre encontro un contacto sin confirmar en el servidor: hay que
  /// volver a pedirlo antes de la clave.
  contactsPending,

  /// Un paso que escribe no respondio a tiempo: pudo haberse completado.
  outcomeUncertain,

  /// La sesion de la empresa ya no abre procesos: vencio, gasto sus 10
  /// aperturas o la empresa llego a 20 en la hora. Se sigue con el captcha.
  companySession;

  /// Como termina el flujo con este rechazo, o `null` si la persona puede
  /// corregir y seguir en la misma pantalla.
  RecoveryEnd? get end => switch (this) {
    sessionExpired || tooManyAttempts => RecoveryEnd.expired,
    tooManyCodes => RecoveryEnd.tooManyCodes,
    otpUnavailable ||
    accountsUnavailable ||
    cannotVerifyIdentity ||
    credentialsDiverged => RecoveryEnd.assistedChannel,
    _ => null,
  };
}
