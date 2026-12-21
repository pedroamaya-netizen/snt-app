import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/identity/identity_conflict.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/new_person_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

/// Lectura de los errores de los procesos de inscripcion
/// (`/api/onboarding/process` y `/api/onboarding/process/new-person`).
///
/// El backend no manda codigos de error: los desenlaces que cambian el camino
/// se reconocen por estado y texto, en minusculas y sin acentos. Los dos
/// repositorios de proceso leen con estas funciones y con ninguna otra.
abstract final class ProcessErrors {
  /// "Ya completo este proceso" (409).
  static const alreadyCompleted = 'ya completo este proceso';

  /// Token del proceso invalido o vencido (400).
  static const invalidSession = 'no es valida o ya vencio';

  /// Al SAIME le falto un dato personal obligatorio (400
  /// `onboarding.new_person.field_required`, «Indique el campo 'x': su
  /// verificación de identidad no lo incluye…»).
  static const personalFieldRequired =
      'su verificacion de identidad no lo incluye';

  /// `code` del dato personal que falta (auth-service `b04216b9`).
  static const personalFieldRequiredCode =
      'ONBOARDING_NEW_PERSON_FIELD_REQUIRED';

  /// El campo que nombra el rechazo del dato personal que falta, o `null` si
  /// [error] no es ese rechazo.
  ///
  /// Con `code` decide solo el codigo: el texto deja de ser contrato. Sin
  /// `code` (un ambiente sin ese despliegue) se lee
  /// [personalFieldRequired]. El campo va entre comillas en el texto; si no
  /// viene, es `''` y la app pide los datos personales completos.
  static String? missingPersonalField(NewPersonErrorDto? error) {
    final code = error?.code;
    final matches = code != null
        ? code == personalFieldRequiredCode
        : says(error, personalFieldRequired);
    if (!matches) return null;
    final quoted = RegExp("'([A-Za-z]+)'").firstMatch(error?.message ?? '');
    return quoted?.group(1) ?? '';
  }

  /// Mientras el SAIME no decide, la identidad responde 409 con este texto.
  static const identityPending = 'aun no ha completado la verific';

  /// `true` si [exception] es el 409 de «todavia no decide» (o «repita la
  /// captura»), por `code` o, sin el, por el texto.
  static bool isIdentityPending(DioException exception) =>
      status(exception) == 409 &&
      (hasIdentityInProgressCode(exception.response?.data) ||
          says(errorOf(exception), identityPending));

  /// El `result` del 409 de identidad: ver [identityRetakeResult].
  static String? retakeResult(DioException exception) =>
      identityRetakeResult(exception.response?.data);

  /// Cuerpo de error del servicio, o `null` si no es un objeto JSON.
  static NewPersonErrorDto? errorOf(DioException exception) =>
      NewPersonErrorDto.tryFrom(exception.response?.data);

  /// Estado HTTP de la respuesta, si la hubo.
  static int? status(DioException exception) => exception.response?.statusCode;

  /// `true` si el pedido no llego a tener respuesta a tiempo.
  static bool isTimeout(DioException exception) => switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => true,
    _ => false,
  };

  /// 409 del cierre de "Soy nuevo" cuando el usuario elegido ya existe
  /// («El nombre de usuario indicado ya está en uso. Por favor, elija otro.»).
  static const usernameTaken = 'nombre de usuario indicado ya esta en uso';

  /// `true` si el texto de [error] contiene [part] (sin acentos).
  static bool says(NewPersonErrorDto? error, String part) =>
      _normalize(error?.message ?? '').contains(part);

  /// El rostro rechazado, vencido, de otra cedula o con datos ilegibles:
  /// definitivo para el proceso. Devuelve el texto a mostrar, o `null`.
  static String? identityRejection(DioException exception) {
    final error = errorOf(exception);
    if (status(exception) == 400 &&
        (says(error, 'verificacion de identidad') ||
            says(error, 'no corresponde a la cedula'))) {
      return error?.message;
    }
    return null;
  }

  /// El fallo con el texto del servidor, tambien en los 5xx (el mapeo
  /// general lo descarta y aca dice que hacer), y la sesion vencida marcada
  /// con [expiredSessionField].
  static Failure failureOf(DioException exception) {
    final error = errorOf(exception);
    final message = error?.message;
    final httpStatus = status(exception);
    // `code` y `captchaRequired` sobreviven al texto propio: el segundo es lo
    // que enciende el captcha por riesgo (2026-11-23).
    final mapped = failureFrom(exception);
    final code = mapped.code;

    switch (code) {
      case RiskCaptcha.requiredCode:
        return ValidationFailure(
          message: RiskCaptcha.requiredMessage,
          cause: exception,
          code: code,
          captchaRequired: true,
        );
      case RiskCaptcha.riskUnavailableCode:
        return ServerFailure(
          statusCode: httpStatus ?? 503,
          message: RiskCaptcha.riskUnavailableMessage,
          serverMessage: message,
          cause: exception,
          code: code,
        );
    }
    if (message != null &&
        (says(error, invalidSession) || says(error, 'su sesion vencio'))) {
      return ValidationFailure(
        message: message,
        fieldErrors: {
          expiredSessionField: [message],
        },
        cause: exception,
        code: code,
        captchaRequired: mapped.captchaRequired,
      );
    }
    if (message != null && httpStatus != null && httpStatus >= 500) {
      return ServerFailure(
        statusCode: httpStatus,
        message: message,
        cause: exception,
        code: code,
      );
    }
    return mapped;
  }

  /// Respuesta que no tiene la forma del contrato.
  static Failure contractFailure(Object error, StackTrace stackTrace) =>
      UnknownFailure(
        message: 'La respuesta del servidor no tiene el formato esperado.',
        cause: (error, stackTrace),
      );

  /// El cuerpo de una respuesta 200 como mapa.
  static Map<String, dynamic> object(Object? data) =>
      Map<String, dynamic>.from(data! as Map);

  static String _normalize(String value) {
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    return value
        .toLowerCase()
        .split('')
        .map((char) => accents[char] ?? char)
        .join();
  }
}
