import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';

// Moneda de referencia del documento (guia del core §5.5, 11/12/2026): el
// comercio elige en que moneda se muestra el equivalente del total. No cambia
// ningun monto: el documento sigue en bolivares, y el IGTF, `tasaBcv` y el
// pago mixto siguen en dolares. Los textos son los de la web
// (`referenceCurrency.ts`).

/// La moneda de referencia por defecto: la del core si no se manda ninguna.
const defaultReferenceCurrency = 'USD';

/// El `codigo` con que el core rechaza una moneda que no es una de las cinco.
const unsupportedCurrencyCode = 'MONEDA_NO_SOPORTADA';

/// El `codigo` con que el core rechaza una moneda de referencia (distinta de
/// USD) que ya no tiene tasa vigente.
const referenceRateGoneCode = 'TASA_REFERENCIA_NO_DISPONIBLE';

/// Los nombres del core, por si una tasa llega sin `nombre`.
const referenceCurrencyNames = {
  'USD': 'Dólar estadounidense',
  'EUR': 'Euro',
  'CNY': 'Yuan chino',
  'TRY': 'Lira turca',
  'RUB': 'Rublo ruso',
};

const _symbols = {
  'USD': r'US$',
  'EUR': '€',
  'CNY': '¥',
  'TRY': '₺',
  'RUB': '₽',
};

/// El nombre de [currency]: el que trae su tasa en [rates], o el del core.
/// Una moneda desconocida se nombra con su codigo.
String referenceCurrencyName(
  String currency, [
  List<ExchangeRate> rates = const [],
]) {
  for (final rate in rates) {
    if (rate.currency == currency && (rate.name ?? '').isNotEmpty) {
      return rate.name!;
    }
  }
  return referenceCurrencyNames[currency] ?? currency;
}

/// La opcion del selector: `EUR · Euro`.
String referenceOptionLabel(String currency, List<ExchangeRate> rates) =>
    '$currency · ${referenceCurrencyName(currency, rates)}';

/// [cents] de la moneda [currency]: `€ 123,45`; una sin simbolo conocido,
/// `123,45 XXX`.
String formatReferenceCents(int cents, String currency) {
  final symbol = _symbols[currency];
  final digits = formatCentsDigits(cents);
  return symbol == null ? '$digits $currency' : '$symbol $digits';
}

/// Las monedas que se pueden elegir: las tasas vigentes del core. Si la
/// lista no trae el dolar pero la tasa del dia si, el dolar va primero con
/// ella. Sin lista (`null`: no se pudo leer), solo el dolar si hay tasa.
List<ExchangeRate> referenceOptions(
  List<ExchangeRate>? rates,
  ExchangeRate? usdRate,
) {
  final list = rates ?? const <ExchangeRate>[];
  if (usdRate == null || list.any((r) => r.currency == 'USD')) return list;
  return [usdRate, ...list];
}

/// La moneda con que queda el borrador: la elegida si sigue entre las
/// [options]; si no, USD, y `fellBack` dice que hay que avisar (solo cuando
/// se habia elegido otra).
({String currency, bool fellBack}) resolveReferenceCurrency(
  String? selected,
  List<ExchangeRate> options,
) {
  final currency = selected ?? defaultReferenceCurrency;
  if (currency == defaultReferenceCurrency ||
      options.any((r) => r.currency == currency)) {
    return (currency: currency, fellBack: false);
  }
  return (currency: defaultReferenceCurrency, fellBack: true);
}

/// La tasa de [currency] entre las [options], o `null` si no esta.
ExchangeRate? referenceRateOf(String currency, List<ExchangeRate> options) {
  for (final rate in options) {
    if (rate.currency == currency) return rate;
  }
  return null;
}

/// Aviso cuando la moneda elegida dejo de tener tasa vigente.
String referenceFallbackNotice(
  String currency, [
  List<ExchangeRate> rates = const [],
]) =>
    'El ${referenceCurrencyName(currency, rates).toLowerCase()} ($currency) '
    'ya no tiene tasa BCV vigente: el equivalente vuelve a mostrarse en '
    'dólares (USD).';

/// `Tasa BCV EUR: Bs. 1.014,0371 · fecha valor 20/11/2026`.
String referenceRateLabel(ExchangeRate rate) =>
    'Tasa BCV ${rate.currency}: Bs. ${formatExchangeRate(rate.rate)} · '
    'fecha valor ${rate.valueDateText}';

/// El equivalente de [bolivarCents] con la tasa [rate], en centimos de la
/// moneda, como lo calcula el core (`total ÷ tasaReferencia`, 2 decimales).
int referenceCentsOf(int bolivarCents, double rate) =>
    rate > 0 ? (bolivarCents / rate).round() : 0;

/// El equivalente de un borrador: [totalCents] y [toPayCents] con la tasa
/// [rate]. `null` sin tasa.
CurrencyEquivalent? draftCurrencyEquivalent(
  int totalCents,
  int toPayCents,
  ExchangeRate? rate,
) {
  if (rate == null || rate.rate <= 0) return null;
  return CurrencyEquivalent(
    currency: rate.currency,
    rate: rate.rate,
    valueDate: rate.valueDate,
    totalCents: referenceCentsOf(totalCents, rate.rate),
    totalToPayCents: referenceCentsOf(toPayCents, rate.rate),
  );
}

/// `Equivalente en EUR: € 123,45`, sobre el total a pagar.
String referenceEquivalentText(CurrencyEquivalent e) =>
    'Equivalente en ${e.currency}: '
    '${formatReferenceCents(e.totalToPayCents, e.currency)}';

/// `tasa BCV Bs. 1.014,0371 · fecha valor 20/11/2026`.
String referenceRateCaption(CurrencyEquivalent e) =>
    'tasa BCV Bs. ${formatExchangeRate(e.rate)} · fecha valor '
    '${calendarDateText(e.valueDate)}';

/// Si el equivalente en [currency] se muestra aparte: el del dolar ya lo
/// muestran el resumen («Equivale a US\$»), el detalle y la columna USD del
/// PDF, asi que solo se agrega el de otra moneda.
bool showsReferenceEquivalent(String currency) =>
    currency != defaultReferenceCurrency;

/// La linea completa, para el detalle y el PDF: `Equivalente en EUR:
/// € 123,45 (tasa BCV Bs. 1.014,0371 · fecha valor 20/11/2026)`. `null` en
/// los documentos sin moneda de referencia o con el dolar
/// ([showsReferenceEquivalent]).
String? referenceEquivalentLine(FiscalDocument d) {
  final e = d.currencyEquivalent;
  if (e == null || !showsReferenceEquivalent(e.currency)) return null;
  return '${referenceEquivalentText(e)} (${referenceRateCaption(e)})';
}
