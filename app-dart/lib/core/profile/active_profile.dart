import 'package:freezed_annotation/freezed_annotation.dart';

/// Con que identidad esta operando el usuario en el Inicio.
///
/// Es una `sealed class` de Dart puro, sin freezed: son dos variantes y una
/// sola tiene un campo. Lo que aporta `sealed` es que el `switch` de la vista
/// sea exhaustivo, y si manana aparece un tercer tipo de perfil —un despacho
/// contable operando por un tercero, por ejemplo— el compilador va a señalar
/// todos los lugares que hay que completar.
///
/// El perfil activo **no** es lo mismo que la sesion: la sesion dice quien
/// inicio sesion, esto dice en nombre de quien esta actuando. Un mismo usuario
/// alterna entre su perfil personal y sus empresas sin volver a autenticarse.
sealed class ActiveProfile {
  /// Constructor base.
  const ActiveProfile();
}

/// El usuario opera como persona natural.
@immutable
final class PersonalProfile extends ActiveProfile {
  /// Crea el perfil personal.
  const PersonalProfile();

  @override
  bool operator ==(Object other) => other is PersonalProfile;

  @override
  int get hashCode => (PersonalProfile).hashCode;

  @override
  String toString() => 'PersonalProfile()';
}

/// El usuario opera en nombre de una de sus empresas.
@immutable
final class CompanyProfileSelection extends ActiveProfile {
  /// Crea la seleccion para la empresa con este [rif].
  const CompanyProfileSelection(this.rif);

  /// RIF de la empresa elegida. Es la clave con la que se pide su dashboard.
  final String rif;

  @override
  bool operator ==(Object other) =>
      other is CompanyProfileSelection && other.rif == rif;

  @override
  int get hashCode => rif.hashCode;

  @override
  String toString() => 'CompanyProfileSelection($rif)';
}
