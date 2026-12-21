import 'package:freezed_annotation/freezed_annotation.dart';

part 'corporate_record.freezed.dart';

/// El expediente societario de la empresa de la sesion, listo para mostrar.
///
/// Sale de `GET /api/taxpayers/companies/me/corporate-record` (backend,
/// 2026-11-16). Cada campo es `null` cuando el padron no lo tiene: no es un
/// error, y la pantalla muestra «No disponible». Los textos ya vienen
/// armados por el mapeo de `data` (fecha, domicilio, ejercicio, capital).
@freezed
abstract class CorporateRecord with _$CorporateRecord {
  /// Crea el expediente.
  const factory CorporateRecord({
    /// Razon social.
    String? legalName,

    /// RIF juridico, formateado (`J123456789`).
    String? taxId,

    /// Tipo de sociedad, como lo escribe el padron.
    String? companyType,

    /// Oficina del Registro Mercantil.
    String? registryOffice,

    /// Tomo y numero: `12-A, número 34`.
    String? volumeAndNumber,

    /// Fecha de inscripcion en el Registro Mercantil, `dd/mm/aaaa`.
    String? registeredOn,

    /// Domicilio fiscal en una linea.
    String? fiscalAddress,

    /// Actividad economica con su CIIU: `VENTA AL POR MENOR (CIIU 4711)`.
    String? mainActivity,

    /// Ejercicio fiscal sin año: `1 de enero al 31 de diciembre`.
    String? fiscalYear,

    /// Oficina del SENIAT de adscripcion.
    String? adscriptionOffice,

    /// Capital suscrito en bolivares: `Bs. 19.515,00`. `null` cuando SAREN
    /// no lo dio.
    String? subscribedCapital,
  }) = _CorporateRecord;
}
