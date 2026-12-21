import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/format/person_initials.dart';

part 'user_profile.freezed.dart';

/// La identidad digital de la cuenta que inicio sesion.
///
/// Es **siempre la cuenta que entro**: la persona, o la empresa cuando la
/// cuenta es de una empresa. Operar en nombre de una empresa vinculada no
/// cambia quien sos, asi que esta entity no depende del perfil activo.
///
/// Los campos nullable son los que el backend todavia no expone. Algunos se
/// rellenan con la demo en `dev`; [linkedCompanies] nunca se simula.
@freezed
abstract class UserProfile with _$UserProfile {
  /// Crea el perfil.
  const factory UserProfile({
    /// Nombre completo.
    required String fullName,

    /// RIF personal.
    required String taxId,

    /// Correo verificado.
    required String email,

    /// Telefono verificado.
    required String phone,

    /// Domicilio fiscal, ya formateado.
    required String address,

    /// Nombre(s) de la persona; en una empresa, la razon social. `null` si el
    /// padron no lo trae.
    String? givenNames,

    /// Apellido(s) de la persona. `null` en una empresa o si el padron no
    /// lo trae.
    String? surnames,

    /// Cierre fiscal, `31/Diciembre`. `null` si el padron no lo trae.
    String? fiscalYearEnd,

    /// Estado del certificado electronico ("Vigente · vence 10/01/2027").
    /// `null` si no se sabe.
    String? certificate,

    /// Cuantas empresas tiene vinculadas. `null` si no se sabe.
    int? linkedCompanies,
  }) = _UserProfile;

  const UserProfile._();

  /// Iniciales para el avatar: primer nombre y primer apellido, con la
  /// misma regla que el resto de la app ([personInitials]). Con
  /// [givenNames] y [surnames] del padron no hay que adivinar donde
  /// empiezan los apellidos.
  String get initials => personInitials(
    fullName,
    givenNames: givenNames,
    surnames: surnames,
  );
}
