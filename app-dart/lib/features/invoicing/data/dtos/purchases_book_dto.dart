import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';

/// Mapeo del libro de compras del core-facturador
/// (`GET /api/v1/me/libros/compras`, `LibroComprasResponse`) al [Book] de
/// compras.
///
/// Igual que en ventas, un renglon por alicuota se junta en un asiento por
/// documento. Las columnas de importacion no vienen (el SNFE solo recibe
/// compras internas) y la deducibilidad hoy es siempre `DE`: no se muestra.
abstract final class PurchasesBookDto {
  /// El libro de compras del mes.
  static Book book(Map<String, dynamic> json) {
    final periodo = json['periodo']! as Map<String, dynamic>;
    final example = json['ejemplo'] == true;
    final entries = bookEntriesFromRows(
      json['renglones']! as List<dynamic>,
      _columns,
    );
    return Book(
      isExample: example,
      taxId: json['rif']! as String,
      kind: BookKind.purchases,
      period: periodo['codigo']! as String,
      state: PeriodState.open,
      count: (json['documentos']! as num).toInt(),
      totals: example
          ? sumBookAmounts(entries)
          : _totals(
              json['totales']! as Map<String, dynamic>,
              json['resumen']! as Map<String, dynamic>,
            ),
      entries: entries,
      deductibleCredit: _deductible(json['resumen']! as Map<String, dynamic>),
    );
  }

  static int? _deductible(Map<String, dynamic> resumen) {
    final value = resumen['totalCreditosDeducibles'];
    return value == null ? null : centsOf(value);
  }

  static const _columns = BookRowColumns(
    total: 'totalComprasConIva',
    exonerated: ['exoneradas'],
    notSubject: ['noSujetas'],
    withholdingDate: 'fechaAplicacionRetencion',
  );

  /// Los totales: las columnas salen de `totales`; la base y el credito
  /// fiscal por alicuota, de las compras internas del resumen.
  static BookAmounts _totals(
    Map<String, dynamic> totales,
    Map<String, dynamic> resumen,
  ) {
    int baseOf(String key) => bookCentsOrZero(
      (resumen[key] as Map<String, dynamic>?)?['baseImponible'],
    );
    int creditOf(String key) => bookCentsOrZero(
      (resumen[key] as Map<String, dynamic>?)?['creditoFiscal'],
    );
    final base31 = baseOf('internasGeneralAdicional');
    final vat31 = creditOf('internasGeneralAdicional');
    final (general31, additional31) = additionalSplit(
      resumen['internasGeneralAdicionalDesglose'] as Map<String, dynamic>?,
      base31,
      vat31,
    );
    return BookAmounts(
      total: bookCentsOrZero(totales['totalComprasConIva']),
      exempt: bookCentsOrZero(totales['exentas']),
      exonerated: bookCentsOrZero(totales['exoneradas']),
      notSubject: bookCentsOrZero(totales['noSujetas']),
      base16: baseOf('internasGeneral'),
      vat16: creditOf('internasGeneral'),
      base8: baseOf('internasReducida'),
      vat8: creditOf('internasReducida'),
      base31: base31,
      vat31: vat31,
      vat31General: general31,
      vat31Additional: additional31,
      withheld: bookCentsOrZero(totales['ivaRetenido']),
    );
  }
}
