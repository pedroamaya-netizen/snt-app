import 'package:flutter/foundation.dart';

/// Una pagina de `GET /api/taxpayers/companies/me/activity`.
///
/// Contrato en `docs/actividad-empresa-mobile.md` (backend, 2026-11-15).
/// Escrito a mano y no con freezed porque tiene una lista (CLAUDE.md,
/// seccion 7).
@immutable
class CompanyActivityPageDto {
  /// Crea el DTO.
  const CompanyActivityPageDto({required this.items, this.nextCursor});

  /// Lee la respuesta. Un elemento que no es un objeto se descarta.
  factory CompanyActivityPageDto.fromJson(Map<String, dynamic> json) =>
      CompanyActivityPageDto(
        items: [
          for (final item in (json['items'] as List<dynamic>? ?? const []))
            if (item is Map<String, dynamic>)
              CompanyActivityItemDto.fromJson(item),
        ],
        nextCursor: json['nextCursor'] as String?,
      );

  /// De lo mas reciente a lo mas antiguo. Vacia si no hay historial.
  final List<CompanyActivityItemDto> items;

  /// Cursor opaco de la pagina siguiente; `null` en la ultima.
  final String? nextCursor;
}

/// Un elemento de `items[]`.
@immutable
class CompanyActivityItemDto {
  /// Crea el DTO.
  const CompanyActivityItemDto({
    this.occurredAt,
    this.actionCode,
    this.actionLabel,
    this.moduleLabel,
    this.outcomeCode,
    this.outcomeLabel,
    this.actorKind,
    this.actorName,
    this.targetType,
    this.relationLabel,
    this.personName,
  });

  /// Lee un elemento. `action`, `module`, `outcome`, `actor` y `target` son
  /// objetos anidados; `target` falta cuando la accion no tiene objetivo, y
  /// `module` cuando el codigo de la accion no esta en el catalogo del
  /// servicio.
  factory CompanyActivityItemDto.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(Object? value) =>
        value is Map<String, dynamic> ? value : null;
    final action = map(json['action']);
    final module = map(json['module']);
    final outcome = map(json['outcome']);
    final actor = map(json['actor']);
    final target = map(json['target']);
    final relation = map(target?['relation']);
    return CompanyActivityItemDto(
      occurredAt: json['occurredAt'] as String?,
      actionCode: action?['code'] as String?,
      actionLabel: action?['label'] as String?,
      moduleLabel: module?['label'] as String?,
      outcomeCode: outcome?['code'] as String?,
      outcomeLabel: outcome?['label'] as String?,
      actorKind: actor?['kind'] as String?,
      actorName: actor?['displayName'] as String?,
      targetType: target?['type'] as String?,
      relationLabel: relation?['label'] as String?,
      personName: target?['personName'] as String?,
    );
  }

  /// Hora local de Caracas sin zona (`2026-11-15T10:12:04`).
  final String? occurredAt;

  /// `action.code`: `RELATIONSHIP_REQUEST_APPROVED`, `BRANCH_REGISTERED`…
  final String? actionCode;

  /// `action.label`: el texto para mostrar. Un codigo fuera del catalogo
  /// trae «Acción no registrada en el catálogo».
  final String? actionLabel;

  /// `module.label` (T4): la pantalla de la app a la que pertenece la accion
  /// («Personas y accesos»). Lo deriva el servicio del codigo.
  final String? moduleLabel;

  /// `outcome.code` (T4). Hoy siempre `SUCCESS`: el historial solo guarda lo
  /// que termino bien.
  final String? outcomeCode;

  /// `outcome.label` (T4): «Completada».
  final String? outcomeLabel;

  /// `actor.kind`: `PERSON`, `COMPANY_ACCOUNT`, `OFFICIAL` o `SYSTEM`.
  final String? actorKind;

  /// `actor.displayName`: quien actuo, con el nombre de ese momento.
  final String? actorName;

  /// `target.type`, por ejemplo `RELATIONSHIP_REQUEST` o `BRANCH`.
  final String? targetType;

  /// `target.relation.label`, solo en solicitudes de relacion.
  final String? relationLabel;

  /// `target.personName`, solo en solicitudes de relacion.
  final String? personName;
}
