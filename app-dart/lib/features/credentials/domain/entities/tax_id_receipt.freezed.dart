// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tax_id_receipt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaxIdReceipt {

/// Persona o entidad.
 TaxIdReceiptKind get kind;/// Nombre o razon social.
 String get holderName;/// RIF formateado.
 String get taxId;/// `true` si es el expediente de quien inicio sesion: los endpoints de
/// actualizacion solo escriben ese.
 bool get canUpdate;/// Fecha de emision, `dd/MM/yyyy`.
 String? get issuedAt;/// Numero del comprobante (`certificateNumber`). Va en el QR.
 String? get receiptNumber;/// Firma autorizada (`1268486930-NVF`): codigo derivado del RIF que la
/// verificacion del QR recalcula. No es de ningun funcionario.
 String? get authorizedSignature;/// Inscripcion en el RIF, `dd/MM/yyyy`.
 String? get registeredAt;/// Ultima actualizacion del expediente, `dd/MM/yyyy`.
 String? get lastUpdatedAt;/// Domicilio fiscal completo en el orden del comprobante de la web, en
/// mayusculas. Es el mismo en la pantalla y en el PDF: la pantalla
/// mostraba uno sin parroquia ni municipio (QA, STAPPCONTR-6).
 String? get printedAddress;/// Actividad economica principal, `4719 — DESCRIPCION`.
 String? get economicActivity;/// Cierre fiscal, `31/Diciembre`.
 String? get fiscalYearEnd;/// Tipo de contribuyente del padron (`CONTRIBUYENTE NO ESPECIAL`). Sin
/// el, el que da el regimen de la sesion.
 String? get contributorType;/// Condicion IVA que imprime el comprobante ("Contribuyente No Especial
/// del IVA"). Falta si el contribuyente no tiene obligaciones de IVA
/// vigentes.
 String? get vatClass;/// `true` si el contribuyente tiene la obligacion que lleva la retencion
/// del 75 %; si no, el comprobante imprime la del 100 %.
 bool get vatWithholdingObligation;/// Unidad de adscripcion: la gerencia regional del contribuyente.
 String? get regionalOffice;/// Sede de la unidad de adscripcion. El comprobante la imprime despues
/// de [regionalOffice], tras una barra.
 String? get regionalHeadquarters;/// Nombre como lo imprime el comprobante: en mayusculas y, en una
/// sucesion o una comuna, con esa palabra delante. Sin el, [holderName].
 String? get printedHolderName;/// Numero del registro nacional de exportadores, si es exportador.
 String? get exporterRegistrationNumber;/// Firmas personales que lista el comprobante, si tiene.
 TaxIdReceiptSignatures? get personalSignatures;/// Cedula, solo persona natural.
 String? get nationalId;/// Estado civil (`SOLTERO`), solo persona natural.
 String? get maritalStatus;/// Fecha de nacimiento (`dd/mm/aaaa`), solo persona natural.
 String? get birthDate;/// Nacionalidad (`VENEZUELA`), solo persona natural.
 String? get nationality;/// Tipo de sociedad (`COMPANIA O SOCIEDAD ANONIMA`), solo persona
/// juridica.
 String? get companyType;/// Registro mercantil (oficina · numero), solo persona juridica.
 String? get commercialRegistry;/// Fecha de inscripcion en el registro, solo persona juridica.
 String? get registryDate;
