import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/identity/identity_conflict.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/identity_process_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/sent_contact_code.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [ReactivationRepository] contra un proceso con verificacion de identidad.
///
/// Sirve a los dos: la reactivacion con `ReactivationApi`
/// (`/api/onboarding/process`) y "Recuperar mis datos" con
/// `IdentityRecoveryApi` (`/api/recovery`). Los pasos, los cuerpos y los
/// textos de error son los mismos; cambian las rutas, la forma de la
/// identidad, que resuelve cada DTO, y la [_operation] de la certificacion.
class ApiReactivationRepository implements ReactivationRepository {
  /// Crea el repositorio sobre [_api] para el proceso de [_operation].
  const ApiReactivationRepository(this._api, {required this._operation});

  final IdentityProcessApi _api;

  /// Flujo que se le informa al SAIME al iniciar la certificacion.
  final CertificationOperation _operation;

  /// El cierre escribe la clave en las dos bases y el gateway le da 30 s.
  static const completionTimeout = Duration(seconds: 35);

  /// Antes de enviar, el backend busca el contacto en el padron legado, sin
  /// limite por consulta; en staging pasa de los 20 s por defecto. Se espera
  /// mas que el gateway (60 s): si la app corta antes, el correo sale igual
  /// pero se pierde el `verificationId` y el codigo no se puede validar.
  static const sendCodeTimeout = Duration(seconds: 65);

  /// Cuando el cierre no responde a tiempo: la clave pudo haberse creado.
  static const completionUncertainMessage =
      'El servidor no respondió a tiempo. Tu clave pudo haberse creado: '
      'intenta iniciar sesión con tu usuario y la clave nueva.';

  /// La clave quedo creada pero el servidor no abrio la sesion (500
  /// `completed_sign_in`). No es un error para la persona.
  static const _createdWithoutSession = 'su clave fue creada';

  /// Lo que responde la identidad mientras el SAIME no decide (409).
  static const _identityPending = 'aun no ha completado la verificacion';

  /// `409`: la certificacion ya la acepto otra recuperacion (backend,
  /// 2026-11-30). Sirve una sola vez: hay que abrir otra, con captcha y
  /// rostro nuevos.
  static const certificationAlreadyUsedCode =
      'IDENTITY_RECOVERY_CERTIFICATION_ALREADY_USED';

  /// Texto del [certificationAlreadyUsedCode] si el servidor no lo manda.
  static const certificationAlreadyUsedMessage =
      'Esta verificación de identidad ya se usó en otra recuperación. '
      'Comienza de nuevo.';

  @override
  Future<RecoveryReply<ReactivationTicket>> open({
    required String serial,
    String? captchaToken,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.open(
        OpenProcessRequestDto(
          identificationSerial: serial,
          captchaToken: captchaToken,
        ),
      ),
    );
    return _map(
      reply,
      (dto) => ReactivationTicket(
        sessionToken: dto.sessionToken,
        referenceCode: dto.referenceCode,
      ),
    );
  }

  @override
  Future<RecoveryReply<ReactivationTicket>> openForCompany({
    required String serial,
    required String legalSessionToken,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.openForCompany(
        OpenLegalProcessRequestDto(
          legalSessionToken: legalSessionToken,
          identificationSerial: serial,
        ),
      ),
    );
    return _map(
      reply,
      (dto) => ReactivationTicket(
        sessionToken: dto.sessionToken,
        referenceCode: dto.referenceCode,
      ),
    );
  }

  @override
  Future<RecoveryReply<String>> startFaceCheck({
    required String serial,
    required String referenceCode,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.startCertification(
        StartCertificationRequestDto(
          identificationSerial: serial,
          referenceCode: referenceCode,
          operation: _operation,
        ),
      ),
    );
    return _map(reply, (dto) => dto.code);
  }

