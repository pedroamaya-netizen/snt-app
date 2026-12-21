import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';

/// Usuario autenticado, en terminos del negocio.
///
/// Es una **entity**, no un DTO: refleja lo que la app necesita, no el JSON del
/// backend. Por eso no tiene `fromJson` ni `toJson`. La conversion desde
/// `MeResponseDto` vive en la capa `data` (ver `MeResponseDtoMapper`).
///
/// **Escrita a mano y no con freezed**, por la misma razon que
/// `PersonalDashboard`: `freezed` 3.2.5 genera codigo que no compila cuando una
/// clase tiene un campo de coleccion, y [roles] lo es. El analyzer no lo marca;
/// el error aparece al correr los tests. Ver la seccion de trampas de
/// CLAUDE.md.
///
/// **La identidad del contribuyente viaja en [taxpayer].** `GET /api/auth/me`
/// devuelve ademas RIF, nombre, personalidad y tipo de contribuyente; la app
/// los agrupa en un `TaxpayerIdentity` de `core`, que es lo que publica como
/// estado de sesion.
@immutable
class User {
  /// Crea un usuario.
  const User({
    required this.id,
    required this.username,
    required this.roles,
    this.taxpayer,
    this.links = SessionLinks.none,
    this.hasCompletedOnboarding = true,
    this.idNumber,
  });

  /// Identificador asignado por el backend (`userId` del token).
  final int id;

  /// Nombre de usuario del portal SENIAT, por ejemplo `v1111111111`.
  ///
  /// Es el claim `sub` del JWT. **No es un correo.**
  final String username;

  /// Roles del usuario. Puede venir mas de uno.
  final List<UserRole> roles;

  /// Contribuyente de la cuenta, o `null` si `/api/auth/me` no trajo RIF.
  final TaxpayerIdentity? taxpayer;

  /// Empresas a las que puede cambiarse y origen del switch, si lo hay.
  final SessionLinks links;

  /// `false` si la cuenta todavia no hizo el flujo de activacion.
  ///
  /// Lo decide el backend: es `true` cuando el documento del contribuyente
  /// ya paso la verificacion facial de SAIME. En una sesion de empresa
  /// (`signin-switch`) es el estado de la empresa, no el de la persona.
  final bool hasCompletedOnboarding;

  /// Numero de cedula de la persona, solo digitos (`documentoIdentidad`), o
  /// `null` si `/api/auth/me` no lo trajo o lo trajo enmascarado (token
  /// opaco): entonces se usa la cedula del RIF.
  ///
  /// Es lo que el camino A de persona juridica compara con la cedula escrita
  /// en el panel de la empresa.
  final String? idNumber;

  /// Copia con otros [links]. Auth la usa para completar el origen con el
  /// snapshot guardado.
  User withLinks(SessionLinks links) => User(
    id: id,
    username: username,
    roles: roles,
    taxpayer: taxpayer,
    links: links,
    hasCompletedOnboarding: hasCompletedOnboarding,
    idNumber: idNumber,
  );

  /// `true` si el usuario tiene [role].
  bool hasRole(UserRole role) => roles.contains(role);

  // Igualdad por valor: `AuthState` la usa para decidir si repintar, y sin
  // esto dos lecturas consecutivas de `/api/auth/me` con el mismo usuario se
  // verian como estados distintos.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          other.id == id &&
          other.username == username &&
          other.taxpayer == taxpayer &&
          other.links == links &&
          other.hasCompletedOnboarding == hasCompletedOnboarding &&
          other.idNumber == idNumber &&
          _sameRoles(other.roles);

  bool _sameRoles(List<UserRole> other) {
    if (other.length != roles.length) return false;
    for (var i = 0; i < roles.length; i++) {
      if (other[i] != roles[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    username,
    taxpayer,
    links,
    hasCompletedOnboarding,
    idNumber,
    Object.hashAll(roles),
  );

  // Sin [idNumber]: es un dato personal y el estado se imprime en los logs.
  @override
  String toString() =>
      'User($id, $username, $roles, $taxpayer, $links, '
      'onboarding: $hasCompletedOnboarding)';
}
