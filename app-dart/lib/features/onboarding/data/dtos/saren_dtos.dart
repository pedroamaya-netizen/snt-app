import 'package:freezed_annotation/freezed_annotation.dart';

/// Respuesta de `GET /api/saren/companies`: el cuerpo de SAREN tal cual.
///
/// Escrito a mano y no con freezed: lleva una lista
/// ([SarenCompanyDto.personas]) y casi todo es opcional. La documentacion
/// del backend todavia no muestra `personas`; el formato lo confirmo backend
/// y coincide con lo que responde dev.
@immutable
class SarenCompanyResponseDto {
  /// Crea el DTO.
  const SarenCompanyResponseDto({required this.data});

  /// Deserializa desde JSON.
  ///
  /// Solo `data` es indispensable. `message` y `code` (`1000`) acompañan a
  /// cualquier 200 y no dicen nada que el codigo HTTP no diga ya.
  factory SarenCompanyResponseDto.fromJson(Map<String, dynamic> json) =>
      SarenCompanyResponseDto(
        data: SarenCompanyDto.fromJson(json['data'] as Map<String, dynamic>),
      );

  /// La empresa encontrada.
  final SarenCompanyDto data;
}

/// Empresa en SAREN, con los nombres de campo de SAREN.
///
/// Solo se leen los campos que la app usa. Los otros (`nombre_fonetico`,
/// `objetom`, `idcompannia`, `relacionadorm`, `idoficina`, `idprotocolo`)
/// existen en la respuesta y se ignoran.
@immutable
class SarenCompanyDto {
  /// Crea el DTO.
  const SarenCompanyDto({
    required this.denominacionm,
    required this.rif,
    this.numexpediente,
    this.oficina,
    this.tomo,
    this.numdoctomo,
    this.annotomo,
    this.fechacreacion,
    this.personas = const [],
  });

  /// Deserializa desde JSON, tolerando que falte todo menos nombre y RIF.
  factory SarenCompanyDto.fromJson(Map<String, dynamic> json) =>
      SarenCompanyDto(
        denominacionm: json['denominacionm'] as String,
        rif: json['rif'] as String,
        numexpediente: json['numexpediente'] as String?,
        oficina: json['oficina'] as String?,
        tomo: json['tomo'] as String?,
        numdoctomo: json['numdoctomo'] as String?,
        annotomo: json['annotomo'] as String?,
        fechacreacion: json['fechacreacion'] as String?,
        personas: [
          for (final person in json['personas'] as List<dynamic>? ?? const [])
            SarenPersonDto.fromJson(person as Map<String, dynamic>),
        ],
      );

  /// Razon social.
  final String denominacionm;

  /// RIF con guiones (`J-50073378-0`).
  final String rif;

  /// Numero de expediente en el registro (`222-38889`).
  final String? numexpediente;

  /// Oficina de registro.
  final String? oficina;

  /// Tomo del registro.
  final String? tomo;

  /// Numero de documento dentro del tomo.
  final String? numdoctomo;

  /// Año del tomo.
  final String? annotomo;

  /// Fecha de inscripcion. Dev la manda ISO-8601 con hora
  /// (`2021-01-15T12:18:31.000Z`); la documentacion, sin `T`.
  final String? fechacreacion;

  /// Personas relacionadas con la empresa. Puede venir vacia.
  final List<SarenPersonDto> personas;
}

/// Persona relacionada con una empresa en SAREN.
@immutable
class SarenPersonDto {
  /// Crea el DTO.
  const SarenPersonDto({
    this.documento,
    this.tipoDocumento,
    this.nombre,
    this.apellido,
    this.tipoRelacion,
  });

  /// Deserializa desde JSON.
  factory SarenPersonDto.fromJson(Map<String, dynamic> json) => SarenPersonDto(
    documento: json['documento'] as String?,
    tipoDocumento: json['tipoDocumento'] as String?,
    nombre: json['nombre'] as String?,
    apellido: json['apellido'] as String?,
    tipoRelacion: json['tipoRelacion'] as String?,
  );

  /// Documento con su letra (`V-15062033`). Puede venir en `null`.
  final String? documento;

  /// Tipo de documento (`cedula`).
  final String? tipoDocumento;

  /// Nombres.
  final String? nombre;

  /// Apellidos.
  final String? apellido;

  /// Relacion con la empresa (`Accionista`).
  final String? tipoRelacion;
}
