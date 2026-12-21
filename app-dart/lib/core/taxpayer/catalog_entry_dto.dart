import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

part 'catalog_entry_dto.freezed.dart';
part 'catalog_entry_dto.g.dart';

/// Una entrada de `GET /api/v1/catalogos/{tipo}`, tal como la manda tax-payer.
@freezed
abstract class CatalogEntryDto with _$CatalogEntryDto {
  /// Crea la entrada.
  const factory CatalogEntryDto({
    /// Codigo que se envia al padron. Relativo al padre en los geograficos.
    String? codigo,

    /// Texto para mostrar.
    String? descripcion,

    /// Si el codigo ya sirve para el expediente. Siempre `true` en los planos.
    bool? terminal,
  }) = _CatalogEntryDto;

  /// Lee la entrada del JSON.
  factory CatalogEntryDto.fromJson(Map<String, dynamic> json) =>
      _$CatalogEntryDtoFromJson(json);
}

/// Traduce una entrada de catalogo a la opcion que muestra un selector.
extension CatalogEntryDtoMapper on CatalogEntryDto {
  /// La opcion, o `null` si la entrada no trae codigo.
  ///
  /// Sin codigo no hay nada que enviar, y ofrecerla seria dejar elegir algo
  /// que el padron no puede guardar. Sin descripcion se muestra el codigo:
  /// las zonas postales llegan asi.
  CatalogOption? toEntity() {
    final code = codigo?.trim() ?? '';
    if (code.isEmpty) return null;
    final label = descripcion?.trim() ?? '';
    return CatalogOption(code: code, label: label.isEmpty ? code : label);
  }
}
