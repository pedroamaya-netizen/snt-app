// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoicing_http_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente HTTP del facturador.
///
/// Desde el 18-nov el core-facturador esta detras del api-gateway de
/// core-backend (`/api/invoicing/**`): la facturacion usa el MISMO cliente
/// autenticado del resto de la app (base `API_BASE_URL` y token de la
/// sesion). El RIF del emisor sale del token, no de la ruta ni del cuerpo.
///
/// Solo en desarrollo se puede apuntar la facturacion a otro servidor (por
/// ejemplo el mock local del prototipo web) con `INVOICING_API_BASE_URL`: ese
/// cliente lleva los mismos interceptors de sesion, y la llave `X-API-Key` del
/// mock solo si hay `INVOICING_API_KEY`. Lo comparten los repositorios del
/// certificado, de documentos, libros y contingencia.

@ProviderFor(invoicingDio)
final invoicingDioProvider = InvoicingDioProvider._();

/// Cliente HTTP del facturador.
///
/// Desde el 18-nov el core-facturador esta detras del api-gateway de
/// core-backend (`/api/invoicing/**`): la facturacion usa el MISMO cliente
/// autenticado del resto de la app (base `API_BASE_URL` y token de la
/// sesion). El RIF del emisor sale del token, no de la ruta ni del cuerpo.
///
/// Solo en desarrollo se puede apuntar la facturacion a otro servidor (por
/// ejemplo el mock local del prototipo web) con `INVOICING_API_BASE_URL`: ese
/// cliente lleva los mismos interceptors de sesion, y la llave `X-API-Key` del
/// mock solo si hay `INVOICING_API_KEY`. Lo comparten los repositorios del
/// certificado, de documentos, libros y contingencia.

final class InvoicingDioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  /// Cliente HTTP del facturador.
  ///
  /// Desde el 18-nov el core-facturador esta detras del api-gateway de
  /// core-backend (`/api/invoicing/**`): la facturacion usa el MISMO cliente
  /// autenticado del resto de la app (base `API_BASE_URL` y token de la
  /// sesion). El RIF del emisor sale del token, no de la ruta ni del cuerpo.
  ///
  /// Solo en desarrollo se puede apuntar la facturacion a otro servidor (por
  /// ejemplo el mock local del prototipo web) con `INVOICING_API_BASE_URL`: ese
  /// cliente lleva los mismos interceptors de sesion, y la llave `X-API-Key` del
  /// mock solo si hay `INVOICING_API_KEY`. Lo comparten los repositorios del
  /// certificado, de documentos, libros y contingencia.
  InvoicingDioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicingDioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingDioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return invoicingDio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$invoicingDioHash() => r'b826c2d2fada7b0a26ffd0e098826a5c465b3534';

/// Repositorio de los documentos fiscales y del modulo de facturacion.

@ProviderFor(fiscalDocumentsRepository)
final fiscalDocumentsRepositoryProvider = FiscalDocumentsRepositoryProvider._();

/// Repositorio de los documentos fiscales y del modulo de facturacion.

final class FiscalDocumentsRepositoryProvider
    extends
        $FunctionalProvider<
          FiscalDocumentsRepository,
          FiscalDocumentsRepository,
          FiscalDocumentsRepository
        >
    with $Provider<FiscalDocumentsRepository> {
  /// Repositorio de los documentos fiscales y del modulo de facturacion.
  FiscalDocumentsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fiscalDocumentsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fiscalDocumentsRepositoryHash();

  @$internal
  @override
  $ProviderElement<FiscalDocumentsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FiscalDocumentsRepository create(Ref ref) {
    return fiscalDocumentsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FiscalDocumentsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FiscalDocumentsRepository>(value),
    );
  }
}

String _$fiscalDocumentsRepositoryHash() =>
    r'b22afcdd190db74f464a3618764159712d56fe6a';

/// Repositorio de Mi catalogo.

@ProviderFor(catalogRepository)
final catalogRepositoryProvider = CatalogRepositoryProvider._();

/// Repositorio de Mi catalogo.

final class CatalogRepositoryProvider
    extends
        $FunctionalProvider<
          CatalogRepository,
          CatalogRepository,
          CatalogRepository
        >
    with $Provider<CatalogRepository> {
  /// Repositorio de Mi catalogo.
  CatalogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'catalogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogRepositoryHash();

  @$internal
  @override
  $ProviderElement<CatalogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CatalogRepository create(Ref ref) {
    return catalogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CatalogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CatalogRepository>(value),
    );
  }
}

String _$catalogRepositoryHash() => r'a2c2a1828f677ff872b32ccfee2dc951a8b13be2';
