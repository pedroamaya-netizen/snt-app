import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/dtos/new_person_dtos.dart';
import 'package:seniat/features/onboarding/data/new_person_api.dart';
import 'package:seniat/features/onboarding/data/process_errors.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';

/// [NewPersonRepository] contra `/api/onboarding/process/new-person`.
///
/// El backend no manda codigos de error: los desenlaces que cambian el
/// camino se reconocen por estado y texto, en minusculas y sin acentos, aca y
/// en ningun otro lado. Los textos son los de la guia de backend del
/// 2026-11-11 (`READY_TO_REGISTER`: sin `signup` para personas nuevas).
class ApiNewPersonRepository implements NewPersonRepository {
  /// Crea el repositorio sobre [_api].
  const ApiNewPersonRepository(this._api);

  final NewPersonApi _api;

  /// El gateway corta en 60 s el registro y el cierre: el cliente espera mas.
  static const longTimeout = Duration(seconds: 65);

  /// Lo que se espera la disponibilidad del usuario. Mientras tanto no se
  /// puede crear la cuenta, asi que es mucho menos que los 20 s del gateway.
  static const usernameTimeout = Duration(seconds: 10);

  /// Cuando el cierre no responde a tiempo.
  static const uncertainMessage =
      'No pudimos confirmar el resultado de tu inscripción. Espera unos '
      'minutos antes de intentarlo de nuevo.';

  /// El correo confirmado ya es de otra cuenta. La fila vuelve con el correo
  /// sin confirmar: se cambia desde la revision y se vuelve a cerrar.
  static const emailInUseMessage =
      'Ese correo ya pertenece a otra cuenta. Vuelve a **Revisa tus datos**, '
      'cambia tu correo y crea tu clave de nuevo.';

  /// El estado dice que el cierre no ocurrio: se puede volver a intentar.
  static const notCompletedMessage =
      'Tu cuenta todavía no se creó. Intenta crear tu clave de nuevo.';

