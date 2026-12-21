import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Paises del padron: la nacionalidad de una cedula `E` en "Soy nuevo".
// Un solo metodo: la interfaz existe para cambiar la fuente en los tests.
// ignore: one_member_abstracts
abstract interface class CountryCatalog {
  /// Paises, ordenados por nombre.
  Future<Result<List<CatalogOption>>> countries();
}
