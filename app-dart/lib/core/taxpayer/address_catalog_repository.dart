import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Catalogos del formulario de domicilio fiscal.
///
/// Los geograficos reciben los codigos de sus padres porque el padron los
/// numera relativos a ellos: la parroquia `01` existe en cada municipio.
abstract interface class AddressCatalogRepository {
  /// Estados.
  Future<Result<List<CatalogOption>>> states();

  /// Municipios de [state].
  Future<Result<List<CatalogOption>>> municipalities({required String state});

  /// Parroquias de [municipality] en [state].
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  });

  /// Ciudades de [parish].
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  });

  /// Zonas postales de [state]. El padron no las filtra por mas niveles.
  Future<Result<List<CatalogOption>>> postalZones({required String state});

  /// Tipos de vialidad: calle, avenida...
  Future<Result<List<CatalogOption>>> roadTypes();

  /// Tipos de edificacion: edificio, casa...
  Future<Result<List<CatalogOption>>> buildingTypes();

  /// Tipos de local, con "No aplica" primero.
  Future<Result<List<CatalogOption>>> premisesTypes();

  /// Tipos de sector: urbanizacion, barrio...
  Future<Result<List<CatalogOption>>> sectorTypes();
}