  @override
  Future<Result<NewPersonOpening>> open({
    required IdentityDocument document,
    String? captchaToken,
  }) async {
    try {
      final data = await _api.open(
        openProcessBody(
          serial: document.serial,
          captchaToken: captchaToken,
        ),
      );
      final dto = NewPersonOpenDto.fromJson(ProcessErrors.object(data));
      return Success(
        NewPersonOpened(
          sessionToken: dto.sessionToken,
          referenceCode: dto.referenceCode,
          expiresAt: dto.expiresAt,
        ),
      );
    } on DioException catch (exception) {
      final error = ProcessErrors.errorOf(exception);
      if (ProcessErrors.status(exception) == 409 &&
          ProcessErrors.says(error, ProcessErrors.alreadyCompleted)) {
        return const Success(NewPersonHasAccount());
      }
      return Error(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return Error(ProcessErrors.contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<String>> startFaceCheck({
    required IdentityDocument document,
    required String referenceCode,
  }) => _guard(() async {
    final data = await _api.startCertification(
      certificationBody(serial: document.serial, referenceCode: referenceCode),
    );
    return ProcessErrors.object(data)['code'] as String;
  });

  @override
  Future<Result<ProcessIdentityCheck>> confirmIdentity(
    String sessionToken,
  ) async {
    try {
      final data = await _api.identity(sessionTokenBody(sessionToken));
      final body = ProcessErrors.object(data);
      final name = body['fullName'];
      return Success(
        ProcessIdentityConfirmed(
          name is String && name.trim().isNotEmpty ? name.trim() : null,
          companies: PersonCompanies.fromJson(body['companies']),
        ),
      );
    } on DioException catch (exception) {
      if (ProcessErrors.isIdentityPending(exception)) {
        return Success(
          ProcessIdentityPending(
            retakeResult: ProcessErrors.retakeResult(exception),
          ),
        );
      }
      // Veredicto negativo, operacion vencida, otra cedula o datos del
      // proveedor ilegibles: definitivo para este proceso.
      if (ProcessErrors.identityRejection(exception) case final message?) {
        return Success(ProcessIdentityRejected(message));
      }
      return Error(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return Error(ProcessErrors.contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async {
    try {
      await _api.register(
        registrationBody(
          sessionToken: sessionToken,
          address: address,
          nationalityCode: nationalityCode,
          personalData: personalData,
        ),
        Options(receiveTimeout: longTimeout),
      );
      return const Success(NewPersonRegistrationSaved());
    } on DioException catch (exception) {
      final error = ProcessErrors.errorOf(exception);
      if (error?.rifWithoutAccount ?? false) {
        return Success(NewPersonRegistrationRifWithoutAccount(error!.rif!));
      }
      if (ProcessErrors.status(exception) == 400) {
        if (ProcessErrors.missingPersonalField(error) case final field?) {
          return Success(NewPersonRegistrationMissingPersonalData(field));
        }
      }
      return Error(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return Error(ProcessErrors.contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<UsernameCheck>> checkUsername({
    required String sessionToken,
    required String username,
  }) async {
    try {
      final data = await _api
          .usernameAvailability(
            usernameAvailabilityBody(
              sessionToken: sessionToken,
              username: username,
            ),
          )
          .timeout(usernameTimeout);
      return Success(
        UsernameAvailabilityDto.fromJson(
          ProcessErrors.object(data),
        ).toEntity(),
      );
    } on TimeoutException catch (exception) {
      return Error(NetworkFailure(cause: exception));
    } on DioException catch (exception) {
      return Error(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return Error(ProcessErrors.contractFailure(error, stackTrace));
    }
  }

  @override
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  }) async {
    try {
      final data = await _api.complete(
        completionBody(
          sessionToken: sessionToken,
          password: password,
          username: username,
        ),
        Options(receiveTimeout: longTimeout),
      );
      final dto = NewPersonCompletionDto.fromJson(ProcessErrors.object(data));
      return NewPersonCompleted(
        rif: dto.rif,
        session: AuthTokens(accessToken: dto.token),
        username: dto.username,
      );
    } on DioException catch (exception) {
      if (ProcessErrors.isTimeout(exception)) {
        return const NewPersonCompletionUncertain(uncertainMessage);
      }
      final error = ProcessErrors.errorOf(exception);
      final status = ProcessErrors.status(exception);
      // El usuario elegido ya existe: 409 con `code` y propuestas (backend
      // `1a8ed662`, 2026-11-24). El texto es para un servidor anterior, que
      // no manda propuestas.
      if ((error?.usernameTaken ?? false) ||
          (status == 409 &&
              ProcessErrors.says(error, ProcessErrors.usernameTaken))) {
        return NewPersonUsernameTaken(suggestions: error!.suggestions);
      }
      if (error?.usernameInvalid ?? false) {
        return const NewPersonUsernameInvalid();
      }
      // Fallo pasajero al crear la cuenta con el RIF ya asignado: la fila
      // quedo `READY_TO_REGISTER` y se reintenta este mismo paso con la
      // clave. El texto del servidor lo pide.
      if (error?.rifWithoutAccount ?? false) {
        return NewPersonCompletionFailed(
          ValidationFailure(message: error!.message ?? notCompletedMessage),
        );
      }
      if (status == 400 &&
          ProcessErrors.says(error, 'correo electronico o su nombre')) {
        return const NewPersonCompletionFailed(
          ValidationFailure(message: emailInUseMessage),
        );
      }
      // La cuenta existe: la persona entra por el login.
      if ((status == 409 &&
              ProcessErrors.says(error, ProcessErrors.alreadyCompleted)) ||
          (status == 500 && ProcessErrors.says(error, 'su clave fue creada'))) {
        return const NewPersonCompleted();
      }
      if (status == 409 &&
          (ProcessErrors.says(error, 'primero debe guardar su direccion') ||
              ProcessErrors.says(error, 'despues de guardar su direccion') ||
              ProcessErrors.says(error, 'su inscripcion esta incompleta'))) {
        return NewPersonAddressStale(error!.message!);
      }
      // Cierre en curso, o un 503 que no sabe como termino: no se reintenta
      // a ciegas.
      if ((status == 409 && ProcessErrors.says(error, 'se esta procesando')) ||
          (status == 503 &&
              ProcessErrors.says(error, 'no pudimos confirmar'))) {
        return NewPersonCompletionUncertain(error!.message!);
      }
      return NewPersonCompletionFailed(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return NewPersonCompletionFailed(
        ProcessErrors.contractFailure(error, stackTrace),
      );
    }
  }

  @override
  Future<NewPersonCompletion> settle(String sessionToken) async {
    try {
      await _api.status(sessionToken);
      // El proceso sigue abierto: el cierre no ocurrio.
      return const NewPersonCompletionFailed(
        ValidationFailure(message: notCompletedMessage),
      );
    } on DioException catch (exception) {
      final error = ProcessErrors.errorOf(exception);
      final status = ProcessErrors.status(exception);
      // "Ya completo", o el token ya se consumio en un cierre que termino.
      if ((status == 409 &&
              ProcessErrors.says(error, ProcessErrors.alreadyCompleted)) ||
          (status == 400 &&
              ProcessErrors.says(error, ProcessErrors.invalidSession))) {
        return const NewPersonCompleted();
      }
      if (status == 409 && ProcessErrors.says(error, 'se esta procesando')) {
        return NewPersonCompletionUncertain(error!.message!);
      }
      return NewPersonCompletionFailed(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return NewPersonCompletionFailed(
        ProcessErrors.contractFailure(error, stackTrace),
      );
    }
  }

  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(ProcessErrors.failureOf(exception));
    } on Object catch (error, stackTrace) {
      return Error(ProcessErrors.contractFailure(error, stackTrace));
    }
  }
}
