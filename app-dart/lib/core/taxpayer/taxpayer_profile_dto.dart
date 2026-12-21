import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'taxpayer_profile_dto.freezed.dart';
part 'taxpayer_profile_dto.g.dart';

/// Respuesta de `GET /api/taxpayers/profile/me`.
///
/// **Modela solo lo que la app mapea**, y todo es opcional: el backend omite
/// las secciones que no tiene (una persona juridica no trae `firstName` ni
/// `nationalId`, y ninguna de las cuentas de prueba trae registro mercantil).
///
/// Quedan afuera `companyClass` y `secondaryPhone`. De `taxObligations` se
/// guarda solo si obliga a la retencion del 75 % (ver
/// [vatWithholdingObligationFromJson]); de `personalSignatures`, el primer
/// elemento (ver [firstRegistryOrNull]) y los nombres (ver
/// [signatureNamesFromJson]); y `shareholders` va envuelto en
/// [TaxpayerRelationsDto], escrito a mano: asi ningun DTO freezed tiene
/// colecciones y freezed 3.2.5 genera codigo valido (ver la seccion de
/// trampas de CLAUDE.md).
@freezed
abstract class TaxpayerProfileDto with _$TaxpayerProfileDto {
  /// Crea el DTO.
  const factory TaxpayerProfileDto({
    /// RIF sin guiones.
    String? rif,

    /// Cedula, solo en personas naturales.
    String? nationalId,

    /// Nombres, solo en personas naturales.
    String? firstName,

    /// Apellidos, o la razon social en una persona juridica.
    String? lastName,

    /// Personalidad (`1` natural venezolana, `3` juridica...).
    CodeDescriptionDto? personhood,

    /// Fecha de nacimiento, ISO-8601 (`1980-07-04`). `null` en personas
    /// juridicas y cuando el padron no la tiene.
    String? birthDate,

    /// Nacionalidad registrada en el RIF (`VE`, `VENEZUELA`).
    CodeDescriptionDto? nationality,

    /// Estado civil (`1`, `SOLTERO`).
    CodeDescriptionDto? maritalStatus,

    /// Tipo de sociedad (`01`, `COMPANIA O SOCIEDAD ANONIMA`). Solo
    /// personalidades 3, 5 y 6; `description` es `null` si el codigo no esta
    /// en el catalogo.
    CodeDescriptionDto? companyType,

    /// Correo del contribuyente.
    String? email,

    /// Cierre del ejercicio fiscal, ISO-8601 (`2024-12-31`). Del dato solo
    /// importan el dia y el mes.
    String? fiscalYearEnd,

    /// Emision del certificado de RIF, ISO-8601.
    String? certificateIssuedOn,

    /// Vencimiento del certificado de RIF, ISO-8601.
    String? certificateExpiry,

    /// Numero del comprobante de RIF (`202602Z0000067654536`). Va en el QR de
    /// verificacion.
    String? certificateNumber,

    /// Firma autorizada del comprobante (`1268486930-NVF`): un codigo que el
    /// backend deriva del RIF y que la verificacion del QR recalcula.
    String? authorizedSignature,

    /// Inscripcion en el RIF, ISO-8601. No es la del registro mercantil.
    String? registrationDate,

    /// Ultima actualizacion del expediente, ISO-8601.
    String? lastUpdatedOn,

    /// Clase IVA y condicion que imprime el comprobante.
    VatClassDto? vatClass,

    /// Tipo de contribuyente (`{id, description}`): `00` ordinario, `10`
    /// especial. El comprobante de la web imprime la descripcion
    /// (`CONTRIBUYENTE NO ESPECIAL`).
    VatClassDto? taxpayerType,

    /// Unidad de adscripcion (`GERENCIA REGIONAL DE TRIBUTOS INTERNOS...`).
    String? adscriptionOffice,

    /// Situacion del RIF en el padron (`00`, `CONTRIBUYENTE ACTIVO`), para
    /// mostrarla. Puede venir `null`. Desde tax-payer del 2026-11-30
    /// (`docs/2026-11-30-otras-direcciones-y-situacion-rif.md`, raiz del
    /// workspace).
    CodeDescriptionDto? situation,

    /// Si el RIF esta activo: `true` solo con la situacion `00` o `18`. Es
    /// el dato con que se decide; un codigo desconocido llega como `false`.
    /// `null` si el backend todavia no lo manda, que no es lo mismo que «no
    /// activo».
    bool? rifActive,

    /// Sede de la unidad de adscripcion (`SEDE REGIONAL DE TRIBUTOS
    /// INTERNOS...`). El comprobante la imprime despues de la unidad, tras
    /// una barra.
    String? adscriptionHeadquarters,

    /// `true` si alguna obligacion vigente es la `35`: el comprobante de la
    /// web imprime entonces la retencion del 75 % y no la del 100 %. El
    /// backend ya manda solo las obligaciones vigentes.
    @JsonKey(
      name: 'taxObligations',
      fromJson: vatWithholdingObligationFromJson,
      includeToJson: false,
    )
    @Default(false)
    bool vatWithholdingObligation,

    /// Numero del registro nacional de exportadores, o `null` si el
    /// contribuyente no es exportador.
    @JsonKey(
      name: 'exporterRegistration',
      fromJson: exporterRegistrationNumberFromJson,
      includeToJson: false,
    )
    String? exporterRegistrationNumber,

    /// Domicilio fiscal.
    FiscalAddressDto? fiscalAddress,

    /// Registro mercantil, solo en personalidades 3, 5 y 6.
    CommercialRegistryDto? commercialRegistry,

    /// Primera firma personal. De ahi sale la actividad economica de una
    /// persona natural, que no tiene registro mercantil.
    @JsonKey(
      name: 'personalSignatures',
      fromJson: firstRegistryOrNull,
      includeToJson: false,
    )
    CommercialRegistryDto? firstPersonalSignature,

    /// Nombres de todas las firmas personales, los que lista el comprobante.
    /// Lee la misma clave que [firstPersonalSignature].
    @JsonKey(
      readValue: _readPersonalSignatures,
      fromJson: signatureNamesFromJson,
      includeToJson: false,
    )
    SignatureNamesDto? personalSignatureNames,

    /// Representante legal, solo en personas juridicas. Llega sin
    /// `relationDescription`.
    TaxpayerRelationDto? legalRepresentative,

    /// Socios, directivos y autorizados de una persona juridica. No son solo
    /// accionistas: tambien trae "AUTORIZADO USO INTERNET".
    @JsonKey(fromJson: relationsFromJson, includeToJson: false)
    TaxpayerRelationsDto? shareholders,
  }) = _TaxpayerProfileDto;

