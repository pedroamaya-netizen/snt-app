import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/catalog_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'catalog_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Mi catalogo de la cuenta activa, en memoria.
///
/// Es una cache simple: el core da el catalogo entero de una vez
/// (`GET /api/invoicing/catalog`) y la app busca en local. Lo comparten la
/// pantalla «Mi catálogo» y el editor de items de la factura y de la
/// proforma, por eso es `keepAlive`.
///
/// - **Cada escritura lo vuelve a pedir** cuando sale bien: el core aplica
///   reglas que la app no repite (al borrar un producto, el combo que queda
///   con uno solo desaparece; al borrar una seccion, sus productos pasan a
///   «Sin sección»). Mientras llega se sigue viendo el anterior; si esa
///   lectura falla, se descarta y la proxima lectura va a la red.
/// - Observa la cuenta y el usuario de la sesion: otra identidad o perfil
///   arma un catalogo nuevo.
/// - Sin reintento automatico: la pantalla ofrece «Reintentar».
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class CatalogNotifier extends _$CatalogNotifier {
  /// Pide el catalogo.
  @override
  Future<Catalog> build() async {
    ref
      ..watch(invoicingAccountProvider)
      ..watch(sessionUsernameProvider);
    final result = await ref.watch(catalogRepositoryProvider).catalog();
    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  CatalogRepository get _repository => ref.read(catalogRepositoryProvider);

  /// Vuelve a pedir el catalogo («Reintentar»).
  void reload() => ref.invalidateSelf();

  /// Crea la seccion [name].
  Future<Result<CatalogSection>> createSection(String name) =>
      _write(() => _repository.createSection(name));

  /// Le cambia el nombre a la seccion [id].
  Future<Result<CatalogSection>> renameSection(String id, String name) =>
      _write(() => _repository.renameSection(id, name));

  /// Elimina la seccion [id]; sus productos y combos quedan sin seccion.
  Future<Result<void>> deleteSection(String id) =>
      _write(() => _repository.deleteSection(id));

  /// Crea el producto ([id] `null`) o lo reemplaza.
  ///
  /// Con [newSectionName] primero crea esa seccion («Crear la sección …») y
  /// le asigna el producto. Si ya habia una que se llama igual
  /// (`SECCION_DUPLICADA`), usa esa, como pide el contrato.
  Future<Result<CatalogProduct>> saveProduct(
    CatalogProductDraft draft, {
    String? id,
    String? newSectionName,
  }) => _write(() async {
    var data = draft;
    final sectionName = newSectionName?.trim() ?? '';
    if (sectionName.isNotEmpty) {
      switch (await _ensureSection(sectionName)) {
        case Success(:final value):
          data = CatalogProductDraft(
            name: draft.name,
            vat: draft.vat,
            sectionId: value,
            code: draft.code,
          );
        case Error(:final failure):
          return Error(failure);
      }
    }
    return id == null
        ? _repository.createProduct(data)
        : _repository.updateProduct(id, data);
  });

  /// El id de la seccion [name]: la que ya esta en el catalogo, la que
  /// acaba de crear, o la que el core dice que ya existia.
  Future<Result<String>> _ensureSection(String name) async {
    final known = state.value;
    if (known != null) {
      if (sectionNamed(known, name) case final section?) {
        return Success(section.id);
      }
    }
    final created = await _repository.createSection(name);
    return switch (created) {
      Success(:final value) => Success(value.id),
      Error(:final failure) => switch (failure.cause) {
        CatalogSectionConflict(:final sectionId) => Success(sectionId),
        _ => Error(failure),
      },
    };
  }

  /// Elimina el producto [id]. El core lo saca de los combos y elimina el
  /// combo que queda con menos de dos.
  Future<Result<void>> deleteProduct(String id) =>
      _write(() => _repository.deleteProduct(id));

  /// Crea el combo ([id] `null`) o lo reemplaza.
  Future<Result<CatalogCombo>> saveCombo(
    CatalogComboDraft draft, {
    String? id,
  }) => _write(
    () => id == null
        ? _repository.createCombo(draft)
        : _repository.updateCombo(id, draft),
  );

  /// Elimina el combo [id].
  Future<Result<void>> deleteCombo(String id) =>
      _write(() => _repository.deleteCombo(id));

  /// Importa [rows] y recarga el catalogo. Con `IMPORTACION_INVALIDA` no se
  /// importa nada (ver `CatalogRepository.importProducts`).
  Future<Result<CatalogImportResult>> importProducts(
    List<CatalogImportRow> rows,
    CatalogImportMode mode,
  ) => _write(() => _repository.importProducts(rows, mode));

  /// Avisa al core lo que se uso en una factura recien emitida. Nunca falla
  /// hacia afuera: los usos solo ordenan sugerencias, asi que un error se
  /// ignora y la emision sigue como si nada.
  Future<void> recordUsage(CatalogUsage usage) async {
    if (usage.isEmpty) return;
    final result = await _repository.recordUsage(usage);
    if (result is Success<void> && ref.mounted) await _refresh();
  }

  Future<Result<T>> _write<T>(Future<Result<T>> Function() operation) async {
    final result = await operation();
    if (result is Success<T> && ref.mounted) await _refresh();
    return result;
  }

  /// Trae el catalogo sin pasar por «cargando». Si falla, lo descarta: lo
  /// que hay en memoria ya no es lo del core.
  Future<void> _refresh() async {
    final result = await _repository.catalog();
    if (!ref.mounted) return;
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
      case Error():
        ref.invalidateSelf();
    }
  }
}

/// El indice de busqueda del catalogo cargado, o `null` mientras no hay
/// catalogo. Se arma una vez por catalogo.
@riverpod
CatalogIndex? catalogIndex(Ref ref) {
  final catalog = ref.watch(catalogProvider).value;
  return catalog == null ? null : CatalogIndex(catalog);
}
