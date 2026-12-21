import 'package:flutter/foundation.dart';

/// Estados de una solicitud de relacion, tal como los escribe el backend.
abstract final class RelationshipStatus {
  /// Esperando la decision de la empresa.
  static const pending = 'PENDING';

  /// Aprobada: ya hay relacion.
  static const approved = 'APPROVED';

  /// Rechazada por la empresa.
  static const rejected = 'REJECTED';

  /// Cancelada.
  static const cancelled = 'CANCELLED';

  /// Aprobada y luego revocada.
  static const revoked = 'REVOKED';
}

/// Quien inicio una solicitud de relacion (`origin`).
abstract final class RelationshipOrigin {
  /// La pidio la persona: la resuelve la empresa.
  static const person = 'PERSON';

  /// La invito la empresa: la acepta o la rechaza la persona.
  static const company = 'COMPANY';
}

/// Una de las dos puntas de una relacion: persona o empresa.
///
/// Todos los campos pueden venir `null` (contribuyentes sin datos).
@immutable
class RelationshipPartyDto {
  /// Crea la parte.
  const RelationshipPartyDto({this.taxpayerId, this.rif, this.name});

  /// Lee la parte desde JSON.
  factory RelationshipPartyDto.fromJson(Map<String, dynamic> json) =>
      RelationshipPartyDto(
        taxpayerId: (json['taxpayerId'] as num?)?.toInt(),
        rif: json['rif'] as String?,
        name: json['name'] as String?,
      );

  /// Identificador interno del contribuyente.
  final int? taxpayerId;

  /// RIF sin guiones (`J313371661`).
  final String? rif;

  /// Razon social o nombre completo.
  final String? name;
}

/// Para que se piden los cargos en `relationships/roles?purpose=` (T1 MR 2,
/// 2026-11-26). Sin `purpose`, el catalogo 01 a 09 de siempre.
abstract final class RolePurpose {
  /// Los que la persona puede pedir: solo el 06.
  static const request = 'REQUEST';

  /// Los que la empresa puede ofrecer al invitar o al cambiar un cargo: 02
  /// a 09.
  static const invite = 'INVITE';
}

/// El cargo de representante legal y lo que pasa con el desde T1 MR 2.
abstract final class RelationshipRoles {
  /// Codigo del representante legal.
  static const legalRepresentative = '01';

  /// Una solicitud o invitacion de 01 que quedo pendiente de antes del
  /// 26/11/2026 se puede rechazar, pero aprobarla o aceptarla responde 409
  /// `RELATIONSHIP_ROLE_NOT_OFFERABLE`: el 01 solo llega por el SAREN o el
  /// padron.
  static const legacyLegalRepresentativeMessage =
      'El cargo de representante legal ya no se otorga desde la app: se '
      'registra en el SAREN.';
}

/// Cargo de una relacion (`01` a `09`).
@immutable
class RelationshipRoleDto {
  /// Crea el cargo.
  const RelationshipRoleDto({
    required this.code,
    required this.description,
    this.preselected = false,
    this.summary,
  });

  /// Lee el cargo desde JSON.
  factory RelationshipRoleDto.fromJson(Map<String, dynamic> json) =>
      RelationshipRoleDto(
        code: json['code'] as String,
        description: json['description'] as String,
        preselected: json['default'] == true,
        summary: switch (json['summary']) {
          final String text when text.trim().isNotEmpty => text,
          _ => null,
        },
      );

  /// Codigo del catalogo (`06`).
  final String code;

  /// Descripcion en mayusculas (`AUTORIZADO USO INTERNET`).
  final String description;

  /// `true` si es el que se propone (`default`). Solo llega con `purpose`.
  final bool preselected;

  /// Lo que el cargo hace en la app, listo para mostrar. Solo llega con
  /// `purpose`.
  final String? summary;
}

/// Relacion vigente entre una persona y una empresa.
@immutable
class RelationshipDto {
  /// Crea la relacion.
  const RelationshipDto({
    required this.relationId,
    required this.counterpart,
    required this.role,
    required this.authorized,
    this.startedOn,
    this.accessAdmin = false,
  });

  /// Lee la relacion desde JSON.
  factory RelationshipDto.fromJson(Map<String, dynamic> json) =>
      RelationshipDto(
        relationId: (json['relationId'] as num).toInt(),
        counterpart: RelationshipPartyDto.fromJson(
          json['counterpart'] as Map<String, dynamic>,
        ),
        role: RelationshipRoleDto.fromJson(
          json['role'] as Map<String, dynamic>,
        ),
        startedOn: json['startedOn'] as String?,
        authorized: json['authorized'] as bool? ?? false,
        accessAdmin: json['accessAdmin'] == true,
      );

  /// Identificador de la relacion.
  final int relationId;

  /// La otra punta: la empresa para una persona, la persona para una empresa.
  final RelationshipPartyDto counterpart;

  /// Cargo.
  final RelationshipRoleDto role;

  /// Fecha de inicio ISO `yyyy-MM-dd`, si se conoce.
  final String? startedOn;

