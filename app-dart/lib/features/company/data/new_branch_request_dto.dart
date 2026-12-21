import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

/// Cuerpo de `POST /api/taxpayers/companies/me/branches`, con los nombres
/// del contrato (en español).
///
/// No lleva tipo: el servidor lo fija en `02` (sucursal comercial). Los
/// codigos salen de los mismos catalogos que el domicilio fiscal.
class NewBranchRequestDto {
  /// Crea el cuerpo.
  const NewBranchRequestDto({
    required this.roadType,
    required this.roadName,
    required this.buildingType,
    required this.buildingName,
    required this.premisesType,
    required this.premisesName,
    required this.sectorType,
    required this.sectorName,
    required this.state,
    required this.municipality,
    required this.parish,
    required this.city,
    required this.postalZone,
    this.reference,
    this.phone,
  });

  /// El cuerpo de [address], que tiene que estar completo
  /// ([FiscalAddress.hasRequiredFields]), y del telefono en [phoneDigits].
  ///
  /// Un local «No aplica» viaja con el nombre `NO APLICA`: el servidor exige
  /// un nombre de local aunque el tipo sea `00`, y es el texto con el que el
  /// legado marca lo que no aplica.
  factory NewBranchRequestDto.from(
    FiscalAddress address, {
    String? phoneDigits,
  }) {
    String code(CatalogOption? option) => option?.code ?? '';
    final reference = address.reference.trim();
    final phone = phoneDigits?.trim() ?? '';
    return NewBranchRequestDto(
      roadType: code(address.roadType),
      roadName: address.roadName.trim(),
      buildingType: code(address.buildingType),
      buildingName: address.buildingName.trim(),
      premisesType: code(address.premisesType),
      premisesName: address.hasPremises
          ? address.premisesName.trim()
          : notApplicable,
      sectorType: code(address.sectorType),
      sectorName: address.sectorName.trim(),
      state: code(address.state),
      municipality: code(address.municipality),
      parish: code(address.parish),
      city: code(address.city),
      postalZone: code(address.postalZone),
      reference: reference.isEmpty ? null : reference,
      phone: phone.isEmpty ? null : phone,
    );
  }

  /// Nombre de un local que no aplica.
  static const notApplicable = 'NO APLICA';

  /// `tipoVialidad`.
  final String roadType;

  /// `nombreVialidad`.
  final String roadName;

  /// `tipoEdificacion`.
  final String buildingType;

  /// `nombreEdificacion`.
  final String buildingName;

  /// `tipoLocal`.
  final String premisesType;

  /// `nombreLocal`.
  final String premisesName;

  /// `tipoSector`.
  final String sectorType;

  /// `nombreSector`.
  final String sectorName;

  /// `estado`, 2 caracteres.
  final String state;

  /// `municipio`, 2 caracteres.
  final String municipality;

  /// `parroquia`, 2 caracteres.
  final String parish;

  /// `ciudad`, 3 caracteres.
  final String city;

  /// `zonaPostal`, hasta 5 caracteres.
  final String postalZone;

  /// `referencia`, opcional.
  final String? reference;

  /// `telefonoPrincipal`, solo digitos, opcional.
  final String? phone;

  /// El JSON del contrato. Los opcionales vacios no viajan.
  Map<String, dynamic> toJson() => {
    'tipoVialidad': roadType,
    'nombreVialidad': roadName,
    'tipoEdificacion': buildingType,
    'nombreEdificacion': buildingName,
    'tipoLocal': premisesType,
    'nombreLocal': premisesName,
    'tipoSector': sectorType,
    'nombreSector': sectorName,
    'estado': state,
    'municipio': municipality,
    'parroquia': parish,
    'ciudad': city,
    'zonaPostal': postalZone,
    'referencia': ?reference,
    'telefonoPrincipal': ?phone,
  };
}
