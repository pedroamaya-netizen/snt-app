// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UserProfile {

/// Nombre completo.
 String get fullName;/// RIF personal.
 String get taxId;/// Correo verificado.
 String get email;/// Telefono verificado.
 String get phone;/// Domicilio fiscal, ya formateado.
 String get address;/// Nombre(s) de la persona; en una empresa, la razon social. `null` si el
/// padron no lo trae.
 String? get givenNames;/// Apellido(s) de la persona. `null` en una empresa o si el padron no
/// lo trae.
 String? get surnames;/// Cierre fiscal, `31/Diciembre`. `null` si el padron no lo trae.
 String? get fiscalYearEnd;/// Estado del certificado electronico ("Vigente · vence 10/01/2027").
/// `null` si no se sabe.
 String? get certificate;/// Cuantas empresas tiene vinculadas. `null` si no se sabe.
 int? get linkedCompanies;
/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserProfileCopyWith<UserProfile> get copyWith => _$UserProfileCopyWithImpl<UserProfile>(this as UserProfile, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserProfile&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.givenNames, givenNames) || other.givenNames == givenNames)&&(identical(other.surnames, surnames) || other.surnames == surnames)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.certificate, certificate) || other.certificate == certificate)&&(identical(other.linkedCompanies, linkedCompanies) || other.linkedCompanies == linkedCompanies));
}


@override
int get hashCode => Object.hash(runtimeType,fullName,taxId,email,phone,address,givenNames,surnames,fiscalYearEnd,certificate,linkedCompanies);

@override
String toString() {
  return 'UserProfile(fullName: $fullName, taxId: $taxId, email: $email, phone: $phone, address: $address, givenNames: $givenNames, surnames: $surnames, fiscalYearEnd: $fiscalYearEnd, certificate: $certificate, linkedCompanies: $linkedCompanies)';
}


}

/// @nodoc
abstract mixin class $UserProfileCopyWith<$Res>  {
  factory $UserProfileCopyWith(UserProfile value, $Res Function(UserProfile) _then) = _$UserProfileCopyWithImpl;
@useResult
$Res call({
 String fullName, String taxId, String email, String phone, String address, String? givenNames, String? surnames, String? fiscalYearEnd, String? certificate, int? linkedCompanies
});




}
/// @nodoc
class _$UserProfileCopyWithImpl<$Res>
    implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._self, this._then);

  final UserProfile _self;
  final $Res Function(UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullName = null,Object? taxId = null,Object? email = null,Object? phone = null,Object? address = null,Object? givenNames = freezed,Object? surnames = freezed,Object? fiscalYearEnd = freezed,Object? certificate = freezed,Object? linkedCompanies = freezed,}) {
  return _then(_self.copyWith(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,taxId: null == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,givenNames: freezed == givenNames ? _self.givenNames : givenNames // ignore: cast_nullable_to_non_nullable
as String?,surnames: freezed == surnames ? _self.surnames : surnames // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,certificate: freezed == certificate ? _self.certificate : certificate // ignore: cast_nullable_to_non_nullable
as String?,linkedCompanies: freezed == linkedCompanies ? _self.linkedCompanies : linkedCompanies // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserProfile].
extension UserProfilePatterns on UserProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserProfile value)  $default,){
final _that = this;
switch (_that) {
case _UserProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserProfile value)?  $default,){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fullName,  String taxId,  String email,  String phone,  String address,  String? givenNames,  String? surnames,  String? fiscalYearEnd,  String? certificate,  int? linkedCompanies)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.fullName,_that.taxId,_that.email,_that.phone,_that.address,_that.givenNames,_that.surnames,_that.fiscalYearEnd,_that.certificate,_that.linkedCompanies);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fullName,  String taxId,  String email,  String phone,  String address,  String? givenNames,  String? surnames,  String? fiscalYearEnd,  String? certificate,  int? linkedCompanies)  $default,) {final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that.fullName,_that.taxId,_that.email,_that.phone,_that.address,_that.givenNames,_that.surnames,_that.fiscalYearEnd,_that.certificate,_that.linkedCompanies);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fullName,  String taxId,  String email,  String phone,  String address,  String? givenNames,  String? surnames,  String? fiscalYearEnd,  String? certificate,  int? linkedCompanies)?  $default,) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.fullName,_that.taxId,_that.email,_that.phone,_that.address,_that.givenNames,_that.surnames,_that.fiscalYearEnd,_that.certificate,_that.linkedCompanies);case _:
  return null;

}
}

}

