import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationship_errors.dart';
import 'package:seniat/core/relationships/relationships_api.dart';

/// Desenlace de pedir un cargo en una empresa.
sealed class CreateRequestOutcome {
  const CreateRequestOutcome();
}

/// La solicitud quedo creada (`PENDING`).
@immutable
final class RequestCreated extends CreateRequestOutcome {
  /// Crea el desenlace.
  const RequestCreated(this.request);

  /// La solicitud tal como quedo.
  final RelationshipRequestDto request;
}

/// Ya hay una solicitud pendiente para ese cargo en esa empresa (409).
final class RequestAlreadyPending extends CreateRequestOutcome {
  /// Crea el desenlace.
  const RequestAlreadyPending();
}

/// La persona ya tiene ese cargo autorizado en la empresa (409).
final class RoleAlreadyAuthorized extends CreateRequestOutcome {
  /// Crea el desenlace.
  const RoleAlreadyAuthorized();
}

/// Desenlace de cancelar una solicitud propia.
sealed class CancelRequestOutcome {
  const CancelRequestOutcome();
}

/// La solicitud quedo `CANCELLED`.
final class RequestCancelled extends CancelRequestOutcome {
  /// Crea el desenlace.
  const RequestCancelled();
}

/// La solicitud ya no esta pendiente: la empresa la respondio (409) o ya no
/// existe para esta persona (404). Para quien la ve es lo mismo.
final class RequestNoLongerPending extends CancelRequestOutcome {
  /// Crea el desenlace.
  const RequestNoLongerPending();
}

/// Desenlace de invitar a una persona (`juridica/06-invitar-persona`).
sealed class InviteOutcome {
  const InviteOutcome();
}

/// La invitacion quedo creada (`PENDING`, `origin: COMPANY`).
@immutable
final class InvitationSent extends InviteOutcome {
  /// Crea el desenlace.
  const InvitationSent(this.invitation);

  /// La invitacion tal como quedo; trae el nombre de la persona.
  final RelationshipRequestDto invitation;
}

/// Ya hay una solicitud o invitacion pendiente de esa persona para ese
/// cargo (409).
final class InvitationAlreadyPending extends InviteOutcome {
  /// Crea el desenlace.
  const InvitationAlreadyPending();
}

/// La persona ya tiene ese cargo autorizado en la empresa (409).
final class InvitationAlreadyAuthorized extends InviteOutcome {
  /// Crea el desenlace.
  const InvitationAlreadyAuthorized();
}

/// El RIF no es de una persona natural de la base nueva (404): no tiene
/// cuenta, o todavia no completo su alta.
final class InvitedPersonNotFound extends InviteOutcome {
  /// Crea el desenlace.
  const InvitedPersonNotFound();
}

/// Desenlace de aceptar o rechazar una invitacion recibida.
sealed class AnswerInvitationOutcome {
  const AnswerInvitationOutcome();
}

/// La invitacion quedo respondida (`APPROVED` o `REJECTED`).
@immutable
final class InvitationAnswered extends AnswerInvitationOutcome {
  /// Crea el desenlace.
  const InvitationAnswered(this.invitation);

  /// La invitacion tal como quedo.
  final RelationshipRequestDto invitation;
}

/// La invitacion ya no esta pendiente: la empresa la cancelo (409) o ya no
/// existe para esta persona (404).
final class InvitationNoLongerPending extends AnswerInvitationOutcome {
  /// Crea el desenlace.
  const InvitationNoLongerPending();
}

/// Lo que se sabe de una empresa antes de pedirle un cargo.
sealed class CompanyLookupOutcome {
  const CompanyLookupOutcome();
}

/// La empresa recibe solicitudes; trae lo que la persona ya tiene con ella.
final class CompanyFound extends CompanyLookupOutcome {
  /// Crea el desenlace.
  const CompanyFound(this.company);

  /// La respuesta del servidor.
  final CompanyForRequestDto company;
}

/// 409 "La empresa no esta activada": no esta en la base nueva o no
/// completo el onboarding juridico. No recibe solicitudes.
final class CompanyNotActivated extends CompanyLookupOutcome {
  /// Crea el desenlace.
  const CompanyNotActivated();
}

/// 404: el RIF no es de una persona juridica.
final class CompanyNotFound extends CompanyLookupOutcome {
  /// Crea el desenlace.
  const CompanyNotFound();
}

/// Relaciones y solicitudes entre personas y empresas.
///
/// La usan el onboarding, la feature de empresa y el perfil, por eso vive en
/// `core`. **Nunca lanza**: aca muere el `DioException`. Las listas vienen
/// completas.
abstract interface class RelationshipsSource {
  /// Catalogo de cargos.
  Future<Result<List<RelationshipRoleDto>>> roles({String? purpose});

