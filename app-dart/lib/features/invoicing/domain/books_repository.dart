import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';

/// Libros de compra y venta del IVA y cierre del periodo.
///
/// Ninguna operacion lanza: cada una devuelve un [Result] con el fallo ya
/// traducido. `taxId` es el RIF del titular, con o sin guiones.
///
/// Lo que el core todavia no tiene (el libro de compras, el resumen y el
/// cierre del mes) responde `Success(null)`: la pantalla lo oculta en vez
/// de fallar.
abstract interface class BooksRepository {
  /// Los meses del selector, del mas reciente al mas antiguo.
  Future<Result<List<BookPeriodOption>>> periods(String taxId);

  /// El libro [kind] del [period] (`AAAAMM`), o `null` si ese libro aun no
  /// existe en el core.
  Future<Result<Book?>> book(String taxId, BookKind kind, String period);

  /// Lo que se declara en [period] y si esta cerrado, o `null` si el core
  /// aun no lo calcula.
  Future<Result<BookPeriod?>> period(String taxId, String period);

  /// Las casillas de la forma 99030 de [period], o `null` si el core aun no
  /// las calcula (la pantalla oculta la planilla en vez de fallar).
  Future<Result<Forma99030?>> forma99030(String taxId, String period);

  /// Cierra [period]: guarda lo que dicen hoy los libros como declarado.
  Future<Result<BookPeriod>> closePeriod(String taxId, String period);

  /// El PDF del libro [kind] del [period] (`AAAAMM`) tal como lo arma el
  /// core, listo para compartir. El RIF sale del token.
  Future<Result<BookPdfFile>> pdf(BookKind kind, String period);
}