/// Create a copy of TaxIdReceipt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaxIdReceiptCopyWith<TaxIdReceipt> get copyWith => _$TaxIdReceiptCopyWithImpl<TaxIdReceipt>(this as TaxIdReceipt, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaxIdReceipt&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.holderName, holderName) || other.holderName == holderName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.canUpdate, canUpdate) || other.canUpdate == canUpdate)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.authorizedSignature, authorizedSignature) || other.authorizedSignature == authorizedSignature)&&(identical(other.registeredAt, registeredAt) || other.registeredAt == registeredAt)&&(identical(other.lastUpdatedAt, lastUpdatedAt) || other.lastUpdatedAt == lastUpdatedAt)&&(identical(other.printedAddress, printedAddress) || other.printedAddress == printedAddress)&&(identical(other.economicActivity, economicActivity) || other.economicActivity == economicActivity)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.contributorType, contributorType) || other.contributorType == contributorType)&&(identical(other.vatClass, vatClass) || other.vatClass == vatClass)&&(identical(other.vatWithholdingObligation, vatWithholdingObligation) || other.vatWithholdingObligation == vatWithholdingObligation)&&(identical(other.regionalOffice, regionalOffice) || other.regionalOffice == regionalOffice)&&(identical(other.regionalHeadquarters, regionalHeadquarters) || other.regionalHeadquarters == regionalHeadquarters)&&(identical(other.printedHolderName, printedHolderName) || other.printedHolderName == printedHolderName)&&(identical(other.exporterRegistrationNumber, exporterRegistrationNumber) || other.exporterRegistrationNumber == exporterRegistrationNumber)&&(identical(other.personalSignatures, personalSignatures) || other.personalSignatures == personalSignatures)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.commercialRegistry, commercialRegistry) || other.commercialRegistry == commercialRegistry)&&(identical(other.registryDate, registryDate) || other.registryDate == registryDate));
}


@override
int get hashCode => Object.hashAll([runtimeType,kind,holderName,taxId,canUpdate,issuedAt,receiptNumber,authorizedSignature,registeredAt,lastUpdatedAt,printedAddress,economicActivity,fiscalYearEnd,contributorType,vatClass,vatWithholdingObligation,regionalOffice,regionalHeadquarters,printedHolderName,exporterRegistrationNumber,personalSignatures,nationalId,maritalStatus,birthDate,nationality,companyType,commercialRegistry,registryDate]);

@override
String toString() {
  return 'TaxIdReceipt(kind: $kind, holderName: $holderName, taxId: $taxId, canUpdate: $canUpdate, issuedAt: $issuedAt, receiptNumber: $receiptNumber, authorizedSignature: $authorizedSignature, registeredAt: $registeredAt, lastUpdatedAt: $lastUpdatedAt, printedAddress: $printedAddress, economicActivity: $economicActivity, fiscalYearEnd: $fiscalYearEnd, contributorType: $contributorType, vatClass: $vatClass, vatWithholdingObligation: $vatWithholdingObligation, regionalOffice: $regionalOffice, regionalHeadquarters: $regionalHeadquarters, printedHolderName: $printedHolderName, exporterRegistrationNumber: $exporterRegistrationNumber, personalSignatures: $personalSignatures, nationalId: $nationalId, maritalStatus: $maritalStatus, birthDate: $birthDate, nationality: $nationality, companyType: $companyType, commercialRegistry: $commercialRegistry, registryDate: $registryDate)';
}


}

