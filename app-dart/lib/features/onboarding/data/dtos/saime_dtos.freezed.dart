// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saime_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StartFaceVerificationRequestDto {

/// Tipo de documento: `CI` o `P`.
 String get identificationCode;/// Documento con el patron `^[A-Z]-\d+$`, por ejemplo `V-13615115`.
 String get identificationSerial;
/// Create a copy of StartFaceVerificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartFaceVerificationRequestDtoCopyWith<StartFaceVerificationRequestDto> get copyWith => _$StartFaceVerificationRequestDtoCopyWithImpl<StartFaceVerificationRequestDto>(this as StartFaceVerificationRequestDto, _$identity);

  /// Serializes this StartFaceVerificationRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartFaceVerificationRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'StartFaceVerificationRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class $StartFaceVerificationRequestDtoCopyWith<$Res>  {
  factory $StartFaceVerificationRequestDtoCopyWith(StartFaceVerificationRequestDto value, $Res Function(StartFaceVerificationRequestDto) _then) = _$StartFaceVerificationRequestDtoCopyWithImpl;
@useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class _$StartFaceVerificationRequestDtoCopyWithImpl<$Res>
    implements $StartFaceVerificationRequestDtoCopyWith<$Res> {
  _$StartFaceVerificationRequestDtoCopyWithImpl(this._self, this._then);

  final StartFaceVerificationRequestDto _self;
  final $Res Function(StartFaceVerificationRequestDto) _then;

/// Create a copy of StartFaceVerificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_self.copyWith(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StartFaceVerificationRequestDto].
extension StartFaceVerificationRequestDtoPatterns on StartFaceVerificationRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartFaceVerificationRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartFaceVerificationRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartFaceVerificationRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String identificationCode,  String identificationSerial)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto() when $default != null:
return $default(_that.identificationCode,_that.identificationSerial);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String identificationCode,  String identificationSerial)  $default,) {final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto():
return $default(_that.identificationCode,_that.identificationSerial);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String identificationCode,  String identificationSerial)?  $default,) {final _that = this;
switch (_that) {
case _StartFaceVerificationRequestDto() when $default != null:
return $default(_that.identificationCode,_that.identificationSerial);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StartFaceVerificationRequestDto implements StartFaceVerificationRequestDto {
  const _StartFaceVerificationRequestDto({required this.identificationCode, required this.identificationSerial});
  factory _StartFaceVerificationRequestDto.fromJson(Map<String, dynamic> json) => _$StartFaceVerificationRequestDtoFromJson(json);

/// Tipo de documento: `CI` o `P`.
@override final  String identificationCode;
/// Documento con el patron `^[A-Z]-\d+$`, por ejemplo `V-13615115`.
@override final  String identificationSerial;

/// Create a copy of StartFaceVerificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartFaceVerificationRequestDtoCopyWith<_StartFaceVerificationRequestDto> get copyWith => __$StartFaceVerificationRequestDtoCopyWithImpl<_StartFaceVerificationRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StartFaceVerificationRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartFaceVerificationRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'StartFaceVerificationRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class _$StartFaceVerificationRequestDtoCopyWith<$Res> implements $StartFaceVerificationRequestDtoCopyWith<$Res> {
  factory _$StartFaceVerificationRequestDtoCopyWith(_StartFaceVerificationRequestDto value, $Res Function(_StartFaceVerificationRequestDto) _then) = __$StartFaceVerificationRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class __$StartFaceVerificationRequestDtoCopyWithImpl<$Res>
    implements _$StartFaceVerificationRequestDtoCopyWith<$Res> {
  __$StartFaceVerificationRequestDtoCopyWithImpl(this._self, this._then);

  final _StartFaceVerificationRequestDto _self;
  final $Res Function(_StartFaceVerificationRequestDto) _then;

/// Create a copy of StartFaceVerificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_StartFaceVerificationRequestDto(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
