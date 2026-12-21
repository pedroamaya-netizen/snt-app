/// Cantidades chicas con letras, como `enLetras` del diseno del 12/11:
/// «Tres requerimientos obligatorios», «Una sin leer».
///
/// Hasta diez van con letras; desde once, en cifras. [feminine] da «Una» y
/// «Ninguna» (para «notificación»); sin el, «Un» y «Ningún». Con
/// [capitalized] en `false` sirve dentro de una frase («una empresa
/// vinculada»).
String countInWords(
  int count, {
  bool feminine = false,
  bool capitalized = true,
}) {
  final word = switch (count) {
    0 => feminine ? 'Ninguna' : 'Ningún',
    1 => feminine ? 'Una' : 'Un',
    >= 2 && <= 10 => const [
      'Dos',
      'Tres',
      'Cuatro',
      'Cinco',
      'Seis',
      'Siete',
      'Ocho',
      'Nueve',
      'Diez',
    ][count - 2],
    _ => '$count',
  };
  return capitalized ? word : word.toLowerCase();
}
