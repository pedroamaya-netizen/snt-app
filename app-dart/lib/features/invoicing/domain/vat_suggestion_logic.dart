/// Alicuota sugerida por tipo de bien y por el precio en Unidades
/// Tributarias (UT), como en la web y el prototipo V2 (18-dic-2026).
///
/// Las reglas son **referenciales**: salen de la Ley del IVA (la alicuota
/// adicional suntuaria, art. 61, y las exenciones de primera necesidad) y
/// hay que validarlas con el Equipo Tributario; son las mismas de snt-web.
/// El valor de la UT va fijo en [taxUnitCents] (parametrizable): lo ideal es
/// que lo publique el core.
library;

import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';

/// El valor de la Unidad Tributaria en centimos: Bs. 43,00.
const taxUnitCents = 4300;

/// El minimo de letras para sugerir una alicuota o buscar una categoria.
const vatSuggestionMinLength = 3;

/// Una regla por tipo de bien.
class VatRule {
  /// Crea la regla.
  const VatRule({
    required this.category,
    required this.pattern,
    required this.rate,
    required this.keywords,
    this.thresholdUt,
    this.below = VatRate.general,
  });

  /// El nombre de la categoria: «Relojes», «Vehículos».
  final String category;

  /// Lo que reconoce el bien en la descripcion (sin importar mayusculas).
  final String pattern;

  /// La alicuota del bien: con [thresholdUt], la de arriba del umbral.
  final VatRate rate;

  /// Las palabras con que se busca la categoria al escribir.
  final List<String> keywords;

  /// El umbral del precio **unitario** en UT, o `null` si no hay: el bien
  /// lleva [rate] siempre.
  final int? thresholdUt;

  /// La alicuota con el precio igual o menor al umbral.
  final VatRate below;
}

/// Las reglas, en el orden en que se prueban.
const vatRules = <VatRule>[
  VatRule(
    category: 'Relojes',
    pattern: r'\brelo(j|jes)\b',
    rate: VatRate.additional,
    thresholdUt: 100,
    keywords: ['reloj', 'relojes', 'smartwatch'],
  ),
  VatRule(
    category: 'Joyas',
    pattern:
        r'\b(joyas?|anillos?|collar(es)?|zarcillos?|diamantes?|esmeraldas?|'
        r'perlas?|oro de 18|oro 18)\b',
    rate: VatRate.additional,
    thresholdUt: 100,
    keywords: [
      'joya',
      'anillo',
      'collar',
      'zarcillo',
      'diamante',
      'esmeralda',
      'perla',
      'oro',
    ],
  ),
  VatRule(
    category: 'Vehículos',
    pattern: r'\b(veh[ií]culos?|autom[oó]vil(es)?|camionetas?|r[uú]stico)\b',
    rate: VatRate.additional,
    thresholdUt: 3000,
    keywords: ['vehículo', 'carro', 'automóvil', 'camioneta', 'rústico'],
  ),
  VatRule(
    category: 'Motocicletas',
    pattern: r'\bmoto(cicleta)?s?\b',
    rate: VatRate.additional,
    thresholdUt: 1000,
    keywords: ['moto', 'motocicleta'],
  ),
  VatRule(
    category: 'Embarcaciones y aeronaves',
    pattern:
        r'\b(yates?|lanchas?|veleros?|embarcaci[oó]n|aeronaves?|avionetas?|'
        r'helic[oó]pteros?)\b',
    rate: VatRate.additional,
    keywords: [
      'yate',
      'lancha',
      'velero',
      'embarcación',
      'aeronave',
      'avioneta',
      'helicóptero',
    ],
  ),
  VatRule(
    category: 'Armas',
    pattern: r'\b(armas?|rifles?|pistolas?|escopetas?|rev[oó]lver)\b',
    rate: VatRate.additional,
    keywords: ['arma', 'rifle', 'pistola', 'escopeta', 'revólver'],
  ),
  VatRule(
    category: 'Alimentos de primera necesidad',
    pattern:
        r'\b(harina|arroz|pasta|leche|huevos?|caraotas|az[uú]car|sal|'
        r'aceite comestible|pan)\b',
    rate: VatRate.exempt,
    keywords: [
      'harina',
      'arroz',
      'pasta',
      'leche',
      'huevos',
      'caraotas',
      'azúcar',
      'sal',
      'aceite',
      'pan',
    ],
  ),
  VatRule(
    category: 'Medicamentos',
    pattern: r'\b(medicamentos?|medicinas?|f[aá]rmacos?|jarabe|tabletas)\b',
    rate: VatRate.exempt,
    keywords: ['medicamento', 'medicina', 'fármaco', 'jarabe', 'tabletas'],
  ),
  VatRule(
    category: 'Libros y publicaciones',
    pattern: r'\b(libros?|revistas?|peri[oó]dicos?)\b',
    rate: VatRate.exempt,
    keywords: ['libro', 'revista', 'periódico'],
  ),
];

