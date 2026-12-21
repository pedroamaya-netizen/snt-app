/// Formato de textos de las relaciones con empresas.
library;

/// Cedula `V-13854622` a partir del RIF de una persona natural
/// (`V138546221`: letra, cedula y digito verificador).
///
/// Solo V y E: cualquier otra letra, o un RIF mal formado, da `null`.
String? personDocumentOfRif(String? rif) {
  if (rif == null) return null;
  final match = RegExp(r'^([VE])(\d{2,})\d$').firstMatch(rif.trim());
  if (match == null) return null;
  return '${match.group(1)}-${match.group(2)}';
}

/// RIF de persona natural con guiones y digito verificador
/// (`V-13854622` pasa a `V-13854622-1`), como lo pide
/// `juridica/06-invitar-persona`.
///
/// La cedula se completa a ocho digitos. El digito es el modulo 11 del
/// SENIAT: la letra vale 1 (V) o 2 (E), los pesos son 4, 3, 2, 7, 6, 5, 4,
/// 3, 2, y el digito es 11 menos el resto (0 si da 10 u 11). Fuera de V o E
/// y de 1 a 8 digitos da `null`.
String? personRifOf(String document) {
  final match = RegExp(r'^([VE])-?(\d{1,8})$').firstMatch(document.trim());
  if (match == null) return null;
  final letter = match.group(1)!;
  final number = match.group(2)!.padLeft(8, '0');
  const weights = [4, 3, 2, 7, 6, 5, 4, 3, 2];
  final digits = [
    if (letter == 'V') 1 else 2,
    ...number.split('').map(int.parse),
  ];
  var sum = 0;
  for (var i = 0; i < weights.length; i++) {
    sum += weights[i] * digits[i];
  }
  final check = 11 - sum % 11;
  return '$letter-$number-${check > 9 ? 0 : check}';
}

/// Primera letra en mayuscula y el resto en minuscula:
/// `AUTORIZADO USO INTERNET` pasa a `Autorizado uso internet`.
String sentenceCase(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1).toLowerCase();
}