  /// Deserializa desde JSON.
  factory TaxpayerProfileDto.fromJson(Map<String, dynamic> json) =>
      _$TaxpayerProfileDtoFromJson(json);
}

/// Par codigo / descripcion de los catalogos del padron.
///
/// **El valor util esta en [description]**: `roadType.description` es
/// `"19 CRUCE CON CALLE 13"`, no el nombre del tipo de via.
@freezed
abstract class CodeDescriptionDto with _$CodeDescriptionDto {
  /// Crea el par.
  const factory CodeDescriptionDto({
    /// Codigo del catalogo. Puede venir `null` con `NO APLICA`.
    String? code,

    /// Texto del catalogo, o el valor en los campos de direccion.
    String? description,
  }) = _CodeDescriptionDto;

  /// Deserializa desde JSON.
  factory CodeDescriptionDto.fromJson(Map<String, dynamic> json) =>
      _$CodeDescriptionDtoFromJson(json);
}

/// Domicilio fiscal, en partes.
@freezed
abstract class FiscalAddressDto with _$FiscalAddressDto {
  /// Crea el domicilio.
  const factory FiscalAddressDto({
    /// Via ("19 CRUCE CON CALLE 13").
    CodeDescriptionDto? roadType,

    /// Edificacion ("TORRE 7 PISO 6").
    CodeDescriptionDto? buildingType,

    /// Local ("6-2"), o `NO APLICA`.
    CodeDescriptionDto? premisesType,

    /// Sector ("CENTRO").
    CodeDescriptionDto? sectorType,

    /// Ciudad.
    CodeDescriptionDto? city,

    /// Municipio.
    CodeDescriptionDto? municipality,

    /// Parroquia.
    CodeDescriptionDto? parish,

    /// Estado.
    CodeDescriptionDto? state,

    /// Codigo postal.
    String? postalCode,

    /// Telefono principal.
    String? primaryPhone,
  }) = _FiscalAddressDto;

  /// Deserializa desde JSON.
  factory FiscalAddressDto.fromJson(Map<String, dynamic> json) =>
      _$FiscalAddressDtoFromJson(json);
}

/// Un dato `{id, description}` del perfil: la clase IVA y el tipo de
/// contribuyente tienen esta forma.
///
/// Clase IVA del contribuyente.
///
/// [id] es la clase fijada al inscribir; [description] es la condicion que
/// imprime el comprobante ("Contribuyente Ordinario del IVA"), que el backend
/// calcula con las obligaciones vigentes y puede faltar aunque venga [id].
@freezed
abstract class VatClassDto with _$VatClassDto {
  /// Crea la clase.
  const factory VatClassDto({
    /// `CLASE_CONTRIBUYENTE_IVA` (`00` ordinario).
    String? id,

    /// Condicion impresa en el comprobante.
    String? description,
  }) = _VatClassDto;

  /// Deserializa desde JSON.
  factory VatClassDto.fromJson(Map<String, dynamic> json) =>
      _$VatClassDtoFromJson(json);
}

/// Registro mercantil de una persona juridica.
@freezed
abstract class CommercialRegistryDto with _$CommercialRegistryDto {
  /// Crea el registro.
  const factory CommercialRegistryDto({
    /// Oficina de registro.
    String? registryOffice,

    /// Numero de documento.
    String? documentNumber,

    /// Codigo CIIU de la actividad economica.
    String? economicActivityCode,

    /// Descripcion de la actividad economica.
    String? economicActivityDescription,

    /// Fecha de inscripcion, ISO-8601.
    String? registrationDate,
  }) = _CommercialRegistryDto;

