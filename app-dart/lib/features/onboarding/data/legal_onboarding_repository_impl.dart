import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/legal_onboarding_dtos.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_api.dart';
import 'package:seniat/features/onboarding/data/saren_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';

/// Implementacion de [LegalOnboardingRepository] contra `auth-service`.
///
/// Aca muere cualquier `DioException` y ocurre el mapeo DTO -> entity.
class ApiLegalOnboardingRepository implements LegalOnboardingRepository {
  /// Crea el repositorio.
  const ApiLegalOnboardingRepository(this._api);

  /// Rechazo de la inscripcion cuando el backend no dice el motivo.
  static const inscriptionRejectedMessage =
      'No se pudo inscribir la empresa. Revisa los datos e intenta de nuevo.';

  final LegalOnboardingApi _api;

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) => _guard(() async {
    final dto = await _api.identifyCompany(
      LegalCompanyCredentialsDto(username: username.trim(), password: password),
    );
    return LegalIdentification(
      token: dto.legalSessionToken,
      rif: dto.rif,
      legalName: dto.razonSocial.trim(),
      expiresAt: _instant(dto.expiresAt),
      people: [for (final person in dto.personas) person.toEntity()],
      linked: switch (dto.vinculadas) {
        final rows? => [for (final row in rows) row.toEntity()],
        null => null,
      },
    );
  });

  @override
  Future<Result<String>> submitNewCompany(
    NewCompanyApplication application,
  ) => _guard(
    () async => (await _api.submitNewCompany(
      NewCompanyRequestDto.fromApplication(application),
    )).legalSessionToken,
  );

  @override
  Future<Result<InscriptionStatus>> inscriptionStatus(String token) =>
      _guard(() async {
        final dto = await _api.inscriptionStatus(token);
        return switch (dto.estado) {
          'EN_PROCESO' => const InscriptionInProgress(),
          'COMPLETADA' => InscriptionCompleted(
            LegalIdentification(
              token: dto.legalSessionToken,
              rif: dto.rif,
              legalName: dto.razonSocial?.trim() ?? '',
              expiresAt: _instant(dto.expiresAt),
            ),
          ),
          'RECHAZADA' => InscriptionRejected(
            dto.mensaje ?? inscriptionRejectedMessage,
          ),
          final other => throw FormatException('estado desconocido: $other'),
        };
      });

  @override
  Future<Result<CompanyRegistration>> companyRegistration(String rif) async {
    final result = await _guard(() => _api.companyActivation(rif.trim()));
    return switch (result) {
      Success(:final value) => Success(
        value.companyActivated
            ? CompanyRegistration.activated
            : CompanyRegistration.registered,
      ),
      // La empresa no esta en la base nueva: es nueva. Se mira el `code` y,
      // sin el, el tipo del 404.
      Error(:final failure)
          when failure.code == _companyNotFoundCode ||
              (failure.code == null && failure is NotFoundFailure) =>
        const Success(CompanyRegistration.notRegistered),
      Error(:final failure) => Error(failure),
    };
  }

  static const _companyNotFoundCode = 'LEGAL_ONBOARDING_COMPANY_NOT_FOUND';

  @override
  Future<Result<CompanyPersonNextStep>> personNextStep({
    required String token,
    required IdentityDocument document,
  }) => _guard(() async {
    final dto = await _api.personStatus(
      JoinPersonRequestDto(
        legalSessionToken: token,
        identificationCode: document.code,
        identificationSerial: document.serial,
      ),
    );
    return switch (dto.nextStep) {
      'NEW_PERSON' => CompanyPersonNextStep.newPerson,
      'OPEN_PROCESS' => CompanyPersonNextStep.openProcess,
      'SIGN_IN' => CompanyPersonNextStep.signIn,
      final other => throw FormatException('nextStep desconocido: $other'),
    };
  });

  @override
  Future<Result<PersonLink>> linkPerson({
    required String token,
    required IdentityDocument document,
  }) => _guard(() async {
    final dto = await _api.joinPerson(
      JoinPersonRequestDto(
        legalSessionToken: token,
        identificationCode: document.code,
        identificationSerial: document.serial,
      ),
    );
    // Lista para activar no necesita sesion, y dev la manda sin token
    // (2026-11-10). Con contactos pendientes el token sigue siendo
    // obligatorio: toEntity lanza si falta.
    final ready =
        nextStepFrom(dto.session.nextStep) ==
        OnboardingNextStep.readyToRegister;
    return PersonLink(
      session: ready ? null : dto.session.toEntity(),
      companyRif: dto.companyRif,
      relationType: dto.relationType,
    );
  });

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) =>
      _guard(() async {
        final dto = await _api.activateCompany(
          LegalTokenDto(legalSessionToken: token),
        );
        // Un 200 que dice que no la activo contradice el contrato: mejor un
        // error que una pantalla de exito falsa.
        if (!dto.companyActivated) {
          throw const FormatException('companyActivated: false');
        }
        return CompanyActivation(
          companyRif: dto.companyRif,
          linkedPersons: dto.linkedPersons,
        );
      });

  static DateTime? _instant(String? iso) =>
      iso == null ? null : DateTime.tryParse(iso);

  /// Ejecuta [operation] y convierte cualquier fallo en un `Error<Failure>`.
  ///
  /// Se atrapa tambien `Object`: un cambio de contrato revienta en el parseo
  /// a mano de los DTOs.
  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}
