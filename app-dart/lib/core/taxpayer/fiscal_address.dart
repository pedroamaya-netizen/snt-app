import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

part 'fiscal_address.freezed.dart';

/// El domicilio fiscal tal como lo pide el padron.
///
/// Cada parte de la direccion es un par tipo + nombre ("CALLE" + "9 Corta")
/// porque asi la guarda `T_DIRECCION_CONTRIBUYENTE`, y la geografia son cinco
/// selectores encadenados con su codigo. Los obligatorios los impone
/// [hasRequiredFields], no el tipo: un domicilio a medio llenar tiene que
/// poder existir mientras el usuario elige.
@freezed
abstract class FiscalAddress with _$FiscalAddress {
  /// Crea el domicilio.
  const factory FiscalAddress({
    CatalogOption? state,
    CatalogOption? municipality,
    CatalogOption? parish,
    CatalogOption? city,
    CatalogOption? postalZone,
    CatalogOption? sectorType,
    @Default('') String sectorName,
    CatalogOption? roadType,
    @Default('') String roadName,
    CatalogOption? buildingType,
    @Default('') String buildingName,
    CatalogOption? premisesType,
    @Default('') String premisesName,
    @Default('') String reference,
  }) = _FiscalAddress;

  const FiscalAddress._();

  /// `true` si el local no es "No aplica", y entonces lleva nombre.
  bool get hasPremises =>
      premisesType != null &&
      premisesType!.code != CatalogOption.premisesNotApplicable.code;

  /// `true` cuando estan todos los datos que exige `RN-DIR-04`.
  bool get hasRequiredFields =>
      state != null &&
      municipality != null &&
      parish != null &&
      city != null &&
      postalZone != null &&
      sectorType != null &&
      sectorName.trim().isNotEmpty &&
      roadType != null &&
      roadName.trim().isNotEmpty &&
      buildingType != null &&
      buildingName.trim().isNotEmpty &&
      premisesType != null &&
      (!hasPremises || premisesName.trim().isNotEmpty);

  /// Direccion en una linea, para la revision y el resumen.
  ///
  /// Las partes vacias se descartan en vez de dejar comas seguidas, y
  /// "No aplica" no se escribe: es la ausencia de local, no un local.
  String get oneLine => [
    _pair(roadType, roadName),
    _pair(buildingType, buildingName),
    if (hasPremises) _pair(premisesType, premisesName),
    _pair(sectorType, sectorName),
    parish?.label ?? '',
    municipality?.label ?? '',
    city?.label ?? '',
    state?.label ?? '',
    if (postalZone != null) 'CP ${postalZone!.label}',
  ].where((part) => part.trim().isNotEmpty).join(', ');

  /// `true` si [other] es el mismo domicilio, aunque cambien los rotulos.
  ///
  /// Compara codigos y textos, no rotulos: el domicilio que precarga el
  /// padron trae el texto de su fila y el formulario lo reemplaza por el del
  /// catalogo, y eso no es mudarse. Los textos se comparan sin espacios de
  /// borde ni caja. Sin local, el nombre del local no cuenta.
  bool sameAs(FiscalAddress other) {
    String? code(CatalogOption? option) => option?.code;
    String text(String value) => value.trim().toUpperCase();
    String premises(FiscalAddress address) =>
        address.hasPremises ? text(address.premisesName) : '';

    return code(state) == code(other.state) &&
        code(municipality) == code(other.municipality) &&
        code(parish) == code(other.parish) &&
        code(city) == code(other.city) &&
        code(postalZone) == code(other.postalZone) &&
        code(sectorType) == code(other.sectorType) &&
        code(roadType) == code(other.roadType) &&
        code(buildingType) == code(other.buildingType) &&
        code(premisesType) == code(other.premisesType) &&
        text(sectorName) == text(other.sectorName) &&
        text(roadName) == text(other.roadName) &&
        text(buildingName) == text(other.buildingName) &&
        premises(this) == premises(other) &&
        text(reference) == text(other.reference);
  }

  static String _pair(CatalogOption? type, String name) => [
    type?.label ?? '',
    name.trim(),
  ].where((part) => part.isNotEmpty).join(' ');
}
