import 'dart:async';

import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Catalogos en memoria con dos estados, para los tests del formulario.
///
/// [hold] deja pendiente cualquier consulta de ese tipo hasta que el test
/// llame [release]: es como se prueba una respuesta tardia. [failing] hace
/// fallar un tipo hasta que se lo quite del set.
class FakeAddressCatalogs implements AddressCatalogRepository {
  /// Tipos que responden con error.
  final Set<String> failing = {};

  /// Tipos cuya respuesta se retiene.
  final Set<String> hold = {};

  final _pending = <String, List<Completer<void>>>{};

  /// Cuantas veces se pidio cada tipo.
  final Map<String, int> calls = {};

  /// Libera las respuestas retenidas de [type].
  ///
  /// Con [newestFirst] la ultima pedida responde primero y la mas vieja
  /// llega al final: es el orden que deja ver si una respuesta vieja pisa a
  /// la nueva.
  void release(String type, {bool newestFirst = false}) {
    hold.remove(type);
    final pending = _pending.remove(type) ?? <Completer<void>>[];
    for (final completer in newestFirst ? pending.reversed : pending) {
      completer.complete();
    }
  }

  Future<Result<List<CatalogOption>>> _answer(
    String type,
    List<CatalogOption> options,
  ) async {
    calls.update(type, (count) => count + 1, ifAbsent: () => 1);
    if (hold.contains(type)) {
      final completer = Completer<void>();
      _pending.putIfAbsent(type, () => []).add(completer);
      await completer.future;
    }
    if (failing.contains(type)) {
      return const Error(NetworkFailure());
    }
    return Success(options);
  }

  @override
  Future<Result<List<CatalogOption>>> states() => _answer('estados', const [
    CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    CatalogOption(code: '15', label: 'MIRANDA'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> municipalities({
    required String state,
  }) => _answer('municipios', switch (state) {
    '01' => const [CatalogOption(code: '01', label: 'LIBERTADOR')],
    _ => const [CatalogOption(code: '07', label: 'CHACAO')],
  });

  @override
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  }) => _answer('parroquias', [
    CatalogOption(code: '10', label: 'PARROQUIA $state'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  }) => _answer('ciudades', [
    CatalogOption(code: '001', label: 'CIUDAD $state'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> postalZones({required String state}) =>
      _answer('zonas-postales', [
        CatalogOption(code: '10$state', label: '10$state'),
      ]);

  @override
  Future<Result<List<CatalogOption>>> roadTypes() => _answer(
    'tipos-vialidad',
    const [CatalogOption(code: '01', label: 'CALLE')],
  );

  @override
  Future<Result<List<CatalogOption>>> buildingTypes() => _answer(
    'tipos-edificacion',
    const [CatalogOption(code: '04', label: 'CASA')],
  );

  @override
  Future<Result<List<CatalogOption>>> premisesTypes() => _answer(
    'tipos-local',
    const [
      CatalogOption.premisesNotApplicable,
      CatalogOption(code: '01', label: 'APARTAMENTO'),
    ],
  );

  @override
  Future<Result<List<CatalogOption>>> sectorTypes() => _answer(
    'tipos-sector',
    const [CatalogOption(code: '01', label: 'URBANIZACION')],
  );
}
