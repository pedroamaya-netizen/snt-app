import 'package:flutter/foundation.dart';

/// `GET /api/taxpayers/companies/me/corporate-record`.
///
/// Contrato en `docs/expediente-societario-mobile.md` (backend, 2026-11-16):
/// todos los campos vienen siempre y lo que el padron no tiene llega como
/// `null`, tambien los grupos completos (`fiscalAddress`, `economicActivity`,
/// `fiscalYear`). Escrito a mano, como el resto de los DTO de empresa: la
/// lectura tolera tipos inesperados en vez de romper la pantalla.
@immutable
class CorporateRecordDto {
  /// Crea el DTO.
  const CorporateRecordDto({
    this.legalName,
    this.rif,
    this.companyType,
    this.registryOffice,
    this.volume,
    this.number,
    this.incorporationDate,
    this.fiscalAddress,
    this.economicActivity,
    this.fiscalYear,
    this.adscriptionOffice,
    this.subscribedCapital,
    this.subscribedCapitalAvailable = false,
  });

  /// Lee la respuesta. Un grupo que no es un objeto se toma como ausente.
  factory CorporateRecordDto.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(Object? value) =>
        value is Map<String, dynamic> ? value : null;
    final address = map(json['fiscalAddress']);
    final activity = map(json['economicActivity']);
    final year = map(json['fiscalYear']);
    return CorporateRecordDto(
      legalName: _string(json['legalName']),
      rif: _string(json['rif']),
      companyType: _string(json['companyType']),
      registryOffice: _string(json['registryOffice']),
      volume: _string(json['volume']),
      number: _string(json['number']),
      incorporationDate: _string(json['incorporationDate']),
      fiscalAddress: address == null
          ? null
          : CorporateAddressDto.fromJson(address),
      economicActivity: activity == null
          ? null
          : CorporateActivityDto(
              code: _string(activity['code']),
              description: _string(activity['description']),
            ),
      fiscalYear: year == null
          ? null
          : FiscalYearDto(
              startDay: _int(year['startDay']),
              startMonth: _int(year['startMonth']),
              endDay: _int(year['endDay']),
              endMonth: _int(year['endMonth']),
            ),
      adscriptionOffice: _string(json['adscriptionOffice']),
      subscribedCapital: _string(json['subscribedCapital']),
      subscribedCapitalAvailable: json['subscribedCapitalAvailable'] == true,
    );
  }

  /// Razon social.
  final String? legalName;

  /// RIF sin guiones (`J123456789`).
  final String? rif;

  /// Tipo de sociedad (`COMPAÑIA ANONIMA`).
  final String? companyType;

  /// Oficina del Registro Mercantil.
  final String? registryOffice;

  /// Tomo del registro.
  final String? volume;

  /// Numero del registro.
  final String? number;

  /// Fecha de inscripcion, `YYYY-MM-DD`.
  final String? incorporationDate;

  /// Domicilio fiscal; cada parte puede ser `null`.
  final CorporateAddressDto? fiscalAddress;

  /// Actividad economica. El servidor la manda completa o `null`.
  final CorporateActivityDto? economicActivity;

  /// Ejercicio fiscal sin año.
  final FiscalYearDto? fiscalYear;

  /// Oficina del SENIAT de adscripcion.
  final String? adscriptionOffice;

  /// Capital suscrito tal como lo entrega SAREN: cadena sin moneda ni
  /// formato (`"19515.00"`).
  final String? subscribedCapital;

  /// `true` si SAREN dio el capital. Sin el, el capital no se muestra.
  final bool subscribedCapitalAvailable;
}

/// `fiscalAddress`.
@immutable
class CorporateAddressDto {
  /// Crea el DTO.
  const CorporateAddressDto({
    this.state,
    this.municipality,
    this.parish,
    this.city,
    this.road,
    this.building,
    this.premises,
    this.sector,
    this.reference,
    this.postalCode,
  });

  /// Lee el grupo.
  factory CorporateAddressDto.fromJson(Map<String, dynamic> json) =>
      CorporateAddressDto(
        state: _string(json['state']),
        municipality: _string(json['municipality']),
        parish: _string(json['parish']),
        city: _string(json['city']),
        road: _string(json['road']),
        building: _string(json['building']),
        premises: _string(json['premises']),
        sector: _string(json['sector']),
        reference: _string(json['reference']),
        postalCode: _string(json['postalCode']),
      );

  /// Estado.
  final String? state;

  /// Municipio.
  final String? municipality;

  /// Parroquia.
  final String? parish;

  /// Ciudad.
  final String? city;

  /// Via, con su tipo (`AV. PRINCIPAL`).
  final String? road;

  /// Edificacion, con su tipo (`EDIF. SOL`).
  final String? building;

  /// Local (`PISO 2`).
  final String? premises;

  /// Sector o urbanizacion.
  final String? sector;

  /// Punto de referencia.
  final String? reference;

  /// Codigo postal.
  final String? postalCode;
}

/// `economicActivity`.
@immutable
class CorporateActivityDto {
  /// Crea el DTO.
  const CorporateActivityDto({this.code, this.description});

  /// Codigo CIIU.
  final String? code;

  /// Descripcion de la actividad.
  final String? description;
}

/// `fiscalYear`: dia y mes de inicio (el dia siguiente al cierre) y de
/// cierre.
@immutable
class FiscalYearDto {
  /// Crea el DTO.
  const FiscalYearDto({
    this.startDay,
    this.startMonth,
    this.endDay,
    this.endMonth,
  });

  /// Dia de inicio.
  final int? startDay;

  /// Mes de inicio, 1 a 12.
  final int? startMonth;

  /// Dia de cierre.
  final int? endDay;

  /// Mes de cierre, 1 a 12.
  final int? endMonth;
}

/// Un texto, o `null`. Un numero se lee como texto: el capital es una cadena
/// en el contrato, pero no se pierde si un dia llega como numero JSON.
String? _string(Object? value) => switch (value) {
  final String text => text,
  final num number => number.toString(),
  _ => null,
};

int? _int(Object? value) => value is num ? value.toInt() : null;
