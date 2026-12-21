import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Reconoce un rechazo de `/api/user/recovery/*`, de
/// `/api/user/password-recovery/*`, del proceso de reactivacion
/// (`/api/onboarding/process` y `contacts/*`) y de "Recuperar mis datos"
/// (`/api/recovery/*`).
///
/// **Con [code] se decide solo por el codigo.** auth-service lo manda en todo
/// error desde `b04216b9` (en dev el 2026-11-16): sale del `MessageKey` de la
/// excepcion, asi que un error del servicio siempre lo trae. Un codigo que no
/// esta en [_rejectionByCode] no es un rechazo conocido y no se lee el texto:
/// el texto deja de ser contrato cuando hay codigo.
///
/// **Sin [code]** (un ambiente que todavia no tiene ese despliegue) se lee el
/// estado y el texto, en minusculas y sin acentos, como antes. Esa parte se
/// borra cuando staging y prod manden `code`. El orden importa: la sesion
/// vencida se busca antes que el captcha.
///
/// Devuelve `null` si el caso no es conocido; el llamador lo trata como fallo.
RecoveryRejection? recognizeRejection({
  required int? status,
  required String? message,
  String? code,
}) {
  if (message == null || status == null) return null;
  if (code != null) return _rejectionByCode[code];
  final text = _normalize(message);
  bool has(String part) => text.contains(part);

  return switch (status) {
    // "La recuperacion ... no es valida" y "El permiso ... no es valido".
    400
        when has('no es valida o ya vencio') ||
            has('no es valido o ya vencio') ||
            has('su sesion vencio') =>
      RecoveryRejection.sessionExpired,
    409 when has('ya completo este proceso') => RecoveryRejection.alreadyActive,
    409 when has('primero debe completar la inscripcion') =>
      RecoveryRejection.needsReactivation,
    // El cierre de la reactivacion ("...antes de crear su clave") y el de
    // "Recuperar mis datos" ("...antes de cambiar la clave").
    409 when has('confirme su correo') => RecoveryRejection.contactsPending,
    // `/api/recovery` junta en este 404 la cedula sin RIF, sin titular, de un
    // funcionario o con la cuenta inhabilitada.
    404 when has('no se pudo iniciar la recuperacion') =>
      RecoveryRejection.documentNotFound,
    500 when has('no se pudieron guardar sus datos de contacto') =>
      RecoveryRejection.updateFailed,
    404 when has('no existe un usuario registrado') =>
      RecoveryRejection.documentNotFound,
    429 when has('demasiados intentos') || has('respuestas invalidas') =>
      RecoveryRejection.tooManyAttempts,
    400 when has('captcha') || has('token invalido') =>
      RecoveryRejection.captcha,
    404 when has('documento no encontrado') =>
      RecoveryRejection.documentNotFound,
    400 when has('no se pudo iniciar la recuperacion') =>
      RecoveryRejection.cannotStart,
    400 when has('no hay preguntas de seguridad') =>
      RecoveryRejection.noQuestions,
    400
        when has('la respuesta es incorrecta') ||
            has('las respuestas no son correctas') =>
      RecoveryRejection.wrongAnswers,
    400 when has('no hay un medio de contacto') => RecoveryRejection.noContact,
    429 when has('espere un momento') => RecoveryRejection.waitBeforeResend,
    429 when has('demasiados codigos') || has('maximo de codigos') =>
      RecoveryRejection.tooManyCodes,
    503 when has('no esta disponible') => RecoveryRejection.otpUnavailable,
    503 when has('error entregando') || has('rechazo la entrega') =>
      RecoveryRejection.deliveryFailed,
    400 when has('el codigo es incorrecto') => RecoveryRejection.wrongCode,
    400
        when has('el codigo vencio') ||
            has('ya no esta activa') ||
            has('la verificacion no existe') =>
      RecoveryRejection.codeExpired,
    400 when has('igual a la actual') => RecoveryRejection.sameAsCurrent,
    400 when has('no se envio por ese canal') =>
      RecoveryRejection.channelMismatch,
    400 when has('no es posible validar su identidad') =>
      RecoveryRejection.cannotVerifyIdentity,
    // Las reglas fuertes dicen "la contrasena"; las de `credentials`, que
    // son las del alta, "la clave".
    400
        when has('la contrasena debe') ||
            has('la contrasena puede tener') ||
            has('la contrasena solo admite') ||
            has('la clave es muy') ||
            has('la clave posee') ||
            has('la clave no posee') =>
      RecoveryRejection.passwordRules,
    400 when has('no coinciden') => RecoveryRejection.passwordMismatch,
    500
        when has('no se pudo completar el cambio') ||
            has('no se pudo completar la creacion de su clave') =>
      RecoveryRejection.credentialsDiverged,
    400 when has('no se pudieron actualizar sus datos') =>
      RecoveryRejection.updateFailed,
    400 when has('no pertenece a este contribuyente') =>
      RecoveryRejection.userNotOwned,
    _ => null,
  };
}

