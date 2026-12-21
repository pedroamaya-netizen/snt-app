import 'package:dio/dio.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

/// Implementacion de [OnboardingSessionRepository] contra `auth-service`.
///
/// Aca muere cualquier `DioException` y ocurre el mapeo DTO -> entity.
class ApiOnboardingSessionRepository implements OnboardingSessionRepository {
  /// Crea el repositorio.
  const ApiOnboardingSessionRepository(this._api);

  final OnboardingSessionApi _api;

  /// Parte estable del mensaje de sesion vencida o inexistente. El servidor
  /// manda «La inscripción no es válida o ya venció…» en todos los pasos.
  static const _expiredMarker = 'no es válida o ya venció';

  @override
  Future<Result<IdentityLookup>> identify({
    required IdentityDocument document,
  }) => _guard(
    () async => (await _api.identify(
      IdentificationRequestDto(
        identificationCode: document.code,
        identificationSerial: document.serial,
      ),
    )).toEntity(),
  );

  @override
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) => _guard(
    () async => (await _api.availability(
      ContactRequestDto(
        sessionToken: sessionToken,
        channel: channelName(channel),
        destination: destination,
      ),
    )).toEntity(),
  );

  @override
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) => _guard(
    () async => (await _api.requestCode(
      ContactRequestDto(
        sessionToken: sessionToken,
        channel: channelName(channel),
        destination: destination,
      ),
    )).toEntity(channel, destination),
    logAs:
        'POST otp: channel=${channelName(channel)}, '
        'destination=${_maskedDestination(destination)}',
    sendsCode: true,
  );

  @override
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) => _guard(
    () async => nextStepFrom(
      (await _api.validateCode(
        ValidateOtpRequestDto(
          sessionToken: sessionToken,
          verificationId: verificationId,
          code: code,
        ),
      )).nextStep,
    ),
  );

  /// Ejecuta [operation] y convierte cualquier fallo en un `Error<Failure>`.
  ///
  /// Se atrapa tambien `Object`: un cambio de contrato revienta en el parseo
  /// generado, o en `toEntity` si falta el token.
  ///
  /// Con [logAs], un fallo deja una traza en la terminal (solo en debug, ver
  /// [debugLog]). Va aca y no en el notifier porque aca todavia esta la
  /// respuesta cruda del servidor, que es lo que explica el fallo.
  Future<Result<T>> _guard<T>(
    Future<T> Function() operation, {
    String? logAs,
    bool sendsCode = false,
  }) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      final failure = ContactOtp.localized(
        _markExpired(failureFrom(exception)),
        sending: sendsCode,
      );
      if (logAs != null) {
        debugLog(
          'onboarding.otp',
          '$logAs error: '
              'http=${exception.response?.statusCode ?? 'sin respuesta'}, '
              'dio=${exception.type.name}, '
              'mapped=${failure.runtimeType}, '
              'message="${failure.message}", '
              'body=${exception.response?.data}',
        );
      }
      return Error(failure);
    } on Object catch (error, stackTrace) {
      if (logAs != null) {
        debugLog(
          'onboarding.otp',
          '$logAs error de contrato: ${error.runtimeType}: $error',
          stackTrace: stackTrace,
        );
      }
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// El contacto sin el dato completo: la traza no lleva datos personales.
  /// `pedro@example.com` queda `p***@example.com`; un telefono, sus dos
  /// ultimos digitos.
  static String _maskedDestination(String destination) {
    final value = destination.trim();
    final at = value.indexOf('@');
    if (at > 0) return '${value[0]}***${value.substring(at)}';
    if (value.length <= 2) return '***';
    return '***${value.substring(value.length - 2)}';
  }

  /// Marca la sesion vencida en `fieldErrors` para que el router la
  /// reconozca sin leer el texto (ver [isExpiredSession]).
  Failure _markExpired(Failure failure) {
    if (failure is! ValidationFailure ||
        !failure.message.contains(_expiredMarker)) {
      return failure;
    }
    return ValidationFailure(
      message: failure.message,
      fieldErrors: {
        expiredSessionField: [failure.message],
      },
      cause: failure.cause,
    );
  }
}
