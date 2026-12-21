import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';

part 'home_entry.g.dart';

/// Texto de «Preparando su inicio» para [identity].
String homeEntryText(TaxpayerIdentity? identity) => switch (identity) {
  null => 'Preparando tu inicio',
  TaxpayerIdentity(isLegalEntity: true) => 'Preparando el inicio de la empresa',
  TaxpayerIdentity(:final displayName) => switch (TaxpayerFormat.givenName(
    displayName,
  )) {
    final name? => 'Preparando tu inicio, $name',
    null => 'Preparando tu inicio',
  },
};

/// `true` mientras se ve la pantalla de paso al entrar al Inicio.
///
/// La anuncia el router al llegar al Inicio desde el login o el alta; la
/// borra `HomeEntryOverlay` al terminar. Guarda solo que se ve y no el texto:
/// al llegar desde el login, `/me` todavia no respondio, y el nombre se arma
/// cuando llega la identidad (ver [homeEntryText]).
@Riverpod(keepAlive: true)
class HomeEntry extends _$HomeEntry {
  @override
  bool build() => false;

  /// Muestra la pantalla de paso. Si hay un cambio de perfil en curso, no:
  /// ese ya tiene la suya y verian dos seguidas.
  void announce() {
    if (ref.read(profileSwitchProvider) is ProfileSwitchInProgress) return;
    state = true;
  }

  /// La pantalla de paso termino.
  void done() => state = false;
}