/// Codigo de auth-service -> rechazo. Cada uno lleva al mismo rechazo que
/// hoy produce su texto (`messages.properties` de `origin/develop`), asi que
/// pasar al codigo no cambia lo que ve la persona.
///
/// Los `*_STORE_UNAVAILABLE` van a [RecoveryRejection.otpUnavailable] porque
/// su texto ("...no esta disponible") ya caia ahi: el rechazo solo hace que
/// se muestre el texto del servidor. `CAPTCHA_UNAVAILABLE`,
/// `OFFICIAL_ACCOUNT_NOT_ALLOWED` (403) y `REQUEST_VALIDATION_FAILED` no se
/// reconocian por el texto y siguen sin reconocerse.
const _rejectionByCode = <String, RecoveryRejection>{
  // La apertura desde una empresa (`.../legal`, backend `fde0049d`). Van por
  // codigo y nunca por texto: «no es válida o ya venció» es tambien el de la
  // sesion del proceso.
  'LEGAL_ONBOARDING_SESSION_INVALID': RecoveryRejection.companySession,
  'LEGAL_ONBOARDING_SESSION_OPENS_EXHAUSTED': RecoveryRejection.companySession,
  'LEGAL_ONBOARDING_COMPANY_OPENS_EXHAUSTED': RecoveryRejection.companySession,
  'LEGAL_ONBOARDING_STORE_UNAVAILABLE': RecoveryRejection.companySession,
  'RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
  'ONBOARDING_SESSION_INVALID': RecoveryRejection.sessionExpired,
  'IDENTITY_RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
  'PASSWORD_RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
  'PASSWORD_RECOVERY_RESET_TOKEN_INVALID': RecoveryRejection.sessionExpired,
  'ONBOARDING_PROCESS_EXPIRED': RecoveryRejection.sessionExpired,
  'ONBOARDING_PROCESS_ALREADY_COMPLETED': RecoveryRejection.alreadyActive,
  // Entrada unica de «Activa tu cuenta» (B-34): codigos fijos por contrato.
  'ONBOARDING_PROCESS_INSCRIPTION_IN_PROGRESS': RecoveryRejection.processBusy,
  'ONBOARDING_PROCESS_CLOSING': RecoveryRejection.processBusy,
  'ONBOARDING_IDENTIFICATION_SERIAL_INVALID': RecoveryRejection.invalidDocument,
  'ONBOARDING_NEW_PERSON_DOCUMENT_NOT_SUPPORTED':
      RecoveryRejection.invalidDocument,
  // Domicilio del proceso (B-36). El 503 de reintento tambien: su texto es
  // el que sirve, y el generico de un 5xx no dice que se puede repetir.
  'ONBOARDING_ADDRESS_INVALID': RecoveryRejection.addressRejected,
  'ONBOARDING_ADDRESS_REJECTED': RecoveryRejection.addressRejected,
  'ONBOARDING_ADDRESS_RETRY': RecoveryRejection.addressRejected,
  'IDENTITY_RECOVERY_NOT_ONBOARDED': RecoveryRejection.needsReactivation,
  'ONBOARDING_PROCESS_CONTACTS_PENDING': RecoveryRejection.contactsPending,
  'IDENTITY_RECOVERY_CONTACTS_PENDING': RecoveryRejection.contactsPending,
  // El 404 junta la cedula sin RIF, sin titular, de un funcionario o con la
  // cuenta inhabilitada.
  'IDENTITY_RECOVERY_PERSON_NOT_FOUND': RecoveryRejection.documentNotFound,
  'ONBOARDING_PROCESS_PERSON_NOT_REGISTERED':
      RecoveryRejection.documentNotFound,
  'RECOVERY_CANNOT_START': RecoveryRejection.cannotStart,
  'CONTACT_WRITE_FAILED': RecoveryRejection.updateFailed,
  'RECOVERY_CREDENTIALS_NOT_UPDATED': RecoveryRejection.updateFailed,
  'TOO_MANY_ATTEMPTS': RecoveryRejection.tooManyAttempts,
  'RECOVERY_TOO_MANY_ANSWER_ATTEMPTS': RecoveryRejection.tooManyAttempts,
  'OTP_TOO_MANY_ATTEMPTS': RecoveryRejection.tooManyAttempts,
  'ONBOARDING_IDENTIFICATION_TOO_MANY_ATTEMPTS':
      RecoveryRejection.tooManyAttempts,
  'IDENTITY_RECOVERY_TOO_MANY_ATTEMPTS': RecoveryRejection.tooManyAttempts,
  'PASSWORD_RECOVERY_TOO_MANY_OTP_ATTEMPTS': RecoveryRejection.tooManyAttempts,
  'CAPTCHA_REQUIRED': RecoveryRejection.captchaRequired,
  'INVALID_CAPTCHA': RecoveryRejection.captcha,
  'INVALID_TOKEN': RecoveryRejection.captcha,
  'EXPIRED_TOKEN': RecoveryRejection.captcha,
  'USER_WITHOUT_SECURE_QUESTIONS': RecoveryRejection.noQuestions,
  'USER_WRONG_SECURE_QUESTION': RecoveryRejection.wrongAnswers,
  'RECOVERY_WITHOUT_CONTACT': RecoveryRejection.noContact,
  // Desde el 2026-12-04 solo en `otp`, al pedir un canal que la sesion no
  // tiene: `identify` ya no lo responde.
  'PASSWORD_RECOVERY_WITHOUT_CONTACT': RecoveryRejection.noContact,
  'OTP_TOO_SOON': RecoveryRejection.waitBeforeResend,
  'OTP_TOO_MANY_REQUESTS': RecoveryRejection.tooManyCodes,
  // Quinto pedido del mismo canal en la sesion (2026-11-30).
  'OTP_TOO_MANY_SENDS': RecoveryRejection.tooManyCodes,
  'PASSWORD_RECOVERY_TOO_MANY_SENDS': RecoveryRejection.tooManyCodes,
  'OTP_NOT_AVAILABLE': RecoveryRejection.otpUnavailable,
  'RECOVERY_STORE_UNAVAILABLE': RecoveryRejection.otpUnavailable,
  'IDENTITY_RECOVERY_STORE_UNAVAILABLE': RecoveryRejection.otpUnavailable,
  'PASSWORD_RECOVERY_STORE_UNAVAILABLE': RecoveryRejection.otpUnavailable,
  'OTP_DELIVERY_ERROR': RecoveryRejection.deliveryFailed,
  'OTP_DELIVERY_REJECTED': RecoveryRejection.deliveryFailed,
  'OTP_INVALID': RecoveryRejection.wrongCode,
  'PASSWORD_RECOVERY_OTP_INVALID': RecoveryRejection.wrongCode,
  'OTP_EXPIRED': RecoveryRejection.codeExpired,
  'OTP_NOT_ACTIVE': RecoveryRejection.codeExpired,
  'OTP_NOT_FOUND': RecoveryRejection.codeExpired,
  'RECOVERY_PASSWORD_SAME_AS_CURRENT': RecoveryRejection.sameAsCurrent,
  'PASSWORD_RECOVERY_CHANNEL_MISMATCH': RecoveryRejection.channelMismatch,
  'PASSWORD_POLICY_INVALID': RecoveryRejection.passwordRules,
  'USER_REGISTRATION_PASSWORD_TOO_SHORT': RecoveryRejection.passwordRules,
  'USER_REGISTRATION_PASSWORD_TOO_LONG': RecoveryRejection.passwordRules,
  'USER_REGISTRATION_PASSWORD_INVALID_CHARS': RecoveryRejection.passwordRules,
  'USER_REGISTRATION_PASSWORD_MISSING_NUMBERS': RecoveryRejection.passwordRules,
  'USER_REGISTRATION_PASSWORD_MISSING_LETTERS': RecoveryRejection.passwordRules,
  'ONBOARDING_PROCESS_PASSWORD_MISMATCH': RecoveryRejection.passwordMismatch,
  'IDENTITY_RECOVERY_PASSWORD_MISMATCH': RecoveryRejection.passwordMismatch,
  'PASSWORD_RECOVERY_PASSWORD_MISMATCH': RecoveryRejection.passwordMismatch,
  'PASSWORD_RECOVERY_CREDENTIALS_DIVERGED':
      RecoveryRejection.credentialsDiverged,
  'ONBOARDING_PROCESS_CREDENTIALS_DIVERGED':
      RecoveryRejection.credentialsDiverged,
  'RECOVERY_USER_NOT_OWNED': RecoveryRejection.userNotOwned,
};

String _normalize(String value) {
  const accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final lower = value.toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(accents[char] ?? char);
  }
  return buffer.toString();
}
