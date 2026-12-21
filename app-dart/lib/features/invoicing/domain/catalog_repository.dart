import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';

/// Mi catalogo contra el core (`/api/invoicing/catalog/**` del gateway).
///
/// El RIF sale del token: ninguna ruta ni cuerpo lo lleva. Sin firma ni
/// `Idempotency-Key`. Nunca lanza: todo fallo vuelve como `Error(Failure)`
/// con el `detail` del core como mensaje.
abstract interface class CatalogRepository {
  /// El catalogo completo (`GET /api/invoicing/catalog`).
  Future<Result<Catalog>> catalog();

  /// Crea la seccion [name]. Si ya hay una que se llama igual (sin tildes ni
  /// mayusculas), el core responde 409 `SECCION_DUPLICADA`: el fallo trae en
  /// `cause` un `CatalogSectionConflict` con el id de la existente.
  Future<Result<CatalogSection>> createSection(String name);

  /// Le cambia el nombre a la seccion [id].
  Future<Result<CatalogSection>> renameSection(String id, String name);

  /// Elimina la seccion [id]: sus productos y combos quedan sin seccion.
  Future<Result<void>> deleteSection(String id);

  /// Crea un producto.
  Future<Result<CatalogProduct>> createProduct(CatalogProductDraft draft);

  /// Reemplaza el producto [id] (los usos se conservan).
  Future<Result<CatalogProduct>> updateProduct(
    String id,
    CatalogProductDraft draft,
  );

  /// Elimina el producto [id]. Sale de los combos, y el combo que queda con
  /// menos de dos productos se elimina.
  Future<Result<void>> deleteProduct(String id);

  /// Crea un combo.
  Future<Result<CatalogCombo>> createCombo(CatalogComboDraft draft);

  /// Reemplaza el combo [id] (los usos se conservan).
  Future<Result<CatalogCombo>> updateCombo(String id, CatalogComboDraft draft);

  /// Elimina el combo [id].
  Future<Result<void>> deleteCombo(String id);

  /// Importa [rows] (a lo mas 2.000) de una sola vez
  /// (`POST /api/invoicing/catalog/import`). Las secciones que no existen se
  /// crean; con [mode] se decide que pasa con los productos que ya estan. Si
  /// el core rechaza alguna fila (422 `IMPORTACION_INVALIDA`) no importa
  /// nada y el fallo trae en `cause` un `CatalogImportRejected`.
  Future<Result<CatalogImportResult>> importProducts(
    List<CatalogImportRow> rows,
    CatalogImportMode mode,
  );

  /// Suma un uso a lo que salio del catalogo en una factura recien emitida
  /// (`POST /api/invoicing/catalog/usage`). Ids ajenos o inexistentes se
  /// ignoran en el core.
  Future<Result<void>> recordUsage(CatalogUsage usage);
}
