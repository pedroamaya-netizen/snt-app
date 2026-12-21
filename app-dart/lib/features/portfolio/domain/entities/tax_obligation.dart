import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';

part 'tax_obligation.freezed.dart';

/// Que clase de obligacion es. Rotula el detalle (el antetitulo).
///
/// Es un enum y no un `String` para que la demo y el servicio no puedan
/// escribir distinto la misma clase.
enum ObligationKind {
  /// Declaracion de impuestos (IVA, ISLR).
  filing('Declaración'),

  /// Tramites del RIF.
  taxId('RIF'),

  /// Documentos por cargar o actualizar.
  document('Documentos'),

  /// Retenciones.
  withholding('Retenciones'),

  /// Beneficios y rebajas.
  incentive('Incentivos'),

  /// Obligacion de IVA del servicio.
  vat('IVA'),

  /// Obligacion de ISLR del servicio.
  incomeTax('ISLR'),

  /// Obligacion del servicio de otro impuesto.
  otherTax('Otros');

  const ObligationKind(this.label);

  /// Como se rotula en el detalle.
  final String label;
}

/// Urgencia de una obligacion. Decide el color del borde y de la pastilla.
///
/// **No es decoracion.** Separa "vence mañana" de "vence en dos meses", que es
/// la unica informacion que le permite a alguien decidir por donde empezar.
enum ObligationPriority {
  /// Vence ya. Rojo.
  high('Alta'),

  /// Requiere atencion este mes. Ambar.
  medium('Media'),

  /// Informativa. Azul.
  low('Baja');

  const ObligationPriority(this.label);

  /// Como se rotula en la pastilla y en el detalle.
  final String label;
}

/// En que estado esta la obligacion frente al SENIAT.
enum ObligationStatus {
  /// Todavia no se presento.
  pending('Pendiente'),

  /// Presentada con observaciones que hay que resolver.
  observed('Observado'),

  /// Vencio sin pagarse. La Cartelera muestra las de los ultimos 30 dias.
  overdue('Vencida'),

  /// Resuelta.
  completed('Completado');

  const ObligationStatus(this.label);

  /// Como se rotula en el detalle.
  final String label;
}

/// Una obligacion tributaria de la Cartelera.
///
/// Usa freezed: no tiene campos de coleccion, asi que no cae en la trampa
/// documentada en la seccion 7 de CLAUDE.md.
@freezed
abstract class TaxObligation with _$TaxObligation {
  /// Crea la obligacion.
  const factory TaxObligation({
    /// Identificador estable. Es la clave de la ruta de detalle.
    required String id,

    /// Que clase de obligacion es.
    required ObligationKind kind,

    /// Titulo que lee el usuario ("IVA — Período julio 2026").
    required String title,

    /// Que hay que hacer y por que, en prosa.
    required String description,

    /// Urgencia.
    required ObligationPriority priority,

    /// Estado frente al SENIAT.
    required ObligationStatus status,

    /// Fecha limite ya formateada ("05/08/2026"), si se conoce.
    ///
    /// Llega como texto y no como `DateTime` por la misma razon que en el
    /// Inicio: quien decide el formato y la zona horaria fiscal es el backend.
    /// Es `null` en los compromisos de pago: `tax-account-service` manda
    /// `fechaVencimiento` en `null` en todos los casos conocidos.
    String? deadline,

    /// Fecha limite como dia, para ubicarla en el calendario.
    ///
    /// Convive con [deadline] porque la Cartelera muestra el texto tal cual y
    /// no se quiso tocar. Es `null` cuando el SENIAT no informa la fecha: los
    /// compromisos de pago reales la mandan en `null` hoy, y el calendario los
    /// lista aparte en vez de inventar un vencimiento a partir del periodo.
    CalendarDay? dueDate,

    /// Cuantos dias faltan, si se conoce la fecha limite. Permite decir
    /// "¡Mañana!" en vez de una fecha.
    int? daysLeft,

    /// Monto ya formateado ("Bs. 53.420,00"), si aplica.
    String? amount,

    /// `true` si [amount] es una estimacion y no la deuda real.
    ///
    /// En las obligaciones de demostracion es un estimado; en un compromiso de
    /// pago es lo que el SENIAT registra como adeudado, y rotularlo "estimado"
    /// seria decir menos de lo que el dato dice.
    @Default(true) bool isAmountEstimate,

    /// Beneficio por cumplir a tiempo, si lo hay.
    String? benefit,

    /// Situacion tal como la informa el SENIAT, sin reescribir
    /// ("Porcion: 1/1 Pendiente De Cancelacion - Vencido"), si la hay.
    String? situation,

    /// Documento que origina la obligacion ("Pago Declaracion N° 2600000101"),
    /// si lo hay.
    String? document,
  }) = _TaxObligation;

  const TaxObligation._();

  /// `true` si vence mañana o antes. Sin fecha limite conocida, `false`.
  ///
  /// Vive en la entity y no en la vista para que las dos pantallas que lo
  /// muestran —la lista y el detalle— no puedan discrepar sobre que es urgente.
  bool get isImminent => switch (daysLeft) {
    final int days => days <= 1,
    null => false,
  };

  /// Texto del plazo: "¡Mañana!", "Hoy" o "en N días"; `null` sin fecha.
  String? get deadlineLabel => switch (daysLeft) {
    null => null,
    <= 0 => 'Hoy',
    1 => '¡Mañana!',
    final days => 'en $days días',
  };

  /// "Vence el 30/09/2026, en 12 días", como la tarjeta del prototipo.
  ///
  /// "mañana" con un dia, "hoy" con cero y "Venció el …, hace N días" (o
  /// "ayer") si ya paso. `null` sin fecha limite.
  String? get dueLine {
    final date = deadline;
    if (date == null) return null;
    return switch (daysLeft) {
      null => 'Vence el $date',
      -1 => 'Venció el $date, ayer',
      final int days when days < 0 => 'Venció el $date, hace ${-days} días',
      0 => 'Vence el $date, hoy',
      1 => 'Vence el $date, mañana',
      final days => 'Vence el $date, en $days días',
    };
  }

  /// "05/08/2026 · en 3 días", o `null` si no hay fecha limite.
  String? get deadlineText => switch ((deadline, deadlineLabel)) {
    (final String date, final String label) => '$date · $label',
    (final String date, null) => date,
    _ => null,
  };
}
