// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'books_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de los libros de compra y venta.

@ProviderFor(booksRepository)
final booksRepositoryProvider = BooksRepositoryProvider._();

/// Repositorio de los libros de compra y venta.

final class BooksRepositoryProvider
    extends
        $FunctionalProvider<BooksRepository, BooksRepository, BooksRepository>
    with $Provider<BooksRepository> {
  /// Repositorio de los libros de compra y venta.
  BooksRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'booksRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$booksRepositoryHash();

  @$internal
  @override
  $ProviderElement<BooksRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BooksRepository create(Ref ref) {
    return booksRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BooksRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BooksRepository>(value),
    );
  }
}

String _$booksRepositoryHash() => r'48bcb465afb82bd08f2124a17b599cde10f9af37';

/// Los libros de compra y venta del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**, igual que el inicio de
/// la facturacion: un cambio de identidad no pasa por `unauthenticated`.
/// El mes por defecto es el mas reciente de `/periodos`; cambiarlo con
/// [selectPeriod] vuelve a pedir los dos libros y el resumen.
///
/// El RIF y el titular salen de la cuenta activa de la facturacion
/// ([requireInvoicingAccount]), la misma del inicio y del detalle.

@ProviderFor(BooksNotifier)
final booksProvider = BooksNotifierProvider._();

/// Los libros de compra y venta del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**, igual que el inicio de
/// la facturacion: un cambio de identidad no pasa por `unauthenticated`.
/// El mes por defecto es el mas reciente de `/periodos`; cambiarlo con
/// [selectPeriod] vuelve a pedir los dos libros y el resumen.
///
/// El RIF y el titular salen de la cuenta activa de la facturacion
/// ([requireInvoicingAccount]), la misma del inicio y del detalle.
final class BooksNotifierProvider
    extends $AsyncNotifierProvider<BooksNotifier, BooksData> {
  /// Los libros de compra y venta del perfil activo.
  ///
  /// **Observa el perfil y la identidad de la sesion**, igual que el inicio de
  /// la facturacion: un cambio de identidad no pasa por `unauthenticated`.
  /// El mes por defecto es el mas reciente de `/periodos`; cambiarlo con
  /// [selectPeriod] vuelve a pedir los dos libros y el resumen.
  ///
  /// El RIF y el titular salen de la cuenta activa de la facturacion
  /// ([requireInvoicingAccount]), la misma del inicio y del detalle.
  BooksNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'booksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$booksNotifierHash();

  @$internal
  @override
  BooksNotifier create() => BooksNotifier();
}

String _$booksNotifierHash() => r'6da305126861409312131abb3ee3c6002b779f1c';

/// Los libros de compra y venta del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**, igual que el inicio de
/// la facturacion: un cambio de identidad no pasa por `unauthenticated`.
/// El mes por defecto es el mas reciente de `/periodos`; cambiarlo con
/// [selectPeriod] vuelve a pedir los dos libros y el resumen.
///
/// El RIF y el titular salen de la cuenta activa de la facturacion
/// ([requireInvoicingAccount]), la misma del inicio y del detalle.

abstract class _$BooksNotifier extends $AsyncNotifier<BooksData> {
  FutureOr<BooksData> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<BooksData>, BooksData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BooksData>, BooksData>,
              AsyncValue<BooksData>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