  /// Relaciones vigentes de la persona.
  Future<Result<List<RelationshipDto>>> myRelationships();

  /// La persona sale de la empresa [companyRif] (B-06). [reason] es
  /// opcional; en blanco no se manda. El 404 y el 409 conocidos son un
  /// [LeaveCompanyOutcome], no un error.
  Future<Result<LeaveCompanyOutcome>> leaveCompany(
    String companyRif, {
    String? reason,
  });

  /// Solicitudes de la persona con alguno de [statuses].
  Future<Result<List<RelationshipRequestDto>>> myRequests(
    List<String> statuses,
  );

  /// Si la empresa [companyRif] (`J313371661`) puede recibir solicitudes
  /// (`onboarding/legal/company-activation/{rif}`, publica).
  Future<Result<CompanyLookupOutcome>> companyForRequest(String companyRif);

  /// Pide el cargo [relationCode] en la empresa [companyRif].
  Future<Result<CreateRequestOutcome>> createRequest({
    required String companyRif,
    required String relationCode,
  });

  /// La persona cancela su solicitud [requestId]. Solo una pendiente: una ya
  /// resuelta (409) o ajena o inexistente (404) es
  /// [RequestNoLongerPending].
  Future<Result<CancelRequestOutcome>> cancelMyRequest(int requestId);

  /// La persona acepta la invitacion [requestId]: crea la relacion.
  Future<Result<AnswerInvitationOutcome>> acceptInvitation(int requestId);

  /// La persona rechaza la invitacion [requestId], sin motivo.
  Future<Result<AnswerInvitationOutcome>> rejectInvitation(int requestId);

  /// Quienes tienen cargo en la empresa.
  Future<Result<List<RelationshipDto>>> companyRelationships();

  /// La empresa invita a la persona de [personRif] (`V-13854622-1`) al cargo
  /// [relationCode].
  Future<Result<InviteOutcome>> invite({
    required String personRif,
    required String relationCode,
  });

  /// La empresa retira su invitacion [requestId]. Una ya respondida (409) o
  /// inexistente (404) es [RequestNoLongerPending].
  Future<Result<CancelRequestOutcome>> cancelInvitation(int requestId);

  /// Bandeja de la empresa con alguno de [statuses].
  Future<Result<List<RelationshipRequestDto>>> companyRequests(
    List<String> statuses,
  );

  /// Aprueba la solicitud [requestId].
  Future<Result<void>> approve(int requestId);

  /// Rechaza la solicitud [requestId]. [reason] es opcional (hasta 250
  /// caracteres): `null` o en blanco no se envia.
  Future<Result<void>> reject(int requestId, {String? reason});

  /// Revoca la relacion de [requestId], sin motivo.
  Future<Result<void>> revoke(int requestId);

  /// Cambia el cargo ([relationCode], 02 a 09) o la marca de administrador
  /// de accesos ([accessAdmin]) de la persona [personRif]. Manda solo lo
  /// que no es `null`; al menos uno es obligatorio (si no, 400
  /// `RELATIONSHIP_MEMBER_CHANGE_EMPTY`). Devuelve sus relaciones vigentes.
  Future<Result<List<RelationshipDto>>> changeMember(
    String personRif, {
    String? relationCode,
    bool? accessAdmin,
  });
}

/// Implementacion real sobre [RelationshipsApi].
class ApiRelationshipsSource implements RelationshipsSource {
  /// Crea la fuente.
  const ApiRelationshipsSource(this._api);

  final RelationshipsApi _api;

  /// Tamaño de pagina: el maximo del backend.
  static const pageSize = 100;

  /// Tope de paginas, por si el backend nunca dejara de informar mas.
  static const maxPages = 20;

  @override
  Future<Result<List<RelationshipRoleDto>>> roles({String? purpose}) => _guard(
    () async {
      final json =
          await (purpose == null ? _api.roles() : _api.roles(purpose: purpose))
              as List<dynamic>;
      return [
        for (final e in json)
          RelationshipRoleDto.fromJson(e as Map<String, dynamic>),
      ];
    },
  );

  @override
  Future<Result<List<RelationshipDto>>> myRelationships() => _all(
    (page) => _api.myRelationships(page: page, size: pageSize),
    RelationshipDto.fromJson,
  );

  @override
  Future<Result<List<RelationshipRequestDto>>> myRequests(
    List<String> statuses,
  ) => _all(
    (page) => _api.myRequests(
      status: statuses.join(','),
      page: page,
      size: pageSize,
    ),
    RelationshipRequestDto.fromJson,
  );

