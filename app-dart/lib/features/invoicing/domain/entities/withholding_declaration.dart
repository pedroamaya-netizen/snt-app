import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';

/// Lo que el core dice de la declaracion de retenciones de IVA (forma 35) de
/// una quincena del agente: cuanto hay para declarar y si ya se presento. La
/// app no decide nada de eso: lo lee.
///
/// La declaracion presentada tiene la misma forma que la del IVA
/// ([VatDeclaration]): estado, planilla, fecha y monto (aqui, lo retenido).
class WithholdingDeclarationState {
  /// Crea el estado.
  const WithholdingDeclarationState({
    required this.period,
    required this.fortnight,
    this.voucherCount = 0,
    this.withheldCents = 0,
    this.declaration,
    this.canPresent = false,
    this.canSubstitute = false,
    this.reason,
    this.justPresented = false,
  });

  /// El mes, `AAAAMM`.
  final String period;

  /// La quincena.
  final Fortnight fortnight;

  /// Los comprobantes que entran en la declaracion.
  final int voucherCount;

  /// Lo retenido en esos comprobantes, en centimos de bolivar.
  final int withheldCents;

  /// La declaracion vigente de la quincena, o `null` si no se ha presentado.
  final VatDeclaration? declaration;

  /// Si el core deja presentarla ahora.
  final bool canPresent;

  /// Si el core deja presentar una sustitutiva.
  final bool canSubstitute;

  /// Por que no se puede presentar (texto del core), si no se puede.
  final String? reason;

  /// Si se acaba de presentar en esta pantalla.
  final bool justPresented;

  /// Un estado con la [declaration] recien presentada.
  WithholdingDeclarationState presented(VatDeclaration declaration) =>
      WithholdingDeclarationState(
        period: period,
        fortnight: fortnight,
        voucherCount: voucherCount,
        withheldCents: withheldCents,
        declaration: declaration,
        justPresented: true,
      );
}