/// @nodoc
abstract mixin class $TaxIdReceiptCopyWith<$Res>  {
  factory $TaxIdReceiptCopyWith(TaxIdReceipt value, $Res Function(TaxIdReceipt) _then) = _$TaxIdReceiptCopyWithImpl;
@useResult
$Res call({
 TaxIdReceiptKind kind, String holderName, String taxId, bool canUpdate, String? issuedAt, String? receiptNumber, String? authorizedSignature, String? registeredAt, String? lastUpdatedAt, String? printedAddress, String? economicActivity, String? fiscalYearEnd, String? contributorType, String? vatClass, bool vatWithholdingObligation, String? regionalOffice, String? regionalHeadquarters, String? printedHolderName, String? exporterRegistrationNumber, TaxIdReceiptSignatures? personalSignatures, String? nationalId, String? maritalStatus, String? birthDate, String? nationality, String? companyType, String? commercialRegistry, String? registryDate
});




}
/// @nodoc
class _$TaxIdReceiptCopyWithImpl<$Res>
    implements $TaxIdReceiptCopyWith<$Res> {
  _$TaxIdReceiptCopyWithImpl(this._self, this._then);

  final TaxIdReceipt _self;
  final $Res Function(TaxIdReceipt) _then;

/// Create a copy of TaxIdReceipt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? holderName = null,Object? taxId = null,Object? canUpdate = null,Object? issuedAt = freezed,Object? receiptNumber = freezed,Object? authorizedSignature = freezed,Object? registeredAt = freezed,Object? lastUpdatedAt = freezed,Object? printedAddress = freezed,Object? economicActivity = freezed,Object? fiscalYearEnd = freezed,Object? contributorType = freezed,Object? vatClass = freezed,Object? vatWithholdingObligation = null,Object? regionalOffice = freezed,Object? regionalHeadquarters = freezed,Object? printedHolderName = freezed,Object? exporterRegistrationNumber = freezed,Object? personalSignatures = freezed,Object? nationalId = freezed,Object? maritalStatus = freezed,Object? birthDate = freezed,Object? nationality = freezed,Object? companyType = freezed,Object? commercialRegistry = freezed,Object? registryDate = freezed,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaxIdReceiptKind,holderName: null == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String,taxId: null == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String,canUpdate: null == canUpdate ? _self.canUpdate : canUpdate // ignore: cast_nullable_to_non_nullable
as bool,issuedAt: freezed == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as String?,receiptNumber: freezed == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String?,authorizedSignature: freezed == authorizedSignature ? _self.authorizedSignature : authorizedSignature // ignore: cast_nullable_to_non_nullable
as String?,registeredAt: freezed == registeredAt ? _self.registeredAt : registeredAt // ignore: cast_nullable_to_non_nullable
as String?,lastUpdatedAt: freezed == lastUpdatedAt ? _self.lastUpdatedAt : lastUpdatedAt // ignore: cast_nullable_to_non_nullable
as String?,printedAddress: freezed == printedAddress ? _self.printedAddress : printedAddress // ignore: cast_nullable_to_non_nullable
as String?,economicActivity: freezed == economicActivity ? _self.economicActivity : economicActivity // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,contributorType: freezed == contributorType ? _self.contributorType : contributorType // ignore: cast_nullable_to_non_nullable
as String?,vatClass: freezed == vatClass ? _self.vatClass : vatClass // ignore: cast_nullable_to_non_nullable
as String?,vatWithholdingObligation: null == vatWithholdingObligation ? _self.vatWithholdingObligation : vatWithholdingObligation // ignore: cast_nullable_to_non_nullable
as bool,regionalOffice: freezed == regionalOffice ? _self.regionalOffice : regionalOffice // ignore: cast_nullable_to_non_nullable
as String?,regionalHeadquarters: freezed == regionalHeadquarters ? _self.regionalHeadquarters : regionalHeadquarters // ignore: cast_nullable_to_non_nullable
as String?,printedHolderName: freezed == printedHolderName ? _self.printedHolderName : printedHolderName // ignore: cast_nullable_to_non_nullable
as String?,exporterRegistrationNumber: freezed == exporterRegistrationNumber ? _self.exporterRegistrationNumber : exporterRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,personalSignatures: freezed == personalSignatures ? _self.personalSignatures : personalSignatures // ignore: cast_nullable_to_non_nullable
as TaxIdReceiptSignatures?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,maritalStatus: freezed == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as String?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as String?,nationality: freezed == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as String?,commercialRegistry: freezed == commercialRegistry ? _self.commercialRegistry : commercialRegistry // ignore: cast_nullable_to_non_nullable
as String?,registryDate: freezed == registryDate ? _self.registryDate : registryDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaxIdReceipt].
extension TaxIdReceiptPatterns on TaxIdReceipt {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaxIdReceipt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaxIdReceipt() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaxIdReceipt value)  $default,){
final _that = this;
switch (_that) {
case _TaxIdReceipt():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaxIdReceipt value)?  $default,){
final _that = this;
switch (_that) {
case _TaxIdReceipt() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TaxIdReceiptKind kind,  String holderName,  String taxId,  bool canUpdate,  String? issuedAt,  String? receiptNumber,  String? authorizedSignature,  String? registeredAt,  String? lastUpdatedAt,  String? printedAddress,  String? economicActivity,  String? fiscalYearEnd,  String? contributorType,  String? vatClass,  bool vatWithholdingObligation,  String? regionalOffice,  String? regionalHeadquarters,  String? printedHolderName,  String? exporterRegistrationNumber,  TaxIdReceiptSignatures? personalSignatures,  String? nationalId,  String? maritalStatus,  String? birthDate,  String? nationality,  String? companyType,  String? commercialRegistry,  String? registryDate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaxIdReceipt() when $default != null:
return $default(_that.kind,_that.holderName,_that.taxId,_that.canUpdate,_that.issuedAt,_that.receiptNumber,_that.authorizedSignature,_that.registeredAt,_that.lastUpdatedAt,_that.printedAddress,_that.economicActivity,_that.fiscalYearEnd,_that.contributorType,_that.vatClass,_that.vatWithholdingObligation,_that.regionalOffice,_that.regionalHeadquarters,_that.printedHolderName,_that.exporterRegistrationNumber,_that.personalSignatures,_that.nationalId,_that.maritalStatus,_that.birthDate,_that.nationality,_that.companyType,_that.commercialRegistry,_that.registryDate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TaxIdReceiptKind kind,  String holderName,  String taxId,  bool canUpdate,  String? issuedAt,  String? receiptNumber,  String? authorizedSignature,  String? registeredAt,  String? lastUpdatedAt,  String? printedAddress,  String? economicActivity,  String? fiscalYearEnd,  String? contributorType,  String? vatClass,  bool vatWithholdingObligation,  String? regionalOffice,  String? regionalHeadquarters,  String? printedHolderName,  String? exporterRegistrationNumber,  TaxIdReceiptSignatures? personalSignatures,  String? nationalId,  String? maritalStatus,  String? birthDate,  String? nationality,  String? companyType,  String? commercialRegistry,  String? registryDate)  $default,) {final _that = this;
switch (_that) {
case _TaxIdReceipt():
return $default(_that.kind,_that.holderName,_that.taxId,_that.canUpdate,_that.issuedAt,_that.receiptNumber,_that.authorizedSignature,_that.registeredAt,_that.lastUpdatedAt,_that.printedAddress,_that.economicActivity,_that.fiscalYearEnd,_that.contributorType,_that.vatClass,_that.vatWithholdingObligation,_that.regionalOffice,_that.regionalHeadquarters,_that.printedHolderName,_that.exporterRegistrationNumber,_that.personalSignatures,_that.nationalId,_that.maritalStatus,_that.birthDate,_that.nationality,_that.companyType,_that.commercialRegistry,_that.registryDate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TaxIdReceiptKind kind,  String holderName,  String taxId,  bool canUpdate,  String? issuedAt,  String? receiptNumber,  String? authorizedSignature,  String? registeredAt,  String? lastUpdatedAt,  String? printedAddress,  String? economicActivity,  String? fiscalYearEnd,  String? contributorType,  String? vatClass,  bool vatWithholdingObligation,  String? regionalOffice,  String? regionalHeadquarters,  String? printedHolderName,  String? exporterRegistrationNumber,  TaxIdReceiptSignatures? personalSignatures,  String? nationalId,  String? maritalStatus,  String? birthDate,  String? nationality,  String? companyType,  String? commercialRegistry,  String? registryDate)?  $default,) {final _that = this;
switch (_that) {
case _TaxIdReceipt() when $default != null:
return $default(_that.kind,_that.holderName,_that.taxId,_that.canUpdate,_that.issuedAt,_that.receiptNumber,_that.authorizedSignature,_that.registeredAt,_that.lastUpdatedAt,_that.printedAddress,_that.economicActivity,_that.fiscalYearEnd,_that.contributorType,_that.vatClass,_that.vatWithholdingObligation,_that.regionalOffice,_that.regionalHeadquarters,_that.printedHolderName,_that.exporterRegistrationNumber,_that.personalSignatures,_that.nationalId,_that.maritalStatus,_that.birthDate,_that.nationality,_that.companyType,_that.commercialRegistry,_that.registryDate);case _:
  return null;

}
}

}

/// @nodoc


class _TaxIdReceipt implements TaxIdReceipt {
  const _TaxIdReceipt({required this.kind, required this.holderName, required this.taxId, required this.canUpdate, this.issuedAt, this.receiptNumber, this.authorizedSignature, this.registeredAt, this.lastUpdatedAt, this.printedAddress, this.economicActivity, this.fiscalYearEnd, this.contributorType, this.vatClass, this.vatWithholdingObligation = false, this.regionalOffice, this.regionalHeadquarters, this.printedHolderName, this.exporterRegistrationNumber, this.personalSignatures, this.nationalId, this.maritalStatus, this.birthDate, this.nationality, this.companyType, this.commercialRegistry, this.registryDate});
  

/// Persona o entidad.
@override final  TaxIdReceiptKind kind;
/// Nombre o razon social.
@override final  String holderName;
/// RIF formateado.
@override final  String taxId;
/// `true` si es el expediente de quien inicio sesion: los endpoints de
/// actualizacion solo escriben ese.
@override final  bool canUpdate;
/// Fecha de emision, `dd/MM/yyyy`.
@override final  String? issuedAt;
/// Numero del comprobante (`certificateNumber`). Va en el QR.
@override final  String? receiptNumber;
/// Firma autorizada (`1268486930-NVF`): codigo derivado del RIF que la
/// verificacion del QR recalcula. No es de ningun funcionario.
@override final  String? authorizedSignature;
/// Inscripcion en el RIF, `dd/MM/yyyy`.
@override final  String? registeredAt;
/// Ultima actualizacion del expediente, `dd/MM/yyyy`.
@override final  String? lastUpdatedAt;
/// Domicilio fiscal completo en el orden del comprobante de la web, en
/// mayusculas. Es el mismo en la pantalla y en el PDF: la pantalla
/// mostraba uno sin parroquia ni municipio (QA, STAPPCONTR-6).
@override final  String? printedAddress;
/// Actividad economica principal, `4719 — DESCRIPCION`.
@override final  String? economicActivity;
/// Cierre fiscal, `31/Diciembre`.
@override final  String? fiscalYearEnd;
/// Tipo de contribuyente del padron (`CONTRIBUYENTE NO ESPECIAL`). Sin
/// el, el que da el regimen de la sesion.
@override final  String? contributorType;
/// Condicion IVA que imprime el comprobante ("Contribuyente No Especial
/// del IVA"). Falta si el contribuyente no tiene obligaciones de IVA
/// vigentes.
@override final  String? vatClass;
/// `true` si el contribuyente tiene la obligacion que lleva la retencion
/// del 75 %; si no, el comprobante imprime la del 100 %.
@override@JsonKey() final  bool vatWithholdingObligation;
/// Unidad de adscripcion: la gerencia regional del contribuyente.
@override final  String? regionalOffice;
/// Sede de la unidad de adscripcion. El comprobante la imprime despues
/// de [regionalOffice], tras una barra.
@override final  String? regionalHeadquarters;
/// Nombre como lo imprime el comprobante: en mayusculas y, en una
/// sucesion o una comuna, con esa palabra delante. Sin el, [holderName].
@override final  String? printedHolderName;
/// Numero del registro nacional de exportadores, si es exportador.
@override final  String? exporterRegistrationNumber;
/// Firmas personales que lista el comprobante, si tiene.
@override final  TaxIdReceiptSignatures? personalSignatures;
/// Cedula, solo persona natural.
@override final  String? nationalId;
/// Estado civil (`SOLTERO`), solo persona natural.
@override final  String? maritalStatus;
/// Fecha de nacimiento (`dd/mm/aaaa`), solo persona natural.
@override final  String? birthDate;
/// Nacionalidad (`VENEZUELA`), solo persona natural.
@override final  String? nationality;
/// Tipo de sociedad (`COMPANIA O SOCIEDAD ANONIMA`), solo persona
/// juridica.
@override final  String? companyType;
/// Registro mercantil (oficina · numero), solo persona juridica.
@override final  String? commercialRegistry;
/// Fecha de inscripcion en el registro, solo persona juridica.
@override final  String? registryDate;

/// Create a copy of TaxIdReceipt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaxIdReceiptCopyWith<_TaxIdReceipt> get copyWith => __$TaxIdReceiptCopyWithImpl<_TaxIdReceipt>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaxIdReceipt&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.holderName, holderName) || other.holderName == holderName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.canUpdate, canUpdate) || other.canUpdate == canUpdate)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.authorizedSignature, authorizedSignature) || other.authorizedSignature == authorizedSignature)&&(identical(other.registeredAt, registeredAt) || other.registeredAt == registeredAt)&&(identical(other.lastUpdatedAt, lastUpdatedAt) || other.lastUpdatedAt == lastUpdatedAt)&&(identical(other.printedAddress, printedAddress) || other.printedAddress == printedAddress)&&(identical(other.economicActivity, economicActivity) || other.economicActivity == economicActivity)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.contributorType, contributorType) || other.contributorType == contributorType)&&(identical(other.vatClass, vatClass) || other.vatClass == vatClass)&&(identical(other.vatWithholdingObligation, vatWithholdingObligation) || other.vatWithholdingObligation == vatWithholdingObligation)&&(identical(other.regionalOffice, regionalOffice) || other.regionalOffice == regionalOffice)&&(identical(other.regionalHeadquarters, regionalHeadquarters) || other.regionalHeadquarters == regionalHeadquarters)&&(identical(other.printedHolderName, printedHolderName) || other.printedHolderName == printedHolderName)&&(identical(other.exporterRegistrationNumber, exporterRegistrationNumber) || other.exporterRegistrationNumber == exporterRegistrationNumber)&&(identical(other.personalSignatures, personalSignatures) || other.personalSignatures == personalSignatures)&&(identical(other.nationalId, nationalId) || other.nationalId == nationalId)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.commercialRegistry, commercialRegistry) || other.commercialRegistry == commercialRegistry)&&(identical(other.registryDate, registryDate) || other.registryDate == registryDate));
}


@override
int get hashCode => Object.hashAll([runtimeType,kind,holderName,taxId,canUpdate,issuedAt,receiptNumber,authorizedSignature,registeredAt,lastUpdatedAt,printedAddress,economicActivity,fiscalYearEnd,contributorType,vatClass,vatWithholdingObligation,regionalOffice,regionalHeadquarters,printedHolderName,exporterRegistrationNumber,personalSignatures,nationalId,maritalStatus,birthDate,nationality,companyType,commercialRegistry,registryDate]);

@override
String toString() {
  return 'TaxIdReceipt(kind: $kind, holderName: $holderName, taxId: $taxId, canUpdate: $canUpdate, issuedAt: $issuedAt, receiptNumber: $receiptNumber, authorizedSignature: $authorizedSignature, registeredAt: $registeredAt, lastUpdatedAt: $lastUpdatedAt, printedAddress: $printedAddress, economicActivity: $economicActivity, fiscalYearEnd: $fiscalYearEnd, contributorType: $contributorType, vatClass: $vatClass, vatWithholdingObligation: $vatWithholdingObligation, regionalOffice: $regionalOffice, regionalHeadquarters: $regionalHeadquarters, printedHolderName: $printedHolderName, exporterRegistrationNumber: $exporterRegistrationNumber, personalSignatures: $personalSignatures, nationalId: $nationalId, maritalStatus: $maritalStatus, birthDate: $birthDate, nationality: $nationality, companyType: $companyType, commercialRegistry: $commercialRegistry, registryDate: $registryDate)';
}


}