  /// `true` si el cargo esta autorizado para operar.
  final bool authorized;

  /// `true` si la persona administra los accesos de la empresa (marca
  /// `ADMIN_ACCESOS`, T1 MR 2). Cuenta si esta en cualquiera de sus
  /// relaciones con la empresa.
  final bool accessAdmin;
}

/// Solicitud de relacion entre una persona y una empresa.
@immutable
class RelationshipRequestDto {
  /// Crea la solicitud.
  const RelationshipRequestDto({
    required this.requestId,
    required this.solicitant,
    required this.company,
    required this.role,
    required this.status,
    this.origin,
    this.reason,
    this.requestedAt,
    this.resolvedAt,
    this.relationId,
  });

  /// Lee la solicitud desde JSON.
  factory RelationshipRequestDto.fromJson(Map<String, dynamic> json) =>
      RelationshipRequestDto(
        requestId: (json['requestId'] as num).toInt(),
        solicitant: RelationshipPartyDto.fromJson(
          json['solicitant'] as Map<String, dynamic>,
        ),
        company: RelationshipPartyDto.fromJson(
          json['company'] as Map<String, dynamic>,
        ),
        role: RelationshipRoleDto.fromJson(
          json['role'] as Map<String, dynamic>,
        ),
        status: json['status'] as String,
        origin: json['origin'] as String?,
        reason: json['reason'] as String?,
        requestedAt: json['requestedAt'] as String?,
        resolvedAt: json['resolvedAt'] as String?,
        relationId: (json['relationId'] as num?)?.toInt(),
      );

  /// Identificador de la solicitud.
  final int requestId;

  /// Quien pide el cargo.
  final RelationshipPartyDto solicitant;

  /// Empresa donde se pide.
  final RelationshipPartyDto company;

  /// Cargo pedido.
  final RelationshipRoleDto role;

  /// Uno de [RelationshipStatus].
  final String status;

  /// Uno de [RelationshipOrigin], o `null` en un ambiente anterior a las
  /// invitaciones (2026-11-18): ahi todas las pidio la persona.
  final String? origin;

  /// `true` si es una invitacion de la empresa y no una solicitud de la
  /// persona. Las dos vienen mezcladas en las mismas listas.
  bool get isInvitation => origin == RelationshipOrigin.company;

  /// Motivo de rechazo o revocacion.
  final String? reason;

  /// Fecha y hora de la solicitud.
  final String? requestedAt;

  /// Fecha y hora de la resolucion.
  final String? resolvedAt;

  /// Relacion creada al aprobar.
  final int? relationId;
}

/// Respuesta de `GET relationship-requests/me/company?rif=`: la empresa
/// antes de pedir un cargo (backend `5f2c6889`, punto 5.6).
///
/// A mano por las `List` (freezed 3.2.5 no las compila).
@immutable
class CompanyForRequestDto {
  /// Crea la respuesta.
  const CompanyForRequestDto({
    required this.rif,
    required this.name,
    this.relationships = const [],
    this.pendingRequests = const [],
  });

  /// Lee la respuesta desde JSON.
  factory CompanyForRequestDto.fromJson(Map<String, dynamic> json) =>
      CompanyForRequestDto(
        rif: json['rif'] as String,
        name: json['name'] as String,
        relationships: [
          for (final e in json['relationships'] as List<dynamic>? ?? const [])
            RelationshipDto.fromJson(e as Map<String, dynamic>),
        ],
        pendingRequests: [
          for (final e in json['pendingRequests'] as List<dynamic>? ?? const [])
            RelationshipRequestDto.fromJson(e as Map<String, dynamic>),
        ],
      );

  /// RIF crudo (`J313371661`).
  final String rif;

  /// Razon social.
  final String name;

  /// Relaciones abiertas de la persona con la empresa, de todos los cargos.
  final List<RelationshipDto> relationships;

  /// Lo pendiente entre las dos, en las dos direcciones: solicitudes de la
  /// persona e invitaciones de la empresa ([RelationshipRequestDto.origin]).
  final List<RelationshipRequestDto> pendingRequests;
}

/// Pagina `{content, page, size, totalElements, totalPages}`.
///
/// A mano por la `List` (freezed 3.2.5 no la compila).
@immutable
class RelationshipPageDto<T> {
  /// Crea la pagina.
  const RelationshipPageDto({
    required this.content,
    required this.page,
    required this.totalPages,
  });

  /// Lee la pagina, con [item] para cada elemento de `content`.
  factory RelationshipPageDto.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    final raw = json['content'] as List<dynamic>? ?? const [];
    return RelationshipPageDto(
      content: [
        for (final element in raw) item(element as Map<String, dynamic>),
      ],
      page: (json['page'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }

  /// Elementos de la pagina.
  final List<T> content;

  /// Numero de pagina, desde 0.
  final int page;

  /// Total de paginas.
  final int totalPages;

  /// `true` si hay otra pagina despues de esta.
  bool get hasNext => page + 1 < totalPages;
}
