import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/profile/data/contact_change_api.dart';
import 'package:seniat/features/profile/data/contact_change_dtos.dart';
import 'package:seniat/features/profile/data/contact_change_rejections.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';

/// Cambio de contacto real, sobre auth-service.
///
/// Aca muere todo `DioException`. El texto del rechazo se lee del cuerpo
/// crudo y no de `failureFrom`, porque `mapDioException` descarta el
/// `message` de los 5xx, y el 503 ("Dirijase al canal asistido") y el 500
/// ("No se pudieron guardar sus datos de contacto") son textos que la persona
/// necesita ver. Es el mismo criterio de `recovery_call_guard.dart`.
class ApiContactChangeRepository implements ContactChangeRepository {
  /// Crea el repositorio.
  const ApiContactChangeRepository(this._api);

  final ContactChangeApi _api;

  @override
  Future<Result<AccountContact>> contact() async {
    final reply = await _guard(() async {
      final dto = await _api.contact();
      return AccountContact(
        email: dto.email,
        primaryPhone: dto.primaryPhone,
        secondaryPhone: dto.secondaryPhone,
      );
    });
    return switch (reply) {
      ContactChangeOk(:final value) => Success(value),
      ContactChangeRejected(:final message) => Error(
        UnknownFailure(message: message),
      ),
      ContactChangeFailed(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<ContactChangeAvailability>> availability() async {
    final reply = await _guard(() async {
      final dto = await _api.availability();
      return ContactChangeAvailability({
        ContactKind.email: ?dto.email.retryAt,
        ContactKind.phone: ?dto.primaryPhone.retryAt,
        ContactKind.secondaryPhone: ?dto.secondaryPhone.retryAt,
      });
    });
    return switch (reply) {
      ContactChangeOk(:final value) => Success(value),
      ContactChangeRejected(:final message) => Error(
        UnknownFailure(message: message),
      ),
      ContactChangeFailed(:final failure) => Error(failure),
    };
  }

  @override
  Future<ContactChangeReply<ContactCodeRequest>> requestCode(
    ContactKind kind,
    String value,
  ) => _guard(() async {
    final dto = await _api.requestOtp(
      ContactChangeOtpRequestDto(
        channel: kind == ContactKind.email ? 'EMAIL' : 'SMS',
        destination: value,
      ),
    );
    if (dto.result == 'UNCHANGED') return const ContactUnchanged();
    return ContactCodeSent(
      verificationId: dto.verificationId!,
      maskedDestination: dto.maskedDestination ?? value,
      expiresAt: DateTime.tryParse(dto.expiresAt ?? ''),
    );
  });

  @override
  Future<ContactChangeReply<void>> save(
    ContactKind kind,
    String value, {
    String? verificationId,
    String? code,
  }) => _guard(
    () => switch (kind) {
      ContactKind.email => _api.changeEmail(
        ChangeEmailRequestDto(
          email: value,
          verificationId: verificationId ?? '',
          code: code ?? '',
        ),
      ),
      ContactKind.phone => _api.changePrimaryPhone(
        ChangePhoneRequestDto(
          phone: value,
          verificationId: verificationId,
          code: code,
        ),
      ),
      ContactKind.secondaryPhone => _api.changeSecondaryPhone(
        ChangePhoneRequestDto(
          phone: value,
          verificationId: verificationId,
          code: code,
        ),
      ),
    },
  );

  Future<ContactChangeReply<T>> _guard<T>(
    Future<T> Function() operation,
  ) async {
    try {
      return ContactChangeOk(await operation());
    } on DioException catch (exception) {
      final status = exception.response?.statusCode;
      final message = _serverMessage(exception);
      final reason = recognizeContactChangeRejection(
        status: status,
        message: message,
        code: _serverCode(exception),
      );
      if (reason != null && message != null) {
        return ContactChangeRejected(reason, message);
      }
      return ContactChangeFailed(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un contrato que cambio revienta en el `fromJson` (o en el `!` de
      // `verificationId`), que no lanza `DioException`. Dejarlo escapar
      // seria un crash por un campo renombrado.
      return ContactChangeFailed(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// El `code` estable del error, o `null` si no viene.
  static String? _serverCode(DioException exception) =>
      failureFrom(exception).code;

  static String? _serverMessage(DioException exception) {
    final data = exception.response?.data;
    if (data is! Map<String, dynamic>) return null;
    final message = data['message'];
    return message is String && message.isNotEmpty ? message : null;
  }
}

/// Cambio de contacto de `USE_FAKE_AUTH`: el token falso no existe en dev.
///
/// Acepta [demoCode]; cualquier otro codigo responde como el servidor a un
/// codigo incorrecto. Guarda en memoria lo que se cambia.
class DemoContactChangeRepository implements ContactChangeRepository {
  /// Crea el repositorio.
  DemoContactChangeRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Espera simulada.
  final Duration latency;

  /// El codigo que acepta la demo.
  static const demoCode = '123456';

  /// El texto del servidor para un codigo incorrecto.
  static const wrongCodeMessage =
      'El código es incorrecto. Intentos restantes: 2.';

  String? _email = 'mariana.salas@ejemplo.test';
  String? _phone = '04120000001';
  String? _secondaryPhone;

  @override
  Future<Result<AccountContact>> contact() async {
    await Future<void>.delayed(latency);
    return Success(
      AccountContact(
        email: _email,
        primaryPhone: _phone,
        secondaryPhone: _secondaryPhone,
      ),
    );
  }

  /// La demo no lleva ventanas: cada dato se puede cambiar siempre.
  @override
  Future<Result<ContactChangeAvailability>> availability() async {
    await Future<void>.delayed(latency);
    return const Success(ContactChangeAvailability.open);
  }

  @override
  Future<ContactChangeReply<ContactCodeRequest>> requestCode(
    ContactKind kind,
    String value,
  ) async {
    await Future<void>.delayed(latency);
    // Como el servidor: en SMS, "sin cambio" es el destino de los SMS, que
    // en la demo es siempre el principal.
    final current = kind == ContactKind.email ? _email : _phone;
    if (value == current) return const ContactChangeOk(ContactUnchanged());
    return ContactChangeOk(
      ContactCodeSent(
        verificationId: 'demo',
        maskedDestination: value,
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      ),
    );
  }

  @override
  Future<ContactChangeReply<void>> save(
    ContactKind kind,
    String value, {
    String? verificationId,
    String? code,
  }) async {
    await Future<void>.delayed(latency);
    if (code != null && code != demoCode) {
      return const ContactChangeRejected(
        ContactChangeRejection.retryCode,
        wrongCodeMessage,
      );
    }
    switch (kind) {
      case ContactKind.email:
        _email = value;
      case ContactKind.phone:
        _phone = value;
      case ContactKind.secondaryPhone:
        _secondaryPhone = value;
    }
    return const ContactChangeOk(null);
  }
}