/// La alicuota sugerida y por que.
class VatSuggestion {
  /// Crea la sugerencia.
  const VatSuggestion({
    required this.rate,
    required this.reason,
    required this.category,
    this.thresholdCents,
  });

  /// La alicuota que corresponde.
  final VatRate rate;

  /// La razon, para mostrar: «Relojes: precio unitario mayor a 100 UT
  /// (Bs. 4.300,00).»
  final String reason;

  /// La categoria que se reconocio.
  final String category;

  /// El umbral en bolivares (centimos), o `null` sin umbral.
  final int? thresholdCents;
}

/// La alicuota de [rule] con el precio unitario [unitPriceCents]: arriba
/// del umbral en UT va [VatRule.rate]; igual o debajo, [VatRule.below].
VatSuggestion suggestionForRule(VatRule rule, int unitPriceCents) {
  final ut = rule.thresholdUt;
  if (ut == null) {
    return VatSuggestion(
      rate: rule.rate,
      reason: '${rule.category}.',
      category: rule.category,
    );
  }
  final threshold = ut * taxUnitCents;
  final above = unitPriceCents > threshold;
  final utText = _thousands(ut);
  final limit = formatCents(threshold);
  return VatSuggestion(
    rate: above ? rule.rate : rule.below,
    category: rule.category,
    thresholdCents: threshold,
    reason: unitPriceCents > 0
        ? '${rule.category}: precio unitario '
              '${above ? 'mayor' : 'igual o menor'} a $utText UT ($limit).'
        : '${rule.category}: lleva la alícuota adicional si el precio '
              'unitario supera $utText UT ($limit).',
  );
}

String _thousands(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}

/// La sugerencia para la [description] escrita y el precio unitario (sin
/// IVA, en centimos), o `null` si no se reconoce el bien.
VatSuggestion? suggestVat(String description, int unitPriceCents) {
  final text = description.trim();
  if (text.length < vatSuggestionMinLength) return null;
  for (final rule in vatRules) {
    if (RegExp(
      rule.pattern,
      caseSensitive: false,
      unicode: true,
    ).hasMatch(text)) {
      return suggestionForRule(rule, unitPriceCents);
    }
  }
  return null;
}

/// Las categorias que coinciden con lo que se escribe (por el comienzo de
/// una palabra), hasta [max]; la coincidencia exacta y la que empieza el
/// texto van primero. Con menos de 2 letras, ninguna.
List<VatRule> searchVatCategories(String text, {int max = 4}) {
  final query = foldText(text).trim();
  if (query.length < 2) return const [];
  final found = <(VatRule, bool, bool, int)>[];
  for (final rule in vatRules) {
    for (final name in [rule.category, ...rule.keywords]) {
      final folded = foldText(name);
      final words = folded.split(RegExp('[^a-z0-9]+'));
      final index = folded.indexOf(query);
      if (words.any((w) => w.startsWith(query)) || index >= 0) {
        found.add((rule, folded == query, index == 0, found.length));
        break;
      }
    }
  }
  found.sort((a, b) {
    if (a.$2 != b.$2) return a.$2 ? -1 : 1;
    if (a.$3 != b.$3) return a.$3 ? -1 : 1;
    return a.$4.compareTo(b.$4);
  });
  return [for (final f in found.take(max)) f.$1];
}
