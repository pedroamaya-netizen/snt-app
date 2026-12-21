/// En que esta una declaracion de IVA presentada (los estados que la web
/// agrupa en `declarationEstado`).
enum VatDeclarationStatus {
  /// Se recibio y se esta procesando.
  inProcess('EN_PROCESO', 'En proceso'),

  /// Presentada, falta pagarla.
  pendingPayment('PENDIENTE_PAGO', 'Pendiente de pago'),

  /// Presentada y pagada.
  paid('PAGADA', 'Pagada'),

  /// Presentada sin monto a pagar.
  noPayment('SIN_PAGO', 'Sin pago'),

  /// Anulada o dejada sin efecto (por ejemplo, por una sustitutiva).
  annulled('ANULADA', 'Anulada');

  const VatDeclarationStatus(this.code, this.label);

  /// El codigo del core.
  final String code;

  /// El texto para el contribuyente.
  final String label;

  /// El estado de [code], o `null` si esta version no lo conoce.
  static VatDeclarationStatus? fromCode(String code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}

/// Una declaracion de IVA (forma 99030) ya presentada.
class VatDeclaration {
  /// Crea la declaracion.
  const VatDeclaration({
    required this.id,
    required this.period,
    required this.status,
    required this.amountCents,
    required this.submittedAt,
    this.formNumber,
    this.isSubstitute = false,
  });

  /// Id de la declaracion en el core.
  final String id;

  /// El mes, `AAAAMM`.
  final String period;

  /// En que esta.
  final VatDeclarationStatus status;

  /// El total a pagar que se presento (casilla 90), en centimos.
  final int amountCents;

  /// Cuando se presento.
  final DateTime submittedAt;

  /// El numero de la planilla, si el core ya lo asigno.
  final String? formNumber;

  /// Si sustituye a otra anterior.
  final bool isSubstitute;
}

/// Lo que el core dice de la declaracion de IVA de un mes: si ya hay una
/// presentada y si se puede presentar (o sustituir). La app no decide nada
/// de eso: lo lee.
class VatDeclarationState {
  /// Crea el estado.
  const VatDeclarationState({
    required this.period,
    this.declaration,
    this.canPresent = false,
    this.canSubstitute = false,
    this.reason,
    this.justPresented = false,
  });

  /// El mes, `AAAAMM`.
  final String period;

  /// La declaracion vigente del mes, o `null` si no se ha presentado.
  final VatDeclaration? declaration;

  /// Si el core deja presentarla ahora.
  final bool canPresent;

  /// Si el core deja presentar una sustitutiva.
  final bool canSubstitute;

  /// Por que no se puede presentar (texto del core), si no se puede.
  final String? reason;

  /// Si se acaba de presentar en esta pantalla.
  final bool justPresented;

  /// Una copia con la [declaration] recien presentada.
  VatDeclarationState presented(VatDeclaration declaration) =>
      VatDeclarationState(
        period: period,
        declaration: declaration,
        justPresented: true,
      );
}
