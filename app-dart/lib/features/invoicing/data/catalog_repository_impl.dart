import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/catalog_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/catalog_import_logic.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';

/// [CatalogRepository] contra el core por el api-gateway
/// (`/api/invoicing/catalog/**` → `/api/v1/me/catalogo/**`), con el JWT del
/// usuario: el RIF sale del token.
///
/// Los errores llegan como `problem+json` del facturador; ver
/// [facturadorFailure].
class CatalogRepositoryImpl implements CatalogRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  CatalogRepositoryImpl(this._dio);

  final Dio _dio;

  static const _base = '/api/invoicing/catalog';

  /// Los ids son UUID del core; se validan antes de armar la ruta.
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static const _invalidId = ValidationFailure(
    message: 'Ese elemento de tu catálogo no es válido.',
  );

  /// Las escrituras no se reintentan solas: un `POST` repetido crearia dos
  /// veces lo mismo, y el catalogo no tiene `Idempotency-Key`.
  static final _noRetry = Options(
    extra: {RetryInterceptor.noRetryFlag: true},
  );

  String _path(String kind, String id) =>
      '$_base/$kind/${Uri.encodeComponent(id)}';

  @override
  Future<Result<Catalog>> catalog() => _send<Map<String, dynamic>, Catalog>(
    () => _dio.get<Map<String, dynamic>>(_base),
    CatalogDto.catalog,
  );

  @override
  Future<Result<CatalogSection>> createSection(String name) =>
      _send<Map<String, dynamic>, CatalogSection>(
        () => _dio.post<Map<String, dynamic>>(
          '$_base/sections',
          data: {'nombre': name.trim()},
          options: _noRetry,
        ),
        CatalogDto.section,
        failureOf: _sectionFailure,
      );

  @override
  Future<Result<CatalogSection>> renameSection(String id, String name) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, CatalogSection>(
      () => _dio.put<Map<String, dynamic>>(
        _path('sections', id),
        data: {'nombre': name.trim()},
        options: _noRetry,
      ),
      CatalogDto.section,
      failureOf: _sectionFailure,
    );
  }

  @override
  Future<Result<void>> deleteSection(String id) => _delete('sections', id);

  @override
  Future<Result<CatalogProduct>> createProduct(CatalogProductDraft draft) =>
      _send<Map<String, dynamic>, CatalogProduct>(
        () => _dio.post<Map<String, dynamic>>(
          '$_base/products',
          data: CatalogDto.productBody(draft),
          options: _noRetry,
        ),
        CatalogDto.product,
      );

  @override
  Future<Result<CatalogProduct>> updateProduct(
    String id,
    CatalogProductDraft draft,
  ) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, CatalogProduct>(
      () => _dio.put<Map<String, dynamic>>(
        _path('products', id),
        data: CatalogDto.productBody(draft),
        options: _noRetry,
      ),
      CatalogDto.product,
    );
  }

  @override
  Future<Result<void>> deleteProduct(String id) => _delete('products', id);

  @override
  Future<Result<CatalogCombo>> createCombo(CatalogComboDraft draft) =>
      _send<Map<String, dynamic>, CatalogCombo>(
        () => _dio.post<Map<String, dynamic>>(
          '$_base/combos',
          data: CatalogDto.comboBody(draft),
          options: _noRetry,
        ),
        CatalogDto.combo,
      );

  @override
  Future<Result<CatalogCombo>> updateCombo(
    String id,
    CatalogComboDraft draft,
  ) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, CatalogCombo>(
      () => _dio.put<Map<String, dynamic>>(
        _path('combos', id),
        data: CatalogDto.comboBody(draft),
        options: _noRetry,
      ),
      CatalogDto.combo,
    );
  }

  @override
  Future<Result<void>> deleteCombo(String id) => _delete('combos', id);

  @override
  Future<Result<CatalogImportResult>> importProducts(
    List<CatalogImportRow> rows,
    CatalogImportMode mode,
  ) {
    if (rows.isEmpty || rows.length > catalogImportMaxRows) {
      return Future.value(
        const Error(
          ValidationFailure(
            message: 'Importa entre 1 y 2.000 productos por archivo.',
          ),
        ),
      );
    }
    return _send<Map<String, dynamic>, CatalogImportResult>(
      () => _dio.post<Map<String, dynamic>>(
        '$_base/import',
        data: catalogImportBody(rows, mode),
        options: _noRetry,
      ),
      CatalogDto.importResult,
      failureOf: _importFailure,
    );
  }

  @override
  Future<Result<void>> recordUsage(CatalogUsage usage) async {
    if (usage.isEmpty) return const Success(null);
    try {
      await _dio.post<Object?>(
        '$_base/usage',
        data: CatalogDto.usageBody(usage),
        options: _noRetry,
      );
      return const Success(null);
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    }
  }

  Future<Result<void>> _delete(String kind, String id) async {
    if (!_validId.hasMatch(id)) return const Error(_invalidId);
    try {
      await _dio.delete<Object?>(_path(kind, id), options: _noRetry);
      return const Success(null);
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    }
  }

  /// El fallo de una importacion; con `IMPORTACION_INVALIDA` lleva en `cause`
  /// las filas que el core rechazo.
  static Failure _importFailure(DioException e) {
    final base = facturadorFailure(e);
    final body = e.response?.data;
    if (body is! Map<String, dynamic> ||
        body['codigo'] != 'IMPORTACION_INVALIDA') {
      return base;
    }
    return ValidationFailure(
      message: base.message,
      code: base.code,
      cause: CatalogImportRejected(CatalogDto.importProblems(body['filas'])),
    );
  }

  /// El fallo de una seccion; con `SECCION_DUPLICADA` lleva en `cause` la
  /// seccion que ya existe (`seccionId`), para usarla.
  static Failure _sectionFailure(DioException e) {
    final base = facturadorFailure(e);
    final body = e.response?.data;
    if (body is! Map<String, dynamic>) return base;
    final existing = body['seccionId'];
    if (body['codigo'] != 'SECCION_DUPLICADA' || existing is! String) {
      return base;
    }
    return ValidationFailure(
      message: base.message,
      code: base.code,
      cause: CatalogSectionConflict(existing),
    );
  }

  Future<Result<T>> _send<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse, {
    Failure Function(DioException e) failureOf = facturadorFailure,
  }) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(failureOf(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // Un campo ausente o de otro tipo salta como TypeError al castear.
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}
