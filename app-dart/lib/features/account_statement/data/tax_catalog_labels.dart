/// Como se muestra cada impuesto de `GET /api/catalogos/impuestos`.
///
/// El backend los manda en mayusculas y a veces sin acentos («REGIMEN DE
/// RETENCION DE LOTERIA»). Estos son los textos del diseño del 21/11
/// (`IMPUESTOS_PJ_PORTAL` de `datos/estado-cuenta.ts`), por codigo. Un codigo
/// que no esta aca se muestra con [taxCatalogLabel] a partir del texto del
/// backend.
const taxCatalogLabels = <String, String>{
  '19': '19-Declaración especial para la protección de las pensiones',
  '20': '20-Impuesto a las grandes transacciones financieras 2%',
  '21': '21-Impuesto a las grandes transacciones financieras 2% y 3%',
  '25': '25-Impuesto sobre la renta a personas naturales',
  '26': '26-Impuesto sobre la renta a personas jurídicas',
  '30': '30-Impuesto al valor agregado',
  '32': '32-Sucesiones, donaciones y demás ramos conexos',
  '35': '35-Régimen de retención de IVA',
  '44': '44-Anticipo impuesto sobre la renta',
  '57': '57-Anticipo impuesto al valor agregado',
  '22': 'Actividades de juegos de envite o azar',
  '62': 'Declaración de impuesto retenido por cuenta de terceros',
  '65': 'Declaración del impuesto percibido en ventas realizadas',
  '28': 'Declaración estimada ISLR personas jurídicas',
  '29': 'Declaración estimada ISLR personas naturales',
  '20B': 'Impuesto a las transacciones financieras',
  '15': 'Impuesto al valor agregado (divisa)',
  '30G': 'Impuesto al valor agregado a entes gubernamentales',
  '24':
      'Informativa de las inversiones en jurisdicciones de baja imposición '
      'fiscal',
  '34': 'IVA bienes exentos o exonerados',
  '00000': 'Otros ingresos de organismos públicos',
  '500': 'Régimen de aduanas',
  '18': 'Régimen de retención de lotería',
  '12': 'Ret. ISLR personas nat. no residentes',
  '11': 'Ret. ISLR personas nat. residentes',
  '75': 'Retención de dividendos y acciones',
  '76': 'Retención de ganancias fortuitas',
  '36': 'Retención de IVA a las tarjetas de crédito y débito y transferencia',
  '74': 'Retención de salarios y otras retenciones',
  '14': 'Retención de ISLR a personas jurídicas no domiciliadas',
  '13': 'Retención de ISLR a personas jurídicas domiciliadas',
};

/// El texto del impuesto [code]: el del diseño si se conoce; si no,
/// [description] en minusculas con mayuscula inicial y sin espacios de mas.
String taxCatalogLabel(String code, String description) {
  final known = taxCatalogLabels[code.trim()];
  if (known != null) return known;
  final text = description.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text.isEmpty) return code.trim();
  final lower = text.toLowerCase();
  // Las siglas del portal siguen en mayusculas.
  final withAcronyms = lower.replaceAllMapped(
    RegExp(r'\b(islr|iva|igtf)\b'),
    (match) => match[1]!.toUpperCase(),
  );
  return '${withAcronyms[0].toUpperCase()}${withAcronyms.substring(1)}';
}
