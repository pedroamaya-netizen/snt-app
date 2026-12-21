import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

/// Un domicilio del padron con solo codigos y nombres, como lo devuelve
/// `GET /api/onboarding/process/address` (`direccion`, B-36).
///
/// A diferencia de `addresses/me`, la geografia no trae descripcion: los
/// textos salen de los catalogos con [resolveFiscalAddress].
@immutable
class FiscalAddressCodes {
  /// Crea el domicilio.
  const FiscalAddressCodes({
    this.state,
    this.municipality,
    this.parish,
    this.city,
    this.postalZone,
    this.sectorType,
    this.sectorName,
    this.roadType,
    this.roadName,
    this.buildingType,
    this.buildingName,
    this.premisesType,
    this.premisesName,
    this.reference,
  });

  /// Lee `direccion`. Un valor en blanco es un valor ausente: el padron
  /// rellena con espacios, y «no aplica» llega como `null`.
  factory FiscalAddressCodes.fromJson(Map<String, Object?> json) {
    String? text(String key) {
      final value = json[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return FiscalAddressCodes(
      state: text('estado'),
      municipality: text('municipio'),
      parish: text('parroquia'),
      city: text('ciudad'),
      postalZone: text('zonaPostal'),
      sectorType: text('tipoSector'),
      sectorName: text('nombreSector'),
      roadType: text('tipoVialidad'),
      roadName: text('nombreVialidad'),
      buildingType: text('tipoEdificacion'),
      buildingName: text('nombreEdificacion'),
      premisesType: text('tipoLocal'),
      premisesName: text('nombreLocal'),
      reference: text('referencia'),
    );
  }

  /// Codigo del estado.
  final String? state;

  /// Codigo del municipio, relativo al estado.
  final String? municipality;

  /// Codigo de la parroquia, relativo al municipio.
  final String? parish;

  /// Codigo de la ciudad, relativo a la parroquia.
  final String? city;

  /// Codigo postal: es su propio texto.
  final String? postalZone;

  /// Tipo de sector.
  final String? sectorType;

  /// Nombre del sector.
  final String? sectorName;

  /// Tipo de vialidad.
  final String? roadType;

  /// Nombre de la vialidad.
  final String? roadName;

  /// Tipo de edificacion.
  final String? buildingType;

  /// Nombre de la edificacion. Trae el piso ya compuesto
  /// (`TORRE EJEMPLO PISO 8`) y se conserva asi: la app no tiene campo de
  /// piso y reenviarlo como vino no lo compone dos veces.
  final String? buildingName;

  /// Tipo de local.
  final String? premisesType;

  /// Nombre del local.
  final String? premisesName;

  /// Punto de referencia.
  final String? reference;
}

/// El domicilio de [codes] con los textos de [catalogs], listo para
/// precargar el formulario, o `null` si algun catalogo fallo: entonces el
/// formulario se abre vacio.
///
/// Un codigo que el catalogo no publica se conserva con el codigo como texto,
/// como en `fiscal_address_mapper.dart`: perderlo cambiaria la direccion al
/// guardar. Sin estado no se buscan municipio, parroquia ni ciudad (sus
/// codigos son relativos al padre), y asi en cada nivel.
Future<FiscalAddress?> resolveFiscalAddress(
  AddressCatalogRepository catalogs,
  FiscalAddressCodes codes,
) async {
  final (roads, buildings, premises, sectors) = await (
    catalogs.roadTypes(),
    catalogs.buildingTypes(),
    catalogs.premisesTypes(),
    catalogs.sectorTypes(),
  ).wait;

  final state = codes.state;
  final municipality = codes.municipality;
  final parish = codes.parish;
  final states = state == null ? null : await catalogs.states();
  final municipalities = state == null || municipality == null
      ? null
      : await catalogs.municipalities(state: state);
  final parishes = state == null || municipality == null || parish == null
      ? null
      : await catalogs.parishes(state: state, municipality: municipality);
  final cities =
      state == null ||
          municipality == null ||
          parish == null ||
          codes.city == null
      ? null
      : await catalogs.cities(
          state: state,
          municipality: municipality,
          parish: parish,
        );

  final lists = [
    roads,
    buildings,
    premises,
    sectors,
    ?states,
    ?municipalities,
    ?parishes,
    ?cities,
  ];
  if (lists.any((result) => result is Error)) return null;

  CatalogOption? pick(
    String? code,
    Result<List<CatalogOption>>? catalog,
  ) {
    if (code == null) return null;
    for (final option in catalog?.valueOrNull ?? const <CatalogOption>[]) {
      if (option.code == code) return option;
    }
    return CatalogOption(code: code, label: code);
  }

  final postal = codes.postalZone;
  return FiscalAddress(
    state: pick(state, states),
    municipality: pick(
      municipalities == null ? null : municipality,
      municipalities,
    ),
    parish: pick(parishes == null ? null : parish, parishes),
    city: pick(cities == null ? null : codes.city, cities),
    postalZone: postal == null
        ? null
        : CatalogOption(code: postal, label: postal),
    sectorType: pick(codes.sectorType, sectors),
    sectorName: codes.sectorName ?? '',
    roadType: pick(codes.roadType, roads),
    roadName: codes.roadName ?? '',
    buildingType: pick(codes.buildingType, buildings),
    buildingName: codes.buildingName ?? '',
    premisesType: pick(codes.premisesType, premises),
    premisesName: codes.premisesName ?? '',
    reference: codes.reference ?? '',
  );
}

/// Los campos de `direccion` que se mandan al padron desde el formulario:
/// el domicilio fiscal (`fiscal`, `tipoDireccion` `00`), los codigos y los
/// nombres en mayusculas, como los guarda el padron. Sin telefono ni
/// correo: quien los necesita los agrega.
///
/// Lo comparten el registro de «Soy nuevo» y el domicilio del proceso
/// (`PUT /api/onboarding/process/address`).
Map<String, Object?> padronAddressFields(FiscalAddress address) {
  String up(String value) => value.trim().toUpperCase();
  return {
    'fiscal': true,
    'tipoDireccion': '00',
    'estado': address.state?.code,
    'municipio': address.municipality?.code,
    'parroquia': address.parish?.code,
    'ciudad': address.city?.code,
    'zonaPostal': address.postalZone?.code,
    'tipoSector': address.sectorType?.code,
    'nombreSector': up(address.sectorName),
    'tipoVialidad': address.roadType?.code,
    'nombreVialidad': up(address.roadName),
    'tipoEdificacion': address.buildingType?.code,
    'nombreEdificacion': up(address.buildingName),
    'tipoLocal': address.premisesType?.code,
    'nombreLocal': up(address.premisesName),
    'referencia': up(address.reference),
  };
}
