/// Regla comun de los ingresos de la app (login, acceso empresarial y el de
/// quien opera una empresa): desde el diseno del 12/11 **ningun ingreso usa
/// el RIF**, siempre usuario y clave.
///
/// Desde `feat/username-instead-of-rif` (backend, 2026-11-12) `signin` solo
/// acepta el usuario: un RIF entra unicamente si es literalmente el usuario de
/// una cuenta vieja. Algunos flujos —recuperar los datos, reactivar— todavia
/// devuelven el RIF al terminar. Esos valores no se escriben en el campo del
/// usuario: la persona escribe el suyo.
///
/// Letra y ocho digitos **no** es un RIF: es como se llaman millones de
/// cuentas del padron (`v27056028`, la cedula sin digito verificador), igual
/// que lo entiende el backend. Esos si se escriben.
abstract final class LoginUsername {
  /// Un RIF (letra y nueve digitos, con o sin guiones: `V123456789`,
  /// `V-12345678-9`, `J-00000001-1`) o una cedula sola (`12345678`).
  static final _document = RegExp(
    r'^([VEJGP]-?\d{8}-?\d|\d{6,9})$',
    caseSensitive: false,
  );

  /// [value] sin espacios en los extremos si sirve para escribirlo en el campo
  /// del usuario; `null` si viene vacio o es un RIF o una cedula.
  static String? prefillable(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || _document.hasMatch(trimmed)) return null;
    return trimmed;
  }

  /// Usuario a medias para el ingreso vinculado: los dos primeros caracteres,
  /// cinco asteriscos y el ultimo (`UM` del prototipo de Vercel, 26/11). Con
  /// menos de 4 caracteres no se revela nada de el.
  static String mask(String username) {
    final u = username.trim();
    if (u.length < 4) return '*****';
    return '${u.substring(0, 2)}*****${u.substring(u.length - 1)}';
  }
}
