import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';

/// Un renglon de la forma 99021 (IGTF): un concepto con su alicuota, las
/// operaciones que entran y su base imponible.
class IgtfItem {
  /// Crea el renglon.
  const IgtfItem({
    required this.description,
    required this.rate,
    required this.operations,
    required this.baseCents,
  });

  /// El concepto, tal cual lo da el core.
  final String description;

  /// La alicuota, en porcentaje (`3` es el 3 %).
  final num rate;

  /// Cuantas operaciones (facturas) entran.
  final int operations;

  /// La base imponible, en centimos de bolivar.
  final int baseCents;
}

/// Lo que el core dice de la forma 99021 (IGTF) de una quincena: los
/// renglones, el impuesto y si ya se presento. La app no calcula nada: el
/// core lo arma con las facturas emitidas y la tasa de cada moneda.
///
/// La declaracion presentada tiene la misma forma que la del IVA
/// ([VatDeclaration]); aqui [VatDeclaration.isSubstitute] es una
/// complementaria.
class IgtfDeclarationState {
  /// Crea el estado.
  const IgtfDeclarationState({
    required this.period,
    required this.fortnight,
    this.items = const [],
    this.taxCents = 0,
    this.declaration,
    this.canPresent = false,
    this.canSupplement = false,
    this.reason,
    this.justPresented = false,
  });

  /// El mes, `AAAAMM`.
  final String period;

  /// La quincena.
  final Fortnight fortnight;

  /// Los renglones de la forma.
  final List<IgtfItem> items;

  /// El impuesto a pagar (la suma de los renglones), en centimos.
  final int taxCents;

  /// La declaracion vigente de la quincena, o `null` si no se ha presentado.
  final VatDeclaration? declaration;

  /// Si el core deja presentarla ahora.
  final bool canPresent;

  /// Si el core deja presentar una complementaria.
  final bool canSupplement;

  /// Por que no se puede presentar (texto del core), si no se puede.
  final String? reason;

  /// Si se acaba de presentar en esta pantalla.
  final bool justPresented;

  /// Las operaciones de todos los renglones.
  int get operations => items.fold(0, (sum, item) => sum + item.operations);

  /// Un estado con la [declaration] recien presentada.
  IgtfDeclarationState presented(VatDeclaration declaration) =>
      IgtfDeclarationState(
        period: period,
        fortnight: fortnight,
        items: items,
        taxCents: taxCents,
        declaration: declaration,
        justPresented: true,
      );
}
