/// Como se leen las declaraciones en `GET /api/estado-cuenta/transacciones`,
/// en un solo lugar.
///
/// **Una fila no es una declaracion: es un movimiento contable.** Cada
/// declaracion trae una fila por concepto —"Total A Pagar Iva", "Excedente De
/// Credito", "Crédito Declarado"— con su propio monto y su propia situacion. En
/// dev, 8 filas eran 6 declaraciones. Por eso se agrupan por documento antes de
/// mostrarlas.
///
/// **La situacion de la fila no es la de la declaracion.** Un credito (`CR`) en
/// "Pendiente Conciliacion" es un saldo a favor sin aplicar, no un pago
/// pendiente; y una fila en cero "Conciliado" es una declaracion que no tenia
/// nada que pagar. El estado sale solo de los debitos.
///
/// Vive en `core` (regla 6 de CLAUDE.md) porque lo usan el Inicio y Mis Pagos:
/// con dos copias, una pantalla podria dar por pagada una declaracion que la
/// otra muestra pendiente. Cada feature convierte el resultado a su entity.
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';

part 'tax_declaration_rules.freezed.dart';

/// Situacion que el backend usa para "conciliado".
const reconciledSituationCode = '20';

/// Codigo de tipo de documento de una declaracion.
const declarationDocumentCode = '00';

/// En que quedo una declaracion respecto de lo que habia que pagar.
enum DeclarationPaymentState {
  /// Tiene monto a pagar que todavia no se concilio.
  pending,

  /// Tenia monto a pagar y esta conciliado entero.
  paid,

  /// No tenia nada que pagar: el total en cero, con o sin credito a favor.
  nothingDue,
}

/// Una declaracion presentada, armada con todos sus movimientos.
@freezed
abstract class FiledDeclaration with _$FiledDeclaration {
  /// Crea la declaracion.
  const factory FiledDeclaration({
    /// Id estable en la app ("declaracion-30-2600001119").
    required String id,

    /// "IVA — Período agosto 2026" o "ISLR — Ejercicio 2025".
    required String title,

    /// Estado segun lo que habia que pagar.
    required DeclarationPaymentState paymentState,

    /// Bolivares por pagar todavia sin conciliar.
    required num amountDue,

    /// Bolivares a pagar ya conciliados.
    required num amountPaid,

    /// Credito a favor que declaro, siempre positivo.
    required num credit,

    /// Numero de la declaracion (`nroDocumento`), el que figura en la
    /// planilla; `null` si no vino.
    String? documentNumber,

    /// Codigo de impuesto ("30"), para agruparla por `TaxGroup`.
    String? taxCode,
  }) = _FiledDeclaration;
}

/// Las declaraciones de [transactions], una por documento.
///
/// **Del periodo mas reciente al mas antiguo.** El backend no manda fechas
/// (`fechaOperacion` llega `null`) ni ordena. A igual periodo va primero el
/// documento de origen mas nuevo; un periodo que no se lee va al final, y los
/// empates conservan el orden del backend.
///
/// Deja afuera las filas que no son declaraciones (`codTipoDocumento` distinto
/// de `00`).
List<FiledDeclaration> declarationsFrom(
  List<AccountTransactionDto> transactions,
) {
  final groups = <String, List<AccountTransactionDto>>{};
  for (final (index, row) in transactions.indexed) {
    if (!_isDeclaration(row)) continue;
    (groups[_groupKey(row, index)] ??= []).add(row);
  }

  final indexed = [for (final (i, entry) in groups.entries.indexed) (i, entry)]
    ..sort((a, b) {
      final first = a.$2.value.first;
      final second = b.$2.value.first;
      final byPeriod = _descNullsLast(
        fiscalPeriodKey(first.periodo),
        fiscalPeriodKey(second.periodo),
      );
      if (byPeriod != 0) return byPeriod;
      final byOrigin = _descNullsLast(
        first.idDocumentoOrigen,
        second.idDocumentoOrigen,
      );
      return byOrigin != 0 ? byOrigin : a.$1.compareTo(b.$1);
    });

  return [
    for (final (_, entry) in indexed) _declaration(entry.key, entry.value),
  ];
}

