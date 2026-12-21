import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/data/recovery_rejections.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

void main() {
  // Textos reales de `messages.properties` de auth-service (origin/develop),
  // con sus acentos: la comparacion tiene que sobrevivirlos.
  const cases = <(int, String, RecoveryRejection?)>[
    (
      400,
      'La recuperación no es válida o ya venció. Comience de nuevo.',
      RecoveryRejection.sessionExpired,
    ),
    (
      429,
      'Demasiados intentos. Comience la recuperación de nuevo.',
      RecoveryRejection.tooManyAttempts,
    ),
    (
      429,
      'Demasiados intentos con el código. Comience la recuperación de nuevo.',
      RecoveryRejection.tooManyAttempts,
    ),
    // Cierre con un contacto sin confirmar en el servidor: reactivacion y
    // "Recuperar mis datos".
    (
      409,
      'Confirme su correo y su teléfono antes de crear su clave.',
      RecoveryRejection.contactsPending,
    ),
    (
      409,
      'Confirme su correo electrónico y su teléfono antes de cambiar la '
          'clave.',
      RecoveryRejection.contactsPending,
    ),
    (400, 'captcha invalido', RecoveryRejection.captcha),
    (
      400,
      'token invalido, 7af9874e-f536-42e4-af67-5fc640c38d28',
      RecoveryRejection.captcha,
    ),
    (
      400,
      'No se pudo iniciar la recuperación con los datos indicados. Verifique e '
          'intente nuevamente, o dirígete al canal asistido.',
      RecoveryRejection.cannotStart,
    ),
    (
      400,
      'No hay preguntas de seguridad registradas para este contribuyente. '
          'Diríjase al canal asistido.',
      RecoveryRejection.noQuestions,
    ),
    (400, 'La respuesta es incorrecta.', RecoveryRejection.wrongAnswers),
    (
      400,
      'No hay un medio de contacto registrado para enviarle el código. '
          'Diríjase al canal asistido.',
      RecoveryRejection.noContact,
    ),
    (
      429,
      'Espere un momento antes de solicitar otro código.',
      RecoveryRejection.waitBeforeResend,
    ),
    (
      429,
      'Se solicitaron demasiados códigos. Intente de nuevo más tarde.',
      RecoveryRejection.tooManyCodes,
    ),
    (
      503,
      'El envío de códigos no está disponible por ahora. Diríjase al canal '
          'asistido.',
      RecoveryRejection.otpUnavailable,
    ),
    (
      503,
      'Error entregando el código de uso único',
      RecoveryRejection.deliveryFailed,
    ),
    (
      503,
      'El proveedor rechazó la entrega del código',
      RecoveryRejection.deliveryFailed,
    ),
    (400, 'El código es incorrecto.', RecoveryRejection.wrongCode),
    (
      400,
      'El código venció. Solicite uno nuevo.',
      RecoveryRejection.codeExpired,
    ),
    (
      400,
      'La verificación ya no está activa. Solicite un código nuevo.',
      RecoveryRejection.codeExpired,
    ),
    (400, 'La verificación no existe.', RecoveryRejection.codeExpired),
    (
      400,
      'La clave nueva no puede ser igual a la actual.',
      RecoveryRejection.sameAsCurrent,
    ),
    (400, 'algo nuevo', null),
    (500, 'La respuesta es incorrecta.', null),
    // Recuperacion de clave (`password_recovery.*`) y el paso 5 de la de
    // datos (`recovery.*`, `user.registration.password_*`).
    (404, 'Documento no encontrado.', RecoveryRejection.documentNotFound),
    (
      400,
      'La recuperación de contraseña no es válida o ya venció. Comience de '
          'nuevo.',
      RecoveryRejection.sessionExpired,
    ),
    (
      400,
      'El permiso para cambiar la contraseña no es válido o ya venció. '
          'Comience de nuevo.',
      RecoveryRejection.sessionExpired,
    ),
    (
      429,
      'Ya solicitó el máximo de códigos para esta recuperación. Comience de '
          'nuevo.',
      RecoveryRejection.tooManyCodes,
    ),
    (
      400,
      'El código no se envió por ese canal. Ingrese el último código que '
          'recibió.',
      RecoveryRejection.channelMismatch,
    ),
    (
      429,
      'Demasiados intentos con el código. La recuperación de contraseña '
          'falló; comience de nuevo.',
      RecoveryRejection.tooManyAttempts,
    ),
    (
      400,
      'No es posible validar su identidad por esta vía. Diríjase al canal '
          'asistido.',
      RecoveryRejection.cannotVerifyIdentity,
    ),
    (
      400,
      'Las respuestas no son correctas. Le quedan 2 intentos.',
      RecoveryRejection.wrongAnswers,
    ),
    (
      429,
      'Respuestas inválidas. La recuperación de contraseña falló; comience '
          'de nuevo.',
      RecoveryRejection.tooManyAttempts,
    ),
    (
      400,
      'La contraseña debe tener al menos 8 caracteres.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La contraseña puede tener como máximo 16 caracteres.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La contraseña solo admite letras sin acentos, números y los caracteres '
          'especiales _ * - +.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La contraseña debe incluir al menos una letra mayúscula.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La contraseña y su confirmación no coinciden.',
      RecoveryRejection.passwordMismatch,
    ),
    (
      500,
      'No se pudo completar el cambio de contraseña. Diríjase al canal '
          'asistido.',
      RecoveryRejection.credentialsDiverged,
    ),
    (
      400,
      'La clave es muy corta, debe tener mínimo 8 y máximo 10 caracteres en '
          'minúscula, comenzar con una letra, tener al menos un caracter '
          'numérico, sin caracteres especiales.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La clave posee caracteres inválidos, debe tener mínimo 8 y máximo 10 '
          'caracteres en minúscula, comenzar con una letra, tener al menos un '
          'caracter numérico, sin caracteres especiales.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'La clave no posee números, debe tener mínimo 8 y máximo 10 caracteres '
          'en minúscula, comenzar con una letra, tener al menos un caracter '
          'numérico, sin caracteres especiales.',
      RecoveryRejection.passwordRules,
    ),
    (
      400,
      'No se pudieron actualizar sus datos de acceso. Intente nuevamente.',
      RecoveryRejection.updateFailed,
    ),
    (
      400,
      'El usuario seleccionado no pertenece a este contribuyente.',
      RecoveryRejection.userNotOwned,
    ),
    // `/api/recovery` (coleccion Bruno, 2026-11-09).
    (
      409,
      'Para recuperar sus datos primero debe completar la inscripción con '
          'verificación de identidad.',
      RecoveryRejection.needsReactivation,
    ),
    (
      404,
      'No se pudo iniciar la recuperación con los datos indicados. Verifique e '
          'intente nuevamente, o dirígete al canal asistido.',
      RecoveryRejection.documentNotFound,
    ),
    (
      500,
      'No se pudieron guardar sus datos de contacto. Su clave no cambió, '
          'pero es posible que su correo ya se haya actualizado. Revise sus '
          'datos e intente nuevamente.',
      RecoveryRejection.updateFailed,
    ),
  ];

  for (final (status, message, expected) in cases) {
    test('$status "$message" -> ${expected?.name}', () {
      expect(
        recognizeRejection(status: status, message: message),
        expected,
      );
    });
  }

  test('without a message nothing is recognized', () {
    expect(recognizeRejection(status: 400, message: null), isNull);
  });

  group('by code', () {
    // `code` de auth-service (`MessageKey`, origin/develop 2026-11-16) y el
    // rechazo al que ya llevaba su texto.
    const byCode = <String, RecoveryRejection>{
      'RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
      'ONBOARDING_SESSION_INVALID': RecoveryRejection.sessionExpired,
      'IDENTITY_RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
      'PASSWORD_RECOVERY_SESSION_INVALID': RecoveryRejection.sessionExpired,
      'PASSWORD_RECOVERY_RESET_TOKEN_INVALID': RecoveryRejection.sessionExpired,
      'ONBOARDING_PROCESS_EXPIRED': RecoveryRejection.sessionExpired,
      'ONBOARDING_PROCESS_ALREADY_COMPLETED': RecoveryRejection.alreadyActive,
      // Entrada unica (B-34): el texto del servidor llega a la cedula.
      'ONBOARDING_PROCESS_INSCRIPTION_IN_PROGRESS':
          RecoveryRejection.processBusy,
      'ONBOARDING_PROCESS_CLOSING': RecoveryRejection.processBusy,
      // Cedula mal formada o pasaporte sin cuenta: van al campo de la cedula.
      'ONBOARDING_IDENTIFICATION_SERIAL_INVALID':
          RecoveryRejection.invalidDocument,
      'ONBOARDING_NEW_PERSON_DOCUMENT_NOT_SUPPORTED':
          RecoveryRejection.invalidDocument,
      // Domicilio del proceso (B-36): el texto del servidor dice que hacer.
      'ONBOARDING_ADDRESS_INVALID': RecoveryRejection.addressRejected,
      'ONBOARDING_ADDRESS_REJECTED': RecoveryRejection.addressRejected,
      'ONBOARDING_ADDRESS_RETRY': RecoveryRejection.addressRejected,
      'IDENTITY_RECOVERY_NOT_ONBOARDED': RecoveryRejection.needsReactivation,
      'ONBOARDING_PROCESS_CONTACTS_PENDING': RecoveryRejection.contactsPending,
      'IDENTITY_RECOVERY_CONTACTS_PENDING': RecoveryRejection.contactsPending,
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
      'PASSWORD_RECOVERY_TOO_MANY_OTP_ATTEMPTS':
          RecoveryRejection.tooManyAttempts,
      'INVALID_CAPTCHA': RecoveryRejection.captcha,
      'INVALID_TOKEN': RecoveryRejection.captcha,
      'EXPIRED_TOKEN': RecoveryRejection.captcha,
      'USER_WITHOUT_SECURE_QUESTIONS': RecoveryRejection.noQuestions,
      'USER_WRONG_SECURE_QUESTION': RecoveryRejection.wrongAnswers,
      'RECOVERY_WITHOUT_CONTACT': RecoveryRejection.noContact,
      'PASSWORD_RECOVERY_WITHOUT_CONTACT': RecoveryRejection.noContact,
      'OTP_TOO_SOON': RecoveryRejection.waitBeforeResend,
      'OTP_TOO_MANY_REQUESTS': RecoveryRejection.tooManyCodes,
      'PASSWORD_RECOVERY_TOO_MANY_SENDS': RecoveryRejection.tooManyCodes,
      'OTP_TOO_MANY_SENDS': RecoveryRejection.tooManyCodes,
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
      'USER_REGISTRATION_PASSWORD_INVALID_CHARS':
          RecoveryRejection.passwordRules,
      'USER_REGISTRATION_PASSWORD_MISSING_NUMBERS':
          RecoveryRejection.passwordRules,
      'USER_REGISTRATION_PASSWORD_MISSING_LETTERS':
          RecoveryRejection.passwordRules,
      'ONBOARDING_PROCESS_PASSWORD_MISMATCH':
          RecoveryRejection.passwordMismatch,
      'IDENTITY_RECOVERY_PASSWORD_MISMATCH': RecoveryRejection.passwordMismatch,
      'PASSWORD_RECOVERY_PASSWORD_MISMATCH': RecoveryRejection.passwordMismatch,
      'PASSWORD_RECOVERY_CREDENTIALS_DIVERGED':
          RecoveryRejection.credentialsDiverged,
      'ONBOARDING_PROCESS_CREDENTIALS_DIVERGED':
          RecoveryRejection.credentialsDiverged,
      'RECOVERY_USER_NOT_OWNED': RecoveryRejection.userNotOwned,
    };

    for (final MapEntry(key: code, value: expected) in byCode.entries) {
      test('$code -> ${expected.name}', () {
        // El texto no importa: con codigo se decide por el codigo.
        expect(
          recognizeRejection(status: 400, message: 'x', code: code),
          expected,
        );
      });
    }

    // Backend, 2026-12-04: `identify` responde con una sesion senuelo y ese
    // 404 ya no existe. Si un ambiente viejo lo mandara, es un fallo comun.
    test('the removed username-not-found code is no longer known', () {
      expect(
        recognizeRejection(
          status: 404,
          message: 'Nombre de usuario no encontrado.',
          code: 'PASSWORD_RECOVERY_USERNAME_NOT_FOUND',
        ),
        isNull,
      );
    });

    test('the code wins over a text that says something else', () {
      expect(
        recognizeRejection(
          status: 404,
          message:
              'No se pudo iniciar la recuperación con los datos indicados.',
          code: 'IDENTITY_RECOVERY_NOT_ONBOARDED',
        ),
        RecoveryRejection.needsReactivation,
      );
    });

    test('an unknown code is not read from the text', () {
      // Sin codigo, este texto seria `captcha`.
      expect(
        recognizeRejection(
          status: 400,
          message: 'Debe completar el captcha.',
          code: 'REQUEST_VALIDATION_FAILED',
        ),
        isNull,
      );
    });

    test('a code without a message is not recognized', () {
      expect(
        recognizeRejection(
          status: 409,
          message: null,
          code: 'IDENTITY_RECOVERY_NOT_ONBOARDED',
        ),
        isNull,
      );
    });
  });
}
