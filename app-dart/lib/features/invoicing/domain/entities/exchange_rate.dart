// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Una tasa BCV vigente, la que publica el core: la del dolar
/// (`GET /api/invoicing/exchange-rate`) o una de las cinco monedas de
/// referencia (`GET /api/invoicing/exchange-rates`, 11/12).
///
/// La app la muestra y la manda tal cual (`tasaBcv`, `tasaReferencia`): el
/// core la compara con la suya (4 decimales) y, si cambio, responde
/// `TASA_BCV_DESACTUALIZADA`.
class ExchangeRate {
  /// Crea la tasa.
  const ExchangeRate({
    required this.rate,
    required this.valueDate,
    this.currency = 'USD',
    this.name,
    this.source,
  });

  /// Codigo ISO de la moneda (`USD`, `EUR`, `CNY`, `TRY`, `RUB`).
  final String currency;

  /// Nombre de la moneda en español («Euro»), si el core lo manda.
  final String? name;

  /// Bolivares por unidad de la moneda, con hasta 4 decimales (`918.7662`).
  final double rate;

  /// El dia desde el que rige, segun el BCV. Es una fecha de calendario,
  /// no un instante: se leen solo el anio, el mes y el dia.
  final DateTime valueDate;

  /// [valueDate] como `dd/MM/yyyy`, sin pasarla a hora de Caracas: un dia
  /// convertido de zona horaria puede caer en el anterior.
  String get valueDateText => calendarDateText(valueDate);

  /// De donde la leyo el core (`bcv`, `dolarapi`).
  final String? source;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExchangeRate &&
          other.currency == currency &&
          other.name == name &&
          other.rate == rate &&
          other.valueDate == valueDate &&
          other.source == source;

  @override
  int get hashCode => Object.hash(currency, name, rate, valueDate, source);
}

/// Una fecha de calendario (`fechaValor`) como `dd/MM/yyyy`, tal cual, sin
/// convertir de zona horaria.
String calendarDateText(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
