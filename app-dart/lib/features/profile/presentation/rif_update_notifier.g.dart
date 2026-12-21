// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rif_update_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El asistente "Actualizar RIF": que se pide y el envio.
///
/// Es `autoDispose`: al cerrarse el asistente se descarta, asi el proximo
/// arranca limpio.
///
/// El envio usa la misma escritura del domicilio que el onboarding. Audita y
/// renueva el certificado, asi que reintentar escribe solo si no quedo
/// guardado.

@ProviderFor(RifUpdateNotifier)
final rifUpdateProvider = RifUpdateNotifierProvider._();

/// El asistente "Actualizar RIF": que se pide y el envio.
///
/// Es `autoDispose`: al cerrarse el asistente se descarta, asi el proximo
/// arranca limpio.
///
/// El envio usa la misma escritura del domicilio que el onboarding. Audita y
/// renueva el certificado, asi que reintentar escribe solo si no quedo
/// guardado.
final class RifUpdateNotifierProvider
    extends $NotifierProvider<RifUpdateNotifier, RifUpdate> {
  /// El asistente "Actualizar RIF": que se pide y el envio.
  ///
  /// Es `autoDispose`: al cerrarse el asistente se descarta, asi el proximo
  /// arranca limpio.
  ///
  /// El envio usa la misma escritura del domicilio que el onboarding. Audita y
  /// renueva el certificado, asi que reintentar escribe solo si no quedo
  /// guardado.
  RifUpdateNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rifUpdateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rifUpdateNotifierHash();

  @$internal
  @override
  RifUpdateNotifier create() => RifUpdateNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RifUpdate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RifUpdate>(value),
    );
  }
}

String _$rifUpdateNotifierHash() => r'ed5602789d4415aea952e3de443ac3c4c8c7fd72';

/// El asistente "Actualizar RIF": que se pide y el envio.
///
/// Es `autoDispose`: al cerrarse el asistente se descarta, asi el proximo
/// arranca limpio.
///
/// El envio usa la misma escritura del domicilio que el onboarding. Audita y
/// renueva el certificado, asi que reintentar escribe solo si no quedo
/// guardado.

abstract class _$RifUpdateNotifier extends $Notifier<RifUpdate> {
  RifUpdate build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<RifUpdate, RifUpdate>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RifUpdate, RifUpdate>,
              RifUpdate,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