  /// Deserializa desde JSON.
  factory CommercialRegistryDto.fromJson(Map<String, dynamic> json) =>
      _$CommercialRegistryDtoFromJson(json);
}

/// Primer documento de una lista del padron, o `null`.
///
/// Es el `fromJson` de [TaxpayerProfileDto.firstPersonalSignature]. Lo que
/// no sea una lista que empieza con un objeto cuenta como ausente: es un dato
/// informativo y no vale romper el perfil entero por el.
CommercialRegistryDto? firstRegistryOrNull(Object? json) {
  if (json is! List || json.isEmpty) return null;
  final first = json.first;
  if (first is! Map) return null;
  return CommercialRegistryDto.fromJson(Map<String, dynamic>.from(first));
}

/// Codigo de la obligacion que lleva al comprobante la retencion del 75 %.
const vatWithholdingObligationCode = '35';

/// `fromJson` de [TaxpayerProfileDto.vatWithholdingObligation]: si alguna
/// obligacion de la lista es la [vatWithholdingObligationCode].
///
/// Lo que no sea una lista cuenta como ninguna: es lo mismo que hace la web
/// cuando falta el dato.
bool vatWithholdingObligationFromJson(Object? json) =>
    json is List &&
    json.any(
      (item) =>
          item is Map &&
          '${item['code'] ?? ''}'.trim() == vatWithholdingObligationCode,
    );

/// `fromJson` de [TaxpayerProfileDto.exporterRegistrationNumber]: el
/// `registrationNumber` del objeto, o `null`.
String? exporterRegistrationNumberFromJson(Object? json) {
  if (json is! Map) return null;
  final number = json['registrationNumber'];
  return number is String ? number : null;
}

Object? _readPersonalSignatures(Map<dynamic, dynamic> json, String _) =>
    json['personalSignatures'];

/// Nombres comerciales de las firmas personales.
///
/// **Escrita a mano** con `@immutable`, por lo mismo que
/// [TaxpayerRelationsDto].
@immutable
class SignatureNamesDto {
  /// Crea la lista.
  const SignatureNamesDto(this.names);

  /// Los nombres, en el orden del backend.
  final List<String> names;

  @override
  bool operator ==(Object other) =>
      other is SignatureNamesDto && listEquals(other.names, names);

  @override
  int get hashCode => Object.hashAll(names);
}

/// `fromJson` de [TaxpayerProfileDto.personalSignatureNames].
///
/// Igual que la web: el `commercialName` de cada firma sin espacios ni
/// comillas en los bordes (el padron guarda algunos entre comillas), y sin
/// los vacios. Lo que no sea una lista cuenta como vacia.
SignatureNamesDto signatureNamesFromJson(Object? json) => SignatureNamesDto([
  if (json is List)
    for (final item in json)
      if (item is Map)
        if ('${item['commercialName'] ?? ''}'
                .trim()
                .replaceAll(RegExp(r'^"+|"+$'), '')
                .trim()
            case final name when name.isNotEmpty)
          name,
]);

/// Una persona relacionada con el contribuyente en el padron.
@freezed
abstract class TaxpayerRelationDto with _$TaxpayerRelationDto {
  /// Crea la relacion.
  const factory TaxpayerRelationDto({
    /// RIF sin guiones. Puede ser de una persona o de otra empresa.
    String? rif,

    /// Cedula, sin la letra.
    String? nationalId,

    /// Nombres.
    String? firstName,

    /// Apellidos, o la razon social si es una empresa.
    String? lastName,

    /// Relacion con el contribuyente (`AUTORIZADO USO INTERNET`, `SOCIO`...).
    /// El representante legal llega sin ella.
    String? relationDescription,
  }) = _TaxpayerRelationDto;

  /// Deserializa desde JSON.
  factory TaxpayerRelationDto.fromJson(Map<String, dynamic> json) =>
      _$TaxpayerRelationDtoFromJson(json);
}

/// Lista de [TaxpayerRelationDto].
///
/// **Escrita a mano** con `@immutable`: freezed 3.2.5 genera codigo que no
/// compila para un campo de coleccion, asi que [TaxpayerProfileDto] guarda
/// este envoltorio y no la lista.
@immutable
class TaxpayerRelationsDto {
  /// Crea la lista.
  const TaxpayerRelationsDto(this.items);

  /// Las relaciones, en el orden del backend.
  final List<TaxpayerRelationDto> items;

  @override
  bool operator ==(Object other) =>
      other is TaxpayerRelationsDto && listEquals(other.items, items);

  @override
  int get hashCode => Object.hashAll(items);
}

/// `fromJson` de [TaxpayerProfileDto.shareholders].
///
/// Lo que no sea una lista cuenta como vacia, y se saltean los elementos que
/// no son objetos: es un dato informativo y no vale romper el perfil entero
/// por el.
TaxpayerRelationsDto relationsFromJson(Object? json) => TaxpayerRelationsDto([
  if (json is List)
    for (final item in json)
      if (item is Map)
        TaxpayerRelationDto.fromJson(Map<String, dynamic>.from(item)),
]);
