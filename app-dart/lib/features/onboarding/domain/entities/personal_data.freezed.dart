// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'personal_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PersonalData {

/// Primer nombre.
 String get firstName;/// Primer apellido.
 String get firstSurname;/// Fecha de nacimiento, sin hora. Real y no futura.
 DateTime get birthDate;/// Sexo.
 Sex get sex;/// Estado civil.
 MaritalStatus get maritalStatus;/// Segundo nombre, si tiene.
 String? get secondName;/// Segundo apellido, si tiene.
 String? get secondSurname;
/// Create a copy of PersonalData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonalDataCopyWith<PersonalData> get copyWith => _$PersonalDataCopyWithImpl<PersonalData>(this as PersonalData, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PersonalData&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.firstSurname, firstSurname) || other.firstSurname == firstSurname)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.secondName, secondName) || other.secondName == secondName)&&(identical(other.secondSurname, secondSurname) || other.secondSurname == secondSurname));
}


@override
int get hashCode => Object.hash(runtimeType,firstName,firstSurname,birthDate,sex,maritalStatus,secondName,secondSurname);

@override
String toString() {
  return 'PersonalData(firstName: $firstName, firstSurname: $firstSurname, birthDate: $birthDate, sex: $sex, maritalStatus: $maritalStatus, secondName: $secondName, secondSurname: $secondSurname)';
}


}

/// @nodoc
abstract mixin class $PersonalDataCopyWith<$Res>  {
  factory $PersonalDataCopyWith(PersonalData value, $Res Function(PersonalData) _then) = _$PersonalDataCopyWithImpl;
@useResult
$Res call({
 String firstName, String firstSurname, DateTime birthDate, Sex sex, MaritalStatus maritalStatus, String? secondName, String? secondSurname
});




}
/// @nodoc
class _$PersonalDataCopyWithImpl<$Res>
    implements $PersonalDataCopyWith<$Res> {
  _$PersonalDataCopyWithImpl(this._self, this._then);

  final PersonalData _self;
  final $Res Function(PersonalData) _then;

/// Create a copy of PersonalData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? firstName = null,Object? firstSurname = null,Object? birthDate = null,Object? sex = null,Object? maritalStatus = null,Object? secondName = freezed,Object? secondSurname = freezed,}) {
  return _then(_self.copyWith(
firstName: null == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String,firstSurname: null == firstSurname ? _self.firstSurname : firstSurname // ignore: cast_nullable_to_non_nullable
as String,birthDate: null == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as DateTime,sex: null == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as Sex,maritalStatus: null == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as MaritalStatus,secondName: freezed == secondName ? _self.secondName : secondName // ignore: cast_nullable_to_non_nullable
as String?,secondSurname: freezed == secondSurname ? _self.secondSurname : secondSurname // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PersonalData].
extension PersonalDataPatterns on PersonalData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PersonalData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PersonalData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PersonalData value)  $default,){
final _that = this;
switch (_that) {
case _PersonalData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PersonalData value)?  $default,){
final _that = this;
switch (_that) {
case _PersonalData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String firstName,  String firstSurname,  DateTime birthDate,  Sex sex,  MaritalStatus maritalStatus,  String? secondName,  String? secondSurname)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PersonalData() when $default != null:
return $default(_that.firstName,_that.firstSurname,_that.birthDate,_that.sex,_that.maritalStatus,_that.secondName,_that.secondSurname);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String firstName,  String firstSurname,  DateTime birthDate,  Sex sex,  MaritalStatus maritalStatus,  String? secondName,  String? secondSurname)  $default,) {final _that = this;
switch (_that) {
case _PersonalData():
return $default(_that.firstName,_that.firstSurname,_that.birthDate,_that.sex,_that.maritalStatus,_that.secondName,_that.secondSurname);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String firstName,  String firstSurname,  DateTime birthDate,  Sex sex,  MaritalStatus maritalStatus,  String? secondName,  String? secondSurname)?  $default,) {final _that = this;
switch (_that) {
case _PersonalData() when $default != null:
return $default(_that.firstName,_that.firstSurname,_that.birthDate,_that.sex,_that.maritalStatus,_that.secondName,_that.secondSurname);case _:
  return null;

}
}

}

/// @nodoc


class _PersonalData implements PersonalData {
  const _PersonalData({required this.firstName, required this.firstSurname, required this.birthDate, required this.sex, required this.maritalStatus, this.secondName, this.secondSurname});
  

/// Primer nombre.
@override final  String firstName;
/// Primer apellido.
@override final  String firstSurname;
/// Fecha de nacimiento, sin hora. Real y no futura.
@override final  DateTime birthDate;
/// Sexo.
@override final  Sex sex;
/// Estado civil.
@override final  MaritalStatus maritalStatus;
/// Segundo nombre, si tiene.
@override final  String? secondName;
/// Segundo apellido, si tiene.
@override final  String? secondSurname;

/// Create a copy of PersonalData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonalDataCopyWith<_PersonalData> get copyWith => __$PersonalDataCopyWithImpl<_PersonalData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PersonalData&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.firstSurname, firstSurname) || other.firstSurname == firstSurname)&&(identical(other.birthDate, birthDate) || other.birthDate == birthDate)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.maritalStatus, maritalStatus) || other.maritalStatus == maritalStatus)&&(identical(other.secondName, secondName) || other.secondName == secondName)&&(identical(other.secondSurname, secondSurname) || other.secondSurname == secondSurname));
}


@override
int get hashCode => Object.hash(runtimeType,firstName,firstSurname,birthDate,sex,maritalStatus,secondName,secondSurname);

@override
String toString() {
  return 'PersonalData(firstName: $firstName, firstSurname: $firstSurname, birthDate: $birthDate, sex: $sex, maritalStatus: $maritalStatus, secondName: $secondName, secondSurname: $secondSurname)';
}


}

/// @nodoc
abstract mixin class _$PersonalDataCopyWith<$Res> implements $PersonalDataCopyWith<$Res> {
  factory _$PersonalDataCopyWith(_PersonalData value, $Res Function(_PersonalData) _then) = __$PersonalDataCopyWithImpl;
@override @useResult
$Res call({
 String firstName, String firstSurname, DateTime birthDate, Sex sex, MaritalStatus maritalStatus, String? secondName, String? secondSurname
});




}
/// @nodoc
class __$PersonalDataCopyWithImpl<$Res>
    implements _$PersonalDataCopyWith<$Res> {
  __$PersonalDataCopyWithImpl(this._self, this._then);

  final _PersonalData _self;
  final $Res Function(_PersonalData) _then;

/// Create a copy of PersonalData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? firstName = null,Object? firstSurname = null,Object? birthDate = null,Object? sex = null,Object? maritalStatus = null,Object? secondName = freezed,Object? secondSurname = freezed,}) {
  return _then(_PersonalData(
firstName: null == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String,firstSurname: null == firstSurname ? _self.firstSurname : firstSurname // ignore: cast_nullable_to_non_nullable
as String,birthDate: null == birthDate ? _self.birthDate : birthDate // ignore: cast_nullable_to_non_nullable
as DateTime,sex: null == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as Sex,maritalStatus: null == maritalStatus ? _self.maritalStatus : maritalStatus // ignore: cast_nullable_to_non_nullable
as MaritalStatus,secondName: freezed == secondName ? _self.secondName : secondName // ignore: cast_nullable_to_non_nullable
as String?,secondSurname: freezed == secondSurname ? _self.secondSurname : secondSurname // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
