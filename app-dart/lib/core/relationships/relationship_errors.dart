import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationships_source.dart';

/// Lectura de los errores de las solicitudes de relacion.
///
/// **Primero por `code`**, que tax-payer manda desde backend `f7264be4`
/// (develop, 2026-11-17): es el nombre de su `MessageKey`. Sin `code` —un
/// ambiente que todavia no lo tiene— se lee como antes: los dos 409 de la
/// creacion por el texto, en minusculas y sin acentos, y la cancelacion por
/// el estado. Esa parte se borra cuando staging y prod lo confirmen, como en
/// el login. Es el unico lugar que lo hace, como `ProcessErrors` en el
/// onboarding.
abstract final class RelationshipErrors {
  /// `code` del 404 de la consulta de empresa: el RIF no es de una persona
  /// juridica.
  static const companyNotFoundCode = 'RELATIONSHIP_COMPANY_NOT_FOUND';

  /// `true` si [failure] es el 409 "La empresa no esta activada" de crear
  /// una solicitud. Sin `code`, por el texto.
  static bool isCompanyNotActivated(Failure failure) =>
      failure.code == 'RELATIONSHIP_COMPANY_NOT_ACTIVATED' ||
      (failure.code == null &&
          _normalize(failure.message).contains('no esta activada'));

  /// "Ya tiene una solicitud pendiente con esa empresa para ese cargo."
  static const pendingText = 'solicitud pendiente';

  /// "Ya tiene ese cargo autorizado en la empresa."
  static const authorizedText = 'cargo autorizado';

  /// Desenlace de un `POST` de creacion que fallo: un 409 conocido es un
  /// resultado, cualquier otro caso es el [Failure] general.
  static (CreateRequestOutcome?, Failure) createOutcomeOf(
    DioException exception,
  ) {
    final failure = failureFrom(exception);
    switch (failure.code) {
      case 'RELATIONSHIP_REQUEST_ALREADY_PENDING':
        return (const RequestAlreadyPending(), failure);
      case 'RELATIONSHIP_ALREADY_AUTHORIZED':
        return (const RoleAlreadyAuthorized(), failure);
      // Otro codigo: un fallo, aunque el texto se parezca.
      case String():
        return (null, failure);
      case null:
        break;
    }
    if (exception.response?.statusCode == 409) {
      final text = _normalize(failure.message);
      if (text.contains(pendingText)) {
        return (const RequestAlreadyPending(), failure);
      }
      if (text.contains(authorizedText)) {
        return (const RoleAlreadyAuthorized(), failure);
      }
    }
    return (null, failure);
  }

  /// Desenlace de un `leave` que fallo: sin relacion vigente
  /// (`RELATIONSHIP_LEAVE_NOT_FOUND`, 404) es
  /// [LeaveCompanyOutcome.notLinked] y unico representante legal
  /// (`RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE`, 409),
  /// [LeaveCompanyOutcome.onlyLegalRepresentative]. Solo por `code`: el
  /// endpoint nacio con el (backend `e1a2d2409`, 2026-12-07).
  static (LeaveCompanyOutcome?, Failure) leaveOutcomeOf(
    DioException exception,
  ) {
    final failure = failureFrom(exception);
    return (
      switch (failure.code) {
        'RELATIONSHIP_LEAVE_NOT_FOUND' => LeaveCompanyOutcome.notLinked,
        'RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE' =>
          LeaveCompanyOutcome.onlyLegalRepresentative,
        _ => null,
      },
      failure,
    );
  }

  /// Desenlace de un `cancel` que fallo: ya respondida
  /// (`RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION`, un 409 con un texto tecnico
  /// como "Una solicitud APPROVED no puede pasar a CANCELLED.") o que ya no
  /// existe para esta persona (`RELATIONSHIP_REQUEST_NOT_FOUND`, 404) es
  /// [RequestNoLongerPending]; cualquier otro caso es el [Failure] general.
  /// Sin `code`, cuenta el estado: 404 o 409.
  static (CancelRequestOutcome?, Failure) cancelOutcomeOf(
    DioException exception,
  ) {
    final failure = failureFrom(exception);
    return switch (failure.code) {
      'RELATIONSHIP_REQUEST_NOT_FOUND' ||
      'RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION' => (
        const RequestNoLongerPending(),
        failure,
      ),
      String() => (null, failure),
      null => switch (exception.response?.statusCode) {
        404 || 409 => (const RequestNoLongerPending(), failure),
        _ => (null, failure),
      },
    };
  }

  /// "Ya hay una solicitud o invitacion pendiente de esa persona con la
  /// empresa para ese cargo."
  static const invitationPendingText = 'pendiente';

  /// Desenlace de una invitacion que fallo (`juridica/06-invitar-persona`):
  /// los dos 409 conocidos y el 404 de la persona son resultados; cualquier
  /// otro caso (el 400 de RIF o cargo, el 409 de copiar al contribuyente)
  /// es el [Failure] general. Sin `code`, el 404 y los 409 por el texto.
  static (InviteOutcome?, Failure) inviteOutcomeOf(DioException exception) {
    final failure = failureFrom(exception);
    switch (failure.code) {
      case 'RELATIONSHIP_INVITATION_ALREADY_PENDING':
        return (const InvitationAlreadyPending(), failure);
      case 'RELATIONSHIP_INVITATION_ALREADY_AUTHORIZED':
        return (const InvitationAlreadyAuthorized(), failure);
      case 'RELATIONSHIP_PERSON_NOT_FOUND':
        return (const InvitedPersonNotFound(), failure);
      case String():
        return (null, failure);
      case null:
        break;
    }
    switch (exception.response?.statusCode) {
      case 404:
        return (const InvitedPersonNotFound(), failure);
      case 409:
        final text = _normalize(failure.message);
        // Primero "autorizado": el texto del pendiente no lo trae.
        if (text.contains(authorizedText)) {
          return (const InvitationAlreadyAuthorized(), failure);
        }
        if (text.contains(invitationPendingText)) {
          return (const InvitationAlreadyPending(), failure);
        }
    }
    return (null, failure);
  }

  /// Desenlace de aceptar o rechazar una invitacion que fallo: la empresa la
  /// cancelo (`RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION`, 409) o ya no existe
  /// para esta persona (`RELATIONSHIP_REQUEST_NOT_FOUND`, 404) es
  /// [InvitationNoLongerPending]; cualquier otro caso (el 400 sin motivo) es
  /// el [Failure] general. Sin `code`, cuenta el estado: 404 o 409.
  static (AnswerInvitationOutcome?, Failure) answerOutcomeOf(
    DioException exception,
  ) {
    final failure = failureFrom(exception);
    return switch (failure.code) {
      'RELATIONSHIP_REQUEST_NOT_FOUND' ||
      'RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION' => (
        const InvitationNoLongerPending(),
        failure,
      ),
      String() => (null, failure),
      null => switch (exception.response?.statusCode) {
        404 || 409 => (const InvitationNoLongerPending(), failure),
        _ => (null, failure),
      },
    };
  }

  static String _normalize(String value) {
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    return value
        .toLowerCase()
        .split('')
        .map((char) => accents[char] ?? char)
        .join();
  }
}
