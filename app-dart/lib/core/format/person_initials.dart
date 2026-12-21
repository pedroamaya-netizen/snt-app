/// Palabras que no son un nombre ni un apellido por si solas: "María de los
/// Ángeles", "Pérez de la Cruz".
final _particles = RegExp(
  r'^(de|del|la|las|los|el|y|e)$',
  caseSensitive: false,
);

List<String> _words(String? text) => (text ?? '')
    .trim()
    .split(RegExp(r'\s+'))
    .where((word) => word.isNotEmpty && !_particles.hasMatch(word))
    .toList();

/// Iniciales de una persona: **primer nombre y primer apellido**.
///
/// Es la unica regla de la app para el avatar de una persona (el chip del
/// Inicio, el selector de perfiles, Perfil, las personas de una empresa).
/// Antes habia tres y cada pantalla mostraba otra cosa: "VG" (ultimo
/// apellido) en el Inicio y "VJ" (segundo nombre) en Perfil para la misma
/// persona.
///
/// Con [givenNames] y [surnames] —el `firstName` y el `lastName` del padron—
/// no hay que adivinar. Con solo [fullName] se asume el orden venezolano,
/// nombres y despues apellidos, con dos apellidos cuando hay cuatro o mas
/// palabras: de tres palabras sale "nombre apellido apellido", que es el caso
/// comun. Las particulas ("de", "la", "los"...) no cuentan.
///
/// Con un solo termino devuelve una sola letra: "MM" para "Mariana" seria
/// inventarle un apellido.
String personInitials(
  String fullName, {
  String? givenNames,
  String? surnames,
}) {
  final given = _words(givenNames);
  final family = _words(surnames);
  if (given.isNotEmpty && family.isNotEmpty) {
    return (given.first[0] + family.first[0]).toUpperCase();
  }

  final words = _words(fullName);
  if (words.isEmpty) return '';
  if (words.length == 1) return words.first[0].toUpperCase();
  final surname = words.length >= 4 ? words[words.length - 2] : words[1];
  return (words.first[0] + surname[0]).toUpperCase();
}
