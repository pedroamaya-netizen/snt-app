import 'package:freezed_annotation/freezed_annotation.dart';

/// Como esta la persona de la cedula respecto a la empresa.
///
/// En produccion sale de las relaciones y solicitudes del backend
/// (`ApiCompanyAccessRepository`). Las cedulas de prueba 11111111 a 66666666
/// siguen dando un estado simulado solo con `USE_FAKE_AUTH`, y ninguna llega
/// nunca a `join-person` ni a `activate-company`.
enum CompanyAccessStanding {
  /// Vinculada a la empresa, con su cuenta al dia.
  linked,

  /// Vinculada, con la actualizacion pendiente y sin clave personal.
  linkedWithoutPassword,

  /// Sin vinculo, con su cuenta al dia: solicita acceso.
  unlinked,

  /// Sin vinculo y con la cuenta por actualizar: se actualiza y solicita.
  unlinkedPending,

  /// Ya tiene una solicitud esperando respuesta.
  requestPending,

  /// Su solicitud fue rechazada.
  requestRejected,

  /// La empresa la invito y la invitacion espera su respuesta
  /// (`origin: COMPANY`, desde el 2026-11-18). Gana sobre una solicitud
  /// propia: es lo que la persona puede resolver sola.
  invitationPending,
}

/// Datos de demo de una cedula de prueba, para el recorrido de «Recuperar
/// mis datos» de quien entra por una empresa sin su cuenta personal lista.
/// Son los de `PERSONAS` en `datos/procesos.ts` de SeniatApp 2.
@immutable
class CompanyTestPerson {
  /// Crea la persona.
  const CompanyTestPerson({
    required this.fullName,
    required this.email,
    required this.phone,
  });

  /// Nombre completo.
  final String fullName;

  /// Correo registrado.
  final String email;

  /// Telefono registrado.
  final String phone;
}

/// Como esta la persona que entro respecto a una empresa concreta.
@immutable
class CompanyStanding {
  /// Crea el estado. [role] solo aplica a una solicitud o invitacion, y
  /// [requestId] a una invitacion pendiente.
  const CompanyStanding(this.standing, {this.role, this.requestId});

  /// `linked`, `requestPending`, `requestRejected`, `invitationPending` o
  /// `unlinked`.
  final CompanyAccessStanding standing;

  /// Cargo de la solicitud o de la invitacion, con la primera letra en
  /// mayuscula.
  final String? role;

  /// Id de la invitacion pendiente, para aceptarla o rechazarla.
  final int? requestId;
}

/// Como termino responder una invitacion.
enum InvitationAnswer {
  /// Quedo aceptada o rechazada.
  answered,

  /// Ya no estaba pendiente: la empresa la cancelo o ya fue respondida.
  noLongerPending,
}

/// Resultado de enviar una solicitud de acceso.
sealed class AccessRequestResult {
  const AccessRequestResult();
}

/// La solicitud quedo registrada, a la espera de la empresa.
@immutable
final class AccessRequestSent extends AccessRequestResult {
  /// Crea el resultado con el cargo pedido.
  const AccessRequestSent(this.role);

  /// Cargo pedido, tal como se le muestra a la persona.
  final String role;
}

/// Ya habia una solicitud pendiente para ese cargo.
final class AccessRequestAlreadyPending extends AccessRequestResult {
  /// Crea el resultado.
  const AccessRequestAlreadyPending();
}

/// La persona ya tiene ese cargo autorizado en la empresa.
final class AccessRequestAlreadyAuthorized extends AccessRequestResult {
  /// Crea el resultado.
  const AccessRequestAlreadyAuthorized();
}
