import 'package:flutter/foundation.dart';

/// Respuesta de `GET /api/taxpayers/companies/me/shareholders` (T4, B-12).
///
/// Escrito a mano y no con freezed porque tiene una lista (CLAUDE.md,
/// seccion 7).
@immutable
class CompanyShareholdersDto {
  /// Crea el DTO.
  const CompanyShareholdersDto({required this.personas});

  /// Lee la respuesta. Un elemento que no es un objeto se descarta.
  factory CompanyShareholdersDto.fromJson(Map<String, dynamic> json) =>
      CompanyShareholdersDto(
        personas: [
          for (final item in (json['personas'] as List<dynamic>? ?? const []))
            if (item is Map<String, dynamic>)
              CompanyShareholderDto.fromJson(item),
        ],
      );

  /// Las personas vinculadas a la empresa en el SAREN, sin filtrar por
  /// relacion: accionistas, presidente y demas. Vacia si no hay.
  final List<CompanyShareholderDto> personas;
}

/// Un elemento de `personas[]`. Los textos llegan tal cual del SAREN y
/// cualquiera puede ser `null`.
@immutable
class CompanyShareholderDto {
  /// Crea el DTO.
  const CompanyShareholderDto({
    this.tipoDocumento,
    this.documento,
    this.nombre,
    this.apellido,
    this.tipoRelacion,
    this.porcentajeAccionario,
  });

  /// Lee un elemento. Un valor de otro tipo se lee como `null`.
  factory CompanyShareholderDto.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) => value is String ? value : null;
    final share = json['porcentajeAccionario'];
    return CompanyShareholderDto(
      tipoDocumento: text(json['tipoDocumento']),
      documento: text(json['documento']),
      nombre: text(json['nombre']),
      apellido: text(json['apellido']),
      tipoRelacion: text(json['tipoRelacion']),
      porcentajeAccionario: share is num ? share : null,
    );
  }

  /// `V`, `E`, o la letra del RIF si el vinculado es una empresa.
  final String? tipoDocumento;

  /// El numero, sin la letra (`12345678`).
  final String? documento;

  /// Nombres (`ANA`).
  final String? nombre;

  /// Apellidos (`PEREZ`).
  final String? apellido;

  /// Relacion con la empresa: `Accionista`, `Presidente`…
  final String? tipoRelacion;

  /// Participacion en porcentaje. Siempre `null` por ahora: el SAREN todavia
  /// no la informa.
  final num? porcentajeAccionario;
}