  @override
  Future<Result<CompanyLookupOutcome>> companyForRequest(
    String companyRif,
  ) async {
    try {
      final json = await _api.companyForRequest(
        companyRif.replaceAll('-', ''),
      ) as Map<String, dynamic>;
      return Success(CompanyFound(CompanyForRequestDto.fromJson(json)));
    } on DioException catch (exception) {
      final failure = failureFrom(exception);
      if (RelationshipErrors.isCompanyNotActivated(failure)) {
        return const Success(CompanyNotActivated());
      }
      // Por `code` y, sin el, por el estado.
      if (failure.code == RelationshipErrors.companyNotFoundCode ||
          (failure.code == null && exception.response?.statusCode == 404)) {
        return const Success(CompanyNotFound());
      }
      return Error(failure);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<CreateRequestOutcome>> createRequest({
    required String companyRif,
    required String relationCode,
  }) async {
    try {
      final json = await _api.createRequest({
        'companyRif': companyRif,
        'relationCode': relationCode,
      }) as Map<String, dynamic>;
      return Success(RequestCreated(RelationshipRequestDto.fromJson(json)));
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.createOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(
    String companyRif, {
    String? reason,
  }) async {
    final text = reason?.trim() ?? '';
    try {
      await _api.leaveCompany(companyRif, {
        if (text.isNotEmpty) 'reason': text,
      });
      return const Success(LeaveCompanyOutcome.left);
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.leaveOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<CancelRequestOutcome>> cancelMyRequest(int requestId) async {
    try {
      await _api.cancelMyRequest(requestId);
      return const Success(RequestCancelled());
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.cancelOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<AnswerInvitationOutcome>> acceptInvitation(int requestId) =>
      _answer(() => _api.acceptInvitation(requestId));

  @override
  Future<Result<AnswerInvitationOutcome>> rejectInvitation(int requestId) =>
      _answer(() => _api.rejectInvitation(requestId));

  Future<Result<AnswerInvitationOutcome>> _answer(
    Future<dynamic> Function() send,
  ) async {
    try {
      final json = await send() as Map<String, dynamic>;
      return Success(
        InvitationAnswered(RelationshipRequestDto.fromJson(json)),
      );
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.answerOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<InviteOutcome>> invite({
    required String personRif,
    required String relationCode,
  }) async {
    try {
      final json = await _api.invite({
        'personRif': personRif,
        'relationCode': relationCode,
      }) as Map<String, dynamic>;
      return Success(InvitationSent(RelationshipRequestDto.fromJson(json)));
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.inviteOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<CancelRequestOutcome>> cancelInvitation(int requestId) async {
    try {
      await _api.cancelInvitation(requestId);
      return const Success(RequestCancelled());
    } on DioException catch (exception) {
      final (outcome, failure) = RelationshipErrors.cancelOutcomeOf(exception);
      return outcome == null ? Error(failure) : Success(outcome);
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  @override
  Future<Result<List<RelationshipDto>>> companyRelationships() => _all(
    (page) => _api.companyRelationships(page: page, size: pageSize),
    RelationshipDto.fromJson,
  );

  @override
  Future<Result<List<RelationshipRequestDto>>> companyRequests(
    List<String> statuses,
  ) => _all(
    (page) => _api.companyRequests(
      status: statuses.join(','),
      page: page,
      size: pageSize,
    ),
    RelationshipRequestDto.fromJson,
  );

  @override
  Future<Result<void>> approve(int requestId) =>
      _guard(() async => _api.approve(requestId));

  @override
  Future<Result<void>> reject(int requestId, {String? reason}) {
    final text = reason?.trim() ?? '';
    return _guard(
      () async => _api.reject(requestId, {
        if (text.isNotEmpty) 'reason': text,
      }),
    );
  }

  @override
  Future<Result<void>> revoke(int requestId) =>
      _guard(() async => _api.revoke(requestId));

  @override
  Future<Result<List<RelationshipDto>>> changeMember(
    String personRif, {
    String? relationCode,
    bool? accessAdmin,
  }) => _guard(() async {
    final json = await _api.changeMember(personRif, {
      'relationCode': ?relationCode,
      'accessAdmin': ?accessAdmin,
    }) as List<dynamic>;
    return [
      for (final e in json) RelationshipDto.fromJson(e as Map<String, dynamic>),
    ];
  });

  Future<Result<List<T>>> _all<T>(
    Future<dynamic> Function(int page) fetch,
    T Function(Map<String, dynamic>) item,
  ) => _guard(() async {
    final items = <T>[];
    for (var page = 0; page < maxPages; page++) {
      final json = await fetch(page) as Map<String, dynamic>;
      final result = RelationshipPageDto.fromJson(json, item);
      items.addAll(result.content);
      if (!result.hasNext) break;
    }
    return items;
  });

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Success(await run());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  static Failure _contractFailure(Object error, StackTrace stackTrace) =>
      UnknownFailure(
        message: 'La respuesta del servidor no tiene el formato esperado.',
        cause: (error, stackTrace),
      );
}
