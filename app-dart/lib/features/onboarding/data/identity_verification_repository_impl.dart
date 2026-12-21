import 'package:dio/dio.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';
import 'package:seniat/features/onboarding/data/identity_verification_remote_data_source.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';

/// Implementacion de [IdentityVerificationRepository] sobre el datasource.
///
/// Aca muere cualquier `DioException`, y aca se resuelven las dos rarezas de
/// este servicio: que **todos** sus fallos salen como el 500 por defecto de
/// Spring —su excepcion no esta capturada por ningun handler, asi que el
/// mensaje util se pierde antes de llegar al cliente— y que el rechazo de la
/// firma HMAC puede deberse al reloj del dispositivo.
class IdentityVerificationRepositoryImpl
    implements IdentityVerificationRepository {
  /// Crea el repositorio.
  const IdentityVerificationRepositoryImpl(this._remote);

  /// Mensaje cuando el documento no cumple el formato que exige el backend.
  static const invalidDocumentMessage =
      'El documento de identidad no tiene un formato válido. '
      'Revísalo e intenta de nuevo.';

  /// Mensaje cuando el servicio de SAIME no responde.
  ///
  /// Deliberadamente no culpa a la persona: un 500 de este servicio significa
  /// que SAIME fallo, que no se pudo conectar, o que el token de SAIME no se
  /// pudo renovar. Ninguna de las tres es algo que el usuario pueda corregir.
  static const unavailableMessage =
      'El servicio de verificación de identidad no está disponible en este '
      'momento. Intenta más tarde.';

  /// Mensaje cuando la firma fue rechazada y el reloj esta corrido.
  ///
  /// La firma incluye el instante en que se genero. Si el telefono tiene la
  /// hora mal, **todas** las verificaciones fallan y el error del servidor no
  /// dice por que: sin este mensaje, la persona no tiene nada que hacer.
  static const clockSkewMessage =
      'La hora de tu teléfono no coincide con la del servidor. '
      'Activa la hora automática e intenta de nuevo.';

  /// Mensaje cuando la firma fue rechazada sin desfase de reloj.
  static const rejectedSignatureMessage =
      'No pudimos autorizar la verificación de identidad. '
      'Si el problema persiste, comunícate con soporte.';

  final IdentityVerificationRemoteDataSource _remote;

  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) async {
    debugLog(
      'identity.backend',
      'POST create: valid=${document.isValid}, document=$document',
    );

    // Se valida antes de salir a la red: el backend responde a un serial mal
    // formado con el 400 por defecto de Spring, cuyo cuerpo no dice que campo
    // fallo. Comprobarlo aca convierte eso en un mensaje accionable.
    if (!document.isValid) {
      debugLog(
        'identity.backend',
        'POST create: bloqueado por validacion local',
      );
      return const Error(
        ValidationFailure(message: invalidDocumentMessage),
      );
    }

    return _guard(
      label: 'POST create',
      operation: () async => _remote
          .start(
            identificationCode: document.code,
            identificationSerial: document.serial,
          )
          .then((dto) => dto.toEntity()),
    );
  }

  @override
  Future<Result<FaceVerification>> status(String code) => _guard(
    label: 'GET status',
    operation: () async => (await _remote.status(code)).toEntity(),
  );

  /// Ejecuta [operation] y convierte cualquier fallo en un `Error<Failure>`.
  Future<Result<FaceVerification>> _guard({
    required String label,
    required Future<FaceVerification> Function() operation,
  }) async {
    try {
      final verification = await operation();
      debugLog('identity.backend', '$label success: $verification');
      return Success(verification);
    } on DioException catch (exception) {
      final failure = _failureFor(exception);
      final status = exception.response?.statusCode ?? 'sin respuesta';
      debugLog(
        'identity.backend',
        '$label error: http=$status, dio=${exception.type.name}, '
            'mapped=${failure.runtimeType}',
      );
      return Error(failure);
    } on Object catch (error, stackTrace) {
      debugLog(
        'identity.backend',
        '$label error de contrato: ${error.runtimeType}',
        stackTrace: stackTrace,
      );
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// Traduce el fallo, que en este servicio casi nunca dice lo que parece.
  Failure _failureFor(DioException exception) {
    final statusCode = exception.response?.statusCode;

    // 401: la firma HMAC no convencio al gateway. El interceptor deja marcado
    // el desfase de reloj cuando lo detecto, y esa es la unica causa que la
    // persona puede corregir por su cuenta.
    if (statusCode == 401 || statusCode == 403) {
      final extra = exception.requestOptions.extra;
      final skew = extra[HmacInterceptor.clockSkewFlag];

      return UnauthorizedFailure(
        message: skew is int ? clockSkewMessage : rejectedSignatureMessage,
        cause: exception,
      );
    }

    // 500: SAIME fallo, no se pudo conectar, o fallo su token. El backend no
    // captura la excepcion, asi que el cuerpo es el de Spring por defecto y no
    // trae nada que mostrarle a nadie.
    if (statusCode != null && statusCode >= 500) {
      return ServerFailure(
        statusCode: statusCode,
        message: unavailableMessage,
        cause: exception,
      );
    }

    // 400: **no siempre es el documento.** El backend usa el mismo codigo para
    // dos cosas distintas, verificado contra dev el 2026-09-24:
    //
    // - El cuerpo no paso `@Valid`: `debe coincidir con "^[A-Z]-\d+$"`. Con la
    //   comprobacion previa de [start] no deberia ocurrir, pero si ocurre el
    //   mensaje util es el del documento.
    // - No pudo hablar con SAIME: `Unable to connect to the Saime service.`,
    //   con un serial perfectamente valido.
    //
    // Se reconoce solo el primero, por el patron que el mensaje cita en los dos
    // idiomas en que Spring lo emite. Cualquier otro 400 se toma como falla del
    // servicio: culpar al documento mandaria a la persona a corregir algo que
    // estaba bien.
    if (statusCode == 400) {
      final message = _serviceMessage(exception);

      if (message != null && message.contains(_serialPatternText)) {
        return ValidationFailure(
          message: invalidDocumentMessage,
          cause: exception,
        );
      }

      return ServerFailure(
        statusCode: statusCode!,
        message: unavailableMessage,
        cause: exception,
      );
    }

    return failureFrom(exception);
  }

  /// Patron del serial tal como aparece en el mensaje de validacion.
  static const _serialPatternText = r'^[A-Z]-\d+$';

  /// `message` del `ErrorResponseDto` del servicio, o `null` si el cuerpo no
  /// tiene esa forma —el gateway usa RFC 7807, que no lo trae—.
  String? _serviceMessage(DioException exception) {
    final data = exception.response?.data;
    if (data is! Map) return null;

    final message = data['message'];
    return message is String && message.isNotEmpty ? message : null;
  }
}
