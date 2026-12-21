// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'contributor_types_api.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ContributorTypeDto {

/// Codigo (`00`, `10`, `11`, `12`).
 String? get codigoTipoContribuyente;/// Descripcion en mayusculas ("CONTRIBUYENTE ESPECIAL").
 String? get descripcionTipoContribuyente;
/// Create a copy of ContributorTypeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContributorTypeDtoCopyWith<ContributorTypeDto> get copyWith => _$ContributorTypeDtoCopyWithImpl<ContributorTypeDto>(this as ContributorTypeDto, _$identity);

  /// Serializes this ContributorTypeDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContributorTypeDto&&(identical(other.codigoTipoContribuyente, codigoTipoContribuyente) || other.codigoTipoContribuyente == codigoTipoContribuyente)&&(identical(other.descripcionTipoContribuyente, descripcionTipoContribuyente) || other.descripcionTipoContribuyente == descripcionTipoContribuyente));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,codigoTipoContribuyente,descripcionTipoContribuyente);

@override
String toString() {
  return 'ContributorTypeDto(codigoTipoContribuyente: $codigoTipoContribuyente, descripcionTipoContribuyente: $descripcionTipoContribuyente)';
}


}

/// @nodoc
abstract mixin class $ContributorTypeDtoCopyWith<$Res>  {
  factory $ContributorTypeDtoCopyWith(ContributorTypeDto value, $Res Function(ContributorTypeDto) _then) = _$ContributorTypeDtoCopyWithImpl;
@useResult
$Res call({
 String? codigoTipoContribuyente, String? descripcionTipoContribuyente
});




}
/// @nodoc
class _$ContributorTypeDtoCopyWithImpl<$Res>
    implements $ContributorTypeDtoCopyWith<$Res> {
  _$ContributorTypeDtoCopyWithImpl(this._self, this._then);

  final ContributorTypeDto _self;
  final $Res Function(ContributorTypeDto) _then;

/// Create a copy of ContributorTypeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? codigoTipoContribuyente = freezed,Object? descripcionTipoContribuyente = freezed,}) {
  return _then(_self.copyWith(
codigoTipoContribuyente: freezed == codigoTipoContribuyente ? _self.codigoTipoContribuyente : codigoTipoContribuyente // ignore: cast_nullable_to_non_nullable
as String?,descripcionTipoContribuyente: freezed == descripcionTipoContribuyente ? _self.descripcionTipoContribuyente : descripcionTipoContribuyente // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ContributorTypeDto].
extension ContributorTypeDtoPatterns on ContributorTypeDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContributorTypeDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContributorTypeDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContributorTypeDto value)  $default,){
final _that = this;
switch (_that) {
case _ContributorTypeDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContributorTypeDto value)?  $default,){
final _that = this;
switch (_that) {
case _ContributorTypeDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? codigoTipoContribuyente,  String? descripcionTipoContribuyente)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ContributorTypeDto() when $default != null:
return $default(_that.codigoTipoContribuyente,_that.descripcionTipoContribuyente);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? codigoTipoContribuyente,  String? descripcionTipoContribuyente)  $default,) {final _that = this;
switch (_that) {
case _ContributorTypeDto():
return $default(_that.codigoTipoContribuyente,_that.descripcionTipoContribuyente);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? codigoTipoContribuyente,  String? descripcionTipoContribuyente)?  $default,) {final _that = this;
switch (_that) {
case _ContributorTypeDto() when $default != null:
return $default(_that.codigoTipoContribuyente,_that.descripcionTipoContribuyente);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ContributorTypeDto implements ContributorTypeDto {
  const _ContributorTypeDto({this.codigoTipoContribuyente, this.descripcionTipoContribuyente});
  factory _ContributorTypeDto.fromJson(Map<String, dynamic> json) => _$ContributorTypeDtoFromJson(json);

/// Codigo (`00`, `10`, `11`, `12`).
@override final  String? codigoTipoContribuyente;
/// Descripcion en mayusculas ("CONTRIBUYENTE ESPECIAL").
@override final  String? descripcionTipoContribuyente;

/// Create a copy of ContributorTypeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContributorTypeDtoCopyWith<_ContributorTypeDto> get copyWith => __$ContributorTypeDtoCopyWithImpl<_ContributorTypeDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ContributorTypeDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContributorTypeDto&&(identical(other.codigoTipoContribuyente, codigoTipoContribuyente) || other.codigoTipoContribuyente == codigoTipoContribuyente)&&(identical(other.descripcionTipoContribuyente, descripcionTipoContribuyente) || other.descripcionTipoContribuyente == descripcionTipoContribuyente));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,codigoTipoContribuyente,descripcionTipoContribuyente);

@override
String toString() {
  return 'ContributorTypeDto(codigoTipoContribuyente: $codigoTipoContribuyente, descripcionTipoContribuyente: $descripcionTipoContribuyente)';
}


}

/// @nodoc
abstract mixin class _$ContributorTypeDtoCopyWith<$Res> implements $ContributorTypeDtoCopyWith<$Res> {
  factory _$ContributorTypeDtoCopyWith(_ContributorTypeDto value, $Res Function(_ContributorTypeDto) _then) = __$ContributorTypeDtoCopyWithImpl;
@override @useResult
$Res call({
 String? codigoTipoContribuyente, String? descripcionTipoContribuyente
});




}
/// @nodoc
class __$ContributorTypeDtoCopyWithImpl<$Res>
    implements _$ContributorTypeDtoCopyWith<$Res> {
  __$ContributorTypeDtoCopyWithImpl(this._self, this._then);

  final _ContributorTypeDto _self;
  final $Res Function(_ContributorTypeDto) _then;

/// Create a copy of ContributorTypeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? codigoTipoContribuyente = freezed,Object? descripcionTipoContribuyente = freezed,}) {
  return _then(_ContributorTypeDto(
codigoTipoContribuyente: freezed == codigoTipoContribuyente ? _self.codigoTipoContribuyente : codigoTipoContribuyente // ignore: cast_nullable_to_non_nullable
as String?,descripcionTipoContribuyente: freezed == descripcionTipoContribuyente ? _self.descripcionTipoContribuyente : descripcionTipoContribuyente // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
