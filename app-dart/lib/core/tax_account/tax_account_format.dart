/// Formateo de los datos de `tax-account-service`, compartido por la Cartelera
/// y Mis Pagos.
///
/// Se escribe a mano en vez de usar `intl`, por la misma razon que
/// `formatSignatureTimestamp`: ese paquete entra solo como dependencia
/// transitiva de `local_auth`, y apoyarse en algo que no esta declarado en
/// `pubspec.yaml` rompe el dia que `local_auth` deje de traerlo.
library;

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Monto en bolivares con separador de miles y dos decimales:
/// `126341.76` → `Bs. 126.341,76`.
///
/// El backend manda `BigDecimal` como numero JSON. Se redondea a centimos
/// antes de separar enteros y decimales, asi `0.1 + 0.2` no se muestra como
/// `0,30000000000000004`.
String formatBolivaresAmount(num amount) {
  final cents = (amount * 100).round();
  final sign = cents < 0 ? '-' : '';
  final absolute = cents.abs();
  final integer = (absolute ~/ 100).toString();
  final decimals = (absolute % 100).toString().padLeft(2, '0');

  final buffer = StringBuffer();
  for (var i = 0; i < integer.length; i++) {
    final remaining = integer.length - i;
    buffer.write(integer[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  return 'Bs. $sign$buffer,$decimals';
}

/// Texto sin espacios repetidos ni en los bordes, o `null` si queda vacio.
///
/// El cursor de Oracle manda "Porcion:  1/1" con dos espacios, y rellena
/// campos con blancos. `null`, vacio o solo espacios devuelven `null`.
String? collapseSpaces(String? value) {
  final collapsed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return collapsed == null || collapsed.isEmpty ? null : collapsed;
}

/// Periodo fiscal legible: `02/2026` → `febrero 2026`.
///
/// Si el valor no tiene forma `MM/YYYY` con un mes valido se devuelve tal
/// cual: un periodo raro se muestra raro, pero no se inventa un mes. `null` o
/// vacio devuelve `null`.
String? formatFiscalPeriod(String? period) {
  final value = period?.trim();
  if (value == null || value.isEmpty) return null;

  final match = RegExp(r'^(\d{2})/(\d{4})$').firstMatch(value);
  final month = int.tryParse(match?.group(1) ?? '');
  if (match == null || month == null || month < 1 || month > 12) return value;

  return '${_months[month - 1]} ${match.group(2)}';
}

/// Periodo `MM/YYYY` como `YYYYMM`, para ordenar; `null` si no se lee.
///
/// Es la unica forma de ordenar compromisos y pagos cuando el backend no manda
/// fechas, y la usan la Cartelera y Mis Pagos: con dos copias, una podria
/// ordenar enero antes que diciembre y la otra al reves.
int? fiscalPeriodKey(String? period) {
  final match = RegExp(r'^(\d{2})/(\d{4})$').firstMatch(period?.trim() ?? '');
  if (match == null) return null;
  final month = int.parse(match.group(1)!);
  if (month < 1 || month > 12) return null;
  return int.parse(match.group(2)!) * 100 + month;
}

/// Fecha ISO `yyyy-MM-dd` como `dd/MM/yyyy`, o `null` si no se puede leer.
///
/// El backend manda las fechas en ISO a proposito: formatearlas para el ojo
/// humano es cosa de quien las pinta.
String? formatIsoDate(String? iso) {
  final date = parseIsoDate(iso);
  if (date == null) return null;

  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

/// Fecha ISO `yyyy-MM-dd` como [DateTime], o `null` si falta o no se lee.
DateTime? parseIsoDate(String? iso) {
  final value = iso?.trim();
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

/// Fecha como `yyyy-MM-dd`, que es lo que esperan los query params del
/// estado de cuenta.
String toIsoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Conectores que van en minuscula en un nombre de banco.
const _bankConnectors = {'de', 'del', 'la', 'las', 'los', 'el', 'y'};

/// Nombre de banco legible: `BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA,
/// S.A)` → `Banco Nacional de Credito C.A. (Tequendama, S.A)`.
///
/// `no-conciliados` lo manda en mayusculas, como el padron de bancos. Cada
/// palabra va con inicial mayuscula, los conectores en minuscula salvo al
/// principio, y las siglas con punto («C.A.») tal cual. Sin acentos: no se
/// inventan los que el padron no trae. `null` o en blanco da `null`.
String? formatBankName(String? name) {
  final text = collapseSpaces(name);
  if (text == null) return null;
  final words = text.split(' ');
  return [
    for (final (index, word) in words.indexed)
      if (word.contains('.'))
        word.toUpperCase()
      else if (index > 0 && _bankConnectors.contains(word.toLowerCase()))
        word.toLowerCase()
      else
        word.replaceAllMapped(
          RegExp(r'\p{L}+', unicode: true),
          (match) =>
              match[0]![0].toUpperCase() + match[0]!.substring(1).toLowerCase(),
        ),
  ].join(' ');
}