/// Ventana de "el ultimo año": de hoy hace un año hasta hoy, sin la hora.
///
/// Es la que piden el Inicio y el Estado de cuenta (No conciliados) al estado
/// de cuenta, que exige las dos fechas. El rango **no filtra por periodo**: en dev, del 24/10/2025 al
/// 24/10/2026 llegaron declaraciones de 2022 y 2023.
({DateTime from, DateTime to}) lastYearWindow(DateTime now) => (
  from: DateTime(now.year - 1, now.month, now.day),
  to: DateTime(now.year, now.month, now.day),
);

bool _isCredit(AccountTransactionDto row) =>
    row.naturaleza?.trim().toUpperCase() == 'CR';

bool _isReconciled(AccountTransactionDto row) =>
    row.codSituacion?.trim() == reconciledSituationCode;

bool _isDeclaration(AccountTransactionDto row) {
  final code = row.codTipoDocumento?.trim();
  if (code != null && code.isNotEmpty) return code == declarationDocumentCode;
  // Sin codigo se lee el texto. "Pago Declaracion" es de los compromisos, no
  // de una declaracion, y por eso se compara el comienzo.
  final text = collapseSpaces(row.tipoDocumento)?.toLowerCase();
  return text != null &&
      (text.startsWith('declaracion') || text.startsWith('declaración'));
}

/// El numero de documento, con el impuesto para que dos formularios con la
/// misma numeracion no se mezclen; sin numero, el documento de origen.
String _groupKey(AccountTransactionDto row, int index) {
  final number = collapseSpaces(row.nroDocumento);
  final tax = collapseSpaces(row.impuesto);
  if (number != null) return tax == null ? number : '$tax-$number';
  if (row.idDocumentoOrigen case final origin?) return 'origen-$origin';
  return 'sin-id-$index';
}

FiledDeclaration _declaration(String key, List<AccountTransactionDto> rows) {
  num due = 0;
  num paid = 0;
  num credit = 0;
  for (final row in rows) {
    final amount = row.monto ?? 0;
    if (_isCredit(row)) {
      // Llega con los dos signos: +43,84 y -5920 en la misma consulta.
      credit += amount.abs();
    } else if (amount > 0) {
      if (_isReconciled(row)) {
        paid += amount;
      } else {
        due += amount;
      }
    }
  }

  final first = rows.first;
  return FiledDeclaration(
    id: 'declaracion-$key',
    title: _title(first.impuesto, first.renta, first.periodo),
    paymentState: due > 0
        ? DeclarationPaymentState.pending
        : paid > 0
        ? DeclarationPaymentState.paid
        : DeclarationPaymentState.nothingDue,
    amountDue: due,
    amountPaid: paid,
    credit: credit,
    documentNumber: collapseSpaces(first.nroDocumento),
    taxCode: collapseSpaces(first.impuesto),
  );
}

/// El IVA es mensual: "IVA — Período mayo 2026". El ISLR es anual y llega
/// con el mes de cierre, que no le dice nada a nadie: "ISLR — Ejercicio 2023",
/// y la estimada aparte.
String _title(String? taxCode, String? taxName, String? period) {
  final key = fiscalPeriodKey(period);
  if (key != null) {
    final year = key ~/ 100;
    switch (taxCode?.trim()) {
      // 25 personas naturales, 26 personas juridicas.
      case '25' || '26':
        return 'ISLR — Ejercicio $year';
      // 28 y 29: estimadas de personas juridicas y naturales.
      case '28' || '29':
        return 'ISLR estimada — Ejercicio $year';
    }
  }
  final tax = collapseSpaces(taxName) ?? 'Declaración';
  final readable = formatFiscalPeriod(period);
  return readable == null ? tax : '$tax — Período $readable';
}

int _descNullsLast(int? a, int? b) => switch ((a, b)) {
  (null, null) => 0,
  (null, _) => 1,
  (_, null) => -1,
  (final x?, final y?) => y.compareTo(x),
};
