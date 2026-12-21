// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'other_addresses_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Otras direcciones de quien inicio sesion (B-30), para Domicilios.
///
/// Observa la identidad: con la sesion de una empresa son las de la
/// empresa, y al cambiar de perfil son otras.
///
/// Las escrituras devuelven la [OtherAddressReply] tal cual para que la
/// pantalla decida que decir, y recargan la lista cuando pudo cambiar: al
/// guardar, cuando la direccion ya no existia y cuando la respuesta no se
/// entendio (pudo haberse escrito). Ante un rechazo o un fallo de red no:
/// la lista sigue siendo la misma y recargarla podria cambiarla por un error.

@ProviderFor(OtherAddressesNotifier)
final otherAddressesProvider = OtherAddressesNotifierProvider._();

/// Otras direcciones de quien inicio sesion (B-30), para Domicilios.
///
/// Observa la identidad: con la sesion de una empresa son las de la
/// empresa, y al cambiar de perfil son otras.
///
/// Las escrituras devuelven la [OtherAddressReply] tal cual para que la
/// pantalla decida que decir, y recargan la lista cuando pudo cambiar: al
/// guardar, cuando la direccion ya no existia y cuando la respuesta no se
/// entendio (pudo haberse escrito). Ante un rechazo o un fallo de red no:
/// la lista sigue siendo la misma y recargarla podria cambiarla por un error.
final class OtherAddressesNotifierProvider
    extends $AsyncNotifierProvider<OtherAddressesNotifier, List<OtherAddress>> {
  /// Otras direcciones de quien inicio sesion (B-30), para Domicilios.
  ///
  /// Observa la identidad: con la sesion de una empresa son las de la
  /// empresa, y al cambiar de perfil son otras.
  ///
  /// Las escrituras devuelven la [OtherAddressReply] tal cual para que la
  /// pantalla decida que decir, y recargan la lista cuando pudo cambiar: al
  /// guardar, cuando la direccion ya no existia y cuando la respuesta no se
  /// entendio (pudo haberse escrito). Ante un rechazo o un fallo de red no:
  /// la lista sigue siendo la misma y recargarla podria cambiarla por un error.
  OtherAddressesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'otherAddressesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$otherAddressesNotifierHash();

  @$internal
  @override
  OtherAddressesNotifier create() => OtherAddressesNotifier();
}

String _$otherAddressesNotifierHash() =>
    r'cb091f52bc425f2ad239cd9f434d741b150912df';

/// Otras direcciones de quien inicio sesion (B-30), para Domicilios.
///
/// Observa la identidad: con la sesion de una empresa son las de la
/// empresa, y al cambiar de perfil son otras.
///
/// Las escrituras devuelven la [OtherAddressReply] tal cual para que la
/// pantalla decida que decir, y recargan la lista cuando pudo cambiar: al
/// guardar, cuando la direccion ya no existia y cuando la respuesta no se
/// entendio (pudo haberse escrito). Ante un rechazo o un fallo de red no:
/// la lista sigue siendo la misma y recargarla podria cambiarla por un error.

abstract class _$OtherAddressesNotifier
    extends $AsyncNotifier<List<OtherAddress>> {
  FutureOr<List<OtherAddress>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<OtherAddress>>, List<OtherAddress>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<OtherAddress>>, List<OtherAddress>>,
              AsyncValue<List<OtherAddress>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
