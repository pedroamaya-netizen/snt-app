import 'package:seniat/features/invoicing/domain/catalog_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';

/// Las filas que el core acepta en una sola importacion.
const int catalogImportMaxRows = 2000;

/// El texto de la plantilla: encabezado y dos filas de ejemplo, con `;` (lo
/// que Excel en español abre en columnas) y BOM para las tildes.
String catalogImportTemplate() =>
    '\uFEFF${[
      'nombre;seccion;iva;codigo',
      'Zapato deportivo Nike B1;Calzado;16;NK-B1',
      'Harina de maíz precocida 1 kg;Víveres;E;',
    ].join('\r\n')}';

/// La alicuota que escribe [text] (`16`, `8`, `31`, `E`, con o sin `%`), o
/// `null` si no es ninguna.
VatRate? importVatOf(String text) {
  final key = foldText(text).replaceAll(RegExp(r'[%\s]'), '');
  return switch (key) {
    '16' => VatRate.general,
    '8' => VatRate.reduced,
    '31' => VatRate.additional,
    'e' => VatRate.exempt,
    _ => null,
  };
}

/// Lo que esta mal en [row]; vacio si esta bien.
List<String> catalogImportProblems(CatalogImportRow row) {
  final problems = <String>[];
  final name = row.name.trim();
  if (name.length < 2) {
    problems.add('Falta el nombre');
  } else if (name.length > 120) {
    problems.add('El nombre pasa de 120 caracteres');
  }
  if (row.vat.trim().isEmpty) {
    problems.add('Falta el IVA');
  } else if (importVatOf(row.vat) == null) {
    problems.add('IVA desconocido: ${row.vat.trim()}');
  }
  if (row.code.trim().length > 40) {
    problems.add('El código pasa de 40 caracteres');
  }
  return problems;
}

List<String> _cells(String line, String delimiter) {
  final cells = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (char == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (char == delimiter && !quoted) {
      cells.add(cell.toString());
      cell.clear();
    } else {
      cell.write(char);
    }
  }
  cells.add(cell.toString());
  return [for (final c in cells) c.trim()];
}

/// Las filas del CSV [text], o `null` si no tiene encabezado con la columna
/// `nombre`.
///
/// El separador es `;` o `,` (el que mas se repita en el encabezado). Las
/// columnas se buscan por nombre —`nombre`, `seccion`, `iva`, `codigo`— sin
/// tildes ni mayusculas, en cualquier orden; las que faltan quedan vacias.
List<CatalogImportRow>? parseCatalogCsv(String text) {
  final lines = text
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final headerAt = lines.indexWhere((l) => l.trim().isNotEmpty);
  if (headerAt < 0) return null;
  final header = lines[headerAt];
  final delimiter =
      ';'.allMatches(header).length >= ','.allMatches(header).length
      ? ';'
      : ',';
  final names = [for (final c in _cells(header, delimiter)) foldText(c)];
  final nameAt = names.indexOf('nombre');
  if (nameAt < 0) return null;
  final sectionAt = names.indexOf('seccion');
  final vatAt = names.indexOf('iva');
  final codeAt = names.indexOf('codigo');
  final rows = <CatalogImportRow>[];
  for (var i = headerAt + 1; i < lines.length; i++) {
    if (lines[i].trim().isEmpty) continue;
    final cells = _cells(lines[i], delimiter);
    String at(int index) =>
        index >= 0 && index < cells.length ? cells[index] : '';
    rows.add(
      CatalogImportRow(
        row: i + 1,
        name: at(nameAt),
        section: at(sectionAt),
        vat: at(vatAt),
        code: at(codeAt),
      ),
    );
  }
  return rows;
}

/// Las filas de [rows] que ya estan en [catalog] (mismo nombre y misma
/// seccion) o que repiten a otra anterior del archivo.
List<CatalogImportRow> catalogImportDuplicates(
  Catalog catalog,
  List<CatalogImportRow> rows,
) {
  final seen = <String>{};
  final duplicates = <CatalogImportRow>[];
  for (final row in rows) {
    final section = row.section.trim();
    final name = foldText(row.name.trim());
    final key = '${foldText(section)}\u0000$name';
    var duplicate = !seen.add(key);
    if (!duplicate) {
      final sectionId = section.isEmpty
          ? null
          : sectionNamed(catalog, section)?.id;
      // Una seccion que no existe es nueva: nada puede estar repetido en ella.
      if (section.isEmpty || sectionId != null) {
        duplicate = catalog.products.any(
          (p) => p.sectionId == sectionId && foldText(p.name.trim()) == name,
        );
      }
    }
    if (duplicate) duplicates.add(row);
  }
  return duplicates;
}

/// El cuerpo de `POST /api/invoicing/catalog/import`.
Map<String, dynamic> catalogImportBody(
  List<CatalogImportRow> rows,
  CatalogImportMode mode,
) => {
  'filas': [
    for (final row in rows)
      {
        'fila': row.row,
        'nombre': row.name.trim(),
        'seccion': row.section.trim(),
        'alicuota': importVatOf(row.vat)!.code,
        if (row.code.trim().isNotEmpty) 'codigo': row.code.trim(),
      },
  ],
  'duplicados': mode.code,
};
