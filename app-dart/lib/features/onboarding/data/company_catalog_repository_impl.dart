import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/company_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

/// Catalogos de la empresa contra tax-payer, con cache en memoria.
///
/// Mismo criterio que `ApiAddressCatalogRepository`: se cachea la request y
/// no el resultado, y una request fallida se descarta para que "Reintentar"
/// vuelva a la red.
class ApiCompanyCatalogRepository implements CompanyCatalogRepository {
  /// Crea el repositorio sobre [_api].
  ApiCompanyCatalogRepository(this._api);

  final CatalogApi _api;
  final _cache = <String, Future<Result<List<ActivityNode>>>>{};

  @override
  Future<Result<List<CatalogOption>>> societyTypes() =>
      _options('tipos-sociedad', {'personalidad': '3'});

  @override
  Future<Result<List<CatalogOption>>> companyClasses() =>
      _options('clases-empresa');

  @override
  Future<Result<List<CatalogOption>>> registryOffices() =>
      _options('oficinas-registro');

  @override
  Future<Result<List<ActivityNode>>> activityGroups() =>
      _load('grupos-actividad');

  @override
  Future<Result<List<ActivityNode>>> activityDivisions(String group) =>
      _load('divisiones-actividad', {'grupo': group});

  @override
  Future<Result<List<ActivityNode>>> activityClasses(String division) =>
      _load('clases-actividad', {'division': division});

  @override
  Future<Result<List<ActivityNode>>> activities(String activityClass) =>
      _load('actividades-economicas', {'clase': activityClass});

  Future<Result<List<CatalogOption>>> _options(
    String type, [
    Map<String, String> parents = const {},
  ]) async => switch (await _load(type, parents)) {
    Success(:final value) => Success([for (final n in value) n.option]),
    Error(:final failure) => Error(failure),
  };

  Future<Result<List<ActivityNode>>> _load(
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
          unawaited(_cache.remove(key));
        }
      }),
    );
    return request;
  }

  Future<Result<List<ActivityNode>>> _fetch(
    String type,
    Map<String, String> parents,
  ) async {
    try {
      final entries = await _api.catalog(type, parents);
      return Success([
        for (final entry in entries)
          if (entry.toEntity() case final option?)
            ActivityNode(option: option, terminal: entry.terminal ?? false),
      ]);
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}
