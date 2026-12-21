import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

part 'active_profile_notifier.g.dart';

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
@Riverpod(keepAlive: true)
class ActiveProfileNotifier extends _$ActiveProfileNotifier {
  /// Perfil que corresponde a la identidad de la sesion.
  @override
  ActiveProfile build() => _profileFor(ref.watch(sessionTaxpayerProvider));

  static ActiveProfile _profileFor(TaxpayerIdentity? identity) =>
      switch (identity) {
        TaxpayerIdentity(isLegalEntity: true, :final displayRif) =>
          CompanyProfileSelection(displayRif),
        _ => const PersonalProfile(),
      };

  /// Fuerza un perfil sin pasar por la identidad. **Solo para tests.**
  ///
  /// En la app el perfil sale de la identidad de sesion y se cambia con
  /// `profileSwitchProvider`. Los tests de pantallas lo usan para montar una
  /// vista de empresa sin armar una sesion entera.
  @visibleForTesting
  // El nombre lleva `debug` para que se lea como lo que es en el sitio de uso.
  // ignore: avoid_setters_without_getters, el getter es `state`.
  set debugProfile(ActiveProfile profile) => state = profile;
}
