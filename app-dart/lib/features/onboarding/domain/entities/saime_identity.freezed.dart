// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saime_identity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SaimeIdentity {

/// Nombres, en mayusculas: `PEDRO JOSE`.
 String? get givenNames;/// Apellidos, en mayusculas: `CASTILLO ROJAS`.
 String? get surnames;/// Fecha de nacimiento, sin hora.
 DateTime? get birthDate;/// Sexo.
 Sex? get sex;/// Codigo del catalogo `estados-civiles`: de `1` a `4`.
 String? get maritalStatusCode;
/// Create a copy of SaimeIdentity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SaimeIdentityCopyWith<SaimeIdentity> get copyWith => _$SaimeIdentityCopyWithImpl<SaimeIdentity>(this as SaimeIdentity, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SaimeIdentity&&(identical(other.givenNames, givenNames) || other.givenNames == givenNames)&&(identical(other.surnames, surnames) || other.surnames == surnames)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.maritalStatusCode, maritalStatusCode) || other.maritalStatusCode == maritalStatusCode));
}


@override
int get hashCode => Object.hash(runtimeType,givenNames,surnames,birthDate,sex,maritalStatusCode);

@override
String toString() {
  return 'SaimeIdentity(givenNames: $givenNames, surnames: $surnames, birthDate: $birthDate, sex: $sex, maritalStatusCode: $maritalStatusCode)';
}


}

/// @nodoc
abstract mixin class $SaimeIdentityCopyWith<$Res>  {
  factory $SaimeIdentityCopyWith(SaimeIdentity value, $Res Function(SaimeIdentity) _then) = _$SaimeIdentityCopyWithImpl;
@useResult
$Res call({
 String? givenNames, String? surnames, DateTime? birthDate, Sex? sex, String? maritalStatusCode
});




}
/// @nodoc
class _$SaimeIdentityCopyWithImpl<$Res>
    implements $SaimeIdentityCopyWith<$Res> {
  _$SaimeIdentityCopyWithImpl(this._self, this._then);

  final SaimeIdentity _self;
  final $Res Function(SaimeIdentity) _then;

/// Create a copy of SaimeIdentity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? givenNames = freezed,Object? surnames = freezed,Object? birthDate = freezed,Object? sex = freezed,Object? maritalStatusCode = freezed,}) {
  return _then(_self.copyWith(
givenNames: freezed == givenNames ? _self.givenNames : givenNames // ignore: cast_nullable_to_non_nullable
as String?,surnames: freezed == surnames ? _self.surnames : surnames // ignore: cast_nullable_to_non_nullable
as String?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as DateTime?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as Sex?,maritalStatusCode: freezed == maritalStatusCode ? _self.maritalStatusCode : maritalStatusCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SaimeIdentity].
extension SaimeIdentityPatterns on SaimeIdentity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SaimeIdentity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SaimeIdentity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SaimeIdentity value)  $default,){
final _that = this;
switch (_that) {
case _SaimeIdentity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SaimeIdentity value)?  $default,){
final _that = this;
switch (_that) {
case _SaimeIdentity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? givenNames,  String? surnames,  DateTime? birthDate,  Sex? sex,  String? maritalStatusCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SaimeIdentity() when $default != null:
return $default(_that.givenNames,_that.surnames,_that.birthDate,_that.sex,_that.maritalStatusCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? givenNames,  String? surnames,  DateTime? birthDate,  Sex? sex,  String? maritalStatusCode)  $default,) {final _that = this;
switch (_that) {
case _SaimeIdentity():
return $default(_that.givenNames,_that.surnames,_that.birthDate,_that.sex,_that.maritalStatusCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? givenNames,  String? surnames,  DateTime? birthDate,  Sex? sex,  String? maritalStatusCode)?  $default,) {final _that = this;
switch (_that) {
case _SaimeIdentity() when $default != null:
return $default(_that.givenNames,_that.surnames,_that.birthDate,_that.sex,_that.maritalStatusCode);case _:
  return null;

}
}

}

/// @nodoc


class _SaimeIdentity implements SaimeIdentity {
  const _SaimeIdentity({this.givenNames, this.surnames, this.birthDate, this.sex, this.maritalStatusCode});
  

/// Nombres, en mayusculas: `PEDRO JOSE`.
@override final  String? givenNames;
/// Apellidos, en mayusculas: `CASTILLO ROJAS`.
@override final  String? surnames;
/// Fecha de nacimiento, sin hora.
@override final  DateTime? birthDate;
/// Sexo.
@override final  Sex? sex;
/// Codigo del catalogo `estados-civiles`: de `1` a `4`.
@override final  String? maritalStatusCode;

/// Create a copy of SaimeIdentity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SaimeIdentityCopyWith<_SaimeIdentity> get copyWith => __$SaimeIdentityCopyWithImpl<_SaimeIdentity>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SaimeIdentity&&(identical(other.givenNames, givenNames) || other.givenNames == givenNames)&&(identical(other.surnames, surnames) || other.surnames == surnames)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.maritalStatusCode, maritalStatusCode) || other.maritalStatusCode == maritalStatusCode));
}


@override
int get hashCode => Object.hash(runtimeType,givenNames,surnames,birthDate,sex,maritalStatusCode);

@override
String toString() {
  return 'SaimeIdentity(givenNames: $givenNames, surnames: $surnames, birthDate: $birthDate, sex: $sex, maritalStatusCode: $maritalStatusCode)';
}


}

/// @nodoc
abstract mixin class _$SaimeIdentityCopyWith<$Res> implements $SaimeIdentityCopyWith<$Res> {
  factory _$SaimeIdentityCopyWith(_SaimeIdentity value, $Res Function(_SaimeIdentity) _then) = __$SaimeIdentityCopyWithImpl;
@override @useResult
$Res call({
 String? givenNames, String? surnames, DateTime? birthDate, Sex? sex, String? maritalStatusCode
});




}
/// @nodoc
class __$SaimeIdentityCopyWithImpl<$Res>
    implements _$SaimeIdentityCopyWith<$Res> {
  __$SaimeIdentityCopyWithImpl(this._self, this._then);

  final _SaimeIdentity _self;
  final $Res Function(_SaimeIdentity) _then;

/// Create a copy of SaimeIdentity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? givenNames = freezed,Object? surnames = freezed,Object? birthDate = freezed,Object? sex = freezed,Object? maritalStatusCode = freezed,}) {
  return _then(_SaimeIdentity(
givenNames: freezed == givenNames ? _self.givenNames : givenNames // ignore: cast_nullable_to_non_nullable
as String?,surnames: freezed == surnames ? _self.surnames : surnames // ignore: cast_nullable_to_non_nullable
as String?,birthDate: freezed == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as DateTime?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as Sex?,maritalStatusCode: freezed == maritalStatusCode ? _self.maritalStatusCode : maritalStatusCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
