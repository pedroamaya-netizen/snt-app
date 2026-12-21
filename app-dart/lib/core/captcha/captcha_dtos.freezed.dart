// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'captcha_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VerifyCaptchaRequestDto {

/// UUID devuelto por `GET /api/captcha/token`.
 String get token;/// Los 6 caracteres leidos de la imagen.
///
/// **Distingue mayusculas**, y el backend siempre genera el codigo en
/// mayusculas: quien arme este DTO ya tiene que haberlo normalizado.
 String get code;
/// Create a copy of VerifyCaptchaRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VerifyCaptchaRequestDtoCopyWith<VerifyCaptchaRequestDto> get copyWith => _$VerifyCaptchaRequestDtoCopyWithImpl<VerifyCaptchaRequestDto>(this as VerifyCaptchaRequestDto, _$identity);

  /// Serializes this VerifyCaptchaRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VerifyCaptchaRequestDto&&(identical(other.token, token) || other.token == token)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token,code);

@override
String toString() {
  return 'VerifyCaptchaRequestDto(token: $token, code: $code)';
}


}

/// @nodoc
abstract mixin class $VerifyCaptchaRequestDtoCopyWith<$Res>  {
  factory $VerifyCaptchaRequestDtoCopyWith(VerifyCaptchaRequestDto value, $Res Function(VerifyCaptchaRequestDto) _then) = _$VerifyCaptchaRequestDtoCopyWithImpl;
@useResult
$Res call({
 String token, String code
});




}
/// @nodoc
class _$VerifyCaptchaRequestDtoCopyWithImpl<$Res>
    implements $VerifyCaptchaRequestDtoCopyWith<$Res> {
  _$VerifyCaptchaRequestDtoCopyWithImpl(this._self, this._then);

  final VerifyCaptchaRequestDto _self;
  final $Res Function(VerifyCaptchaRequestDto) _then;

/// Create a copy of VerifyCaptchaRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,Object? code = null,}) {
  return _then(_self.copyWith(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [VerifyCaptchaRequestDto].
extension VerifyCaptchaRequestDtoPatterns on VerifyCaptchaRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VerifyCaptchaRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VerifyCaptchaRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VerifyCaptchaRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String token,  String code)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto() when $default != null:
return $default(_that.token,_that.code);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String token,  String code)  $default,) {final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto():
return $default(_that.token,_that.code);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String token,  String code)?  $default,) {final _that = this;
switch (_that) {
case _VerifyCaptchaRequestDto() when $default != null:
return $default(_that.token,_that.code);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VerifyCaptchaRequestDto implements VerifyCaptchaRequestDto {
  const _VerifyCaptchaRequestDto({required this.token, required this.code});
  factory _VerifyCaptchaRequestDto.fromJson(Map<String, dynamic> json) => _$VerifyCaptchaRequestDtoFromJson(json);

/// UUID devuelto por `GET /api/captcha/token`.
@override final  String token;
/// Los 6 caracteres leidos de la imagen.
///
/// **Distingue mayusculas**, y el backend siempre genera el codigo en
/// mayusculas: quien arme este DTO ya tiene que haberlo normalizado.
@override final  String code;

/// Create a copy of VerifyCaptchaRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VerifyCaptchaRequestDtoCopyWith<_VerifyCaptchaRequestDto> get copyWith => __$VerifyCaptchaRequestDtoCopyWithImpl<_VerifyCaptchaRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VerifyCaptchaRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VerifyCaptchaRequestDto&&(identical(other.token, token) || other.token == token)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token,code);

@override
String toString() {
  return 'VerifyCaptchaRequestDto(token: $token, code: $code)';
}


}

/// @nodoc
abstract mixin class _$VerifyCaptchaRequestDtoCopyWith<$Res> implements $VerifyCaptchaRequestDtoCopyWith<$Res> {
  factory _$VerifyCaptchaRequestDtoCopyWith(_VerifyCaptchaRequestDto value, $Res Function(_VerifyCaptchaRequestDto) _then) = __$VerifyCaptchaRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String token, String code
});




}
/// @nodoc
class __$VerifyCaptchaRequestDtoCopyWithImpl<$Res>
    implements _$VerifyCaptchaRequestDtoCopyWith<$Res> {
  __$VerifyCaptchaRequestDtoCopyWithImpl(this._self, this._then);

  final _VerifyCaptchaRequestDto _self;
  final $Res Function(_VerifyCaptchaRequestDto) _then;

/// Create a copy of VerifyCaptchaRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,Object? code = null,}) {
  return _then(_VerifyCaptchaRequestDto(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
