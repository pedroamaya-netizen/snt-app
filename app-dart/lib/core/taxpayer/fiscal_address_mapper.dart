import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';

/// Los cuatro catalogos de tipos con los que se traducen los `typeCode` de la
/// fila a algo legible.
typedef AddressTypeCatalogs = ({
  List<CatalogOption> roads,
  List<CatalogOption> buildings,
  List<CatalogOption> premises,
  List<CatalogOption> sectors,
});

/// Mapeo de la fila del padron al domicilio que edita el formulario.
extension TaxpayerAddressDtoMapper on TaxpayerAddressDto {
  /// El domicilio con los mismos codigos que el formulario envia, listo para
  /// precargarlo.
  ///
  /// La geografia trae su descripcion; los tipos solo traen el codigo, asi que
  /// su texto sale de [types]. Un codigo que el catalogo no publica se
  /// conserva con el codigo como texto: perderlo cambiaria la direccion al
  /// guardar sin que nadie lo pidiera. La zona postal no tiene descripcion:
  /// su codigo es el codigo postal, igual que en el catalogo.
  ///
  /// El padron rellena los vacios con un espacio; aca un valor en blanco es
  /// un valor ausente.
  FiscalAddress toFiscalAddress({required AddressTypeCatalogs types}) {
    final postal = _clean(postalCode);
    return FiscalAddress(
      state: _place(state),
      municipality: _place(municipality),
      parish: _place(parish),
      city: _place(city),
      postalZone: postal == null
          ? null
          : CatalogOption(code: postal, label: postal),
      sectorType: _type(sector, types.sectors),
      sectorName: _clean(sector?.name) ?? '',
      roadType: _type(road, types.roads),
      roadName: _clean(road?.name) ?? '',
      buildingType: _type(building, types.buildings),
      buildingName: _clean(building?.name) ?? '',
      premisesType: _type(premises, types.premises),
      premisesName: _clean(premises?.name) ?? '',
      reference: _clean(reference) ?? '',
    );
  }
}

CatalogOption? _place(AddressPlaceDto? place) {
  final code = _clean(place?.code);
  if (code == null) return null;
  return CatalogOption(code: code, label: _clean(place?.description) ?? code);
}

CatalogOption? _type(AddressPartDto? part, List<CatalogOption> catalog) {
  final code = _clean(part?.typeCode);
  if (code == null) return null;
  for (final option in catalog) {
    if (option.code == code) return option;
  }
  return CatalogOption(code: code, label: code);
}

String? _clean(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Mapeo del domicilio del formulario al cuerpo de las escrituras.
extension FiscalAddressRequestMapper on FiscalAddress {
  /// La ubicacion lista para `PUT addresses/me` o `addresses/me/others`, o
  /// `null` si falta un codigo geografico obligatorio (estado, municipio,
  /// parroquia o ciudad): el servidor responderia 400.
  ///
  /// [webPage] y [version] vienen de la fila leida antes: la escritura
  /// reemplaza y sin ellos se borrarian.
  UpdateFiscalAddressRequestDto? toLocationRequest({
    String? webPage,
    Object? version,
  }) {
    final state = this.state;
    final municipality = this.municipality;
    final parish = this.parish;
    final city = this.city;
    if (state == null ||
        municipality == null ||
        parish == null ||
        city == null) {
      return null;
    }
    return UpdateFiscalAddressRequestDto(
      stateCode: state.code,
      municipalityCode: municipality.code,
      parishCode: parish.code,
      cityCode: city.code,
      roadTypeCode: roadType?.code,
      roadName: roadName.trim(),
      buildingTypeCode: buildingType?.code,
      buildingName: buildingName.trim(),
      premisesTypeCode: premisesType?.code,
      // "No aplica" no lleva nombre, aunque haya quedado uno escrito de antes
      // de elegirlo.
      premisesName: hasPremises ? premisesName.trim() : '',
      sectorTypeCode: sectorType?.code,
      sectorName: sectorName.trim(),
      reference: reference.trim(),
      // La zona postal no trae descripcion: su codigo es el codigo postal.
      postalCode: postalZone?.code,
      webPage: webPage,
      version: version,
    );
  }
}
