import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Los nombres de los tipos del domicilio ("AVENIDA", "CASA",
/// "URBANIZACION"), por codigo.
///
/// `profile/me` manda cada parte del domicilio como `{code, description}`:
/// el codigo es el del tipo y la descripcion es el nombre ("AV EL PLACER").
/// El comprobante de la web imprime el tipo delante del nombre, y el tipo
/// solo esta en los catalogos `tipos-*`.
///
/// Escrita a mano y no con freezed: tiene mapas (CLAUDE.md, seccion 7).
@immutable
class AddressTypeNames {
  /// Crea los nombres.
  const AddressTypeNames({
    this.road = const {},
    this.building = const {},
    this.premises = const {},
    this.sector = const {},
  });

  /// Sin catalogos: el domicilio sale solo con los nombres.
  static const none = AddressTypeNames();

  /// Tipos de via (`tipos-vialidad`).
  final Map<String, String> road;

  /// Tipos de edificacion (`tipos-edificacion`).
  final Map<String, String> building;

  /// Tipos de local (`tipos-local`).
  final Map<String, String> premises;

  /// Tipos de sector (`tipos-sector`).
  final Map<String, String> sector;

  /// Carga los cuatro catalogos a la vez. Uno que falla queda vacio: el
  /// domicilio sale sin ese tipo antes que dejar sin comprobante.
  static Future<AddressTypeNames> load(
    AddressCatalogRepository catalogs,
  ) async {
    Map<String, String> names(Result<List<CatalogOption>> result) =>
        switch (result) {
          Success(:final value) => {
            for (final option in value) option.code: option.label,
          },
          Error() => const {},
        };

    final (road, building, premises, sector) = await (
      catalogs.roadTypes(),
      catalogs.buildingTypes(),
      catalogs.premisesTypes(),
      catalogs.sectorTypes(),
    ).wait;
    return AddressTypeNames(
      road: names(road),
      building: names(building),
      premises: names(premises),
      sector: names(sector),
    );
  }
}
