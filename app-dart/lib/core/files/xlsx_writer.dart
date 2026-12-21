// El XML va partido en lineas de 80 columnas a mitad de etiqueta: los textos
// adyacentes se pegan sin espacio a proposito.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Una celda de la hoja: texto, entero o monto en centimos.
sealed class XlsxCell {
  const XlsxCell();

  /// Texto (en negrita si [bold]). Nunca se lee como formula.
  const factory XlsxCell.text(String value, {bool bold}) = XlsxText;

  /// Numero entero, sin formato de moneda.
  const factory XlsxCell.integer(int value) = XlsxInteger;

  /// Monto en centimos: llega a Excel como numero con dos decimales, para
  /// que se pueda sumar y ordenar.
  const factory XlsxCell.amount(int cents, {bool bold}) = XlsxAmount;
}

/// Celda de texto.
final class XlsxText extends XlsxCell {
  /// Crea una celda de texto.
  const XlsxText(this.value, {this.bold = false});

  /// El texto.
  final String value;

  /// Si va en negrita.
  final bool bold;
}

/// Celda con un entero.
final class XlsxInteger extends XlsxCell {
  /// Crea una celda con un entero.
  const XlsxInteger(this.value);

  /// El numero.
  final int value;
}

/// Celda con un monto en centimos.
final class XlsxAmount extends XlsxCell {
  /// Crea una celda con un monto.
  const XlsxAmount(this.cents, {this.bold = false});

  /// El monto en centimos.
  final int cents;

  /// Si va en negrita.
  final bool bold;
}

// Indices de `cellXfs` en styles.xml.
const _styleBold = 1;
const _styleAmount = 2;
const _styleBoldAmount = 3;

/// Arma un .xlsx de una hoja sin paquetes de Excel: un .zip con las partes
/// minimas del formato abierto (OOXML). Los textos van en linea, sin tabla
/// de textos compartidos, y los montos como numeros con formato `#,##0.00`.
///
/// [columnWidths] son anchos en caracteres; [frozenRows] deja fijas las filas
/// de arriba al desplazarse.
Uint8List buildXlsx({
  required String sheetName,
  required List<List<XlsxCell>> rows,
  List<double> columnWidths = const [],
  int frozenRows = 0,
}) {
  final archive = Archive()
    ..add(_part('[Content_Types].xml', _contentTypes))
    ..add(_part('_rels/.rels', _rootRels))
    ..add(_part('xl/workbook.xml', _workbook(sheetName)))
    ..add(_part('xl/_rels/workbook.xml.rels', _workbookRels))
    ..add(_part('xl/styles.xml', _styles))
    ..add(
      _part(
        'xl/worksheets/sheet1.xml',
        _sheet(rows, columnWidths, frozenRows),
      ),
    );
  return ZipEncoder().encodeBytes(archive);
}

ArchiveFile _part(String name, String xml) =>
    ArchiveFile.bytes(name, utf8.encode(xml));

const _xmlHeader = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const _mainNs = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _relNs =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _pkgRelNs =
    'http://schemas.openxmlformats.org/package/2006/relationships';

const _contentTypes =
    '$_xmlHeader<Types xmlns="http://schemas.openxmlformats.org/package/2006/'
    'content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-'
    'package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.'
    'openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/'
    'vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.'
    'openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
    '</Types>';

const _rootRels =
    '$_xmlHeader<Relationships xmlns="$_pkgRelNs">'
    '<Relationship Id="rId1" Type="$_relNs/officeDocument" '
    'Target="xl/workbook.xml"/>'
    '</Relationships>';

const _workbookRels =
    '$_xmlHeader<Relationships xmlns="$_pkgRelNs">'
    '<Relationship Id="rId1" Type="$_relNs/worksheet" '
    'Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="$_relNs/styles" Target="styles.xml"/>'
    '</Relationships>';

String _workbook(String sheetName) =>
    '$_xmlHeader<workbook xmlns="$_mainNs" xmlns:r="$_relNs">'
    '<sheets><sheet name="${_escape(_safeSheetName(sheetName))}" sheetId="1" '
    'r:id="rId1"/></sheets></workbook>';

// 0 normal, 1 negrita, 2 monto, 3 monto en negrita (numFmt 4 = #,##0.00).
const _styles =
    '$_xmlHeader<styleSheet xmlns="$_mainNs">'
    '<fonts count="2">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/>'
    '</border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" '
    'borderId="0"/></cellStyleXfs>'
    '<cellXfs count="4">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" '
    'applyFont="1"/>'
    '<xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" '
    'applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="1" fillId="0" borderId="0" xfId="0" '
    'applyNumberFormat="1" applyFont="1"/>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" '
    'builtinId="0"/></cellStyles>'
    '</styleSheet>';

String _sheet(List<List<XlsxCell>> rows, List<double> widths, int frozen) {
  final out = StringBuffer('$_xmlHeader<worksheet xmlns="$_mainNs">');
  if (frozen > 0) {
    out.write(
      '<sheetViews><sheetView workbookViewId="0"><pane ySplit="$frozen" '
      'topLeftCell="A${frozen + 1}" activePane="bottomLeft" state="frozen"/>'
      '</sheetView></sheetViews>',
    );
  }
  if (widths.isNotEmpty) {
    out.write('<cols>');
    for (var i = 0; i < widths.length; i++) {
      out.write(
        '<col min="${i + 1}" max="${i + 1}" width="${widths[i]}" '
        'customWidth="1"/>',
      );
    }
    out.write('</cols>');
  }
  out.write('<sheetData>');
  for (var r = 0; r < rows.length; r++) {
    out.write('<row r="${r + 1}">');
    for (var c = 0; c < rows[r].length; c++) {
      out.write(_cell(rows[r][c], '${_columnName(c)}${r + 1}'));
    }
    out.write('</row>');
  }
  out.write('</sheetData></worksheet>');
  return out.toString();
}

String _cell(XlsxCell cell, String ref) => switch (cell) {
  XlsxText(:final value) when value.isEmpty => '',
  XlsxText(:final value, :final bold) =>
    '<c r="$ref" t="inlineStr"${bold ? ' s="$_styleBold"' : ''}>'
        '<is><t xml:space="preserve">${_escape(value)}</t></is></c>',
  XlsxInteger(:final value) => '<c r="$ref"><v>$value</v></c>',
  XlsxAmount(:final cents, :final bold) =>
    '<c r="$ref" s="${bold ? _styleBoldAmount : _styleAmount}">'
        '<v>${_decimal(cents)}</v></c>',
};

/// Centimos a `123.45` sin pasar por doubles.
String _decimal(int cents) {
  final abs = cents.abs();
  final sign = cents < 0 ? '-' : '';
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// 0 → A, 25 → Z, 26 → AA.
String _columnName(int index) {
  var n = index;
  var name = '';
  do {
    name = String.fromCharCode(65 + n % 26) + name;
    n = n ~/ 26 - 1;
  } while (n >= 0);
  return name;
}

final _invalidXml = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');

String _escape(String value) => value
    .replaceAll(_invalidXml, '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Excel no admite `[ ] : * ? / \` en el nombre de la hoja ni mas de 31
/// caracteres.
String _safeSheetName(String name) {
  final clean = name.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
  final short = clean.length > 31 ? clean.substring(0, 31) : clean;
  return short.isEmpty ? 'Hoja1' : short;
}
