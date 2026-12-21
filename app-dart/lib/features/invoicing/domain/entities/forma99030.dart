/// Las casillas de la declaracion de IVA, forma 99030, de un mes.
///
/// El core calcula cada casilla; la app solo las muestra. [boxes] guarda el
/// monto en centimos de cada numero de casilla (`42`, `43`, `53`, `90`...);
/// una casilla que el core no manda vale 0.
class Forma99030 {
  /// Crea la planilla.
  const Forma99030({required this.period, required this.boxes});

  /// El mes, `AAAAMM`.
  final String period;

  /// Monto de cada casilla, en centimos de bolivar.
  final Map<int, int> boxes;

  /// El monto de la [box], 0 si el core no la mando.
  int amountOf(int box) => boxes[box] ?? 0;

  /// El total a pagar de la declaracion (casilla 90).
  int get totalToPay => amountOf(90);

  /// El excedente de credito fiscal que pasa al mes siguiente (casilla 60).
  int get excessCredit => amountOf(60);
}