/// @nodoc
abstract mixin class _$TaxIdReceiptCopyWith<$Res> implements $TaxIdReceiptCopyWith<$Res> {
  factory _$TaxIdReceiptCopyWith(_TaxIdReceipt value, $Res Function(_TaxIdReceipt) _then) = __$TaxIdReceiptCopyWithImpl;
@override @useResult
$Res call({
 TaxIdReceiptKind kind, String holderName, String taxId, bool canUpdate, String? issuedAt, String? receiptNumber, String? authorizedSignature, String? registeredAt, String? lastUpdatedAt, String? printedAddress, String? economicActivity, String? fiscalYearEnd, String? contributorType, String? vatClass, bool vatWithholdingObligation, String? regionalOffice, String? regionalHeadquarters, String? printedHolderName, String? exporterRegistrationNumber, TaxIdReceiptSignatures? personalSignatures, String? nationalId, String? maritalStatus, String? birthDate, String? nationality, String? companyType, String? commercialRegistry, String? registryDate
});




}
/// @nodoc
class __$TaxIdReceiptCopyWithImpl<$Res>
    implements _$TaxIdReceiptCopyWith<$Res> {
  __$TaxIdReceiptCopyWithImpl(this._self, this._then);

  final _TaxIdReceipt _self;
  final $Res Function(_TaxIdReceipt) _then;

/// Create a copy of TaxIdReceipt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? holderName = null,Object? taxId = null,Object? canUpdate = null,Object? issuedAt = freezed,Object? receiptNumber = freezed,Object? authorizedSignature = freezed,Object? registeredAt = freezed,Object? lastUpdatedAt = freezed,Object? printedAddress = freezed,Object? economicActivity = freezed,Object? fiscalYearEnd = freezed,Object? contributorType = freezed,Object? vatClass = freezed,Object? vatWithholdingObligation = null,Object? regionalOffice = freezed,Object? regionalHeadquarters = freezed,Object? printedHolderName = freezed,Object? exporterRegistrationNumber = freezed,Object? personalSignatures = freezed,Object? nationalId = freezed,Object? maritalStatus = freezed,Object? birthDate = freezed,Object? nationality = freezed,Object? companyType = freezed,Object? commercialRegistry = freezed,Object? registryDate = freezed,}) {
  return _then(_TaxIdReceipt(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaxIdReceiptKind,holderName: null == holderName ? _self.holderName : holderName // ignore: cast_nullable_to_non_nullable
as String,taxId: null == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String,canUpdate: null == canUpdate ? _self.canUpdate : canUpdate // ignore: cast_nullable_to_non_nullable
as bool,issuedAt: freezed == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as String?,receiptNumber: freezed == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String?,authorizedSignature: freezed == authorizedSignature ? _self.authorizedSignature : authorizedSignature // ignore: cast_nullable_to_non_nullable
as String?,registeredAt: freezed == registeredAt ? _self.registeredAt : registeredAt // ignore: cast_nullable_to_non_nullable
as String?,lastUpdatedAt: freezed == lastUpdatedAt ? _self.lastUpdatedAt : lastUpdatedAt // ignore: cast_nullable_to_non_nullable
as String?,printedAddress: freezed == printedAddress ? _self.printedAddress : printedAddress // ignore: cast_nullable_to_non_nullable
as String?,economicActivity: freezed == economicActivity ? _self.economicActivity : economicActivity // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,contributorType: freezed == contributorType ? _self.contributorType : contributorType // ignore: cast_nullable_to_non_nullable
as String?,vatClass: freezed == vatClass ? _self.vatClass : vatClass // ignore: cast_nullable_to_non_nullable
as String?,vatWithholdingObligation: null == vatWithholdingObligation ? _self.vatWithholdingObligation : vatWithholdingObligation // ignore: cast_nullable_to_non_nullable
as bool,regionalOffice: freezed == regionalOffice ? _self.regionalOffice : regionalOffice // ignore: cast_nullable_to_non_nullable
as String?,regionalHeadquarters: freezed == regionalHeadquarters ? _self.regionalHeadquarters : regionalHeadquarters // ignore: cast_nullable_to_non_nullable
as String?,printedHolderName: freezed == printedHolderName ? _self.printedHolderName : printedHolderName // ignore: cast_nullable_to_non_nullable
as String?,exporterRegistrationNumber: freezed == exporterRegistrationNumber ? _self.exporterRegistrationNumber : exporterRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,personalSignatures: freezed == personalSignatures ? _self.personalSignatures : personalSignatures // ignore: cast_nullable_to_non_nullable
as TaxIdReceiptSignatures?,nationalId: freezed == nationalId ? _self.nationalId : nationalId // ignore: cast_nullable_to_non_nullable
as String?,maritalStatus: freezed == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as String?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as String?,nationality: freezed == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as String?,commercialRegistry: freezed == commercialRegistry ? _self.commercialRegistry : commercialRegistry // ignore: cast_nullable_to_non_nullable
as String?,registryDate: freezed == registryDate ? _self.registryDate : registryDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
