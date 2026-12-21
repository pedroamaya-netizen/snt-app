// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'corporate_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CorporateRecord {

/// Razon social.
 String? get legalName;/// RIF juridico, formateado (`J123456789`).
 String? get taxId;/// Tipo de sociedad, como lo escribe el padron.
 String? get companyType;/// Oficina del Registro Mercantil.
 String? get registryOffice;/// Tomo y numero: `12-A, número 34`.
 String? get volumeAndNumber;/// Fecha de inscripcion en el Registro Mercantil, `dd/mm/aaaa`.
 String? get registeredOn;/// Domicilio fiscal en una linea.
 String? get fiscalAddress;/// Actividad economica con su CIIU: `VENTA AL POR MENOR (CIIU 4711)`.
 String? get mainActivity;/// Ejercicio fiscal sin año: `1 de enero al 31 de diciembre`.
 String? get fiscalYear;/// Oficina del SENIAT de adscripcion.
 String? get adscriptionOffice;/// Capital suscrito en bolivares: `Bs. 19.515,00`. `null` cuando SAREN
/// no lo dio.
 String? get subscribedCapital;
/// Create a copy of CorporateRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CorporateRecordCopyWith<CorporateRecord> get copyWith => _$CorporateRecordCopyWithImpl<CorporateRecord>(this as CorporateRecord, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CorporateRecord&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.volumeAndNumber, volumeAndNumber) || other.volumeAndNumber == volumeAndNumber)&&(identical(other.registeredOn, registeredOn) || other.registeredOn == registeredOn)&&(identical(other.fiscalAddress, fiscalAddress) || other.fiscalAddress == fiscalAddress)&&(identical(other.mainActivity, mainActivity) || other.mainActivity == mainActivity)&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.adscriptionOffice, adscriptionOffice) || other.adscriptionOffice == adscriptionOffice)&&(identical(other.subscribedCapital, subscribedCapital) || other.subscribedCapital == subscribedCapital));
}


@override
int get hashCode => Object.hash(runtimeType,legalName,taxId,companyType,registryOffice,volumeAndNumber,registeredOn,fiscalAddress,mainActivity,fiscalYear,adscriptionOffice,subscribedCapital);

@override
String toString() {
  return 'CorporateRecord(legalName: $legalName, taxId: $taxId, companyType: $companyType, registryOffice: $registryOffice, volumeAndNumber: $volumeAndNumber, registeredOn: $registeredOn, fiscalAddress: $fiscalAddress, mainActivity: $mainActivity, fiscalYear: $fiscalYear, adscriptionOffice: $adscriptionOffice, subscribedCapital: $subscribedCapital)';
}


}

