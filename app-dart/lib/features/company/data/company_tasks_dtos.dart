import 'package:flutter/foundation.dart';

/// Respuesta de `GET /api/taxpayers/companies/me/tasks`.
///
/// Contrato en `../docs/tareas-de-empresa.md` (guia de backend del
/// 2026-11-15). Escrito a mano y no con freezed porque tiene una lista
/// (CLAUDE.md, seccion 7). Los campos que no aplican **no vienen** en el JSON
/// (no llegan como `null`), asi que todos son opcionales aca.
@immutable
class CompanyTasksDto {
  /// Crea el DTO.
  const CompanyTasksDto({required this.tasks});

  /// Lee la respuesta. Un elemento que no es un objeto se descarta.
  factory CompanyTasksDto.fromJson(Map<String, dynamic> json) =>
      CompanyTasksDto(
        tasks: [
          for (final item in (json['tasks'] as List<dynamic>? ?? const []))
            if (item is Map<String, dynamic>) CompanyTaskDto.fromJson(item),
        ],
      );

  /// Siempre las dos, en este orden: `ADD_RELATED_PERSONS` y `ADD_BRANCHES`.
  final List<CompanyTaskDto> tasks;
}

/// Un elemento de `tasks[]`.
@immutable
class CompanyTaskDto {
  /// Crea el DTO.
  const CompanyTaskDto({
    this.code,
    this.status,
    this.relatedPersons,
    this.pendingRequests,
    this.flow,
    this.action,
  });

  /// Lee un elemento.
  factory CompanyTaskDto.fromJson(Map<String, dynamic> json) => CompanyTaskDto(
    code: json['code'] as String?,
    status: json['status'] as String?,
    relatedPersons: (json['relatedPersons'] as num?)?.toInt(),
    pendingRequests: (json['pendingRequests'] as num?)?.toInt(),
    flow: json['flow'] as String?,
    action: json['action'] as String?,
  );

  /// `ADD_RELATED_PERSONS` o `ADD_BRANCHES`.
  final String? code;

  /// `PENDING`, `DONE` o `AVAILABLE`. `ADD_BRANCHES` viene siempre
  /// `AVAILABLE`: es una accion, nunca una tarea pendiente.
  final String? status;

  /// Personas distintas con acceso a la empresa. Solo en
  /// `ADD_RELATED_PERSONS`: `PENDING` con 0 o 1, `DONE` con 2 o mas.
  final int? relatedPersons;

  /// Solicitudes de relacion que la empresa no resolvio. Solo en
  /// `ADD_RELATED_PERSONS`.
  final int? pendingRequests;

  /// Ruta de la API para resolver las solicitudes. La app no navega por
  /// ella: decide por [code].
  final String? flow;

  /// Ruta de la API para registrar una sucursal. Mismo criterio que [flow].
  final String? action;
}
