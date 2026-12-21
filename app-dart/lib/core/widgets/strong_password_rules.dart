/// Reglas de la clave nueva: alta, "Olvidé mi contraseña" y cambio de clave.
///
/// Son las de `PasswordPolicy` del backend y las de `pasos.tsx` del diseño
/// v3. El largo (8 a 16) lo impone `PKG_LOGIN_SENIAT`.
///
/// Los especiales son solo `_ * - +`, los del portal fiscal (QA, 2026-12-14).
/// Backend acepta desde `b0b7beae` (2026-11-19) cualquier simbolo ASCII, pero
/// el portal no, y una clave hecha en la app tiene que servir tambien ahi. Ser
/// mas estricta que el servidor no rompe nada: el login no valida reglas, asi
/// que una clave vieja con otro simbolo sigue entrando. [charset] cubre lo
/// que el portal rechaza: otro simbolo, una letra con acento o una `ñ`.
enum StrongPasswordRule {
  /// Entre 8 y 16 caracteres.
  length('Entre 8 y 16 caracteres'),

  /// Al menos una mayuscula y una minuscula. Dice «al menos» y «letra»
  /// porque «Una mayúscula y una minúscula» se leia ambiguo (QA,
  /// STAPPCONTR-3).
  mixedCase('Al menos una letra mayúscula y una minúscula'),

  /// Al menos un digito. Dice «al menos» porque «Un número» se leia como
  /// uno solo (QA, STAPPCONTR-3); se admiten varios.
  digit('Al menos un número'),

  /// Al menos uno de los especiales del portal; se admiten varios.
  special('Al menos un carácter especial (_ * - +)'),

  /// Nada fuera de letras sin acento, digitos y `_ * - +`. Es el texto de
  /// `password_invalid_chars` del backend. Sin esta fila, una clave con `@`
  /// tendria las otras tildadas y el boton apagado sin decir por que.
  charset('Solo letras sin acento, números y _ * - +');

  const StrongPasswordRule(this.label);

  /// Texto que se muestra al usuario.
  final String label;

  /// `true` si [password] cumple esta regla.
  bool isSatisfiedBy(String password) => switch (this) {
    StrongPasswordRule.length => password.length >= 8 && password.length <= 16,
    StrongPasswordRule.mixedCase =>
      password.contains(RegExp('[a-z]')) && password.contains(RegExp('[A-Z]')),
    StrongPasswordRule.digit => password.contains(RegExp('[0-9]')),
    StrongPasswordRule.special => password.contains(RegExp(r'[_*+\-]')),
    StrongPasswordRule.charset =>
      password.isNotEmpty && RegExp(r'^[A-Za-z0-9_*+\-]+$').hasMatch(password),
  };

  /// `true` si [password] cumple **todas** las reglas.
  static bool allSatisfiedBy(String password) =>
      values.every((rule) => rule.isSatisfiedBy(password));
}
