// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(CatalogNotifier)
final catalogProvider = CatalogNotifierProvider._();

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
final class CatalogNotifierProvider
    extends $AsyncNotifierProvider<CatalogNotifier, Catalog> {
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
  CatalogNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'catalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogNotifierHash();

  @$internal
  @override
  CatalogNotifier create() => CatalogNotifier();
}

String _$catalogNotifierHash() => r'e3a3f357e3349f552065e0feaef189beac27e6a1';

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

abstract class _$CatalogNotifier extends $AsyncNotifier<Catalog> {
  FutureOr<Catalog> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Catalog>, Catalog>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Catalog>, Catalog>,
              AsyncValue<Catalog>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// El indice de busqueda del catalogo cargado, o `null` mientras no hay
/// catalogo. Se arma una vez por catalogo.

@ProviderFor(catalogIndex)
final catalogIndexProvider = CatalogIndexProvider._();

/// El indice de busqueda del catalogo cargado, o `null` mientras no hay
/// catalogo. Se arma una vez por catalogo.

final class CatalogIndexProvider
    extends $FunctionalProvider<CatalogIndex?, CatalogIndex?, CatalogIndex?>
    with $Provider<CatalogIndex?> {
  /// El indice de busqueda del catalogo cargado, o `null` mientras no hay
  /// catalogo. Se arma una vez por catalogo.
  CatalogIndexProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'catalogIndexProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogIndexHash();

  @$internal
  @override
  $ProviderElement<CatalogIndex?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CatalogIndex? create(Ref ref) {
    return catalogIndex(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CatalogIndex? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CatalogIndex?>(value),
    );
  }
}

String _$catalogIndexHash() => r'469c148953646026dfb76faed70418bf367f5356';
