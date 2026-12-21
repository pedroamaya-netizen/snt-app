import 'package:freezed_annotation/freezed_annotation.dart';

part 'inscription_dtos.freezed.dart';
part 'inscription_dtos.g.dart';

/// Respuesta de `GET /api/v1/inscripciones/busqueda`.
@freezed
abstract class PreregistrationSearchDto with _$PreregistrationSearchDto {
  /// Crea la respuesta.
  const factory PreregistrationSearchDto({
    /// Ni inscrito ni preinscrito.
    @Default(false) bool puedeInscribir,

    /// Existe en el padron definitivo.
    @Default(false) bool yaInscrito,

    /// Id del contribuyente definitivo, si [yaInscrito].
    int? contribuyenteId,

    /// Tiene un expediente temporal.
    @Default(false) bool yaPreinscrito,

    /// Id del expediente temporal, si [yaPreinscrito].
    int? expedienteId,

    /// Ruta del expediente temporal.
    String? expedienteUrl,

    /// Situacion del expediente temporal, por ejemplo `91`.
    String? situacionExpediente,
  }) = _PreregistrationSearchDto;

  /// Lee la respuesta del JSON.
  factory PreregistrationSearchDto.fromJson(Map<String, dynamic> json) =>
      _$PreregistrationSearchDtoFromJson(json);
}
