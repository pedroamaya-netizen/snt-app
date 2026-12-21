import 'package:flutter/foundation.dart';

/// Respuesta de `GET /api/obligaciones/calendario`.
///
/// Escrito a mano y no con freezed: tiene una lista, y freezed 3.2.5 genera
/// codigo que no compila con campos de coleccion (CLAUDE.md, seccion 7).
@immutable
class ObligationCalendarDto {
  /// Crea el DTO.
  const ObligationCalendarDto({
    required this.obligations,
    this.coveredUntil,
  });

  /// Lee la respuesta. Una obligacion que no es un objeto se descarta.
  factory ObligationCalendarDto.fromJson(
    Map<String, dynamic> json,
  ) => ObligationCalendarDto(
    coveredUntil: json['cubiertoHasta'] as String?,
    obligations: [
      for (final item in (json['obligaciones'] as List<dynamic>? ?? const []))
        if (item is Map<String, dynamic>) CalendarObligationDto.fromJson(item),
    ],
  );

  /// Ultima fecha de declaracion cargada en el calendario oficial dentro de
  /// la ventana, ISO `yyyy-MM-dd`. `null` si no hay ninguna.
  final String? coveredUntil;

  /// Obligaciones hasta dentro de 12 meses, en el orden del backend. Desde
  /// hoy, o desde el `desde` pedido si se pidio.
  final List<CalendarObligationDto> obligations;
}

/// Una obligacion del calendario, tal cual la manda `tax-account-service`.
@immutable
class CalendarObligationDto {
  /// Crea el DTO.
  const CalendarObligationDto({
    this.impuesto,
    this.nombre,
    this.periodo,
    this.porcion,
    this.fechaVencimiento,
    this.fechaDeclaracion,
    this.diasRestantes,
    this.prioridad,
    this.montoEstimado,
    this.pagado = false,
    this.vencida = false,
  });

  /// Lee una obligacion.
  factory CalendarObligationDto.fromJson(Map<String, dynamic> json) =>
      CalendarObligationDto(
        impuesto: json['impuesto'] as String?,
        nombre: json['nombre'] as String?,
        periodo: json['periodo'] as String?,
        porcion: (json['porcion'] as num?)?.toInt(),
        fechaVencimiento: json['fechaVencimiento'] as String?,
        fechaDeclaracion: json['fechaDeclaracion'] as String?,
        diasRestantes: (json['diasRestantes'] as num?)?.toInt(),
        prioridad: json['prioridad'] as String?,
        montoEstimado: json['montoEstimado'] as num?,
        pagado: json['pagado'] == true,
        vencida: json['vencida'] == true,
      );

  /// Codigo del impuesto: `30` es IVA; `28` y `29`, la renta estimada.
  final String? impuesto;

  /// Nombre con el codigo delante: `30-IMPUESTO AL VALOR AGREGADO`.
  final String? nombre;

  /// Periodo `YYYYMM`, o `null`.
  final String? periodo;

  /// Numero dentro del periodo (la renta estimada tiene varias), o `null`.
  final int? porcion;

  /// Fecha tope de pago, ISO `yyyy-MM-dd`.
  final String? fechaVencimiento;

  /// Fecha de declaracion, ISO `yyyy-MM-dd`. Hoy coincide con la de pago.
  final String? fechaDeclaracion;

  /// Dias desde hoy hasta [fechaVencimiento]; `0` vence hoy.
  final int? diasRestantes;

  /// `ALTA` (0 a 7 dias), `MEDIA` (8 a 15) o `BAJA`. `null` si [pagado].
  final String? prioridad;

  /// Lo que falta pagar si ya esta declarada, o lo pagado si [pagado].
  /// `null` sin declaracion, y siempre fuera de los impuestos 28, 29 y 30.
  final num? montoEstimado;

  /// `true` sin compromisos pendientes y con al menos uno pagado.
  final bool pagado;

  /// `true` si es IVA o ISLR (30, 28 o 29), no esta pagada y su
  /// [fechaVencimiento] ya paso. Solo puede serlo si se pidio con `desde`:
  /// sin el, el calendario empieza hoy. Ausente cuenta como `false`.
  final bool vencida;
}
