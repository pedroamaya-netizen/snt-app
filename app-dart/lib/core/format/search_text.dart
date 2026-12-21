/// Busqueda de texto como la del kit v3 (`coincide`): sin mayusculas ni
/// acentos, porque quien escribe en el telefono no los pone.
library;

const _plain = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};

/// [text] en minusculas y sin acentos, **letra por letra**: el resultado
/// tiene el mismo largo, asi una posicion encontrada sirve sobre el original.
String foldForSearch(String text) => [
  for (final char in text.toLowerCase().split('')) _plain[char] ?? char,
].join();

/// Donde aparece [query] en [text], sin mayusculas ni acentos, o `null`.
///
/// Con [ignoreDashes] los guiones de [query] no cuentan: «J-31337166-1»
/// encuentra el RIF `J313371661`.
({int start, int end})? findInText(
  String text,
  String query, {
  bool ignoreDashes = false,
}) {
  var wanted = query.trim();
  if (ignoreDashes) wanted = wanted.replaceAll('-', '');
  wanted = foldForSearch(wanted);
  if (wanted.isEmpty) return null;
  final start = foldForSearch(text).indexOf(wanted);
  return start < 0 ? null : (start: start, end: start + wanted.length);
}