  @override
  Future<RecoveryReply<IdentityCheck>> confirmIdentity(
    String sessionToken,
  ) async {
    try {
      final dto = await _api.identity(
        ProcessTokenRequestDto(sessionToken: sessionToken),
      );
      return RecoveryOk(IdentityConfirmed(dto.toPerson()));
    } on DioException catch (exception) {
      final status = exception.response?.statusCode;
      final message = _serverMessage(exception);
      final text = _normalize(message ?? '');
      // `not_started` e `in_progress` comparten texto y `code`: el SAIME no
      // decide. Con `result`, el proveedor pide repetir la captura.
      final body = exception.response?.data;
      // Una certificacion ya usada es un rechazo definitivo de este proceso:
      // como el veredicto negativo, lleva de vuelta a la cedula, que abre
      // otro con captcha y rostro nuevos.
      if (status == 409 &&
          body is Map &&
          body['code'] == certificationAlreadyUsedCode) {
        return RecoveryOk(
          IdentityRejected(message ?? certificationAlreadyUsedMessage),
        );
      }
      if (status == 409 &&
          (hasIdentityInProgressCode(body) ||
              text.contains(_identityPending))) {
        return RecoveryOk(
          IdentityPending(retakeResult: identityRetakeResult(body)),
        );
      }
      // Veredicto negativo, operacion vencida u otra cedula: definitivo para
      // este proceso. La sesion vencida, en cambio, la reconoce el guard.
      if (status == 400 &&
          message != null &&
          (text.contains('verificacion de identidad') ||
              text.contains('no corresponde a la cedula'))) {
        return RecoveryOk(IdentityRejected(message));
      }
      return guardRecoveryCall<IdentityCheck>(() => Future.error(exception));
    } on Object catch (error, stackTrace) {
      return RecoveryFailed(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  @override
  Future<RecoveryReply<SentContactCode?>> sendCode({
    required String sessionToken,
    required RecoveryChannel channel,
    required String destination,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.sendCode(
        ProcessOtpRequestDto(
          sessionToken: sessionToken,
          channel: switch (channel) {
            RecoveryChannel.email => 'EMAIL',
            RecoveryChannel.sms => 'SMS',
          },
          destination: destination.trim(),
        ),
        Options(receiveTimeout: sendCodeTimeout),
      ),
      onTimeout: const RecoveryRejected(
        RecoveryRejection.deliveryUncertain,
        recoveryDeliveryUncertainMessage,
      ),
      sendsCode: true,
    );
    return _map(reply, (dto) {
      final id = dto.verificationId;
      if (dto.confirmed || id == null) return null;
      return SentContactCode(
        verificationId: id,
        expiresAt: DateTime.tryParse(dto.expiresAt ?? ''),
        attemptsLeft: dto.attemptsLeft,
      );
    });
  }

  @override
  Future<RecoveryReply<void>> verifyCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) => guardRecoveryCall(
    () => _api.verifyCode(
      ProcessOtpValidationRequestDto(
        sessionToken: sessionToken,
        verificationId: verificationId,
        code: code,
      ),
    ),
  );

  @override
  Future<RecoveryReply<AuthTokens?>> complete({
    required String sessionToken,
    required String password,
  }) async {
    final reply = await guardRecoveryCall<CompleteProcessDto?>(
      () async {
        try {
          return await _api.complete(
            CompleteProcessRequestDto(
              sessionToken: sessionToken,
              password: password,
              passwordConfirmation: password,
            ),
            Options(receiveTimeout: completionTimeout),
          );
        } on DioException catch (exception) {
          // Clave creada sin sesion: la persona sigue y entra desde el login.
          // Se lee del cuerpo crudo: el mapeo de errores descarta el texto de
          // los 5xx.
          final text = _normalize(_serverMessage(exception) ?? '');
          if (text.contains(_createdWithoutSession)) return null;
          rethrow;
        }
      },
      onTimeout: const RecoveryRejected(
        RecoveryRejection.outcomeUncertain,
        completionUncertainMessage,
      ),
      // Funcionario o tipo de cuenta no habilitado: el texto del servidor
      // dice a donde ir.
      forbidden: RecoveryRejection.cannotStart,
    );
    return _map(
      reply,
      (dto) => dto == null ? null : AuthTokens(accessToken: dto.token),
    );
  }

  RecoveryReply<R> _map<T, R>(RecoveryReply<T> reply, R Function(T) convert) =>
      switch (reply) {
        RecoveryOk(:final value) => RecoveryOk(convert(value)),
        // `captchaRequired` sobrevive: es lo que enciende el captcha.
        RecoveryRejected(
          :final reason,
          :final message,
          :final captchaRequired,
          :final remainingAttempts,
        ) =>
          RecoveryRejected(
            reason,
            message,
            captchaRequired: captchaRequired,
            remainingAttempts: remainingAttempts,
          ),
        RecoveryFailed(:final failure) => RecoveryFailed(failure),
      };
}

String? _serverMessage(DioException exception) {
  final data = exception.response?.data;
  if (data is! Map) return null;
  final message = data['message'];
  return message is String && message.isNotEmpty ? message : null;
}

String _normalize(String value) {
  const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
  return value
      .toLowerCase()
      .split('')
      .map((char) => accents[char] ?? char)
      .join();
}