/// @nodoc
abstract mixin class $CorporateRecordCopyWith<$Res>  {
  factory $CorporateRecordCopyWith(CorporateRecord value, $Res Function(CorporateRecord) _then) = _$CorporateRecordCopyWithImpl;
@useResult
$Res call({
 String? legalName, String? taxId, String? companyType, String? registryOffice, String? volumeAndNumber, String? registeredOn, String? fiscalAddress, String? mainActivity, String? fiscalYear, String? adscriptionOffice, String? subscribedCapital
});




}
/// @nodoc
class _$CorporateRecordCopyWithImpl<$Res>
    implements $CorporateRecordCopyWith<$Res> {
  _$CorporateRecordCopyWithImpl(this._self, this._then);

  final CorporateRecord _self;
  final $Res Function(CorporateRecord) _then;

/// Create a copy of CorporateRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? legalName = freezed,Object? taxId = freezed,Object? companyType = freezed,Object? registryOffice = freezed,Object? volumeAndNumber = freezed,Object? registeredOn = freezed,Object? fiscalAddress = freezed,Object? mainActivity = freezed,Object? fiscalYear = freezed,Object? adscriptionOffice = freezed,Object? subscribedCapital = freezed,}) {
  return _then(_self.copyWith(
legalName: freezed == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String?,taxId: freezed == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as String?,registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as String?,volumeAndNumber: freezed == volumeAndNumber ? _self.volumeAndNumber : volumeAndNumber // ignore: cast_nullable_to_non_nullable
as String?,registeredOn: freezed == registeredOn ? _self.registeredOn : registeredOn // ignore: cast_nullable_to_non_nullable
as String?,fiscalAddress: freezed == fiscalAddress ? _self.fiscalAddress : fiscalAddress // ignore: cast_nullable_to_non_nullable
as String?,mainActivity: freezed == mainActivity ? _self.mainActivity : mainActivity // ignore: cast_nullable_to_non_nullable
as String?,fiscalYear: freezed == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as String?,adscriptionOffice: freezed == adscriptionOffice ? _self.adscriptionOffice : adscriptionOffice // ignore: cast_nullable_to_non_nullable
as String?,subscribedCapital: freezed == subscribedCapital ? _self.subscribedCapital : subscribedCapital // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CorporateRecord].
extension CorporateRecordPatterns on CorporateRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CorporateRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CorporateRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CorporateRecord value)  $default,){
final _that = this;
switch (_that) {
case _CorporateRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CorporateRecord value)?  $default,){
final _that = this;
switch (_that) {
case _CorporateRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? legalName,  String? taxId,  String? companyType,  String? registryOffice,  String? volumeAndNumber,  String? registeredOn,  String? fiscalAddress,  String? mainActivity,  String? fiscalYear,  String? adscriptionOffice,  String? subscribedCapital)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CorporateRecord() when $default != null:
return $default(_that.legalName,_that.taxId,_that.companyType,_that.registryOffice,_that.volumeAndNumber,_that.registeredOn,_that.fiscalAddress,_that.mainActivity,_that.fiscalYear,_that.adscriptionOffice,_that.subscribedCapital);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? legalName,  String? taxId,  String? companyType,  String? registryOffice,  String? volumeAndNumber,  String? registeredOn,  String? fiscalAddress,  String? mainActivity,  String? fiscalYear,  String? adscriptionOffice,  String? subscribedCapital)  $default,) {final _that = this;
switch (_that) {
case _CorporateRecord():
return $default(_that.legalName,_that.taxId,_that.companyType,_that.registryOffice,_that.volumeAndNumber,_that.registeredOn,_that.fiscalAddress,_that.mainActivity,_that.fiscalYear,_that.adscriptionOffice,_that.subscribedCapital);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? legalName,  String? taxId,  String? companyType,  String? registryOffice,  String? volumeAndNumber,  String? registeredOn,  String? fiscalAddress,  String? mainActivity,  String? fiscalYear,  String? adscriptionOffice,  String? subscribedCapital)?  $default,) {final _that = this;
switch (_that) {
case _CorporateRecord() when $default != null:
return $default(_that.legalName,_that.taxId,_that.companyType,_that.registryOffice,_that.volumeAndNumber,_that.registeredOn,_that.fiscalAddress,_that.mainActivity,_that.fiscalYear,_that.adscriptionOffice,_that.subscribedCapital);case _:
  return null;

}
}

}

/// @nodoc


class _CorporateRecord implements CorporateRecord {
  const _CorporateRecord({this.legalName, this.taxId, this.companyType, this.registryOffice, this.volumeAndNumber, this.registeredOn, this.fiscalAddress, this.mainActivity, this.fiscalYear, this.adscriptionOffice, this.subscribedCapital});
  

/// Razon social.
@override final  String? legalName;
/// RIF juridico, formateado (`J123456789`).
@override final  String? taxId;
/// Tipo de sociedad, como lo escribe el padron.
@override final  String? companyType;
/// Oficina del Registro Mercantil.
@override final  String? registryOffice;
/// Tomo y numero: `12-A, número 34`.
@override final  String? volumeAndNumber;
/// Fecha de inscripcion en el Registro Mercantil, `dd/mm/aaaa`.
@override final  String? registeredOn;
/// Domicilio fiscal en una linea.
@override final  String? fiscalAddress;
/// Actividad economica con su CIIU: `VENTA AL POR MENOR (CIIU 4711)`.
@override final  String? mainActivity;
/// Ejercicio fiscal sin año: `1 de enero al 31 de diciembre`.
@override final  String? fiscalYear;
/// Oficina del SENIAT de adscripcion.
@override final  String? adscriptionOffice;
/// Capital suscrito en bolivares: `Bs. 19.515,00`. `null` cuando SAREN
/// no lo dio.
@override final  String? subscribedCapital;

/// Create a copy of CorporateRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CorporateRecordCopyWith<_CorporateRecord> get copyWith => __$CorporateRecordCopyWithImpl<_CorporateRecord>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CorporateRecord&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.companyType, companyType) || other.companyType == companyType)&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.volumeAndNumber, volumeAndNumber) || other.volumeAndNumber == volumeAndNumber)&&(identical(other.registeredOn, registeredOn) || other.registeredOn == registeredOn)&&(identical(other.fiscalAddress, fiscalAddress) || other.fiscalAddress == fiscalAddress)&&(identical(other.mainActivity, mainActivity) || other.mainActivity == mainActivity)&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.adscriptionOffice, adscriptionOffice) || other.adscriptionOffice == adscriptionOffice)&&(identical(other.subscribedCapital, subscribedCapital) || other.subscribedCapital == subscribedCapital));
}


