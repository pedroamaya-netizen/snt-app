import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog_option.freezed.dart';

/// Una opcion de un catalogo del padron: el codigo que viaja al backend y el
/// texto que lee la persona.
///
/// Guarda los dos y no solo el codigo porque la revision y el resumen muestran
/// el texto, y volver a pedir el catalogo para traducir un codigo seria una
/// request por pantalla.
@freezed
abstract class CatalogOption with _$CatalogOption {
  /// Crea la opcion.
  const factory CatalogOption({
    required String code,
    required String label,
  }) = _CatalogOption;

  /// "No aplica" del tipo de local.
  ///
  /// El padron lo usa —es el `00` que el legado escribe para un inmueble sin
  /// local— pero `tipos-local` no lo publica, asi que lo agrega el
  /// repositorio.
  static const premisesNotApplicable = CatalogOption(
    code: '00',
    label: 'NO APLICA',
  );
}
