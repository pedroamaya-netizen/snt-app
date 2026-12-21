import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/features/company/data/corporate_record_api.dart';
import 'package:seniat/features/company/data/corporate_record_dto.dart';
import 'package:seniat/features/company/domain/corporate_record_repository.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';

/// Mapeo del expediente a lo que muestra la pantalla.
///
/// El padron rellena los vacios con blancos: un texto en blanco es un dato
/// ausente, y la pantalla dice «No disponible».
extension CorporateRecordMapping on CorporateRecordDto {
  /// El expediente de dominio.
  CorporateRecord toRecord() => CorporateRecord(
    legalName: collapseSpaces(legalName),
    taxId: switch (collapseSpaces(rif)) {
      final rif? => formatRif(rif),
      null => null,
    },
    companyType: collapseSpaces(companyType),
    registryOffice: collapseSpaces(registryOffice),
    volumeAndNumber: volumeAndNumberText(volume, number),
    registeredOn: isoDateText(incorporationDate),
    fiscalAddress: fiscalAddress?.oneLine(),
    mainActivity: economicActivity?.text(),
    fiscalYear: fiscalYear?.text(),
    adscriptionOffice: collapseSpaces(adscriptionOffice),
    subscribedCapital: subscribedCapitalAvailable
        ? capitalText(subscribedCapital)
        : null,
  );
}

/// El domicilio en una linea.
extension CorporateAddressText on CorporateAddressDto {
  /// En el orden de `FiscalAddress.oneLine`, el del resto de la app: via,
  /// edificacion, local, sector, parroquia, municipio, ciudad, estado y
  /// codigo postal. La referencia no va, igual que alla. `null` si no queda
  /// ninguna parte.
  String? oneLine() {
    final postal = collapseSpaces(postalCode);
    final parts = [
      for (final part in [
        road,
        building,
        premises,
        sector,
        parish,
        municipality,
        city,
        state,
      ])
        ?collapseSpaces(part),
      if (postal != null) 'CP $postal',
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// La actividad con su codigo.
extension CorporateActivityText on CorporateActivityDto {
  /// `VENTA AL POR MENOR (CIIU 4711)`; sin descripcion, `CIIU 4711`.
  String? text() {
    final name = collapseSpaces(description);
    final ciiu = collapseSpaces(code);
    return switch ((name, ciiu)) {
      (final name?, final ciiu?) => '$name (CIIU $ciiu)',
      (final name?, null) => name,
      (null, final ciiu?) => 'CIIU $ciiu',
      (null, null) => null,
    };
  }
}

/// El ejercicio como rango de dia y mes.
extension FiscalYearText on FiscalYearDto {
  /// `1 de enero al 31 de diciembre`. `null` si falta un dato o un mes no
  /// existe: un rango a medias no se inventa.
  String? text() {
    final start = _dayOfMonth(startDay, startMonth);
    final end = _dayOfMonth(endDay, endMonth);
    if (start == null || end == null) return null;
    return '$start al $end';
  }
}

/// `12-A, número 34`, como el diseño. Con uno solo, ese; sin ninguno,
/// `null`.
String? volumeAndNumberText(String? volume, String? number) {
  final tome = collapseSpaces(volume);
  final entry = collapseSpaces(number);
  return switch ((tome, entry)) {
    (final tome?, final entry?) => '$tome, número $entry',
    (final tome?, null) => tome,
    (null, final entry?) => 'Número $entry',
    (null, null) => null,
  };
}

/// `2015-03-09` → `09/03/2015`. Otra forma se muestra tal cual.
String? isoDateText(String? value) {
  final text = collapseSpaces(value);
  if (text == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) return text;
  return '${match[3]}/${match[2]}/${match[1]}';
}

/// `19515.00` → `Bs. 19.515,00`.
///
/// El contrato pide no asumir moneda; Ezequiel decidio el 2026-11-17 que se
/// muestre en bolivares, como el diseño. Una cadena que no es un numero con
/// punto decimal se muestra tal cual: darle formato podria cambiarle el
/// valor.
String? capitalText(String? value) {
  final text = collapseSpaces(value);
  if (text == null) return null;
  if (!RegExp(r'^-?\d+(\.\d+)?$').hasMatch(text)) return text;
  return formatBolivaresAmount(num.parse(text));
}

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String? _dayOfMonth(int? day, int? month) {
  if (day == null || month == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return '$day de ${_months[month - 1]}';
}

/// [CorporateRecordRepository] sobre `tax-payer`.
class ApiCorporateRecordRepository implements CorporateRecordRepository {
  /// Crea el repositorio.
  const ApiCorporateRecordRepository(this._api);

  final CorporateRecordApi _api;

  @override
  Future<Result<CorporateRecord>> record() async {
    try {
      final json = await _api.record() as Map<String, dynamic>;
      return Success(CorporateRecordDto.fromJson(json).toRecord());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// [CorporateRecordRepository] del modo `USE_FAKE_AUTH`.
///
/// **No inventa datos**: devuelve el ejemplo de la guia de backend.
class DemoCorporateRecordRepository implements CorporateRecordRepository {
  /// Crea el repositorio. [latency] simula la red; cero en los tests.
  const DemoCorporateRecordRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada.
  final Duration latency;

  /// El ejemplo de respuesta de la guia (2026-11-16).
  static const example = <String, dynamic>{
    'legalName': 'INVERSIONES EL SOL C.A.',
    'rif': 'J123456789',
    'companyType': 'COMPAÑIA ANONIMA',
    'registryOffice': 'REGISTRO MERCANTIL PRIMERO',
    'volume': '12-A',
    'number': '34',
    'incorporationDate': '2015-03-09',
    'fiscalAddress': {
      'state': 'DISTRITO CAPITAL',
      'municipality': 'LIBERTADOR',
      'parish': 'EL RECREO',
      'city': 'CARACAS',
      'road': 'AV. PRINCIPAL',
      'building': 'EDIF. SOL',
      'premises': 'PISO 2',
      'sector': 'SABANA GRANDE',
      'reference': 'FRENTE A LA PLAZA',
      'postalCode': '1050',
    },
    'economicActivity': {'code': '4711', 'description': 'VENTA AL POR MENOR'},
    'fiscalYear': {
      'startDay': 1,
      'startMonth': 1,
      'endDay': 31,
      'endMonth': 12,
    },
    'adscriptionOffice': 'SECTOR CARACAS',
    'subscribedCapital': '19515.00',
    'subscribedCapitalAvailable': true,
  };

  @override
  Future<Result<CorporateRecord>> record() async {
    await Future<void>.delayed(latency);
    return Success(CorporateRecordDto.fromJson(example).toRecord());
  }
}
