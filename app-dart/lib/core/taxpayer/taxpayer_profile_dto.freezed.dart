// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'taxpayer_profile_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TaxpayerProfileDto implements DiagnosticableTreeMixin {

/// RIF sin guiones.
 String? get rif;/// Cedula, solo en personas naturales.
 String? get nationalId;/// Nombres, solo en personas naturales.
 String? get firstName;/// Apellidos, o la razon social en una persona juridica.
 String? get lastName;/// Personalidad (`1` natural venezolana, `3` juridica...).
 CodeDescriptionDto? get personhood;/// Fecha de nacimiento, ISO-8601 (`1980-07-04`). `null` en personas
/// juridicas y cuando el padron no la tiene.
 String? get birthDate;/// Nacionalidad registrada en el RIF (`VE`, `VENEZUELA`).
 CodeDescriptionDto? get nationality;/// Estado civil (`1`, `SOLTERO`).
 CodeDescriptionDto? get maritalStatus;/// Tipo de sociedad (`01`, `COMPANIA O SOCIEDAD ANONIMA`). Solo
/// personalidades 3, 5 y 6; `description` es `null` si el codigo no esta
/// en el catalogo.
 CodeDescriptionDto? get companyType;/// Correo del contribuyente.
 String? get email;/// Cierre del ejercicio fiscal, ISO-8601 (`2024-12-31`). Del dato solo
/// importan el dia y el mes.
 String? get fiscalYearEnd;/// Emision del certificado de RIF, ISO-8601.
 String? get certificateIssuedOn;/// Vencimiento del certificado de RIF, ISO-8601.
 String? get certificateExpiry;/// Numero del comprobante de RIF (`202602Z0000067654536`). Va en el QR de
/// verificacion.
 String? get certificateNumber;/// Firma autorizada del comprobante (`1268486930-NVF`): un codigo que el
/// backend deriva del RIF y que la verificacion del QR recalcula.
 String? get authorizedSignature;/// Inscripcion en el RIF, ISO-8601. No es la del registro mercantil.
 String? get registrationDate;/// Ultima actualizacion del expediente, ISO-8601.
 String? get lastUpdatedOn;/// Clase IVA y condicion que imprime el comprobante.
 VatClassDto? get vatClass;/// Tipo de contribuyente (`{id, description}`): `00` ordinario, `10`
/// especial. El comprobante de la web imprime la descripcion
/// (`CONTRIBUYENTE NO ESPECIAL`).
 VatClassDto? get taxpayerType;/// Unidad de adscripcion (`GERENCIA REGIONAL DE TRIBUTOS INTERNOS...`).
 String? get adscriptionOffice;/// Situacion del RIF en el padron (`00`, `CONTRIBUYENTE ACTIVO`), para
/// mostrarla. Puede venir `null`. Desde tax-payer del 2026-11-30
/// (`docs/2026-11-30-otras-direcciones-y-situacion-rif.md`, raiz del
/// workspace).
 CodeDescriptionDto? get situation;/// Si el RIF esta activo: `true` solo con la situacion `00` o `18`. Es
/// el dato con que se decide; un codigo desconocido llega como `false`.
/// `null` si el backend todavia no lo manda, que no es lo mismo que «no
/// activo».
 bool? get rifActive;/// Sede de la unidad de adscripcion (`SEDE REGIONAL DE TRIBUTOS
/// INTERNOS...`). El comprobante la imprime despues de la unidad, tras
/// una barra.
 String? get adscriptionHeadquarters;/// `true` si alguna obligacion vigente es la `35`: el comprobante de la
/// web imprime entonces la retencion del 75 % y no la del 100 %. El
/// backend ya manda solo las obligaciones vigentes.
@JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false) bool get vatWithholdingObligation;/// Numero del registro nacional de exportadores, o `null` si el
/// contribuyente no es exportador.
@JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false) String? get exporterRegistrationNumber;/// Domicilio fiscal.
 FiscalAddressDto? get fiscalAddress;/// Registro mercantil, solo en personalidades 3, 5 y 6.
 CommercialRegistryDto? get commercialRegistry;/// Primera firma personal. De ahi sale la actividad economica de una
/// persona natural, que no tiene registro mercantil.
@JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false) CommercialRegistryDto? get firstPersonalSignature;/// Nombres de todas las firmas personales, los que lista el comprobante.
/// Lee la misma clave que [firstPersonalSignature].
@JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false) SignatureNamesDto? get personalSignatureNames;/// Representante legal, solo en personas juridicas. Llega sin
/// `relationDescription`.
 TaxpayerRelationDto? get legalRepresentative;/// Socios, directivos y autorizados de una persona juridica. No son solo
/// accionistas: tambien trae "AUTORIZADO USO INTERNET".
@JsonKey(fromJson: relationsFromJson, includeToJson: false) TaxpayerRelationsDto? get shareholders;
/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaxpayerProfileDtoCopyWith<TaxpayerProfileDto> get copyWith => _$TaxpayerProfileDtoCopyWithImpl<TaxpayerProfileDto>(this as TaxpayerProfileDto, _$identity);

  /// Serializes this TaxpayerProfileDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'TaxpayerProfileDto'))
    ..add(DiagnosticsProperty('rif', rif))..add(DiagnosticsProperty('nationalId', nationalId))..add(DiagnosticsProperty('firstName', firstName))..add(DiagnosticsProperty('lastName', lastName))..add(DiagnosticsProperty('personhood', personhood))..add(DiagnosticsProperty('birthDate', birthDate))..add(DiagnosticsProperty('nationality', nationality))..add(DiagnosticsProperty('maritalStatus', maritalStatus))..add(DiagnosticsProperty('companyType', companyType))..add(DiagnosticsProperty('email', email))..add(DiagnosticsProperty('fiscalYearEnd', fiscalYearEnd))..add(DiagnosticsProperty('certificateIssuedOn', certificateIssuedOn))..add(DiagnosticsProperty('certificateExpiry', certificateExpiry))..add(DiagnosticsProperty('certificateNumber', certificateNumber))..add(DiagnosticsProperty('authorizedSignature', authorizedSignature))..add(DiagnosticsProperty('registrationDate', registrationDate))..add(DiagnosticsProperty('lastUpdatedOn', lastUpdatedOn))..add(DiagnosticsProperty('vatClass', vatClass))..add(DiagnosticsProperty('taxpayerType', taxpayerType))..add(DiagnosticsProperty('adscriptionOffice', adscriptionOffice))..add(DiagnosticsProperty('situation', situation))..add(DiagnosticsProperty('rifActive', rifActive))..add(DiagnosticsProperty('adscriptionHeadquarters', adscriptionHeadquarters))..add(DiagnosticsProperty('vatWithholdingObligation', vatWithholdingObligation))..add(DiagnosticsProperty('exporterRegistrationNumber', exporterRegistrationNumber))..add(DiagnosticsProperty('fiscalAddress', fiscalAddress))..add(DiagnosticsProperty('commercialRegistry', commercialRegistry))..add(DiagnosticsProperty('firstPersonalSignature', firstPersonalSignature))..add(DiagnosticsProperty('personalSignatureNames', personalSignatureNames))..add(DiagnosticsProperty('legalRepresentative', legalRepresentative))..add(DiagnosticsProperty('shareholders', shareholders));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaxpayerProfileDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.personhood, personhood) || other.personhood == personhood)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.email, email) || other.email == email)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.certificateIssuedOn, certificateIssuedOn) || other.certificateIssuedOn == certificateIssuedOn)&&(identical(other.certificateExpiry, certificateExpiry) || other.certificateExpiry == certificateExpiry)&&(identical(other.certificateNumber, certificateNumber) || other.certificateNumber == certificateNumber)&&(identical(other.authorizedSignature, authorizedSignature) || other.authorizedSignature == authorizedSignature)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate)&&(identical(other.lastUpdatedOn, lastUpdatedOn) || other.lastUpdatedOn == lastUpdatedOn)&&(identical(other.vatClass, vatClass) || other.vatClass == vatClass)&&(identical(other.taxpayerType, taxpayerType) || other.taxpayerType == taxpayerType)&&(identical(other.adscriptionOffice, adscriptionOffice) || other.adscriptionOffice == adscriptionOffice)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.rifActive, rifActive) || other.rifActive == rifActive)&&(identical(other.adscriptionHeadquarters, adscriptionHeadquarters) || other.adscriptionHeadquarters == adscriptionHeadquarters)&&(identical(other.vatWithholdingObligation, vatWithholdingObligation) || other.vatWithholdingObligation == vatWithholdingObligation)&&(identical(other.exporterRegistrationNumber, exporterRegistrationNumber) || other.exporterRegistrationNumber == exporterRegistrationNumber)&&(identical(other.fiscalAddress, fiscalAddress) || other.fiscalAddress == fiscalAddress)&&(identical(other.commercialRegistry, commercialRegistry) || other.commercialRegistry == commercialRegistry)&&(identical(other.firstPersonalSignature, firstPersonalSignature) || other.firstPersonalSignature == firstPersonalSignature)&&(identical(other.personalSignatureNames, personalSignatureNames) || other.personalSignatureNames == personalSignatureNames)&&(identical(other.legalRepresentative, legalRepresentative) || other.legalRepresentative == legalRepresentative)&&(identical(other.shareholders, shareholders) || other.shareholders == shareholders));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,rif,nationalId,firstName,lastName,personhood,birthDate,nationality,maritalStatus,companyType,email,fiscalYearEnd,certificateIssuedOn,certificateExpiry,certificateNumber,authorizedSignature,registrationDate,lastUpdatedOn,vatClass,taxpayerType,adscriptionOffice,situation,rifActive,adscriptionHeadquarters,vatWithholdingObligation,exporterRegistrationNumber,fiscalAddress,commercialRegistry,firstPersonalSignature,personalSignatureNames,legalRepresentative,shareholders]);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'TaxpayerProfileDto(rif: $rif, nationalId: $nationalId, firstName: $firstName, lastName: $lastName, personhood: $personhood, birthDate: $birthDate, nationality: $nationality, maritalStatus: $maritalStatus, companyType: $companyType, email: $email, fiscalYearEnd: $fiscalYearEnd, certificateIssuedOn: $certificateIssuedOn, certificateExpiry: $certificateExpiry, certificateNumber: $certificateNumber, authorizedSignature: $authorizedSignature, registrationDate: $registrationDate, lastUpdatedOn: $lastUpdatedOn, vatClass: $vatClass, taxpayerType: $taxpayerType, adscriptionOffice: $adscriptionOffice, situation: $situation, rifActive: $rifActive, adscriptionHeadquarters: $adscriptionHeadquarters, vatWithholdingObligation: $vatWithholdingObligation, exporterRegistrationNumber: $exporterRegistrationNumber, fiscalAddress: $fiscalAddress, commercialRegistry: $commercialRegistry, firstPersonalSignature: $firstPersonalSignature, personalSignatureNames: $personalSignatureNames, legalRepresentative: $legalRepresentative, shareholders: $shareholders)';
}


}

