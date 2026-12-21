import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/country_catalog.dart';

/// `GET /api/v1/catalogos/paises`, con cache en memoria. Publico, como los
/// catalogos del domicilio. Se descarta la cache si la request falla.
class ApiCountryCatalog implements CountryCatalog {
  /// Crea el catalogo sobre [_api].
  ApiCountryCatalog(this._api);

  final CatalogApi _api;
  Future<Result<List<CatalogOption>>>? _request;

  /// Venezuela: una cedula `E` no la elige como nacionalidad.
  static const _venezuela = 'VE';

  @override
  Future<Result<List<CatalogOption>>> countries() {
    final cached = _request;
    if (cached != null) return cached;

    final request = _fetch();
    _request = request;
    unawaited(
      request.then((result) {
        if (result is Error && identical(_request, request)) _request = null;
      }),
    );
    return request;
  }

  Future<Result<List<CatalogOption>>> _fetch() async {
    try {
      final entries = await _api.catalog('paises', const {});
      final options =
          entries
              .map((entry) => entry.toEntity())
              .whereType<CatalogOption>()
              .where((option) => option.code != _venezuela)
              .toList()
            ..sort((a, b) => a.label.compareTo(b.label));
      return Success(List.unmodifiable(options));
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
