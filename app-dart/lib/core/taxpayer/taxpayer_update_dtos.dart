import 'package:freezed_annotation/freezed_annotation.dart';

/// DTOs de `addresses/me` de `tax-payer`: la lectura y la escritura del
/// domicilio propio. Las de `phones/me` y `email/me` se fueron con esas rutas
/// (retiradas por backend el 2026-11-11).
///
/// Escritos a mano y no con freezed por la misma razon que
/// `SaimeTransactionDto`: casi todo es opcional —el padron omite los campos en
/// blanco— y los cuerpos de escritura tienen que **omitir** lo vacio, cosa que
/// se lee mejor explicita.
///
/// Verificado contra dev el 2026-10-01 con una cuenta real: las rutas
/// responden 200 con la forma de abajo, y **la lectura no trae `version`**,
/// aunque la documentacion lo describa (ver `docs/backend-api.md`).

/// Una direccion del padron, tal como la devuelven `GET addresses/me` y
/// `PUT addresses/me`.
///
/// Trae la ubicacion completa —es lo que precarga el formulario de Perfil— y
/// lo que el formulario **no** edita y la escritura tiene que reenviar para no
/// borrarlo: la pagina web y los telefonos.
@immutable
class TaxpayerAddressDto {
  /// Crea el DTO.
  const TaxpayerAddressDto({
    this.id,
    this.fiscal = false,
    this.addressType,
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
    this.primaryPhone,
    this.secondaryPhone,
    this.fax,
    this.email,
    this.webPage,
    this.version,
  });

  /// Deserializa desde JSON, tolerando la ausencia de cualquier campo.
  factory TaxpayerAddressDto.fromJson(Map<String, dynamic> json) =>
      TaxpayerAddressDto(
        id: (json['id'] as num?)?.toInt(),
        fiscal: json['fiscal'] as bool? ?? false,
        addressType: AddressPlaceDto.maybeFromJson(json['addressType']),
        state: AddressPlaceDto.maybeFromJson(json['state']),
        municipality: AddressPlaceDto.maybeFromJson(json['municipality']),
        parish: AddressPlaceDto.maybeFromJson(json['parish']),
        city: AddressPlaceDto.maybeFromJson(json['city']),
        road: AddressPartDto.maybeFromJson(json['road']),
        building: AddressPartDto.maybeFromJson(json['building']),
        premises: AddressPartDto.maybeFromJson(json['premises']),
        sector: AddressPartDto.maybeFromJson(json['sector']),
        reference: json['reference'] as String?,
        postalCode: json['postalCode'] as String?,
        primaryPhone: json['primaryPhone'] as String?,
        secondaryPhone: json['secondaryPhone'] as String?,
        fax: json['fax'] as String?,
        email: json['email'] as String?,
        webPage: json['webPage'] as String?,
        version: json['version'],
      );

  /// Identificador de la fila en el padron.
  final int? id;

  /// `true` en el domicilio fiscal, que es la unica fila que se escribe.
  final bool fiscal;

  /// Tipo de direccion del catalogo `tipos-direccion`: `00` domicilio
  /// fiscal, `02` sucursal comercial. Lo usan los Establecimientos de la
  /// empresa para distinguir la sede de las sucursales.
  final AddressPlaceDto? addressType;

  /// Estado.
  final AddressPlaceDto? state;

  /// Municipio, con codigo relativo al estado.
  final AddressPlaceDto? municipality;

  /// Parroquia, con codigo relativo al municipio.
  final AddressPlaceDto? parish;

  /// Ciudad, con codigo relativo a la parroquia.
  final AddressPlaceDto? city;

  /// Via: tipo del catalogo y nombre escrito por la persona.
  final AddressPartDto? road;

  /// Edificacion.
  final AddressPartDto? building;

  /// Local. `00` es "No aplica".
  final AddressPartDto? premises;

  /// Sector.
  final AddressPartDto? sector;

  /// Punto de referencia.
  final String? reference;

  /// Codigo postal, que es tambien el codigo de la zona postal.
  final String? postalCode;

  /// Telefono principal.
  final String? primaryPhone;

  /// Telefono secundario. El padron lo guarda como texto libre
  /// (`0416-5371047`), asi que se reenvia tal cual.
  final String? secondaryPhone;

  /// Fax.
  final String? fax;

  /// Correo de contacto de esa direccion.
  final String? email;

  /// Pagina web. El formulario no la pide, pero la escritura la reemplaza:
  /// hay que reenviarla para no borrarla.
  final String? webPage;

  /// Huella de la fila para detectar escrituras concurrentes (409).
  ///
  /// `Object?` y no un tipo concreto: la documentacion la describe como un
  /// hash, dev no la devuelve todavia, y lo unico que se hace con ella es
  /// devolverla tal cual llego.
  final Object? version;
}

/// Un nivel geografico de una direccion: `{"code": "01", "description":
/// "DISTRITO CAPITAL"}`.
@immutable
class AddressPlaceDto {
  /// Crea el nivel.
  const AddressPlaceDto({this.code, this.description});

  /// Deserializa, o `null` si [json] no es un objeto.
  static AddressPlaceDto? maybeFromJson(Object? json) => json is Map
      ? AddressPlaceDto(
          code: json['code'] as String?,
          description: json['description'] as String?,
        )
      : null;