@override
int get hashCode => Object.hash(runtimeType,legalName,taxId,companyType,registryOffice,volumeAndNumber,registeredOn,fiscalAddress,mainActivity,fiscalYear,adscriptionOffice,subscribedCapital);

@override
String toString() {
  return 'CorporateRecord(legalName: $legalName, taxId: $taxId, companyType: $companyType, registryOffice: $registryOffice, volumeAndNumber: $volumeAndNumber, registeredOn: $registeredOn, fiscalAddress: $fiscalAddress, mainActivity: $mainActivity, fiscalYear: $fiscalYear, adscriptionOffice: $adscriptionOffice, subscribedCapital: $subscribedCapital)';
}


}

/// @nodoc
abstract mixin class _$CorporateRecordCopyWith<$Res> implements $CorporateRecordCopyWith<$Res> {
  factory _$CorporateRecordCopyWith(_CorporateRecord value, $Res Function(_CorporateRecord) _then) = __$CorporateRecordCopyWithImpl;
@override @useResult
$Res call({
 String? legalName, String? taxId, String? companyType, String? registryOffice, String? volumeAndNumber, String? registeredOn, String? fiscalAddress, String? mainActivity, String? fiscalYear, String? adscriptionOffice, String? subscribedCapital
});




}
/// @nodoc
class __$CorporateRecordCopyWithImpl<$Res>
    implements _$CorporateRecordCopyWith<$Res> {
  __$CorporateRecordCopyWithImpl(this._self, this._then);

  final _CorporateRecord _self;
  final $Res Function(_CorporateRecord) _then;

/// Create a copy of CorporateRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? legalName = freezed,Object? taxId = freezed,Object? companyType = freezed,Object? registryOffice = freezed,Object? volumeAndNumber = freezed,Object? registeredOn = freezed,Object? fiscalAddress = freezed,Object? mainActivity = freezed,Object? fiscalYear = freezed,Object? adscriptionOffice = freezed,Object? subscribedCapital = freezed,}) {
  return _then(_CorporateRecord(
legalName: freezed == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String?,taxId: freezed == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String?,companyType: freezed == companyType ? _self.companyType : companyType // ignore: cast_nullable_to_non_nullable
as String?,registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as String?,volumeAndNumber: freezed == volumeAndNumber ? _self.volumeAndNumber : volumeAndNumber // ignore: cast_nullable_to_non_nullable
as String?,registeredOn: freezed == registeredOn ? _self.registeredOn : registeredOn // ignore: cast_nullable_to_non_nullable
as String?,fiscalAddress: freezed == fiscalAddress ? _self.fiscalAddress : fiscalAddress // ignore: cast_nullable_to_non_nullable
as String?,mainActivity: freezed == mainActivity ? _self.mainActivity : mainActivity // ignore: cast_nullable_to_non_nullable
as String?,fiscalYear: freezed == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as String?,adscriptionOffice: freezed == adscriptionOffice ? _self.adscriptionOffice : adscriptionOffice // ignore: cast_nullable_to_non_nullable
as String?,subscribedCapital: freezed == subscribedCapital ? _self.subscribedCapital : subscribedCapital // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