/// @nodoc
abstract mixin class $TaxpayerProfileDtoCopyWith<$Res>  {
  factory $TaxpayerProfileDtoCopyWith(TaxpayerProfileDto value, $Res Function(TaxpayerProfileDto) _then) = _$TaxpayerProfileDtoCopyWithImpl;
@useResult
$Res call({
 String? rif, String? nationalId, String? firstName, String? lastName, CodeDescriptionDto? personhood, String? birthDate, CodeDescriptionDto? nationality, CodeDescriptionDto? maritalStatus, CodeDescriptionDto? companyType, String? email, String? fiscalYearEnd, String? certificateIssuedOn, String? certificateExpiry, String? certificateNumber, String? authorizedSignature, String? registrationDate, String? lastUpdatedOn, VatClassDto? vatClass, VatClassDto? taxpayerType, String? adscriptionOffice, CodeDescriptionDto? situation, bool? rifActive, String? adscriptionHeadquarters,@JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false) bool vatWithholdingObligation,@JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false) String? exporterRegistrationNumber, FiscalAddressDto? fiscalAddress, CommercialRegistryDto? commercialRegistry,@JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false) CommercialRegistryDto? firstPersonalSignature,@JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false) SignatureNamesDto? personalSignatureNames, TaxpayerRelationDto? legalRepresentative,@JsonKey(fromJson: relationsFromJson, includeToJson: false) TaxpayerRelationsDto? shareholders
});


