// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_entry_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CatalogEntryDto _$CatalogEntryDtoFromJson(Map<String, dynamic> json) =>
    _CatalogEntryDto(
      codigo: json['codigo'] as String?,
      descripcion: json['descripcion'] as String?,
      terminal: json['terminal'] as bool?,
    );

Map<String, dynamic> _$CatalogEntryDtoToJson(_CatalogEntryDto instance) =>
    <String, dynamic>{
      'codigo': instance.codigo,
      'descripcion': instance.descripcion,
      'terminal': instance.terminal,
    };