/// @nodoc


class _UserProfile extends UserProfile {
  const _UserProfile({required this.fullName, required this.taxId, required this.email, required this.phone, required this.address, this.givenNames, this.surnames, this.fiscalYearEnd, this.certificate, this.linkedCompanies}): super._();
  

/// Nombre completo.
@override final  String fullName;
/// RIF personal.
@override final  String taxId;
/// Correo verificado.
@override final  String email;
/// Telefono verificado.
@override final  String phone;
/// Domicilio fiscal, ya formateado.
@override final  String address;
/// Nombre(s) de la persona; en una empresa, la razon social. `null` si el
/// padron no lo trae.
@override final  String? givenNames;
/// Apellido(s) de la persona. `null` en una empresa o si el padron no
/// lo trae.
@override final  String? surnames;
/// Cierre fiscal, `31/Diciembre`. `null` si el padron no lo trae.
@override final  String? fiscalYearEnd;
/// Estado del certificado electronico ("Vigente · vence 10/01/2027").
/// `null` si no se sabe.
@override final  String? certificate;
/// Cuantas empresas tiene vinculadas. `null` si no se sabe.
@override final  int? linkedCompanies;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserProfileCopyWith<_UserProfile> get copyWith => __$UserProfileCopyWithImpl<_UserProfile>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserProfile&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.givenNames, givenNames) || other.givenNames == givenNames)&&(identical(other.surnames, surnames) || other.surnames == surnames)&&(identical(other.fiscalYearEnd, fiscalYearEnd) || other.fiscalYearEnd == fiscalYearEnd)&&(identical(other.certificate, certificate) || other.certificate == certificate)&&(identical(other.linkedCompanies, linkedCompanies) || other.linkedCompanies == linkedCompanies));
}


@override
int get hashCode => Object.hash(runtimeType,fullName,taxId,email,phone,address,givenNames,surnames,fiscalYearEnd,certificate,linkedCompanies);

@override
String toString() {
  return 'UserProfile(fullName: $fullName, taxId: $taxId, email: $email, phone: $phone, address: $address, givenNames: $givenNames, surnames: $surnames, fiscalYearEnd: $fiscalYearEnd, certificate: $certificate, linkedCompanies: $linkedCompanies)';
}


}

/// @nodoc
abstract mixin class _$UserProfileCopyWith<$Res> implements $UserProfileCopyWith<$Res> {
  factory _$UserProfileCopyWith(_UserProfile value, $Res Function(_UserProfile) _then) = __$UserProfileCopyWithImpl;
@override @useResult
$Res call({
 String fullName, String taxId, String email, String phone, String address, String? givenNames, String? surnames, String? fiscalYearEnd, String? certificate, int? linkedCompanies
});




}
/// @nodoc
class __$UserProfileCopyWithImpl<$Res>
    implements _$UserProfileCopyWith<$Res> {
  __$UserProfileCopyWithImpl(this._self, this._then);

  final _UserProfile _self;
  final $Res Function(_UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullName = null,Object? taxId = null,Object? email = null,Object? phone = null,Object? address = null,Object? givenNames = freezed,Object? surnames = freezed,Object? fiscalYearEnd = freezed,Object? certificate = freezed,Object? linkedCompanies = freezed,}) {
  return _then(_UserProfile(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,taxId: null == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,givenNames: freezed == givenNames ? _self.givenNames : givenNames // ignore: cast_nullable_to_non_nullable
as String?,surnames: freezed == surnames ? _self.surnames : surnames // ignore: cast_nullable_to_non_nullable
as String?,fiscalYearEnd: freezed == fiscalYearEnd ? _self.fiscalYearEnd : fiscalYearEnd // ignore: cast_nullable_to_non_nullable
as String?,certificate: freezed == certificate ? _self.certificate : certificate // ignore: cast_nullable_to_non_nullable
as String?,linkedCompanies: freezed == linkedCompanies ? _self.linkedCompanies : linkedCompanies // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