$CodeDescriptionDtoCopyWith<$Res>? get personhood;$CodeDescriptionDtoCopyWith<$Res>? get nationality;$CodeDescriptionDtoCopyWith<$Res>? get maritalStatus;$CodeDescriptionDtoCopyWith<$Res>? get companyType;$VatClassDtoCopyWith<$Res>? get vatClass;$VatClassDtoCopyWith<$Res>? get taxpayerType;$CodeDescriptionDtoCopyWith<$Res>? get situation;$FiscalAddressDtoCopyWith<$Res>? get fiscalAddress;$CommercialRegistryDtoCopyWith<$Res>? get commercialRegistry;$CommercialRegistryDtoCopyWith<$Res>? get firstPersonalSignature;$TaxpayerRelationDtoCopyWith<$Res>? get legalRepresentative;

}
/// @nodoc
class _$TaxpayerProfileDtoCopyWithImpl<$Res>
    implements $TaxpayerProfileDtoCopyWith<$Res> {
  _$TaxpayerProfileDtoCopyWithImpl(this._self, this._then);

  final TaxpayerProfileDto _self;
  final $Res Function(TaxpayerProfileDto) _then;

/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = freezed,Object? nationalId = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? personhood = freezed,Object? birthDate = freezed,Object? nationality = freezed,Object? maritalStatus = freezed,Object? companyType = freezed,Object? email = freezed,Object? fiscalYearEnd = freezed,Object? certificateIssuedOn = freezed,Object? certificateExpiry = freezed,Object? certificateNumber = freezed,Object? authorizedSignature = freezed,Object? registrationDate = freezed,Object? lastUpdatedOn = freezed,Object? vatClass = freezed,Object? taxpayerType = freezed,Object? adscriptionOffice = freezed,Object? situation = freezed,Object? rifActive = freezed,Object? adscriptionHeadquarters = freezed,Object? vatWithholdingObligation = null,Object? exporterRegistrationNumber = freezed,Object? fiscalAddress = freezed,Object? commercialRegistry = freezed,Object? firstPersonalSignature = freezed,Object? personalSignatureNames = freezed,Object? legalRepresentative = freezed,Object? shareholders = freezed,}) {
  return _then(_self.copyWith(
rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,personhood: freezed == personhood ? _self.personhood : personhood // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as String?,nationality: freezed == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,maritalStatus: freezed == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,certificateIssuedOn: freezed == certificateIssuedOn ? _self.certificateIssuedOn : certificateIssuedOn // ignore: cast_nullable_to_non_nullable
as String?,certificateExpiry: freezed == certificateExpiry ? _self.certificateExpiry : certificateExpiry // ignore: cast_nullable_to_non_nullable
as String?,certificateNumber: freezed == certificateNumber ? _self.certificateNumber : certificateNumber // ignore: cast_nullable_to_non_nullable
as String?,authorizedSignature: freezed == authorizedSignature ? _self.authorizedSignature : authorizedSignature // ignore: cast_nullable_to_non_nullable
as String?,registrationDate: freezed == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String?,lastUpdatedOn: freezed == lastUpdatedOn ? _self.lastUpdatedOn : lastUpdatedOn // ignore: cast_nullable_to_non_nullable
as String?,vatClass: freezed == vatClass ? _self.vatClass : vatClass // ignore: cast_nullable_to_non_nullable
as VatClassDto?,taxpayerType: freezed == taxpayerType ? _self.taxpayerType : taxpayerType // ignore: cast_nullable_to_non_nullable
as VatClassDto?,adscriptionOffice: freezed == adscriptionOffice ? _self.adscriptionOffice : adscriptionOffice // ignore: cast_nullable_to_non_nullable
as String?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,rifActive: freezed == rifActive ? _self.rifActive : rifActive // ignore: cast_nullable_to_non_nullable
as bool?,adscriptionHeadquarters: freezed == adscriptionHeadquarters ? _self.adscriptionHeadquarters : adscriptionHeadquarters // ignore: cast_nullable_to_non_nullable
as String?,vatWithholdingObligation: null == vatWithholdingObligation ? _self.vatWithholdingObligation : vatWithholdingObligation // ignore: cast_nullable_to_non_nullable
as bool,exporterRegistrationNumber: freezed == exporterRegistrationNumber ? _self.exporterRegistrationNumber : exporterRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,fiscalAddress: freezed == fiscalAddress ? _self.fiscalAddress : fiscalAddress // ignore: cast_nullable_to_non_nullable
as FiscalAddressDto?,commercialRegistry: freezed == commercialRegistry ? _self.commercialRegistry : commercialRegistry // ignore: cast_nullable_to_non_nullable
as CommercialRegistryDto?,firstPersonalSignature: freezed == firstPersonalSignature ? _self.firstPersonalSignature : firstPersonalSignature // ignore: cast_nullable_to_non_nullable
as CommercialRegistryDto?,personalSignatureNames: freezed == personalSignatureNames ? _self.personalSignatureNames : personalSignatureNames // ignore: cast_nullable_to_non_nullable
as SignatureNamesDto?,legalRepresentative: freezed == legalRepresentative ? _self.legalRepresentative : legalRepresentative // ignore: cast_nullable_to_non_nullable
as TaxpayerRelationDto?,shareholders: freezed == shareholders ? _self.shareholders : shareholders // ignore: cast_nullable_to_non_nullable
as TaxpayerRelationsDto?,
  ));
}
/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get personhood {
    if (_self.personhood == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.personhood!, (value) {
    return _then(_self.copyWith(personhood: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get nationality {
    if (_self.nationality == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.nationality!, (value) {
    return _then(_self.copyWith(nationality: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get maritalStatus {
    if (_self.maritalStatus == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.maritalStatus!, (value) {
    return _then(_self.copyWith(maritalStatus: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get companyType {
    if (_self.companyType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.companyType!, (value) {
    return _then(_self.copyWith(companyType: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VatClassDtoCopyWith<$Res>? get vatClass {
    if (_self.vatClass == null) {
    return null;
  }

  return $VatClassDtoCopyWith<$Res>(_self.vatClass!, (value) {
    return _then(_self.copyWith(vatClass: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VatClassDtoCopyWith<$Res>? get taxpayerType {
    if (_self.taxpayerType == null) {
    return null;
  }

  return $VatClassDtoCopyWith<$Res>(_self.taxpayerType!, (value) {
    return _then(_self.copyWith(taxpayerType: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get situation {
    if (_self.situation == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.situation!, (value) {
    return _then(_self.copyWith(situation: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressDtoCopyWith<$Res>? get fiscalAddress {
    if (_self.fiscalAddress == null) {
    return null;
  }

  return $FiscalAddressDtoCopyWith<$Res>(_self.fiscalAddress!, (value) {
    return _then(_self.copyWith(fiscalAddress: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CommercialRegistryDtoCopyWith<$Res>? get commercialRegistry {
    if (_self.commercialRegistry == null) {
    return null;
  }

  return $CommercialRegistryDtoCopyWith<$Res>(_self.commercialRegistry!, (value) {
    return _then(_self.copyWith(commercialRegistry: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CommercialRegistryDtoCopyWith<$Res>? get firstPersonalSignature {
    if (_self.firstPersonalSignature == null) {
    return null;
  }

  return $CommercialRegistryDtoCopyWith<$Res>(_self.firstPersonalSignature!, (value) {
    return _then(_self.copyWith(firstPersonalSignature: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxpayerRelationDtoCopyWith<$Res>? get legalRepresentative {
    if (_self.legalRepresentative == null) {
    return null;
  }

  return $TaxpayerRelationDtoCopyWith<$Res>(_self.legalRepresentative!, (value) {
    return _then(_self.copyWith(legalRepresentative: value));
  });
}
}


/// Adds pattern-matching-related methods to [TaxpayerProfileDto].
extension TaxpayerProfileDtoPatterns on TaxpayerProfileDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaxpayerProfileDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaxpayerProfileDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaxpayerProfileDto value)  $default,){
final _that = this;
switch (_that) {
case _TaxpayerProfileDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaxpayerProfileDto value)?  $default,){
final _that = this;
switch (_that) {
case _TaxpayerProfileDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  CodeDescriptionDto? personhood,  String? birthDate,  CodeDescriptionDto? nationality,  CodeDescriptionDto? maritalStatus,  CodeDescriptionDto? companyType,  String? email,  String? fiscalYearEnd,  String? certificateIssuedOn,  String? certificateExpiry,  String? certificateNumber,  String? authorizedSignature,  String? registrationDate,  String? lastUpdatedOn,  VatClassDto? vatClass,  VatClassDto? taxpayerType,  String? adscriptionOffice,  CodeDescriptionDto? situation,  bool? rifActive,  String? adscriptionHeadquarters, @JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false)  bool vatWithholdingObligation, @JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false)  String? exporterRegistrationNumber,  FiscalAddressDto? fiscalAddress,  CommercialRegistryDto? commercialRegistry, @JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false)  CommercialRegistryDto? firstPersonalSignature, @JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false)  SignatureNamesDto? personalSignatureNames,  TaxpayerRelationDto? legalRepresentative, @JsonKey(fromJson: relationsFromJson, includeToJson: false)  TaxpayerRelationsDto? shareholders)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaxpayerProfileDto() when $default != null:
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.personhood,_that.birthDate,_that.nationality,_that.maritalStatus,_that.companyType,_that.email,_that.fiscalYearEnd,_that.certificateIssuedOn,_that.certificateExpiry,_that.certificateNumber,_that.authorizedSignature,_that.registrationDate,_that.lastUpdatedOn,_that.vatClass,_that.taxpayerType,_that.adscriptionOffice,_that.situation,_that.rifActive,_that.adscriptionHeadquarters,_that.vatWithholdingObligation,_that.exporterRegistrationNumber,_that.fiscalAddress,_that.commercialRegistry,_that.firstPersonalSignature,_that.personalSignatureNames,_that.legalRepresentative,_that.shareholders);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  CodeDescriptionDto? personhood,  String? birthDate,  CodeDescriptionDto? nationality,  CodeDescriptionDto? maritalStatus,  CodeDescriptionDto? companyType,  String? email,  String? fiscalYearEnd,  String? certificateIssuedOn,  String? certificateExpiry,  String? certificateNumber,  String? authorizedSignature,  String? registrationDate,  String? lastUpdatedOn,  VatClassDto? vatClass,  VatClassDto? taxpayerType,  String? adscriptionOffice,  CodeDescriptionDto? situation,  bool? rifActive,  String? adscriptionHeadquarters, @JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false)  bool vatWithholdingObligation, @JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false)  String? exporterRegistrationNumber,  FiscalAddressDto? fiscalAddress,  CommercialRegistryDto? commercialRegistry, @JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false)  CommercialRegistryDto? firstPersonalSignature, @JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false)  SignatureNamesDto? personalSignatureNames,  TaxpayerRelationDto? legalRepresentative, @JsonKey(fromJson: relationsFromJson, includeToJson: false)  TaxpayerRelationsDto? shareholders)  $default,) {final _that = this;
switch (_that) {
case _TaxpayerProfileDto():
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.personhood,_that.birthDate,_that.nationality,_that.maritalStatus,_that.companyType,_that.email,_that.fiscalYearEnd,_that.certificateIssuedOn,_that.certificateExpiry,_that.certificateNumber,_that.authorizedSignature,_that.registrationDate,_that.lastUpdatedOn,_that.vatClass,_that.taxpayerType,_that.adscriptionOffice,_that.situation,_that.rifActive,_that.adscriptionHeadquarters,_that.vatWithholdingObligation,_that.exporterRegistrationNumber,_that.fiscalAddress,_that.commercialRegistry,_that.firstPersonalSignature,_that.personalSignatureNames,_that.legalRepresentative,_that.shareholders);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  CodeDescriptionDto? personhood,  String? birthDate,  CodeDescriptionDto? nationality,  CodeDescriptionDto? maritalStatus,  CodeDescriptionDto? companyType,  String? email,  String? fiscalYearEnd,  String? certificateIssuedOn,  String? certificateExpiry,  String? certificateNumber,  String? authorizedSignature,  String? registrationDate,  String? lastUpdatedOn,  VatClassDto? vatClass,  VatClassDto? taxpayerType,  String? adscriptionOffice,  CodeDescriptionDto? situation,  bool? rifActive,  String? adscriptionHeadquarters, @JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false)  bool vatWithholdingObligation, @JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false)  String? exporterRegistrationNumber,  FiscalAddressDto? fiscalAddress,  CommercialRegistryDto? commercialRegistry, @JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false)  CommercialRegistryDto? firstPersonalSignature, @JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false)  SignatureNamesDto? personalSignatureNames,  TaxpayerRelationDto? legalRepresentative, @JsonKey(fromJson: relationsFromJson, includeToJson: false)  TaxpayerRelationsDto? shareholders)?  $default,) {final _that = this;
switch (_that) {
case _TaxpayerProfileDto() when $default != null:
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.personhood,_that.birthDate,_that.nationality,_that.maritalStatus,_that.companyType,_that.email,_that.fiscalYearEnd,_that.certificateIssuedOn,_that.certificateExpiry,_that.certificateNumber,_that.authorizedSignature,_that.registrationDate,_that.lastUpdatedOn,_that.vatClass,_that.taxpayerType,_that.adscriptionOffice,_that.situation,_that.rifActive,_that.adscriptionHeadquarters,_that.vatWithholdingObligation,_that.exporterRegistrationNumber,_that.fiscalAddress,_that.commercialRegistry,_that.firstPersonalSignature,_that.personalSignatureNames,_that.legalRepresentative,_that.shareholders);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TaxpayerProfileDto with DiagnosticableTreeMixin implements TaxpayerProfileDto {
  const _TaxpayerProfileDto({this.rif, this.nationalId, this.firstName, this.lastName, this.personhood, this.birthDate, this.nationality, this.maritalStatus, this.companyType, this.email, this.fiscalYearEnd, this.certificateIssuedOn, this.certificateExpiry, this.certificateNumber, this.authorizedSignature, this.registrationDate, this.lastUpdatedOn, this.vatClass, this.taxpayerType, this.adscriptionOffice, this.situation, this.rifActive, this.adscriptionHeadquarters, @JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false) this.vatWithholdingObligation = false, @JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false) this.exporterRegistrationNumber, this.fiscalAddress, this.commercialRegistry, @JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false) this.firstPersonalSignature, @JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false) this.personalSignatureNames, this.legalRepresentative, @JsonKey(fromJson: relationsFromJson, includeToJson: false) this.shareholders});
  factory _TaxpayerProfileDto.fromJson(Map<String, dynamic> json) => _$TaxpayerProfileDtoFromJson(json);

/// RIF sin guiones.
@override final  String? rif;
/// Cedula, solo en personas naturales.
@override final  String? nationalId;
/// Nombres, solo en personas naturales.
@override final  String? firstName;
/// Apellidos, o la razon social en una persona juridica.
@override final  String? lastName;
/// Personalidad (`1` natural venezolana, `3` juridica...).
@override final  CodeDescriptionDto? personhood;
/// Fecha de nacimiento, ISO-8601 (`1980-07-04`). `null` en personas
/// juridicas y cuando el padron no la tiene.
@override final  String? birthDate;
/// Nacionalidad registrada en el RIF (`VE`, `VENEZUELA`).
@override final  CodeDescriptionDto? nationality;
/// Estado civil (`1`, `SOLTERO`).
@override final  CodeDescriptionDto? maritalStatus;
/// Tipo de sociedad (`01`, `COMPANIA O SOCIEDAD ANONIMA`). Solo
/// personalidades 3, 5 y 6; `description` es `null` si el codigo no esta
/// en el catalogo.
@override final  CodeDescriptionDto? companyType;
/// Correo del contribuyente.
@override final  String? email;
/// Cierre del ejercicio fiscal, ISO-8601 (`2024-12-31`). Del dato solo
/// importan el dia y el mes.
@override final  String? fiscalYearEnd;
/// Emision del certificado de RIF, ISO-8601.
@override final  String? certificateIssuedOn;
/// Vencimiento del certificado de RIF, ISO-8601.
@override final  String? certificateExpiry;
/// Numero del comprobante de RIF (`202602Z0000067654536`). Va en el QR de
/// verificacion.
@override final  String? certificateNumber;
/// Firma autorizada del comprobante (`1268486930-NVF`): un codigo que el
/// backend deriva del RIF y que la verificacion del QR recalcula.
@override final  String? authorizedSignature;
/// Inscripcion en el RIF, ISO-8601. No es la del registro mercantil.
@override final  String? registrationDate;
/// Ultima actualizacion del expediente, ISO-8601.
@override final  String? lastUpdatedOn;
/// Clase IVA y condicion que imprime el comprobante.
@override final  VatClassDto? vatClass;
/// Tipo de contribuyente (`{id, description}`): `00` ordinario, `10`
/// especial. El comprobante de la web imprime la descripcion
/// (`CONTRIBUYENTE NO ESPECIAL`).
@override final  VatClassDto? taxpayerType;
/// Unidad de adscripcion (`GERENCIA REGIONAL DE TRIBUTOS INTERNOS...`).
@override final  String? adscriptionOffice;
/// Situacion del RIF en el padron (`00`, `CONTRIBUYENTE ACTIVO`), para
/// mostrarla. Puede venir `null`. Desde tax-payer del 2026-11-30
/// (`docs/2026-11-30-otras-direcciones-y-situacion-rif.md`, raiz del
/// workspace).
@override final  CodeDescriptionDto? situation;
/// Si el RIF esta activo: `true` solo con la situacion `00` o `18`. Es
/// el dato con que se decide; un codigo desconocido llega como `false`.
/// `null` si el backend todavia no lo manda, que no es lo mismo que «no
/// activo».
@override final  bool? rifActive;
/// Sede de la unidad de adscripcion (`SEDE REGIONAL DE TRIBUTOS
/// INTERNOS...`). El comprobante la imprime despues de la unidad, tras
/// una barra.
@override final  String? adscriptionHeadquarters;
/// `true` si alguna obligacion vigente es la `35`: el comprobante de la
/// web imprime entonces la retencion del 75 % y no la del 100 %. El
/// backend ya manda solo las obligaciones vigentes.
@override@JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false) final  bool vatWithholdingObligation;
/// Numero del registro nacional de exportadores, o `null` si el
/// contribuyente no es exportador.
@override@JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false) final  String? exporterRegistrationNumber;
/// Domicilio fiscal.
@override final  FiscalAddressDto? fiscalAddress;
/// Registro mercantil, solo en personalidades 3, 5 y 6.
@override final  CommercialRegistryDto? commercialRegistry;
/// Primera firma personal. De ahi sale la actividad economica de una
/// persona natural, que no tiene registro mercantil.
@override@JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false) final  CommercialRegistryDto? firstPersonalSignature;
/// Nombres de todas las firmas personales, los que lista el comprobante.
/// Lee la misma clave que [firstPersonalSignature].
@override@JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false) final  SignatureNamesDto? personalSignatureNames;
/// Representante legal, solo en personas juridicas. Llega sin
/// `relationDescription`.
@override final  TaxpayerRelationDto? legalRepresentative;
/// Socios, directivos y autorizados de una persona juridica. No son solo
/// accionistas: tambien trae "AUTORIZADO USO INTERNET".
@override@JsonKey(fromJson: relationsFromJson, includeToJson: false) final  TaxpayerRelationsDto? shareholders;

/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaxpayerProfileDtoCopyWith<_TaxpayerProfileDto> get copyWith => __$TaxpayerProfileDtoCopyWithImpl<_TaxpayerProfileDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TaxpayerProfileDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'TaxpayerProfileDto'))
    ..add(DiagnosticsProperty('rif', rif))..add(DiagnosticsProperty('nationalId', nationalId))..add(DiagnosticsProperty('firstName', firstName))..add(DiagnosticsProperty('lastName', lastName))..add(DiagnosticsProperty('personhood', personhood))..add(DiagnosticsProperty('birthDate', birthDate))..add(DiagnosticsProperty('nationality', nationality))..add(DiagnosticsProperty('maritalStatus', maritalStatus))..add(DiagnosticsProperty('companyType', companyType))..add(DiagnosticsProperty('email', email))..add(DiagnosticsProperty('fiscalYearEnd', fiscalYearEnd))..add(DiagnosticsProperty('certificateIssuedOn', certificateIssuedOn))..add(DiagnosticsProperty('certificateExpiry', certificateExpiry))..add(DiagnosticsProperty('certificateNumber', certificateNumber))..add(DiagnosticsProperty('authorizedSignature', authorizedSignature))..add(DiagnosticsProperty('registrationDate', registrationDate))..add(DiagnosticsProperty('lastUpdatedOn', lastUpdatedOn))..add(DiagnosticsProperty('vatClass', vatClass))..add(DiagnosticsProperty('taxpayerType', taxpayerType))..add(DiagnosticsProperty('adscriptionOffice', adscriptionOffice))..add(DiagnosticsProperty('situation', situation))..add(DiagnosticsProperty('rifActive', rifActive))..add(DiagnosticsProperty('adscriptionHeadquarters', adscriptionHeadquarters))..add(DiagnosticsProperty('vatWithholdingObligation', vatWithholdingObligation))..add(DiagnosticsProperty('exporterRegistrationNumber', exporterRegistrationNumber))..add(DiagnosticsProperty('fiscalAddress', fiscalAddress))..add(DiagnosticsProperty('commercialRegistry', commercialRegistry))..add(DiagnosticsProperty('firstPersonalSignature', firstPersonalSignature))..add(DiagnosticsProperty('personalSignatureNames', personalSignatureNames))..add(DiagnosticsProperty('legalRepresentative', legalRepresentative))..add(DiagnosticsProperty('shareholders', shareholders));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaxpayerProfileDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.personhood, personhood) || other.personhood == personhood)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.email, email) || other.email == email)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.certificateIssuedOn, certificateIssuedOn) || other.certificateIssuedOn == certificateIssuedOn)&&(identical(other.certificateExpiry, certificateExpiry) || other.certificateExpiry == certificateExpiry)&&(identical(other.certificateNumber, certificateNumber) || other.certificateNumber == certificateNumber)&&(identical(other.authorizedSignature, authorizedSignature) || other.authorizedSignature == authorizedSignature)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate)&&(identical(other.lastUpdatedOn, lastUpdatedOn) || other.lastUpdatedOn == lastUpdatedOn)&&(identical(other.vatClass, vatClass) || other.vatClass == vatClass)&&(identical(other.taxpayerType, taxpayerType) || other.taxpayerType == taxpayerType)&&(identical(other.adscriptionOffice, adscriptionOffice) || other.adscriptionOffice == adscriptionOffice)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.rifActive, rifActive) || other.rifActive == rifActive)&&(identical(other.adscriptionHeadquarters, adscriptionHeadquarters) || other.adscriptionHeadquarters == adscriptionHeadquarters)&&(identical(other.vatWithholdingObligation, vatWithholdingObligation) || other.vatWithholdingObligation == vatWithholdingObligation)&&(identical(other.exporterRegistrationNumber, exporterRegistrationNumber) || other.exporterRegistrationNumber == exporterRegistrationNumber)&&(identical(other.fiscalAddress, fiscalAddress) || other.fiscalAddress == fiscalAddress)&&(identical(other.commercialRegistry, commercialRegistry) || other.commercialRegistry == commercialRegistry)&&(identical(other.firstPersonalSignature, firstPersonalSignature) || other.firstPersonalSignature == firstPersonalSignature)&&(identical(other.personalSignatureNames, personalSignatureNames) || other.personalSignatureNames == personalSignatureNames)&&(identical(other.legalRepresentative, legalRepresentative) || other.legalRepresentative == legalRepresentative)&&(identical(other.shareholders, shareholders) || other.shareholders == shareholders));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,rif,nationalId,firstName,lastName,personhood,birthDate,nationality,maritalStatus,companyType,email,fiscalYearEnd,certificateIssuedOn,certificateExpiry,certificateNumber,authorizedSignature,registrationDate,lastUpdatedOn,vatClass,taxpayerType,adscriptionOffice,situation,rifActive,adscriptionHeadquarters,vatWithholdingObligation,exporterRegistrationNumber,fiscalAddress,commercialRegistry,firstPersonalSignature,personalSignatureNames,legalRepresentative,shareholders]);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'TaxpayerProfileDto(rif: $rif, nationalId: $nationalId, firstName: $firstName, lastName: $lastName, personhood: $personhood, birthDate: $birthDate, nationality: $nationality, maritalStatus: $maritalStatus, companyType: $companyType, email: $email, fiscalYearEnd: $fiscalYearEnd, certificateIssuedOn: $certificateIssuedOn, certificateExpiry: $certificateExpiry, certificateNumber: $certificateNumber, authorizedSignature: $authorizedSignature, registrationDate: $registrationDate, lastUpdatedOn: $lastUpdatedOn, vatClass: $vatClass, taxpayerType: $taxpayerType, adscriptionOffice: $adscriptionOffice, situation: $situation, rifActive: $rifActive, adscriptionHeadquarters: $adscriptionHeadquarters, vatWithholdingObligation: $vatWithholdingObligation, exporterRegistrationNumber: $exporterRegistrationNumber, fiscalAddress: $fiscalAddress, commercialRegistry: $commercialRegistry, firstPersonalSignature: $firstPersonalSignature, personalSignatureNames: $personalSignatureNames, legalRepresentative: $legalRepresentative, shareholders: $shareholders)';
}


}

/// @nodoc
abstract mixin class _$TaxpayerProfileDtoCopyWith<$Res> implements $TaxpayerProfileDtoCopyWith<$Res> {
  factory _$TaxpayerProfileDtoCopyWith(_TaxpayerProfileDto value, $Res Function(_TaxpayerProfileDto) _then) = __$TaxpayerProfileDtoCopyWithImpl;
@override @useResult
$Res call({
 String? rif, String? nationalId, String? firstName, String? lastName, CodeDescriptionDto? personhood, String? birthDate, CodeDescriptionDto? nationality, CodeDescriptionDto? maritalStatus, CodeDescriptionDto? companyType, String? email, String? fiscalYearEnd, String? certificateIssuedOn, String? certificateExpiry, String? certificateNumber, String? authorizedSignature, String? registrationDate, String? lastUpdatedOn, VatClassDto? vatClass, VatClassDto? taxpayerType, String? adscriptionOffice, CodeDescriptionDto? situation, bool? rifActive, String? adscriptionHeadquarters,@JsonKey(name: 'taxObligations', fromJson: vatWithholdingObligationFromJson, includeToJson: false) bool vatWithholdingObligation,@JsonKey(name: 'exporterRegistration', fromJson: exporterRegistrationNumberFromJson, includeToJson: false) String? exporterRegistrationNumber, FiscalAddressDto? fiscalAddress, CommercialRegistryDto? commercialRegistry,@JsonKey(name: 'personalSignatures', fromJson: firstRegistryOrNull, includeToJson: false) CommercialRegistryDto? firstPersonalSignature,@JsonKey(readValue: _readPersonalSignatures, fromJson: signatureNamesFromJson, includeToJson: false) SignatureNamesDto? personalSignatureNames, TaxpayerRelationDto? legalRepresentative,@JsonKey(fromJson: relationsFromJson, includeToJson: false) TaxpayerRelationsDto? shareholders
});


@override $CodeDescriptionDtoCopyWith<$Res>? get personhood;@override $CodeDescriptionDtoCopyWith<$Res>? get nationality;@override $CodeDescriptionDtoCopyWith<$Res>? get maritalStatus;@override $CodeDescriptionDtoCopyWith<$Res>? get companyType;@override $VatClassDtoCopyWith<$Res>? get vatClass;@override $VatClassDtoCopyWith<$Res>? get taxpayerType;@override $CodeDescriptionDtoCopyWith<$Res>? get situation;@override $FiscalAddressDtoCopyWith<$Res>? get fiscalAddress;@override $CommercialRegistryDtoCopyWith<$Res>? get commercialRegistry;@override $CommercialRegistryDtoCopyWith<$Res>? get firstPersonalSignature;@override $TaxpayerRelationDtoCopyWith<$Res>? get legalRepresentative;

}
/// @nodoc
class __$TaxpayerProfileDtoCopyWithImpl<$Res>
    implements _$TaxpayerProfileDtoCopyWith<$Res> {
  __$TaxpayerProfileDtoCopyWithImpl(this._self, this._then);

  final _TaxpayerProfileDto _self;
  final $Res Function(_TaxpayerProfileDto) _then;

/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = freezed,Object? nationalId = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? personhood = freezed,Object? birthDate = freezed,Object? nationality = freezed,Object? maritalStatus = freezed,Object? companyType = freezed,Object? email = freezed,Object? fiscalYearEnd = freezed,Object? certificateIssuedOn = freezed,Object? certificateExpiry = freezed,Object? certificateNumber = freezed,Object? authorizedSignature = freezed,Object? registrationDate = freezed,Object? lastUpdatedOn = freezed,Object? vatClass = freezed,Object? taxpayerType = freezed,Object? adscriptionOffice = freezed,Object? situation = freezed,Object? rifActive = freezed,Object? adscriptionHeadquarters = freezed,Object? vatWithholdingObligation = null,Object? exporterRegistrationNumber = freezed,Object? fiscalAddress = freezed,Object? commercialRegistry = freezed,Object? firstPersonalSignature = freezed,Object? personalSignatureNames = freezed,Object? legalRepresentative = freezed,Object? shareholders = freezed,}) {
  return _then(_TaxpayerProfileDto(
rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,personhood: freezed == personhood ? _self.personhood : personhood // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as String?,nationality: freezed == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,maritalStatus: freezed == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,certificateIssuedOn: freezed == certificateIssuedOn ? _self.certificateIssuedOn : certificateIssuedOn // ignore: cast_nullable_to_non_nullable
as String?,certificateExpiry: freezed == certificateExpiry ? _self.certificateExpiry : certificateExpiry // ignore: cast_nullable_to_non_nullable
as String?,certificateNumber: freezed == certificateNumber ? _self.certificateNumber : certificateNumber // ignore: cast_nullable_to_non_nullable
as String?,authorizedSignature: freezed == authorizedSignature ? _self.authorizedSignature : authorizedSignature // ignore: cast_nullable_to_non_nullable
as String?,registrationDate: freezed == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String?,lastUpdatedOn: freezed == lastUpdatedOn ? _self.lastUpdatedOn : lastUpdatedOn // ignore: cast_nullable_to_non_nullable
as String?,vatClass: freezed == vatClass ? _self.vatClass : vatClass // ignore: cast_nullable_to_non_nullable
as VatClassDto?,taxpayerType: freezed == taxpayerType ? _self.taxpayerType : taxpayerType // ignore: cast_nullable_to_non_nullable
as VatClassDto?,adscriptionOffice: freezed == adscriptionOffice ? _self.adscriptionOffice : adscriptionOffice // ignore: cast_nullable_to_non_nullable
as String?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,rifActive: freezed == rifActive ? _self.rifActive : rifActive // ignore: cast_nullable_to_non_nullable
as bool?,adscriptionHeadquarters: freezed == adscriptionHeadquarters ? _self.adscriptionHeadquarters : adscriptionHeadquarters // ignore: cast_nullable_to_non_nullable
as String?,vatWithholdingObligation: null == vatWithholdingObligation ? _self.vatWithholdingObligation : vatWithholdingObligation // ignore: cast_nullable_to_non_nullable
as bool,exporterRegistrationNumber: freezed == exporterRegistrationNumber ? _self.exporterRegistrationNumber : exporterRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,fiscalAddress: freezed == fiscalAddress ? _self.fiscalAddress : fiscalAddress // ignore: cast_nullable_to_non_nullable
as FiscalAddressDto?,commercialRegistry: freezed == commercialRegistry ? _self.commercialRegistry : commercialRegistry // ignore: cast_nullable_to_non_nullable
as CommercialRegistryDto?,firstPersonalSignature: freezed == firstPersonalSignature ? _self.firstPersonalSignature : firstPersonalSignature // ignore: cast_nullable_to_non_nullable
as CommercialRegistryDto?,personalSignatureNames: freezed == personalSignatureNames ? _self.personalSignatureNames : personalSignatureNames // ignore: cast_nullable_to_non_nullable
as SignatureNamesDto?,legalRepresentative: freezed == legalRepresentative ? _self.legalRepresentative : legalRepresentative // ignore: cast_nullable_to_non_nullable
as TaxpayerRelationDto?,shareholders: freezed == shareholders ? _self.shareholders : shareholders // ignore: cast_nullable_to_non_nullable
as TaxpayerRelationsDto?,
  ));
}

/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get personhood {
    if (_self.personhood == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.personhood!, (value) {
    return _then(_self.copyWith(personhood: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get nationality {
    if (_self.nationality == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.nationality!, (value) {
    return _then(_self.copyWith(nationality: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get maritalStatus {
    if (_self.maritalStatus == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.maritalStatus!, (value) {
    return _then(_self.copyWith(maritalStatus: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get companyType {
    if (_self.companyType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.companyType!, (value) {
    return _then(_self.copyWith(companyType: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VatClassDtoCopyWith<$Res>? get vatClass {
    if (_self.vatClass == null) {
    return null;
  }

  return $VatClassDtoCopyWith<$Res>(_self.vatClass!, (value) {
    return _then(_self.copyWith(vatClass: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VatClassDtoCopyWith<$Res>? get taxpayerType {
    if (_self.taxpayerType == null) {
    return null;
  }

  return $VatClassDtoCopyWith<$Res>(_self.taxpayerType!, (value) {
    return _then(_self.copyWith(taxpayerType: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get situation {
    if (_self.situation == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.situation!, (value) {
    return _then(_self.copyWith(situation: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressDtoCopyWith<$Res>? get fiscalAddress {
    if (_self.fiscalAddress == null) {
    return null;
  }

  return $FiscalAddressDtoCopyWith<$Res>(_self.fiscalAddress!, (value) {
    return _then(_self.copyWith(fiscalAddress: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CommercialRegistryDtoCopyWith<$Res>? get commercialRegistry {
    if (_self.commercialRegistry == null) {
    return null;
  }

  return $CommercialRegistryDtoCopyWith<$Res>(_self.commercialRegistry!, (value) {
    return _then(_self.copyWith(commercialRegistry: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CommercialRegistryDtoCopyWith<$Res>? get firstPersonalSignature {
    if (_self.firstPersonalSignature == null) {
    return null;
  }

  return $CommercialRegistryDtoCopyWith<$Res>(_self.firstPersonalSignature!, (value) {
    return _then(_self.copyWith(firstPersonalSignature: value));
  });
}/// Create a copy of TaxpayerProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaxpayerRelationDtoCopyWith<$Res>? get legalRepresentative {
    if (_self.legalRepresentative == null) {
    return null;
  }

  return $TaxpayerRelationDtoCopyWith<$Res>(_self.legalRepresentative!, (value) {
    return _then(_self.copyWith(legalRepresentative: value));
  });
}
}


/// @nodoc
mixin _$CodeDescriptionDto implements DiagnosticableTreeMixin {

/// Codigo del catalogo. Puede venir `null` con `NO APLICA`.
 String? get code;/// Texto del catalogo, o el valor en los campos de direccion.
 String? get description;
/// Create a copy of CodeDescriptionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<CodeDescriptionDto> get copyWith => _$CodeDescriptionDtoCopyWithImpl<CodeDescriptionDto>(this as CodeDescriptionDto, _$identity);

  /// Serializes this CodeDescriptionDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CodeDescriptionDto'))
    ..add(DiagnosticsProperty('code', code))..add(DiagnosticsProperty('description', description));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodeDescriptionDto&&(identical(other.code, code) || other.code == code)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,description);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CodeDescriptionDto(code: $code, description: $description)';
}


}

/// @nodoc
abstract mixin class $CodeDescriptionDtoCopyWith<$Res>  {
  factory $CodeDescriptionDtoCopyWith(CodeDescriptionDto value, $Res Function(CodeDescriptionDto) _then) = _$CodeDescriptionDtoCopyWithImpl;
@useResult
$Res call({
 String? code, String? description
});




}
/// @nodoc
class _$CodeDescriptionDtoCopyWithImpl<$Res>
    implements $CodeDescriptionDtoCopyWith<$Res> {
  _$CodeDescriptionDtoCopyWithImpl(this._self, this._then);

  final CodeDescriptionDto _self;
  final $Res Function(CodeDescriptionDto) _then;

/// Create a copy of CodeDescriptionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = freezed,Object? description = freezed,}) {
  return _then(_self.copyWith(
code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CodeDescriptionDto].
extension CodeDescriptionDtoPatterns on CodeDescriptionDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CodeDescriptionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CodeDescriptionDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CodeDescriptionDto value)  $default,){
final _that = this;
switch (_that) {
case _CodeDescriptionDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CodeDescriptionDto value)?  $default,){
final _that = this;
switch (_that) {
case _CodeDescriptionDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? code,  String? description)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CodeDescriptionDto() when $default != null:
return $default(_that.code,_that.description);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? code,  String? description)  $default,) {final _that = this;
switch (_that) {
case _CodeDescriptionDto():
return $default(_that.code,_that.description);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? code,  String? description)?  $default,) {final _that = this;
switch (_that) {
case _CodeDescriptionDto() when $default != null:
return $default(_that.code,_that.description);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CodeDescriptionDto with DiagnosticableTreeMixin implements CodeDescriptionDto {
  const _CodeDescriptionDto({this.code, this.description});
  factory _CodeDescriptionDto.fromJson(Map<String, dynamic> json) => _$CodeDescriptionDtoFromJson(json);

/// Codigo del catalogo. Puede venir `null` con `NO APLICA`.
@override final  String? code;
/// Texto del catalogo, o el valor en los campos de direccion.
@override final  String? description;

/// Create a copy of CodeDescriptionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodeDescriptionDtoCopyWith<_CodeDescriptionDto> get copyWith => __$CodeDescriptionDtoCopyWithImpl<_CodeDescriptionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CodeDescriptionDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CodeDescriptionDto'))
    ..add(DiagnosticsProperty('code', code))..add(DiagnosticsProperty('description', description));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodeDescriptionDto&&(identical(other.code, code) || other.code == code)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,description);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CodeDescriptionDto(code: $code, description: $description)';
}


}

/// @nodoc
abstract mixin class _$CodeDescriptionDtoCopyWith<$Res> implements $CodeDescriptionDtoCopyWith<$Res> {
  factory _$CodeDescriptionDtoCopyWith(_CodeDescriptionDto value, $Res Function(_CodeDescriptionDto) _then) = __$CodeDescriptionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? code, String? description
});




}
/// @nodoc
class __$CodeDescriptionDtoCopyWithImpl<$Res>
    implements _$CodeDescriptionDtoCopyWith<$Res> {
  __$CodeDescriptionDtoCopyWithImpl(this._self, this._then);

  final _CodeDescriptionDto _self;
  final $Res Function(_CodeDescriptionDto) _then;

/// Create a copy of CodeDescriptionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = freezed,Object? description = freezed,}) {
  return _then(_CodeDescriptionDto(
code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$FiscalAddressDto implements DiagnosticableTreeMixin {

/// Via ("19 CRUCE CON CALLE 13").
 CodeDescriptionDto? get roadType;/// Edificacion ("TORRE 7 PISO 6").
 CodeDescriptionDto? get buildingType;/// Local ("6-2"), o `NO APLICA`.
 CodeDescriptionDto? get premisesType;/// Sector ("CENTRO").
 CodeDescriptionDto? get sectorType;/// Ciudad.
 CodeDescriptionDto? get city;/// Municipio.
 CodeDescriptionDto? get municipality;/// Parroquia.
 CodeDescriptionDto? get parish;/// Estado.
 CodeDescriptionDto? get state;/// Codigo postal.
 String? get postalCode;/// Telefono principal.
 String? get primaryPhone;
/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FiscalAddressDtoCopyWith<FiscalAddressDto> get copyWith => _$FiscalAddressDtoCopyWithImpl<FiscalAddressDto>(this as FiscalAddressDto, _$identity);

  /// Serializes this FiscalAddressDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'FiscalAddressDto'))
    ..add(DiagnosticsProperty('roadType', roadType))..add(DiagnosticsProperty('buildingType', buildingType))..add(DiagnosticsProperty('premisesType', premisesType))..add(DiagnosticsProperty('sectorType', sectorType))..add(DiagnosticsProperty('city', city))..add(DiagnosticsProperty('municipality', municipality))..add(DiagnosticsProperty('parish', parish))..add(DiagnosticsProperty('state', state))..add(DiagnosticsProperty('postalCode', postalCode))..add(DiagnosticsProperty('primaryPhone', primaryPhone));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FiscalAddressDto&&(identical(other.roadType, roadType) || other.roadType == roadType)&&(identical(other.buildingType, buildingType) || other.buildingType == buildingType)&&(identical(other.premisesType, premisesType) || other.premisesType == premisesType)&&(identical(other.sectorType, sectorType) || other.sectorType == sectorType)&&(identical(other.city, city) || other.city == city)&&(identical(other.municipality, municipality) || other.municipality == municipality)&&(identical(other.parish, parish) || other.parish == parish)&&(identical(other.state, state) || other.state == state)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.primaryPhone, primaryPhone) || other.primaryPhone == primaryPhone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,roadType,buildingType,premisesType,sectorType,city,municipality,parish,state,postalCode,primaryPhone);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'FiscalAddressDto(roadType: $roadType, buildingType: $buildingType, premisesType: $premisesType, sectorType: $sectorType, city: $city, municipality: $municipality, parish: $parish, state: $state, postalCode: $postalCode, primaryPhone: $primaryPhone)';
}


}

/// @nodoc
abstract mixin class $FiscalAddressDtoCopyWith<$Res>  {
  factory $FiscalAddressDtoCopyWith(FiscalAddressDto value, $Res Function(FiscalAddressDto) _then) = _$FiscalAddressDtoCopyWithImpl;
@useResult
$Res call({
 CodeDescriptionDto? roadType, CodeDescriptionDto? buildingType, CodeDescriptionDto? premisesType, CodeDescriptionDto? sectorType, CodeDescriptionDto? city, CodeDescriptionDto? municipality, CodeDescriptionDto? parish, CodeDescriptionDto? state, String? postalCode, String? primaryPhone
});


$CodeDescriptionDtoCopyWith<$Res>? get roadType;$CodeDescriptionDtoCopyWith<$Res>? get buildingType;$CodeDescriptionDtoCopyWith<$Res>? get premisesType;$CodeDescriptionDtoCopyWith<$Res>? get sectorType;$CodeDescriptionDtoCopyWith<$Res>? get city;$CodeDescriptionDtoCopyWith<$Res>? get municipality;$CodeDescriptionDtoCopyWith<$Res>? get parish;$CodeDescriptionDtoCopyWith<$Res>? get state;

}
/// @nodoc
class _$FiscalAddressDtoCopyWithImpl<$Res>
    implements $FiscalAddressDtoCopyWith<$Res> {
  _$FiscalAddressDtoCopyWithImpl(this._self, this._then);

  final FiscalAddressDto _self;
  final $Res Function(FiscalAddressDto) _then;

/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? roadType = freezed,Object? buildingType = freezed,Object? premisesType = freezed,Object? sectorType = freezed,Object? city = freezed,Object? municipality = freezed,Object? parish = freezed,Object? state = freezed,Object? postalCode = freezed,Object? primaryPhone = freezed,}) {
  return _then(_self.copyWith(
roadType: freezed == roadType ? _self.roadType : roadType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,buildingType: freezed == buildingType ? _self.buildingType : buildingType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,premisesType: freezed == premisesType ? _self.premisesType : premisesType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,sectorType: freezed == sectorType ? _self.sectorType : sectorType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,municipality: freezed == municipality ? _self.municipality : municipality // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,parish: freezed == parish ? _self.parish : parish // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,primaryPhone: freezed == primaryPhone ? _self.primaryPhone : primaryPhone // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get roadType {
    if (_self.roadType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.roadType!, (value) {
    return _then(_self.copyWith(roadType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get buildingType {
    if (_self.buildingType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.buildingType!, (value) {
    return _then(_self.copyWith(buildingType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get premisesType {
    if (_self.premisesType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.premisesType!, (value) {
    return _then(_self.copyWith(premisesType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get sectorType {
    if (_self.sectorType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.sectorType!, (value) {
    return _then(_self.copyWith(sectorType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get municipality {
    if (_self.municipality == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.municipality!, (value) {
    return _then(_self.copyWith(municipality: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get parish {
    if (_self.parish == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.parish!, (value) {
    return _then(_self.copyWith(parish: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get state {
    if (_self.state == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.state!, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}


/// Adds pattern-matching-related methods to [FiscalAddressDto].
extension FiscalAddressDtoPatterns on FiscalAddressDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FiscalAddressDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FiscalAddressDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FiscalAddressDto value)  $default,){
final _that = this;
switch (_that) {
case _FiscalAddressDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FiscalAddressDto value)?  $default,){
final _that = this;
switch (_that) {
case _FiscalAddressDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CodeDescriptionDto? roadType,  CodeDescriptionDto? buildingType,  CodeDescriptionDto? premisesType,  CodeDescriptionDto? sectorType,  CodeDescriptionDto? city,  CodeDescriptionDto? municipality,  CodeDescriptionDto? parish,  CodeDescriptionDto? state,  String? postalCode,  String? primaryPhone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FiscalAddressDto() when $default != null:
return $default(_that.roadType,_that.buildingType,_that.premisesType,_that.sectorType,_that.city,_that.municipality,_that.parish,_that.state,_that.postalCode,_that.primaryPhone);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CodeDescriptionDto? roadType,  CodeDescriptionDto? buildingType,  CodeDescriptionDto? premisesType,  CodeDescriptionDto? sectorType,  CodeDescriptionDto? city,  CodeDescriptionDto? municipality,  CodeDescriptionDto? parish,  CodeDescriptionDto? state,  String? postalCode,  String? primaryPhone)  $default,) {final _that = this;
switch (_that) {
case _FiscalAddressDto():
return $default(_that.roadType,_that.buildingType,_that.premisesType,_that.sectorType,_that.city,_that.municipality,_that.parish,_that.state,_that.postalCode,_that.primaryPhone);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CodeDescriptionDto? roadType,  CodeDescriptionDto? buildingType,  CodeDescriptionDto? premisesType,  CodeDescriptionDto? sectorType,  CodeDescriptionDto? city,  CodeDescriptionDto? municipality,  CodeDescriptionDto? parish,  CodeDescriptionDto? state,  String? postalCode,  String? primaryPhone)?  $default,) {final _that = this;
switch (_that) {
case _FiscalAddressDto() when $default != null:
return $default(_that.roadType,_that.buildingType,_that.premisesType,_that.sectorType,_that.city,_that.municipality,_that.parish,_that.state,_that.postalCode,_that.primaryPhone);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FiscalAddressDto with DiagnosticableTreeMixin implements FiscalAddressDto {
  const _FiscalAddressDto({this.roadType, this.buildingType, this.premisesType, this.sectorType, this.city, this.municipality, this.parish, this.state, this.postalCode, this.primaryPhone});
  factory _FiscalAddressDto.fromJson(Map<String, dynamic> json) => _$FiscalAddressDtoFromJson(json);

/// Via ("19 CRUCE CON CALLE 13").
@override final  CodeDescriptionDto? roadType;
/// Edificacion ("TORRE 7 PISO 6").
@override final  CodeDescriptionDto? buildingType;
/// Local ("6-2"), o `NO APLICA`.
@override final  CodeDescriptionDto? premisesType;
/// Sector ("CENTRO").
@override final  CodeDescriptionDto? sectorType;
/// Ciudad.
@override final  CodeDescriptionDto? city;
/// Municipio.
@override final  CodeDescriptionDto? municipality;
/// Parroquia.
@override final  CodeDescriptionDto? parish;
/// Estado.
@override final  CodeDescriptionDto? state;
/// Codigo postal.
@override final  String? postalCode;
/// Telefono principal.
@override final  String? primaryPhone;

/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FiscalAddressDtoCopyWith<_FiscalAddressDto> get copyWith => __$FiscalAddressDtoCopyWithImpl<_FiscalAddressDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FiscalAddressDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'FiscalAddressDto'))
    ..add(DiagnosticsProperty('roadType', roadType))..add(DiagnosticsProperty('buildingType', buildingType))..add(DiagnosticsProperty('premisesType', premisesType))..add(DiagnosticsProperty('sectorType', sectorType))..add(DiagnosticsProperty('city', city))..add(DiagnosticsProperty('municipality', municipality))..add(DiagnosticsProperty('parish', parish))..add(DiagnosticsProperty('state', state))..add(DiagnosticsProperty('postalCode', postalCode))..add(DiagnosticsProperty('primaryPhone', primaryPhone));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FiscalAddressDto&&(identical(other.roadType, roadType) || other.roadType == roadType)&&(identical(other.buildingType, buildingType) || other.buildingType == buildingType)&&(identical(other.premisesType, premisesType) || other.premisesType == premisesType)&&(identical(other.sectorType, sectorType) || other.sectorType == sectorType)&&(identical(other.city, city) || other.city == city)&&(identical(other.municipality, municipality) || other.municipality == municipality)&&(identical(other.parish, parish) || other.parish == parish)&&(identical(other.state, state) || other.state == state)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.primaryPhone, primaryPhone) || other.primaryPhone == primaryPhone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,roadType,buildingType,premisesType,sectorType,city,municipality,parish,state,postalCode,primaryPhone);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'FiscalAddressDto(roadType: $roadType, buildingType: $buildingType, premisesType: $premisesType, sectorType: $sectorType, city: $city, municipality: $municipality, parish: $parish, state: $state, postalCode: $postalCode, primaryPhone: $primaryPhone)';
}


}

/// @nodoc
abstract mixin class _$FiscalAddressDtoCopyWith<$Res> implements $FiscalAddressDtoCopyWith<$Res> {
  factory _$FiscalAddressDtoCopyWith(_FiscalAddressDto value, $Res Function(_FiscalAddressDto) _then) = __$FiscalAddressDtoCopyWithImpl;
@override @useResult
$Res call({
 CodeDescriptionDto? roadType, CodeDescriptionDto? buildingType, CodeDescriptionDto? premisesType, CodeDescriptionDto? sectorType, CodeDescriptionDto? city, CodeDescriptionDto? municipality, CodeDescriptionDto? parish, CodeDescriptionDto? state, String? postalCode, String? primaryPhone
});


@override $CodeDescriptionDtoCopyWith<$Res>? get roadType;@override $CodeDescriptionDtoCopyWith<$Res>? get buildingType;@override $CodeDescriptionDtoCopyWith<$Res>? get premisesType;@override $CodeDescriptionDtoCopyWith<$Res>? get sectorType;@override $CodeDescriptionDtoCopyWith<$Res>? get city;@override $CodeDescriptionDtoCopyWith<$Res>? get municipality;@override $CodeDescriptionDtoCopyWith<$Res>? get parish;@override $CodeDescriptionDtoCopyWith<$Res>? get state;

}
/// @nodoc
class __$FiscalAddressDtoCopyWithImpl<$Res>
    implements _$FiscalAddressDtoCopyWith<$Res> {
  __$FiscalAddressDtoCopyWithImpl(this._self, this._then);

  final _FiscalAddressDto _self;
  final $Res Function(_FiscalAddressDto) _then;

/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? roadType = freezed,Object? buildingType = freezed,Object? premisesType = freezed,Object? sectorType = freezed,Object? city = freezed,Object? municipality = freezed,Object? parish = freezed,Object? state = freezed,Object? postalCode = freezed,Object? primaryPhone = freezed,}) {
  return _then(_FiscalAddressDto(
roadType: freezed == roadType ? _self.roadType : roadType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,buildingType: freezed == buildingType ? _self.buildingType : buildingType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,premisesType: freezed == premisesType ? _self.premisesType : premisesType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,sectorType: freezed == sectorType ? _self.sectorType : sectorType // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,municipality: freezed == municipality ? _self.municipality : municipality // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,parish: freezed == parish ? _self.parish : parish // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as CodeDescriptionDto?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,primaryPhone: freezed == primaryPhone ? _self.primaryPhone : primaryPhone // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get roadType {
    if (_self.roadType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.roadType!, (value) {
    return _then(_self.copyWith(roadType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get buildingType {
    if (_self.buildingType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.buildingType!, (value) {
    return _then(_self.copyWith(buildingType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get premisesType {
    if (_self.premisesType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.premisesType!, (value) {
    return _then(_self.copyWith(premisesType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get sectorType {
    if (_self.sectorType == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.sectorType!, (value) {
    return _then(_self.copyWith(sectorType: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get municipality {
    if (_self.municipality == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.municipality!, (value) {
    return _then(_self.copyWith(municipality: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get parish {
    if (_self.parish == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.parish!, (value) {
    return _then(_self.copyWith(parish: value));
  });
}/// Create a copy of FiscalAddressDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CodeDescriptionDtoCopyWith<$Res>? get state {
    if (_self.state == null) {
    return null;
  }

  return $CodeDescriptionDtoCopyWith<$Res>(_self.state!, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}


/// @nodoc
mixin _$VatClassDto implements DiagnosticableTreeMixin {

/// `CLASE_CONTRIBUYENTE_IVA` (`00` ordinario).
 String? get id;/// Condicion impresa en el comprobante.
 String? get description;
/// Create a copy of VatClassDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VatClassDtoCopyWith<VatClassDto> get copyWith => _$VatClassDtoCopyWithImpl<VatClassDto>(this as VatClassDto, _$identity);

  /// Serializes this VatClassDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'VatClassDto'))
    ..add(DiagnosticsProperty('id', id))..add(DiagnosticsProperty('description', description));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VatClassDto&&(identical(other.id, id) || other.id == id)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,description);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'VatClassDto(id: $id, description: $description)';
}


}

/// @nodoc
abstract mixin class $VatClassDtoCopyWith<$Res>  {
  factory $VatClassDtoCopyWith(VatClassDto value, $Res Function(VatClassDto) _then) = _$VatClassDtoCopyWithImpl;
@useResult
$Res call({
 String? id, String? description
});




}
/// @nodoc
class _$VatClassDtoCopyWithImpl<$Res>
    implements $VatClassDtoCopyWith<$Res> {
  _$VatClassDtoCopyWithImpl(this._self, this._then);

  final VatClassDto _self;
  final $Res Function(VatClassDto) _then;

/// Create a copy of VatClassDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? description = freezed,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VatClassDto].
extension VatClassDtoPatterns on VatClassDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VatClassDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VatClassDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VatClassDto value)  $default,){
final _that = this;
switch (_that) {
case _VatClassDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VatClassDto value)?  $default,){
final _that = this;
switch (_that) {
case _VatClassDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String? description)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VatClassDto() when $default != null:
return $default(_that.id,_that.description);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String? description)  $default,) {final _that = this;
switch (_that) {
case _VatClassDto():
return $default(_that.id,_that.description);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String? description)?  $default,) {final _that = this;
switch (_that) {
case _VatClassDto() when $default != null:
return $default(_that.id,_that.description);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VatClassDto with DiagnosticableTreeMixin implements VatClassDto {
  const _VatClassDto({this.id, this.description});
  factory _VatClassDto.fromJson(Map<String, dynamic> json) => _$VatClassDtoFromJson(json);

/// `CLASE_CONTRIBUYENTE_IVA` (`00` ordinario).
@override final  String? id;
/// Condicion impresa en el comprobante.
@override final  String? description;

/// Create a copy of VatClassDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VatClassDtoCopyWith<_VatClassDto> get copyWith => __$VatClassDtoCopyWithImpl<_VatClassDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VatClassDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'VatClassDto'))
    ..add(DiagnosticsProperty('id', id))..add(DiagnosticsProperty('description', description));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VatClassDto&&(identical(other.id, id) || other.id == id)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,description);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'VatClassDto(id: $id, description: $description)';
}


}

/// @nodoc
abstract mixin class _$VatClassDtoCopyWith<$Res> implements $VatClassDtoCopyWith<$Res> {
  factory _$VatClassDtoCopyWith(_VatClassDto value, $Res Function(_VatClassDto) _then) = __$VatClassDtoCopyWithImpl;
@override @useResult
$Res call({
 String? id, String? description
});




}
/// @nodoc
class __$VatClassDtoCopyWithImpl<$Res>
    implements _$VatClassDtoCopyWith<$Res> {
  __$VatClassDtoCopyWithImpl(this._self, this._then);

  final _VatClassDto _self;
  final $Res Function(_VatClassDto) _then;

/// Create a copy of VatClassDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? description = freezed,}) {
  return _then(_VatClassDto(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CommercialRegistryDto implements DiagnosticableTreeMixin {

/// Oficina de registro.
 String? get registryOffice;/// Numero de documento.
 String? get documentNumber;/// Codigo CIIU de la actividad economica.
 String? get economicActivityCode;/// Descripcion de la actividad economica.
 String? get economicActivityDescription;/// Fecha de inscripcion, ISO-8601.
 String? get registrationDate;
/// Create a copy of CommercialRegistryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommercialRegistryDtoCopyWith<CommercialRegistryDto> get copyWith => _$CommercialRegistryDtoCopyWithImpl<CommercialRegistryDto>(this as CommercialRegistryDto, _$identity);

  /// Serializes this CommercialRegistryDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CommercialRegistryDto'))
    ..add(DiagnosticsProperty('registryOffice', registryOffice))..add(DiagnosticsProperty('documentNumber', documentNumber))..add(DiagnosticsProperty('economicActivityCode', economicActivityCode))..add(DiagnosticsProperty('economicActivityDescription', economicActivityDescription))..add(DiagnosticsProperty('registrationDate', registrationDate));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CommercialRegistryDto&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.documentNumber, documentNumber) || other.documentNumber == documentNumber)&&(identical(other.economicActivityCode, economicActivityCode) || other.economicActivityCode == economicActivityCode)&&(identical(other.economicActivityDescription, economicActivityDescription) || other.economicActivityDescription == economicActivityDescription)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registryOffice,documentNumber,economicActivityCode,economicActivityDescription,registrationDate);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CommercialRegistryDto(registryOffice: $registryOffice, documentNumber: $documentNumber, economicActivityCode: $economicActivityCode, economicActivityDescription: $economicActivityDescription, registrationDate: $registrationDate)';
}


}

/// @nodoc
abstract mixin class $CommercialRegistryDtoCopyWith<$Res>  {
  factory $CommercialRegistryDtoCopyWith(CommercialRegistryDto value, $Res Function(CommercialRegistryDto) _then) = _$CommercialRegistryDtoCopyWithImpl;
@useResult
$Res call({
 String? registryOffice, String? documentNumber, String? economicActivityCode, String? economicActivityDescription, String? registrationDate
});




}
/// @nodoc
class _$CommercialRegistryDtoCopyWithImpl<$Res>
    implements $CommercialRegistryDtoCopyWith<$Res> {
  _$CommercialRegistryDtoCopyWithImpl(this._self, this._then);

  final CommercialRegistryDto _self;
  final $Res Function(CommercialRegistryDto) _then;

/// Create a copy of CommercialRegistryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? registryOffice = freezed,Object? documentNumber = freezed,Object? economicActivityCode = freezed,Object? economicActivityDescription = freezed,Object? registrationDate = freezed,}) {
  return _then(_self.copyWith(
registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as String?,documentNumber: freezed == documentNumber ? _self.documentNumber : documentNumber // ignore: cast_nullable_to_non_nullable
as String?,economicActivityCode: freezed == economicActivityCode ? _self.economicActivityCode : economicActivityCode // ignore: cast_nullable_to_non_nullable
as String?,economicActivityDescription: freezed == economicActivityDescription ? _self.economicActivityDescription : economicActivityDescription // ignore: cast_nullable_to_non_nullable
as String?,registrationDate: freezed == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CommercialRegistryDto].
extension CommercialRegistryDtoPatterns on CommercialRegistryDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CommercialRegistryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CommercialRegistryDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CommercialRegistryDto value)  $default,){
final _that = this;
switch (_that) {
case _CommercialRegistryDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CommercialRegistryDto value)?  $default,){
final _that = this;
switch (_that) {
case _CommercialRegistryDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? registryOffice,  String? documentNumber,  String? economicActivityCode,  String? economicActivityDescription,  String? registrationDate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CommercialRegistryDto() when $default != null:
return $default(_that.registryOffice,_that.documentNumber,_that.economicActivityCode,_that.economicActivityDescription,_that.registrationDate);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? registryOffice,  String? documentNumber,  String? economicActivityCode,  String? economicActivityDescription,  String? registrationDate)  $default,) {final _that = this;
switch (_that) {
case _CommercialRegistryDto():
return $default(_that.registryOffice,_that.documentNumber,_that.economicActivityCode,_that.economicActivityDescription,_that.registrationDate);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? registryOffice,  String? documentNumber,  String? economicActivityCode,  String? economicActivityDescription,  String? registrationDate)?  $default,) {final _that = this;
switch (_that) {
case _CommercialRegistryDto() when $default != null:
return $default(_that.registryOffice,_that.documentNumber,_that.economicActivityCode,_that.economicActivityDescription,_that.registrationDate);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CommercialRegistryDto with DiagnosticableTreeMixin implements CommercialRegistryDto {
  const _CommercialRegistryDto({this.registryOffice, this.documentNumber, this.economicActivityCode, this.economicActivityDescription, this.registrationDate});
  factory _CommercialRegistryDto.fromJson(Map<String, dynamic> json) => _$CommercialRegistryDtoFromJson(json);

/// Oficina de registro.
@override final  String? registryOffice;
/// Numero de documento.
@override final  String? documentNumber;
/// Codigo CIIU de la actividad economica.
@override final  String? economicActivityCode;
/// Descripcion de la actividad economica.
@override final  String? economicActivityDescription;
/// Fecha de inscripcion, ISO-8601.
@override final  String? registrationDate;

/// Create a copy of CommercialRegistryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CommercialRegistryDtoCopyWith<_CommercialRegistryDto> get copyWith => __$CommercialRegistryDtoCopyWithImpl<_CommercialRegistryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CommercialRegistryDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CommercialRegistryDto'))
    ..add(DiagnosticsProperty('registryOffice', registryOffice))..add(DiagnosticsProperty('documentNumber', documentNumber))..add(DiagnosticsProperty('economicActivityCode', economicActivityCode))..add(DiagnosticsProperty('economicActivityDescription', economicActivityDescription))..add(DiagnosticsProperty('registrationDate', registrationDate));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CommercialRegistryDto&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.documentNumber, documentNumber) || other.documentNumber == documentNumber)&&(identical(other.economicActivityCode, economicActivityCode) || other.economicActivityCode == economicActivityCode)&&(identical(other.economicActivityDescription, economicActivityDescription) || other.economicActivityDescription == economicActivityDescription)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registryOffice,documentNumber,economicActivityCode,economicActivityDescription,registrationDate);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CommercialRegistryDto(registryOffice: $registryOffice, documentNumber: $documentNumber, economicActivityCode: $economicActivityCode, economicActivityDescription: $economicActivityDescription, registrationDate: $registrationDate)';
}


}

/// @nodoc
abstract mixin class _$CommercialRegistryDtoCopyWith<$Res> implements $CommercialRegistryDtoCopyWith<$Res> {
  factory _$CommercialRegistryDtoCopyWith(_CommercialRegistryDto value, $Res Function(_CommercialRegistryDto) _then) = __$CommercialRegistryDtoCopyWithImpl;
@override @useResult
$Res call({
 String? registryOffice, String? documentNumber, String? economicActivityCode, String? economicActivityDescription, String? registrationDate
});




}
/// @nodoc
class __$CommercialRegistryDtoCopyWithImpl<$Res>
    implements _$CommercialRegistryDtoCopyWith<$Res> {
  __$CommercialRegistryDtoCopyWithImpl(this._self, this._then);

  final _CommercialRegistryDto _self;
  final $Res Function(_CommercialRegistryDto) _then;

/// Create a copy of CommercialRegistryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? registryOffice = freezed,Object? documentNumber = freezed,Object? economicActivityCode = freezed,Object? economicActivityDescription = freezed,Object? registrationDate = freezed,}) {
  return _then(_CommercialRegistryDto(
registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as String?,documentNumber: freezed == documentNumber ? _self.documentNumber : documentNumber // ignore: cast_nullable_to_non_nullable
as String?,economicActivityCode: freezed == economicActivityCode ? _self.economicActivityCode : economicActivityCode // ignore: cast_nullable_to_non_nullable
as String?,economicActivityDescription: freezed == economicActivityDescription ? _self.economicActivityDescription : economicActivityDescription // ignore: cast_nullable_to_non_nullable
as String?,registrationDate: freezed == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$TaxpayerRelationDto implements DiagnosticableTreeMixin {

/// RIF sin guiones. Puede ser de una persona o de otra empresa.
 String? get rif;/// Cedula, sin la letra.
 String? get nationalId;/// Nombres.
 String? get firstName;/// Apellidos, o la razon social si es una empresa.
 String? get lastName;/// Relacion con el contribuyente (`AUTORIZADO USO INTERNET`, `SOCIO`...).
/// El representante legal llega sin ella.
 String? get relationDescription;
/// Create a copy of TaxpayerRelationDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaxpayerRelationDtoCopyWith<TaxpayerRelationDto> get copyWith => _$TaxpayerRelationDtoCopyWithImpl<TaxpayerRelationDto>(this as TaxpayerRelationDto, _$identity);

  /// Serializes this TaxpayerRelationDto to a JSON map.
  Map<String, dynamic> toJson();

@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'TaxpayerRelationDto'))
    ..add(DiagnosticsProperty('rif', rif))..add(DiagnosticsProperty('nationalId', nationalId))..add(DiagnosticsProperty('firstName', firstName))..add(DiagnosticsProperty('lastName', lastName))..add(DiagnosticsProperty('relationDescription', relationDescription));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaxpayerRelationDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.relationDescription, relationDescription) || other.relationDescription == relationDescription));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif,nationalId,firstName,lastName,relationDescription);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'TaxpayerRelationDto(rif: $rif, nationalId: $nationalId, firstName: $firstName, lastName: $lastName, relationDescription: $relationDescription)';
}


}

/// @nodoc
abstract mixin class $TaxpayerRelationDtoCopyWith<$Res>  {
  factory $TaxpayerRelationDtoCopyWith(TaxpayerRelationDto value, $Res Function(TaxpayerRelationDto) _then) = _$TaxpayerRelationDtoCopyWithImpl;
@useResult
$Res call({
 String? rif, String? nationalId, String? firstName, String? lastName, String? relationDescription
});




}
/// @nodoc
class _$TaxpayerRelationDtoCopyWithImpl<$Res>
    implements $TaxpayerRelationDtoCopyWith<$Res> {
  _$TaxpayerRelationDtoCopyWithImpl(this._self, this._then);

  final TaxpayerRelationDto _self;
  final $Res Function(TaxpayerRelationDto) _then;

/// Create a copy of TaxpayerRelationDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = freezed,Object? nationalId = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? relationDescription = freezed,}) {
  return _then(_self.copyWith(
rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,relationDescription: freezed == relationDescription ? _self.relationDescription : relationDescription // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaxpayerRelationDto].
extension TaxpayerRelationDtoPatterns on TaxpayerRelationDto {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaxpayerRelationDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaxpayerRelationDto() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaxpayerRelationDto value)  $default,){
final _that = this;
switch (_that) {
case _TaxpayerRelationDto():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaxpayerRelationDto value)?  $default,){
final _that = this;
switch (_that) {
case _TaxpayerRelationDto() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  String? relationDescription)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaxpayerRelationDto() when $default != null:
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.relationDescription);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  String? relationDescription)  $default,) {final _that = this;
switch (_that) {
case _TaxpayerRelationDto():
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.relationDescription);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? rif,  String? nationalId,  String? firstName,  String? lastName,  String? relationDescription)?  $default,) {final _that = this;
switch (_that) {
case _TaxpayerRelationDto() when $default != null:
return $default(_that.rif,_that.nationalId,_that.firstName,_that.lastName,_that.relationDescription);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TaxpayerRelationDto with DiagnosticableTreeMixin implements TaxpayerRelationDto {
  const _TaxpayerRelationDto({this.rif, this.nationalId, this.firstName, this.lastName, this.relationDescription});
  factory _TaxpayerRelationDto.fromJson(Map<String, dynamic> json) => _$TaxpayerRelationDtoFromJson(json);

/// RIF sin guiones. Puede ser de una persona o de otra empresa.
@override final  String? rif;
/// Cedula, sin la letra.
@override final  String? nationalId;
/// Nombres.
@override final  String? firstName;
/// Apellidos, o la razon social si es una empresa.
@override final  String? lastName;
/// Relacion con el contribuyente (`AUTORIZADO USO INTERNET`, `SOCIO`...).
/// El representante legal llega sin ella.
@override final  String? relationDescription;

/// Create a copy of TaxpayerRelationDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaxpayerRelationDtoCopyWith<_TaxpayerRelationDto> get copyWith => __$TaxpayerRelationDtoCopyWithImpl<_TaxpayerRelationDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TaxpayerRelationDtoToJson(this, );
}
@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'TaxpayerRelationDto'))
    ..add(DiagnosticsProperty('rif', rif))..add(DiagnosticsProperty('nationalId', nationalId))..add(DiagnosticsProperty('firstName', firstName))..add(DiagnosticsProperty('lastName', lastName))..add(DiagnosticsProperty('relationDescription', relationDescription));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaxpayerRelationDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.relationDescription, relationDescription) || other.relationDescription == relationDescription));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif,nationalId,firstName,lastName,relationDescription);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'TaxpayerRelationDto(rif: $rif, nationalId: $nationalId, firstName: $firstName, lastName: $lastName, relationDescription: $relationDescription)';
}


}

/// @nodoc
abstract mixin class _$TaxpayerRelationDtoCopyWith<$Res> implements $TaxpayerRelationDtoCopyWith<$Res> {
  factory _$TaxpayerRelationDtoCopyWith(_TaxpayerRelationDto value, $Res Function(_TaxpayerRelationDto) _then) = __$TaxpayerRelationDtoCopyWithImpl;
@override @useResult
$Res call({
 String? rif, String? nationalId, String? firstName, String? lastName, String? relationDescription
});




}
/// @nodoc
class __$TaxpayerRelationDtoCopyWithImpl<$Res>
    implements _$TaxpayerRelationDtoCopyWith<$Res> {
  __$TaxpayerRelationDtoCopyWithImpl(this._self, this._then);

  final _TaxpayerRelationDto _self;
  final $Res Function(_TaxpayerRelationDto) _then;

/// Create a copy of TaxpayerRelationDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = freezed,Object? nationalId = freezed,Object? firstName = freezed,Object? lastName = freezed,Object? relationDescription = freezed,}) {
  return _then(_TaxpayerRelationDto(
rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,relationDescription: freezed == relationDescription ? _self.relationDescription : relationDescription // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