  /// Codigo del catalogo geografico.
  final String? code;

  /// Nombre legible.
  final String? description;
}

/// Una parte de la direccion que el padron guarda como tipo + nombre:
/// `{"typeCode": "02", "name": "LIBERTADOR"}`.
///
/// No es un catalogo: [typeCode] sale de la tabla de tipos, pero [name] lo
/// escribio una persona y no se puede volver a derivar.
@immutable
class AddressPartDto {
  /// Crea la parte.
  const AddressPartDto({this.typeCode, this.name});

  /// Deserializa, o `null` si [json] no es un objeto.
  static AddressPartDto? maybeFromJson(Object? json) => json is Map
      ? AddressPartDto(
          typeCode: json['typeCode'] as String?,
          name: json['name'] as String?,
        )
      : null;

  /// Codigo del catalogo de tipos: `02` es avenida.
  final String? typeCode;

  /// Nombre escrito por la persona.
  final String? name;
}

/// Cuerpo de `PUT /api/taxpayers/addresses/me`.
///
/// **Es un reemplazo de la ubicacion:** lo que no viaja se guarda vacio. Los
/// cuatro codigos geograficos son obligatorios (400 sin ellos) y los de tipo
/// son los numericos de los catalogos, no siglas: `02` es avenida.
@immutable
class UpdateFiscalAddressRequestDto {
  /// Crea el cuerpo.
  const UpdateFiscalAddressRequestDto({
    required this.stateCode,
    required this.municipalityCode,
    required this.parishCode,
    required this.cityCode,
    this.roadTypeCode,
    this.roadName,
    this.buildingTypeCode,
    this.buildingName,
    this.premisesTypeCode,
    this.premisesName,
    this.sectorTypeCode,
    this.sectorName,
    this.reference,
    this.postalCode,
    this.webPage,
    this.version,
  });

  /// Codigo del estado.
  final String stateCode;

  /// Codigo del municipio.
  final String municipalityCode;

  /// Codigo de la parroquia (dos digitos).
  final String parishCode;

  /// Codigo de la ciudad (tres digitos).
  final String cityCode;

  /// Codigo del tipo de via.
  final String? roadTypeCode;

  /// Nombre de la via, escrito por la persona.
  final String? roadName;

  /// Codigo del tipo de edificacion.
  final String? buildingTypeCode;

  /// Nombre de la edificacion.
  final String? buildingName;

  /// Codigo del tipo de local. `00` es "No aplica".
  final String? premisesTypeCode;

  /// Nombre del local.
  final String? premisesName;

  /// Codigo del tipo de sector.
  final String? sectorTypeCode;

  /// Nombre del sector.
  final String? sectorName;

  /// Punto de referencia.
  final String? reference;

  /// Codigo postal.
  final String? postalCode;

  /// Pagina web, reenviada desde la lectura.
  final String? webPage;

  /// Huella de la lectura, si el backend la dio. Ver [TaxpayerAddressDto].
  final Object? version;

  /// Serializa omitiendo lo vacio: el padron rellena los nulos con un espacio
  /// y no hay diferencia entre mandar `""` y no mandar nada.
  Map<String, dynamic> toJson() => {
    'stateCode': stateCode,
    'municipalityCode': municipalityCode,
    'parishCode': parishCode,
    'cityCode': cityCode,
    ..._nonEmpty({
      'roadTypeCode': roadTypeCode,
      'roadName': roadName,
      'buildingTypeCode': buildingTypeCode,
      'buildingName': buildingName,
      'premisesTypeCode': premisesTypeCode,
      'premisesName': premisesName,
      'sectorTypeCode': sectorTypeCode,
      'sectorName': sectorName,
      'reference': reference,
      'postalCode': postalCode,
      'webPage': webPage,
    }),
    if (version != null) 'version': version,
  };
}

/// Cuerpo de `POST /api/taxpayers/addresses/me/others` y de
/// `PUT /api/taxpayers/addresses/me/others/{id}` (B-30, 2026-11-30).
///
/// Es la misma ubicacion que [UpdateFiscalAddressRequestDto] mas el tipo de
/// direccion. El `PUT` tambien es un reemplazo: viaja la ubicacion completa.
@immutable
class OtherAddressRequestDto {
  /// Crea el cuerpo.
  const OtherAddressRequestDto({
    required this.addressTypeCode,
    required this.location,
  });

  /// Tipo de la tabla de B-30: `01` a `05` o `91`. Nunca `00`.
  final String addressTypeCode;

  /// La ubicacion, con las mismas reglas que la del domicilio fiscal.
  final UpdateFiscalAddressRequestDto location;

  /// Serializa la ubicacion y agrega el tipo.
  Map<String, dynamic> toJson() => {
    ...location.toJson(),
    'addressTypeCode': addressTypeCode,
  };
}

/// Quita las entradas nulas o en blanco.
Map<String, dynamic> _nonEmpty(Map<String, String?> fields) => {
  for (final MapEntry(:key, :value) in fields.entries)
    if (value != null && value.trim().isNotEmpty) key: value,
};
