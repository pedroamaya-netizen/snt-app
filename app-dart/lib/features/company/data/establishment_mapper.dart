import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/core/taxpayer/fiscal_address_mapper.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';

/// Codigo de la sucursal comercial en el catalogo `tipos-direccion`.
const branchAddressType = '02';

/// Mapeo de una direccion del padron a un establecimiento.
extension EstablishmentMapper on TaxpayerAddressDto {
  /// El establecimiento, con la direccion en una linea.
  ///
  /// El padron no guarda un nombre: la sede se llama «Sede principal» y las
  /// demas, por su tipo y su ciudad («Sucursal, Maracay»). [types] traduce
  /// los codigos de via, edificacion, local y sector, igual que en el
  /// domicilio fiscal. [fallbackId] cubre una fila sin `id`.
  Establishment toEstablishment({
    required AddressTypeCatalogs types,
    required String fallbackId,
  }) {
    final kind = fiscal ? 'Principal' : _kindOf(addressType);
    final city = _clean(this.city?.description);
    return Establishment(
      id: id?.toString() ?? fallbackId,
      name: fiscal
          ? 'Sede principal'
          : city == null
          ? kind
          : '$kind, ${_titleCase(city)}',
      isMain: fiscal,
      kind: kind,
      address: toFiscalAddress(types: types).oneLine,
      reference: _clean(reference),
      phone: _clean(primaryPhone),
      email: _clean(email),
    );
  }
}

String _kindOf(AddressPlaceDto? type) {
  if (_clean(type?.code) == branchAddressType) return 'Sucursal';
  final description = _clean(type?.description);
  return description == null ? 'Establecimiento' : sentenceCase(description);
}

/// `SAN CRISTOBAL` pasa a `San Cristobal`; los articulos y preposiciones
/// cortos quedan en minuscula (`Puerto la Cruz`), salvo al inicio.
String _titleCase(String text) {
  const minor = {'de', 'del', 'la', 'las', 'los', 'el', 'y'};
  final words = text.toLowerCase().split(RegExp(r'\s+'));
  return [
    for (final (index, word) in words.indexed)
      if (index > 0 && minor.contains(word))
        word
      else if (word.isEmpty)
        word
      else
        word[0].toUpperCase() + word.substring(1),
  ].join(' ');
}

/// El padron rellena los vacios con un espacio: un valor en blanco es un
/// valor ausente.
String? _clean(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}
