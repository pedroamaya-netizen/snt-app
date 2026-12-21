// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_profile_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Con que perfil esta operando el usuario.
///
/// **El perfil es la identidad de la sesion.** Una persona natural opera en
/// [PersonalProfile]; una cuenta juridica —propia, o la empresa a la que se
/// cambio con `signin-switch`— opera en su empresa. Sin identidad conocida,
/// personal.
///
/// **No se elige: se deriva.** Cambiar de perfil es cambiar la identidad, y
/// eso lo hace `profileSwitchProvider` pidiendo un token nuevo. Cuando
/// `sessionTaxpayerProvider` cambia, este provider se recalcula solo. Por la
/// misma razon el logout lo devuelve a personal: la identidad pasa a `null`.
///
/// **Vive en `core/` y no en la feature del Inicio.** Lo leen la Cartelera, los
/// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
/// 6 de CLAUDE.md prohibe que una feature importe a otra.
///
/// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion.

@ProviderFor(ActiveProfileNotifier)
final activeProfileProvider = ActiveProfileNotifierProvider._();

/// Con que perfil esta operando el usuario.
///
/// **El perfil es la identidad de la sesion.** Una persona natural opera en
/// [PersonalProfile]; una cuenta juridica —propia, o la empresa a la que se
/// cambio con `signin-switch`— opera en su empresa. Sin identidad conocida,
/// personal.
///
/// **No se elige: se deriva.** Cambiar de perfil es cambiar la identidad, y
/// eso lo hace `profileSwitchProvider` pidiendo un token nuevo. Cuando
/// `sessionTaxpayerProvider` cambia, este provider se recalcula solo. Por la
/// misma razon el logout lo devuelve a personal: la identidad pasa a `null`.
///
/// **Vive en `core/` y no en la feature del Inicio.** Lo leen la Cartelera, los
/// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
/// 6 de CLAUDE.md prohibe que una feature importe a otra.
///
/// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion.
final class ActiveProfileNotifierProvider
    extends $NotifierProvider<ActiveProfileNotifier, ActiveProfile> {
  /// Con que perfil esta operando el usuario.
  ///
  /// **El perfil es la identidad de la sesion.** Una persona natural opera en
  /// [PersonalProfile]; una cuenta juridica —propia, o la empresa a la que se
  /// cambio con `signin-switch`— opera en su empresa. Sin identidad conocida,
  /// personal.
  ///
  /// **No se elige: se deriva.** Cambiar de perfil es cambiar la identidad, y
  /// eso lo hace `profileSwitchProvider` pidiendo un token nuevo. Cuando
  /// `sessionTaxpayerProvider` cambia, este provider se recalcula solo. Por la
  /// misma razon el logout lo devuelve a personal: la identidad pasa a `null`.
  ///
  /// **Vive en `core/` y no en la feature del Inicio.** Lo leen la Cartelera, los
  /// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
  /// 6 de CLAUDE.md prohibe que una feature importe a otra.
  ///
  /// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion.
  ActiveProfileNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeProfileNotifierHash();

  @$internal
  @override
  ActiveProfileNotifier create() => ActiveProfileNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActiveProfile value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActiveProfile>(value),
    );
  }
}

String _$activeProfileNotifierHash() =>
    r'a5ffb32cb2676a6373db124e5b00c3dfbdf47f5b';

/// Con que perfil esta operando el usuario.
///
/// **El perfil es la identidad de la sesion.** Una persona natural opera en
/// [PersonalProfile]; una cuenta juridica —propia, o la empresa a la que se
/// cambio con `signin-switch`— opera en su empresa. Sin identidad conocida,
/// personal.
///
/// **No se elige: se deriva.** Cambiar de perfil es cambiar la identidad, y
/// eso lo hace `profileSwitchProvider` pidiendo un token nuevo. Cuando
/// `sessionTaxpayerProvider` cambia, este provider se recalcula solo. Por la
/// misma razon el logout lo devuelve a personal: la identidad pasa a `null`.
///
/// **Vive en `core/` y no en la feature del Inicio.** Lo leen la Cartelera, los
/// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
/// 6 de CLAUDE.md prohibe que una feature importe a otra.
///
/// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion.

abstract class _$ActiveProfileNotifier extends $Notifier<ActiveProfile> {
  ActiveProfile build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ActiveProfile, ActiveProfile>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ActiveProfile, ActiveProfile>,
              ActiveProfile,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
