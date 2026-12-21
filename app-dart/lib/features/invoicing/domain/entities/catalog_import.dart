// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Que hacer con un producto del archivo que ya esta en el catalogo (mismo
/// nombre y misma seccion).
enum CatalogImportMode {
  /// Cambiarle el IVA y el codigo por los del archivo.
  update('ACTUALIZAR'),

  /// Agregarlo como uno nuevo: queda repetido en la misma seccion.
  add('AGREGAR');

  const CatalogImportMode(this.code);

  /// El codigo del core.
  final String code;
}

/// Una fila del archivo de importacion, tal como se leyo: texto sin
/// interpretar. [row] es el numero de fila del archivo (la 1 es el
/// encabezado).
class CatalogImportRow {
  /// Crea la fila.
  const CatalogImportRow({
    required this.row,
    required this.name,
    required this.section,
    required this.vat,
    required this.code,
    this.omitted = false,
  });

  /// El numero de fila en el archivo.
  final int row;

  /// Nombre del producto.
  final String name;

  /// Nombre de la seccion (vacio: «Sin sección»).
  final String section;

  /// El IVA como se escribio: `16`, `8`, `31` o `E`.
  final String vat;

  /// El codigo del producto, o vacio.
  final String code;

  /// Si el usuario la dejo fuera de la importacion.
  final bool omitted;

  /// Esta fila, con [omitted] cambiado.
  CatalogImportRow copyWith({bool? omitted}) => CatalogImportRow(
    row: row,
    name: name,
    section: section,
    vat: vat,
    code: code,
    omitted: omitted ?? this.omitted,
  );

  @override
  bool operator ==(Object other) =>
      other is CatalogImportRow &&
      other.row == row &&
      other.name == name &&
      other.section == section &&
      other.vat == vat &&
      other.code == code &&
      other.omitted == omitted;

  @override
  int get hashCode => Object.hash(row, name, section, vat, code, omitted);
}

/// Lo que el core dice que paso con la importacion.
class CatalogImportResult {
  /// Crea el resultado.
  const CatalogImportResult({required this.created, required this.updated});

  /// Cuantos productos nuevos quedaron.
  final int created;

  /// Cuantos existentes se actualizaron.
  final int updated;

  /// Cuantos productos se tocaron en total.
  int get total => created + updated;
}

/// Un problema que el core encontro en una fila (`IMPORTACION_INVALIDA`).
class CatalogImportProblem {
  /// Crea el problema.
  const CatalogImportProblem({required this.row, required this.message});

  /// La fila del archivo.
  final int row;

  /// Lo que esta mal, en palabras del core.
  final String message;
}

/// La causa de un fallo `IMPORTACION_INVALIDA`: las filas que el core
/// rechazo. No se importo nada.
class CatalogImportRejected {
  /// Crea la causa.
  const CatalogImportRejected(this.problems);

  /// Las filas con su problema.
  final List<CatalogImportProblem> problems;
}
