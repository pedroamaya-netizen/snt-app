/// Como se nombra una obligacion de `tax-account-service`, en un solo lugar.
///
/// El calendario (`/api/obligaciones/calendario`) y la cartelera
/// (`/api/obligaciones/cartelera`) mandan el mismo trio `impuesto`, `nombre`
/// y `periodo`, y el `nombre` no sirve para mostrar: llega en mayusculas y a
/// veces con el codigo delante (`30-IMPUESTO AL VALOR AGREGADO`). Con una sola
/// regla, la Cartelera y el Calendario no pueden llamar distinto a la misma
/// obligacion.
library;

import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/tax_account/tax_group.dart';

/// Impuesto corto: `IVA`, `ISLR estimada` (28 y 29) o `ISLR` segun
/// [TaxGroup], y `Retenciones de IVA` para el 35, que la cartelera trae; para
/// el resto, [nombre] sin el codigo y en minusculas salvo la primera letra, u
/// "Obligación tributaria" sin nombre.
String taxLabelFor({required String? impuesto, required String? nombre}) {
  // El nombre del 35 en minusculas diria "iva" sin mayusculas.
  if (impuesto?.trim() == '35') return 'Retenciones de IVA';
  switch (TaxGroup.of(impuesto)) {
    case TaxGroup.vat:
      return 'IVA';
    case TaxGroup.incomeTax:
      return impuesto == '28' || impuesto == '29' ? 'ISLR estimada' : 'ISLR';
    case TaxGroup.igtf:
      return 'IGTF';
    case TaxGroup.withholding || TaxGroup.other:
      break;
  }
  final name = collapseSpaces(nombre?.replaceFirst(RegExp(r'^\d+\s*-'), ''));
  if (name == null) return 'Obligación tributaria';
  final lower = name.toLowerCase();
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

/// Periodo `YYYYMM` legible: `202610` → `octubre 2026`. Otro formato se
/// devuelve tal cual (sin espacios de mas); vacio o `null`, `null`.
String? fiscalPeriodLabel(String? periodo) {
  final match = RegExp(r'^(\d{4})(\d{2})$').firstMatch(periodo?.trim() ?? '');
  if (match == null) return collapseSpaces(periodo);
  return formatFiscalPeriod('${match.group(2)}/${match.group(1)}');
}

/// "IVA — Período octubre 2026", o solo el impuesto sin periodo.
String obligationDisplayTitle({
  required String? impuesto,
  required String? nombre,
  required String? periodo,
}) {
  final tax = taxLabelFor(impuesto: impuesto, nombre: nombre);
  final period = fiscalPeriodLabel(periodo);
  return period == null ? tax : '$tax — Período $period';
}

/// "IVA de octubre 2026", para una frase ("… vence el 16/11/2026").
String obligationShortTitle({
  required String? impuesto,
  required String? nombre,
  required String? periodo,
}) {
  final tax = taxLabelFor(impuesto: impuesto, nombre: nombre);
  final period = fiscalPeriodLabel(periodo);
  return period == null ? tax : '$tax de $period';
}
