import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Catalogos de domicilio contra tax-payer, con cache en memoria.
///
/// Los catalogos no cambian durante un tramite, y volver al formulario desde
/// el resumen pediria otra vez la lista de estados. Se cachea la request y no
/// el resultado, asi dos selectores que piden lo mismo a la vez comparten una
/// sola llamada. Una request fallida se descarta para que "Reintentar" pegue
/// de nuevo a la red.
class ApiAddressCatalogRepository implements AddressCatalogRepository {
  /// Crea el repositorio sobre [_api].
  ApiAddressCatalogRepository(this._api);

  final CatalogApi _api;
  final _cache = <String, Future<Result<List<CatalogOption>>>>{};

  @override
  Future<Result<List<CatalogOption>>> states() => _load('estados');

  @override
  Future<Result<List<CatalogOption>>> municipalities({
    required String state,
  }) => _load('municipios', {'estado': state});

  @override
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  }) => _load('parroquias', {'estado': state, 'municipio': municipality});

  @override
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  }) => _load('ciudades', {
    'estado': state,
    'municipio': municipality,
    'parroquia': parish,
  });

  @override
  Future<Result<List<CatalogOption>>> postalZones({required String state}) =>
      _load('zonas-postales', {'estado': state});

  @override
  Future<Result<List<CatalogOption>>> roadTypes() => _load('tipos-vialidad');

  @override
  Future<Result<List<CatalogOption>>> buildingTypes() =>
      _load('tipos-edificacion');

  @override
  Future<Result<List<CatalogOption>>> sectorTypes() => _load('tipos-sector');

  @override
  Future<Result<List<CatalogOption>>> premisesTypes() async {
    final result = await _load('tipos-local');
    return switch (result) {
      Success(:final value) => Success([
        CatalogOption.premisesNotApplicable,
        ...value.where(
          (option) => option.code != CatalogOption.premisesNotApplicable.code,
        ),
      ]),
      Error() => result,
    };
  }

  Future<Result<List<CatalogOption>>> _load(
    String type, [
    Map<String, String> parents = const {},
  ]) {
    final key = Uri(
      path: type,
      queryParameters: parents.isEmpty ? null : parents,
    ).toString();
    final cached = _cache[key];
    if (cached != null) return cached;

    final request = _fetch(type, parents);
    _cache[key] = request;
    unawaited(
      request.then((result) {
        if (result is Error && identical(_cache[key], request)) {
          // `remove` devuelve la request quitada, que ya termino: no hay nada
          // que esperar de ella.
          unawaited(_cache.remove(key));
        }
      }),
    );
    return request;
  }

  Future<Result<List<CatalogOption>>> _fetch(
    String type,
    Map<String, String> parents,
  ) async {
    try {
      final entries = await _api.catalog(type, parents);
      return Success(
        entries
            .map((entry) => entry.toEntity())
            .whereType<CatalogOption>()
            .toList(growable: false),
      );
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un cambio de contrato revienta en el `fromJson` generado con un
      // `TypeError`, no con un `DioException`.
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}
