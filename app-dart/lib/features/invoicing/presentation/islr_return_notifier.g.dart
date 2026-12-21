// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'islr_return_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Las declaraciones de renta (ISLR) que el core ofrece. `null` si todavia no
/// publica el servicio.

@ProviderFor(islrReturnOptions)
final islrReturnOptionsProvider = IslrReturnOptionsProvider._();

/// Las declaraciones de renta (ISLR) que el core ofrece. `null` si todavia no
/// publica el servicio.

final class IslrReturnOptionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<IslrReturnOption>?>,
          List<IslrReturnOption>?,
          FutureOr<List<IslrReturnOption>?>
        >
    with
        $FutureModifier<List<IslrReturnOption>?>,
        $FutureProvider<List<IslrReturnOption>?> {
  /// Las declaraciones de renta (ISLR) que el core ofrece. `null` si todavia no
  /// publica el servicio.
  IslrReturnOptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'islrReturnOptionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$islrReturnOptionsHash();

  @$internal
  @override
  $FutureProviderElement<List<IslrReturnOption>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<IslrReturnOption>?> create(Ref ref) {
    return islrReturnOptions(ref);
  }
}

String _$islrReturnOptionsHash() => r'54465813fe277ac2a95a2c120effab19c6cd66dd';

/// Si el core ofrece la declaracion de renta: responde y hay algo que
/// declarar. Un fallo cuenta como que no: es solo para mostrar u ocultar el
/// acceso.

@ProviderFor(islrReturnAvailable)
final islrReturnAvailableProvider = IslrReturnAvailableProvider._();

/// Si el core ofrece la declaracion de renta: responde y hay algo que
/// declarar. Un fallo cuenta como que no: es solo para mostrar u ocultar el
/// acceso.

final class IslrReturnAvailableProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Si el core ofrece la declaracion de renta: responde y hay algo que
  /// declarar. Un fallo cuenta como que no: es solo para mostrar u ocultar el
  /// acceso.
  IslrReturnAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'islrReturnAvailableProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$islrReturnAvailableHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return islrReturnAvailable(ref);
  }
}

String _$islrReturnAvailableHash() =>
    r'e7a0a293fab0354101294d249bbc03e6c6a16e71';

/// El borrador de la declaracion de renta de un ejercicio y forma: al
/// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
/// y devuelve todo recalculado; [present] firma y presenta.

@ProviderFor(IslrReturnNotifier)
final islrReturnProvider = IslrReturnNotifierFamily._();

/// El borrador de la declaracion de renta de un ejercicio y forma: al
/// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
/// y devuelve todo recalculado; [present] firma y presenta.
final class IslrReturnNotifierProvider
    extends $AsyncNotifierProvider<IslrReturnNotifier, IslrReturnDraft> {
  /// El borrador de la declaracion de renta de un ejercicio y forma: al
  /// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
  /// y devuelve todo recalculado; [present] firma y presenta.
  IslrReturnNotifierProvider._({
    required IslrReturnNotifierFamily super.from,
    required (int, IslrReturnForm) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'islrReturnProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$islrReturnNotifierHash();

  @override
  String toString() {
    return r'islrReturnProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  IslrReturnNotifier create() => IslrReturnNotifier();

  @override
  bool operator ==(Object other) {
    return other is IslrReturnNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$islrReturnNotifierHash() =>
    r'bd9047226d25c6bad5a4d0846a627d3c37af7087';

/// El borrador de la declaracion de renta de un ejercicio y forma: al
/// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
/// y devuelve todo recalculado; [present] firma y presenta.

final class IslrReturnNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          IslrReturnNotifier,
          AsyncValue<IslrReturnDraft>,
          IslrReturnDraft,
          FutureOr<IslrReturnDraft>,
          (int, IslrReturnForm)
        > {
  IslrReturnNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'islrReturnProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El borrador de la declaracion de renta de un ejercicio y forma: al
  /// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
  /// y devuelve todo recalculado; [present] firma y presenta.

  IslrReturnNotifierProvider call(int year, IslrReturnForm form) =>
      IslrReturnNotifierProvider._(argument: (year, form), from: this);

  @override
  String toString() => r'islrReturnProvider';
}

/// El borrador de la declaracion de renta de un ejercicio y forma: al
/// abrirse inicia (o retoma) en el core; [save] manda las casillas escritas
/// y devuelve todo recalculado; [present] firma y presenta.

abstract class _$IslrReturnNotifier extends $AsyncNotifier<IslrReturnDraft> {
  late final _$args = ref.$arg as (int, IslrReturnForm);
  int get year => _$args.$1;
  IslrReturnForm get form => _$args.$2;

  FutureOr<IslrReturnDraft> build(int year, IslrReturnForm form);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<IslrReturnDraft>, IslrReturnDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<IslrReturnDraft>, IslrReturnDraft>,
              AsyncValue<IslrReturnDraft>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
