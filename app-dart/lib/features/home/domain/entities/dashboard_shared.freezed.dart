// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dashboard_shared.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LinkedCompany {

/// RIF de la empresa. Es su identificador en el selector de perfil.
 String get rif;/// Razon social completa.
 String get legalName;/// Estado de la cuenta empresarial ("Activa").
 String get status;/// Rol de la persona dentro de la empresa ("Accionista").
 String get personRole;/// Tareas empresariales pendientes, para el aviso del Inicio personal.
 int get pendingTasks;
/// Create a copy of LinkedCompany
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LinkedCompanyCopyWith<LinkedCompany> get copyWith => _$LinkedCompanyCopyWithImpl<LinkedCompany>(this as LinkedCompany, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LinkedCompany&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.status, status) || other.status == status)&&(identical(other.personRole, personRole) || other.personRole == personRole)&&(identical(other.pendingTasks, pendingTasks) || other.pendingTasks == pendingTasks));
}


@override
int get hashCode => Object.hash(runtimeType,rif,legalName,status,personRole,pendingTasks);

@override
String toString() {
  return 'LinkedCompany(rif: $rif, legalName: $legalName, status: $status, personRole: $personRole, pendingTasks: $pendingTasks)';
}


}

/// @nodoc
abstract mixin class $LinkedCompanyCopyWith<$Res>  {
  factory $LinkedCompanyCopyWith(LinkedCompany value, $Res Function(LinkedCompany) _then) = _$LinkedCompanyCopyWithImpl;
@useResult
$Res call({
 String rif, String legalName, String status, String personRole, int pendingTasks
});




}
/// @nodoc
class _$LinkedCompanyCopyWithImpl<$Res>
    implements $LinkedCompanyCopyWith<$Res> {
  _$LinkedCompanyCopyWithImpl(this._self, this._then);

  final LinkedCompany _self;
  final $Res Function(LinkedCompany) _then;

/// Create a copy of LinkedCompany
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = null,Object? legalName = null,Object? status = null,Object? personRole = null,Object? pendingTasks = null,}) {
  return _then(_self.copyWith(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,personRole: null == personRole ? _self.personRole : personRole // ignore: cast_nullable_to_non_nullable
as String,pendingTasks: null == pendingTasks ? _self.pendingTasks : pendingTasks // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LinkedCompany].
extension LinkedCompanyPatterns on LinkedCompany {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LinkedCompany value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LinkedCompany() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LinkedCompany value)  $default,){
final _that = this;
switch (_that) {
case _LinkedCompany():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LinkedCompany value)?  $default,){
final _that = this;
switch (_that) {
case _LinkedCompany() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String rif,  String legalName,  String status,  String personRole,  int pendingTasks)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LinkedCompany() when $default != null:
return $default(_that.rif,_that.legalName,_that.status,_that.personRole,_that.pendingTasks);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String rif,  String legalName,  String status,  String personRole,  int pendingTasks)  $default,) {final _that = this;
switch (_that) {
case _LinkedCompany():
return $default(_that.rif,_that.legalName,_that.status,_that.personRole,_that.pendingTasks);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String rif,  String legalName,  String status,  String personRole,  int pendingTasks)?  $default,) {final _that = this;
switch (_that) {
case _LinkedCompany() when $default != null:
return $default(_that.rif,_that.legalName,_that.status,_that.personRole,_that.pendingTasks);case _:
  return null;

}
}

}

/// @nodoc


class _LinkedCompany implements LinkedCompany {
  const _LinkedCompany({required this.rif, required this.legalName, required this.status, required this.personRole, this.pendingTasks = 0});
  

/// RIF de la empresa. Es su identificador en el selector de perfil.
@override final  String rif;
/// Razon social completa.
@override final  String legalName;
/// Estado de la cuenta empresarial ("Activa").
@override final  String status;
/// Rol de la persona dentro de la empresa ("Accionista").
@override final  String personRole;
/// Tareas empresariales pendientes, para el aviso del Inicio personal.
@override@JsonKey() final  int pendingTasks;

/// Create a copy of LinkedCompany
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LinkedCompanyCopyWith<_LinkedCompany> get copyWith => __$LinkedCompanyCopyWithImpl<_LinkedCompany>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LinkedCompany&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.status, status) || other.status == status)&&(identical(other.personRole, personRole) || other.personRole == personRole)&&(identical(other.pendingTasks, pendingTasks) || other.pendingTasks == pendingTasks));
}


@override
int get hashCode => Object.hash(runtimeType,rif,legalName,status,personRole,pendingTasks);

@override
String toString() {
  return 'LinkedCompany(rif: $rif, legalName: $legalName, status: $status, personRole: $personRole, pendingTasks: $pendingTasks)';
}


}

/// @nodoc
abstract mixin class _$LinkedCompanyCopyWith<$Res> implements $LinkedCompanyCopyWith<$Res> {
  factory _$LinkedCompanyCopyWith(_LinkedCompany value, $Res Function(_LinkedCompany) _then) = __$LinkedCompanyCopyWithImpl;
@override @useResult
$Res call({
 String rif, String legalName, String status, String personRole, int pendingTasks
});




}
/// @nodoc
class __$LinkedCompanyCopyWithImpl<$Res>
    implements _$LinkedCompanyCopyWith<$Res> {
  __$LinkedCompanyCopyWithImpl(this._self, this._then);

  final _LinkedCompany _self;
  final $Res Function(_LinkedCompany) _then;

/// Create a copy of LinkedCompany
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = null,Object? legalName = null,Object? status = null,Object? personRole = null,Object? pendingTasks = null,}) {
  return _then(_LinkedCompany(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,personRole: null == personRole ? _self.personRole : personRole // ignore: cast_nullable_to_non_nullable
as String,pendingTasks: null == pendingTasks ? _self.pendingTasks : pendingTasks // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
