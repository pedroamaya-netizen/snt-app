import 'package:flutter/foundation.dart';

/// Estado de la tarea «sumar personas a la empresa».
enum PeopleTaskStatus {
  /// Con 0 o 1 persona con acceso: normalmente, solo quien la dio de alta.
  pending,

  /// Con 2 o mas personas con acceso.
  done,
}

/// Lo que le falta hacer a la empresa de la sesion, segun el servicio.
///
/// No es la lista de tareas por rol del diseño (firmar, pagar, preparar…),
/// que sigue simulada: es lo unico que el backend calcula hoy. La empresa
/// suma personas aprobando sus solicitudes o, desde el 2026-11-18,
/// invitandolas; una invitacion no cuenta aqui hasta que la persona la
/// acepta. Agregar una sucursal es una accion que siempre se puede ofrecer,
/// nunca una tarea pendiente.
@immutable
class CompanyChecklist {
  /// Crea el estado.
  const CompanyChecklist({
    required this.canAddBranches,
    this.people,
    this.relatedPersons = 0,
    this.pendingRequests = 0,
  });

  /// La tarea de personas, o `null` si el servicio no la mando.
  final PeopleTaskStatus? people;

  /// Personas distintas con acceso a la empresa.
  final int relatedPersons;

  /// Solicitudes de acceso que la empresa todavia no resolvio.
  final int pendingRequests;

  /// `true` si se puede ofrecer «Agregar sucursal».
  final bool canAddBranches;

  /// `true` si la tarea de personas esta pendiente y hay que mostrarla.
  bool get showsPeopleTask => people == PeopleTaskStatus.pending;

  @override
  bool operator ==(Object other) =>
      other is CompanyChecklist &&
      other.people == people &&
      other.relatedPersons == relatedPersons &&
      other.pendingRequests == pendingRequests &&
      other.canAddBranches == canAddBranches;

  @override
  int get hashCode =>
      Object.hash(people, relatedPersons, pendingRequests, canAddBranches);
}
