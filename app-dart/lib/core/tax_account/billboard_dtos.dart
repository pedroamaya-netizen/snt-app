import 'package:flutter/foundation.dart';

/// Respuesta de `GET /api/obligaciones/cartelera`.
///
/// Contrato en `../docs/cartelera-del-contribuyente.md` (guia de backend del
/// 2026-11-15). Escrito a mano y no con freezed: tiene listas, y freezed
/// 3.2.5 genera codigo que no compila con campos de coleccion (CLAUDE.md,
/// seccion 7).
///
/// Las dos listas siempre vienen (vacias como `[]`) y ya ordenadas: la app no
/// las reordena.
@immutable
class TaxBillboardDto {
  /// Crea el DTO.
  const TaxBillboardDto({
    required this.porPagar,
    required this.pagadas,
    this.cubiertoHasta,
    this.rif,
  });

  /// Lee la respuesta. Un elemento que no es un objeto se descarta.
  ///
  /// La primera version del servicio llamaba `declaradas` a [porPagar]
  /// (backend la renombro el 2026-11-15, `22f506cc`). Se acepta la clave vieja
  /// mientras dev no tenga la nueva: sin esto, la seccion quedaria vacia sin
  /// ningun error.
  factory TaxBillboardDto.fromJson(Map<String, dynamic> json) =>
      TaxBillboardDto(
        rif: json['rif'] as String?,
        cubiertoHasta: json['cubiertoHasta'] as String?,
        porPagar: [
          for (final item
              in (json['porPagar'] as List<dynamic>? ??
                  json['declaradas'] as List<dynamic>? ??
                  const []))
            if (item is Map<String, dynamic>) BillboardDueDto.fromJson(item),
        ],
        pagadas: [
          for (final item in (json['pagadas'] as List<dynamic>? ?? const []))
            if (item is Map<String, dynamic>) BillboardPaidDto.fromJson(item),
        ],
      );

  /// RIF del titular, leido del padron (el del representado si consulta un
  /// delegado). Puede venir `null`. La app no lo usa: ya conoce la identidad
  /// de la sesion.
  final String? rif;

  /// Ultima fecha de declaracion cargada en el calendario oficial, ISO
  /// `yyyy-MM-dd`, con la misma semantica que en `/calendario`. `null` si no
  /// hay ninguna.
  final String? cubiertoHasta;

  /// Hasta 10 obligaciones **sin pagar**: proximas (vencen en 30 dias) y
  /// vencidas (vencieron en los ultimos 30). Por vencimiento ascendente, asi
  /// que las vencidas van primero.
  final List<BillboardDueDto> porPagar;

  /// Hasta 10 pagos y declaraciones pagadas de los ultimos 30 dias, por fecha
  /// descendente.
  final List<BillboardPaidDto> pagadas;
}

/// Un elemento de `porPagar[]`.
@immutable
class BillboardDueDto {
  /// Crea el DTO.
  const BillboardDueDto({
    this.id,
    this.impuesto,
    this.nombre,
    this.periodo,
    this.porcion,
    this.fechaVencimiento,
    this.diasRestantes,
    this.estado,
    this.prioridad,
    this.montoEstimado,
  });

  /// Lee un elemento.
  factory BillboardDueDto.fromJson(Map<String, dynamic> json) =>
      BillboardDueDto(
        id: json['id'] as String?,
        impuesto: json['impuesto'] as String?,
        nombre: json['nombre'] as String?,
        periodo: json['periodo'] as String?,
        porcion: (json['porcion'] as num?)?.toInt(),
        fechaVencimiento: json['fechaVencimiento'] as String?,
        diasRestantes: (json['diasRestantes'] as num?)?.toInt(),
        estado: json['estado'] as String?,
        prioridad: json['prioridad'] as String?,
        montoEstimado: json['montoEstimado'] as num?,
      );

  /// Identificador opaco y estable (`OBLIGACION-28-202611-2`). Se usa como
  /// clave y no se interpreta. `null` en la primera version del servicio.
  final String? id;

  /// Codigo del impuesto: `25`, `26`, `28`, `29`, `30`, `35` o `74`.
  final String? impuesto;

  /// Nombre con el codigo delante (`30-IMPUESTO AL VALOR AGREGADO`), o sin
  /// el (`DECLARACION ESTIMADA ISLR PERSONAS NATURALES`). No se muestra tal
  /// cual: ver `taxLabelFor`.
  final String? nombre;

  /// Periodo `YYYYMM`, o `null`.
  final String? periodo;

  /// Porcion de pago; `null` si el impuesto no se fracciona.
  final int? porcion;

  /// Fecha de vencimiento, ISO `yyyy-MM-dd`.
  final String? fechaVencimiento;

  /// Dias de calendario desde hoy (Caracas) hasta [fechaVencimiento];
  /// negativo si ya vencio.
  final int? diasRestantes;

  /// `PROXIMA` o `VENCIDA`.
  final String? estado;

  /// `ALTA` (0 a 7 dias), `MEDIA` (8 a 15) o `BAJA` (16 a 30). Siempre
  /// `null` en una `VENCIDA`.
  final String? prioridad;

  /// Lo que falta pagar si ya esta declarada; `null` sin declaracion.
  final num? montoEstimado;
}

/// Un elemento de `pagadas[]`.
@immutable
class BillboardPaidDto {
  /// Crea el DTO.
  const BillboardPaidDto({
    this.id,
    this.origen,
    this.impuesto,
    this.nombre,
    this.periodo,
    this.porcion,
    this.fecha,
    this.monto,
  });

  /// Lee un elemento.
  factory BillboardPaidDto.fromJson(Map<String, dynamic> json) =>
      BillboardPaidDto(
        id: json['id'] as String?,
        origen: json['origen'] as String?,
        impuesto: json['impuesto'] as String?,
        nombre: json['nombre'] as String?,
        periodo: json['periodo'] as String?,
        porcion: (json['porcion'] as num?)?.toInt(),
        fecha: json['fecha'] as String?,
        monto: json['monto'] as num?,
      );

  /// Identificador opaco (`PAGO-339739710`, `DECLARACION-348336239`). Es el
  /// de la fila mas reciente: **cambia** si llega un pago mas nuevo o una
  /// sustitutiva. Solo sirve como clave de la lista.
  final String? id;

  /// `PAGO` o `DECLARACION`. Un `PAGO` oculta la `DECLARACION` del mismo
  /// impuesto y periodo (backend, 2026-11-15), asi que no se repiten.
  final String? origen;

  /// Codigo del impuesto.
  final String? impuesto;

  /// Nombre del impuesto, como en [BillboardDueDto.nombre].
  final String? nombre;

  /// Periodo `YYYYMM`, o `null`.
  final String? periodo;

  /// Porcion pagada. Siempre `null` en una `DECLARACION`.
  final int? porcion;

  /// Fecha del pago o de la declaracion, ISO `yyyy-MM-dd`.
  final String? fecha;

  /// Monto pagado. Siempre `null` en una `DECLARACION`: es un hecho sin
  /// monto, y la app no muestra uno.
  final num? monto;
}
