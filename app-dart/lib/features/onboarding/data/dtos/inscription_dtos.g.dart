// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inscription_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PreregistrationSearchDto _$PreregistrationSearchDtoFromJson(
  Map<String, dynamic> json,
) => _PreregistrationSearchDto(
  puedeInscribir: json['puedeInscribir'] as bool? ?? false,
  yaInscrito: json['yaInscrito'] as bool? ?? false,
  contribuyenteId: (json['contribuyenteId'] as num?)?.toInt(),
  yaPreinscrito: json['yaPreinscrito'] as bool? ?? false,
  expedienteId: (json['expedienteId'] as num?)?.toInt(),
  expedienteUrl: json['expedienteUrl'] as String?,
  situacionExpediente: json['situacionExpediente'] as String?,
);

Map<String, dynamic> _$PreregistrationSearchDtoToJson(
  _PreregistrationSearchDto instance,
) => <String, dynamic>{
  'puedeInscribir': instance.puedeInscribir,
  'yaInscrito': instance.yaInscrito,
  'contribuyenteId': instance.contribuyenteId,
  'yaPreinscrito': instance.yaPreinscrito,
  'expedienteId': instance.expedienteId,
  'expedienteUrl': instance.expedienteUrl,
  'situacionExpediente': instance.situacionExpediente,
};
