// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';

/// El calculo del core del aporte DPP (forma 99019, Impuesto para la
/// Proteccion de las Pensiones) para un mes y un numero de empleados.
///
/// `base minima = salario minimo en divisa × tasa × empleados`; la base
/// imponible es la mayor entre esa y los sueldos declarados, y
/// `impuesto = base imponible × alicuota`. La app solo lo muestra y lo firma.
class DppCalculation {
  /// Crea el calculo.
  const DppCalculation({
    required this.currency,
    required this.minimumWageForeign,
    required this.exchangeRate,
    required this.employees,
    required this.minimumBaseCents,
    required this.taxableBaseCents,
    required this.ratePercent,
    required this.taxCents,
    this.declaredSalariesCents,
    this.reason,
  });

  /// La divisa del salario minimo de referencia (`USD`).
  final String currency;

  /// El salario minimo en [currency].
  final num minimumWageForeign;

  /// La tasa de cambio del ultimo dia del mes.
  final num exchangeRate;

  /// Los empleados declarados.
  final int employees;

  /// La base minima, en centimos de bolivar.
  final int minimumBaseCents;

  /// Los sueldos declarados, o `null` si no se declararon.
  final int? declaredSalariesCents;

  /// La base imponible (la mayor), en centimos.
  final int taxableBaseCents;

  /// La alicuota, en porcentaje.
  final num ratePercent;

  /// El impuesto a pagar, en centimos.
  final int taxCents;

  /// Por que no se puede presentar con estas cifras (texto del core), o
  /// `null` si se puede.
  final String? reason;

  @override
  bool operator ==(Object other) =>
      other is DppCalculation &&
      other.currency == currency &&
      other.minimumWageForeign == minimumWageForeign &&
      other.exchangeRate == exchangeRate &&
      other.employees == employees &&
      other.minimumBaseCents == minimumBaseCents &&
      other.declaredSalariesCents == declaredSalariesCents &&
      other.taxableBaseCents == taxableBaseCents &&
      other.ratePercent == ratePercent &&
      other.taxCents == taxCents &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(
    currency,
    minimumWageForeign,
    exchangeRate,
    employees,
    minimumBaseCents,
    declaredSalariesCents,
    taxableBaseCents,
    ratePercent,
    taxCents,
    reason,
  );
}

/// Lo que el core dice de la declaracion DPP de un mes: si ya hay una
/// presentada y si se puede presentar. La app no decide nada de eso.
class DppDeclarationState {
  /// Crea el estado.
  const DppDeclarationState({
    required this.period,
    this.declaration,
    this.canPresent = false,
    this.late = false,
    this.reason,
    this.justPresented = false,
  });

  /// El mes, `AAAAMM`.
  final String period;

  /// La declaracion presentada del mes, o `null`.
  final VatDeclaration? declaration;

  /// Si el core deja presentarla ahora.
  final bool canPresent;

  /// Si presentarla seria extemporaneo (el core lo avisa).
  final bool late;

  /// Por que no se puede presentar (texto del core), si no se puede.
  final String? reason;

  /// Si se acaba de presentar en esta pantalla.
  final bool justPresented;

  /// Un estado con la [declaration] recien presentada.
  DppDeclarationState presented(VatDeclaration declaration) =>
      DppDeclarationState(
        period: period,
        declaration: declaration,
        justPresented: true,
      );
}
