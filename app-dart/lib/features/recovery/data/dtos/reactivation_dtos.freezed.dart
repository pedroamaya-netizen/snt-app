// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reactivation_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OpenProcessRequestDto {

/// Letra, guion y documento: `V-12345678`.
 String get identificationSerial;/// Token del captcha ya verificado. El servidor lo consume. Viaja solo
/// si el backend lo pidio (captcha por riesgo): en la reactivacion desde
/// el 2026-11-23 y en «Recuperar mis datos» desde el 2026-11-24.
@JsonKey(includeIfNull: false) String? get captchaToken;/// `CI`: cedula con su letra.
 String get identificationCode;
/// Create a copy of OpenProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenProcessRequestDtoCopyWith<OpenProcessRequestDto> get copyWith => _$OpenProcessRequestDtoCopyWithImpl<OpenProcessRequestDto>(this as OpenProcessRequestDto, _$identity);

  /// Serializes this OpenProcessRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenProcessRequestDto&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationSerial,captchaToken,identificationCode);

@override
String toString() {
  return 'OpenProcessRequestDto(identificationSerial: $identificationSerial, captchaToken: $captchaToken, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class $OpenProcessRequestDtoCopyWith<$Res>  {
  factory $OpenProcessRequestDtoCopyWith(OpenProcessRequestDto value, $Res Function(OpenProcessRequestDto) _then) = _$OpenProcessRequestDtoCopyWithImpl;
@useResult
$Res call({
 String identificationSerial,@JsonKey(includeIfNull: false) String? captchaToken, String identificationCode
});




}
/// @nodoc
class _$OpenProcessRequestDtoCopyWithImpl<$Res>
    implements $OpenProcessRequestDtoCopyWith<$Res> {
  _$OpenProcessRequestDtoCopyWithImpl(this._self, this._then);

  final OpenProcessRequestDto _self;
  final $Res Function(OpenProcessRequestDto) _then;

/// Create a copy of OpenProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identificationSerial = null,Object? captchaToken = freezed,Object? identificationCode = null,}) {
  return _then(_self.copyWith(
identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenProcessRequestDto].
extension OpenProcessRequestDtoPatterns on OpenProcessRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenProcessRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenProcessRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenProcessRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenProcessRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String identificationSerial, @JsonKey(includeIfNull: false)  String? captchaToken,  String identificationCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenProcessRequestDto() when $default != null:
return $default(_that.identificationSerial,_that.captchaToken,_that.identificationCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String identificationSerial, @JsonKey(includeIfNull: false)  String? captchaToken,  String identificationCode)  $default,) {final _that = this;
switch (_that) {
case _OpenProcessRequestDto():
return $default(_that.identificationSerial,_that.captchaToken,_that.identificationCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String identificationSerial, @JsonKey(includeIfNull: false)  String? captchaToken,  String identificationCode)?  $default,) {final _that = this;
switch (_that) {
case _OpenProcessRequestDto() when $default != null:
return $default(_that.identificationSerial,_that.captchaToken,_that.identificationCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpenProcessRequestDto implements OpenProcessRequestDto {
  const _OpenProcessRequestDto({required this.identificationSerial, @JsonKey(includeIfNull: false) this.captchaToken, this.identificationCode = 'CI'});
  factory _OpenProcessRequestDto.fromJson(Map<String, dynamic> json) => _$OpenProcessRequestDtoFromJson(json);

/// Letra, guion y documento: `V-12345678`.
@override final  String identificationSerial;
/// Token del captcha ya verificado. El servidor lo consume. Viaja solo
/// si el backend lo pidio (captcha por riesgo): en la reactivacion desde
/// el 2026-11-23 y en «Recuperar mis datos» desde el 2026-11-24.
@override@JsonKey(includeIfNull: false) final  String? captchaToken;
/// `CI`: cedula con su letra.
@override@JsonKey() final  String identificationCode;

/// Create a copy of OpenProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenProcessRequestDtoCopyWith<_OpenProcessRequestDto> get copyWith => __$OpenProcessRequestDtoCopyWithImpl<_OpenProcessRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenProcessRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenProcessRequestDto&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationSerial,captchaToken,identificationCode);

@override
String toString() {
  return 'OpenProcessRequestDto(identificationSerial: $identificationSerial, captchaToken: $captchaToken, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class _$OpenProcessRequestDtoCopyWith<$Res> implements $OpenProcessRequestDtoCopyWith<$Res> {
  factory _$OpenProcessRequestDtoCopyWith(_OpenProcessRequestDto value, $Res Function(_OpenProcessRequestDto) _then) = __$OpenProcessRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String identificationSerial,@JsonKey(includeIfNull: false) String? captchaToken, String identificationCode
});




}
/// @nodoc
class __$OpenProcessRequestDtoCopyWithImpl<$Res>
    implements _$OpenProcessRequestDtoCopyWith<$Res> {
  __$OpenProcessRequestDtoCopyWithImpl(this._self, this._then);

  final _OpenProcessRequestDto _self;
  final $Res Function(_OpenProcessRequestDto) _then;

/// Create a copy of OpenProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identificationSerial = null,Object? captchaToken = freezed,Object? identificationCode = null,}) {
  return _then(_OpenProcessRequestDto(
identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$OpenLegalProcessRequestDto {

/// Token de `identification-company`. Cada uno admite 10 aperturas, y
/// cada empresa 20 por hora.
 String get legalSessionToken;/// Letra, guion y documento: `V-12345678`.
 String get identificationSerial;/// `CI`: cedula con su letra.
 String get identificationCode;
/// Create a copy of OpenLegalProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenLegalProcessRequestDtoCopyWith<OpenLegalProcessRequestDto> get copyWith => _$OpenLegalProcessRequestDtoCopyWithImpl<OpenLegalProcessRequestDto>(this as OpenLegalProcessRequestDto, _$identity);

  /// Serializes this OpenLegalProcessRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenLegalProcessRequestDto&&(identical(other.legalSessionToken, legalSessionToken) || other.legalSessionToken == legalSessionToken)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,legalSessionToken,identificationSerial,identificationCode);

@override
String toString() {
  return 'OpenLegalProcessRequestDto(legalSessionToken: $legalSessionToken, identificationSerial: $identificationSerial, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class $OpenLegalProcessRequestDtoCopyWith<$Res>  {
  factory $OpenLegalProcessRequestDtoCopyWith(OpenLegalProcessRequestDto value, $Res Function(OpenLegalProcessRequestDto) _then) = _$OpenLegalProcessRequestDtoCopyWithImpl;
@useResult
$Res call({
 String legalSessionToken, String identificationSerial, String identificationCode
});




}
/// @nodoc
class _$OpenLegalProcessRequestDtoCopyWithImpl<$Res>
    implements $OpenLegalProcessRequestDtoCopyWith<$Res> {
  _$OpenLegalProcessRequestDtoCopyWithImpl(this._self, this._then);

  final OpenLegalProcessRequestDto _self;
  final $Res Function(OpenLegalProcessRequestDto) _then;

/// Create a copy of OpenLegalProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? legalSessionToken = null,Object? identificationSerial = null,Object? identificationCode = null,}) {
  return _then(_self.copyWith(
legalSessionToken: null == legalSessionToken ? _self.legalSessionToken : legalSessionToken // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenLegalProcessRequestDto].
extension OpenLegalProcessRequestDtoPatterns on OpenLegalProcessRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenLegalProcessRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenLegalProcessRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenLegalProcessRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String legalSessionToken,  String identificationSerial,  String identificationCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto() when $default != null:
return $default(_that.legalSessionToken,_that.identificationSerial,_that.identificationCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String legalSessionToken,  String identificationSerial,  String identificationCode)  $default,) {final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto():
return $default(_that.legalSessionToken,_that.identificationSerial,_that.identificationCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String legalSessionToken,  String identificationSerial,  String identificationCode)?  $default,) {final _that = this;
switch (_that) {
case _OpenLegalProcessRequestDto() when $default != null:
return $default(_that.legalSessionToken,_that.identificationSerial,_that.identificationCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpenLegalProcessRequestDto implements OpenLegalProcessRequestDto {
  const _OpenLegalProcessRequestDto({required this.legalSessionToken, required this.identificationSerial, this.identificationCode = 'CI'});
  factory _OpenLegalProcessRequestDto.fromJson(Map<String, dynamic> json) => _$OpenLegalProcessRequestDtoFromJson(json);

/// Token de `identification-company`. Cada uno admite 10 aperturas, y
/// cada empresa 20 por hora.
@override final  String legalSessionToken;
/// Letra, guion y documento: `V-12345678`.
@override final  String identificationSerial;
/// `CI`: cedula con su letra.
@override@JsonKey() final  String identificationCode;

/// Create a copy of OpenLegalProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenLegalProcessRequestDtoCopyWith<_OpenLegalProcessRequestDto> get copyWith => __$OpenLegalProcessRequestDtoCopyWithImpl<_OpenLegalProcessRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenLegalProcessRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenLegalProcessRequestDto&&(identical(other.legalSessionToken, legalSessionToken) || other.legalSessionToken == legalSessionToken)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,legalSessionToken,identificationSerial,identificationCode);

@override
String toString() {
  return 'OpenLegalProcessRequestDto(legalSessionToken: $legalSessionToken, identificationSerial: $identificationSerial, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class _$OpenLegalProcessRequestDtoCopyWith<$Res> implements $OpenLegalProcessRequestDtoCopyWith<$Res> {
  factory _$OpenLegalProcessRequestDtoCopyWith(_OpenLegalProcessRequestDto value, $Res Function(_OpenLegalProcessRequestDto) _then) = __$OpenLegalProcessRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String legalSessionToken, String identificationSerial, String identificationCode
});




}
/// @nodoc
class __$OpenLegalProcessRequestDtoCopyWithImpl<$Res>
    implements _$OpenLegalProcessRequestDtoCopyWith<$Res> {
  __$OpenLegalProcessRequestDtoCopyWithImpl(this._self, this._then);

  final _OpenLegalProcessRequestDto _self;
  final $Res Function(_OpenLegalProcessRequestDto) _then;

/// Create a copy of OpenLegalProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? legalSessionToken = null,Object? identificationSerial = null,Object? identificationCode = null,}) {
  return _then(_OpenLegalProcessRequestDto(
legalSessionToken: null == legalSessionToken ? _self.legalSessionToken : legalSessionToken // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$OpenProcessDto {

/// Token del proceso, de 30 minutos.
 String get sessionToken;/// Referencia de la certificacion de identidad (`N-` o `T-` y un UUID).
 String get referenceCode;/// Apertura mas 30 minutos, en ISO 8601.
 String? get expiresAt;
/// Create a copy of OpenProcessDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenProcessDtoCopyWith<OpenProcessDto> get copyWith => _$OpenProcessDtoCopyWithImpl<OpenProcessDto>(this as OpenProcessDto, _$identity);

  /// Serializes this OpenProcessDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenProcessDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,referenceCode,expiresAt);

@override
String toString() {
  return 'OpenProcessDto(sessionToken: $sessionToken, referenceCode: $referenceCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $OpenProcessDtoCopyWith<$Res>  {
  factory $OpenProcessDtoCopyWith(OpenProcessDto value, $Res Function(OpenProcessDto) _then) = _$OpenProcessDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String referenceCode, String? expiresAt
});




}
/// @nodoc
class _$OpenProcessDtoCopyWithImpl<$Res>
    implements $OpenProcessDtoCopyWith<$Res> {
  _$OpenProcessDtoCopyWithImpl(this._self, this._then);

  final OpenProcessDto _self;
  final $Res Function(OpenProcessDto) _then;

/// Create a copy of OpenProcessDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = null,Object? referenceCode = null,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,referenceCode: null == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenProcessDto].
extension OpenProcessDtoPatterns on OpenProcessDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenProcessDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenProcessDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenProcessDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenProcessDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenProcessDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenProcessDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionToken,  String referenceCode,  String? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenProcessDto() when $default != null:
return $default(_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionToken,  String referenceCode,  String? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _OpenProcessDto():
return $default(_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionToken,  String referenceCode,  String? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _OpenProcessDto() when $default != null:
return $default(_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OpenProcessDto implements OpenProcessDto {
  const _OpenProcessDto({required this.sessionToken, required this.referenceCode, this.expiresAt});
  factory _OpenProcessDto.fromJson(Map<String, dynamic> json) => _$OpenProcessDtoFromJson(json);

/// Token del proceso, de 30 minutos.
@override final  String sessionToken;
/// Referencia de la certificacion de identidad (`N-` o `T-` y un UUID).
@override final  String referenceCode;
/// Apertura mas 30 minutos, en ISO 8601.
@override final  String? expiresAt;

/// Create a copy of OpenProcessDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenProcessDtoCopyWith<_OpenProcessDto> get copyWith => __$OpenProcessDtoCopyWithImpl<_OpenProcessDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenProcessDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenProcessDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,referenceCode,expiresAt);

@override
String toString() {
  return 'OpenProcessDto(sessionToken: $sessionToken, referenceCode: $referenceCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$OpenProcessDtoCopyWith<$Res> implements $OpenProcessDtoCopyWith<$Res> {
  factory _$OpenProcessDtoCopyWith(_OpenProcessDto value, $Res Function(_OpenProcessDto) _then) = __$OpenProcessDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String referenceCode, String? expiresAt
});




}
/// @nodoc
class __$OpenProcessDtoCopyWithImpl<$Res>
    implements _$OpenProcessDtoCopyWith<$Res> {
  __$OpenProcessDtoCopyWithImpl(this._self, this._then);

  final _OpenProcessDto _self;
  final $Res Function(_OpenProcessDto) _then;

/// Create a copy of OpenProcessDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? referenceCode = null,Object? expiresAt = freezed,}) {
  return _then(_OpenProcessDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,referenceCode: null == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ProcessEntryDto {

/// `PORTAL_ACCOUNT`, `NEW_PERSON`, `ALREADY_ACTIVE` o
/// `IN_REGISTRY_WITHOUT_RIF`. `case` es palabra reservada en Dart.
@JsonKey(name: 'case') String get entryCase;/// Token del proceso, de 30 minutos. Solo con proceso.
 String? get sessionToken;/// Referencia de la certificacion del rostro. Solo con proceso.
 String? get referenceCode;/// Apertura mas 30 minutos, en ISO 8601.
 String? get expiresAt;
/// Create a copy of ProcessEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessEntryDtoCopyWith<ProcessEntryDto> get copyWith => _$ProcessEntryDtoCopyWithImpl<ProcessEntryDto>(this as ProcessEntryDto, _$identity);

  /// Serializes this ProcessEntryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessEntryDto&&(identical(other.entryCase, entryCase) || other.entryCase == entryCase)&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,entryCase,sessionToken,referenceCode,expiresAt);

@override
String toString() {
  return 'ProcessEntryDto(entryCase: $entryCase, sessionToken: $sessionToken, referenceCode: $referenceCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $ProcessEntryDtoCopyWith<$Res>  {
  factory $ProcessEntryDtoCopyWith(ProcessEntryDto value, $Res Function(ProcessEntryDto) _then) = _$ProcessEntryDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'case') String entryCase, String? sessionToken, String? referenceCode, String? expiresAt
});




}
/// @nodoc
class _$ProcessEntryDtoCopyWithImpl<$Res>
    implements $ProcessEntryDtoCopyWith<$Res> {
  _$ProcessEntryDtoCopyWithImpl(this._self, this._then);

  final ProcessEntryDto _self;
  final $Res Function(ProcessEntryDto) _then;

/// Create a copy of ProcessEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entryCase = null,Object? sessionToken = freezed,Object? referenceCode = freezed,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
entryCase: null == entryCase ? _self.entryCase : entryCase // ignore: cast_nullable_to_non_nullable
as String,sessionToken: freezed == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String?,referenceCode: freezed == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessEntryDto].
extension ProcessEntryDtoPatterns on ProcessEntryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessEntryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessEntryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessEntryDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessEntryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessEntryDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessEntryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'case')  String entryCase,  String? sessionToken,  String? referenceCode,  String? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessEntryDto() when $default != null:
return $default(_that.entryCase,_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'case')  String entryCase,  String? sessionToken,  String? referenceCode,  String? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _ProcessEntryDto():
return $default(_that.entryCase,_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'case')  String entryCase,  String? sessionToken,  String? referenceCode,  String? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _ProcessEntryDto() when $default != null:
return $default(_that.entryCase,_that.sessionToken,_that.referenceCode,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessEntryDto implements ProcessEntryDto {
  const _ProcessEntryDto({@JsonKey(name: 'case') required this.entryCase, this.sessionToken, this.referenceCode, this.expiresAt});
  factory _ProcessEntryDto.fromJson(Map<String, dynamic> json) => _$ProcessEntryDtoFromJson(json);

/// `PORTAL_ACCOUNT`, `NEW_PERSON`, `ALREADY_ACTIVE` o
/// `IN_REGISTRY_WITHOUT_RIF`. `case` es palabra reservada en Dart.
@override@JsonKey(name: 'case') final  String entryCase;
/// Token del proceso, de 30 minutos. Solo con proceso.
@override final  String? sessionToken;
/// Referencia de la certificacion del rostro. Solo con proceso.
@override final  String? referenceCode;
/// Apertura mas 30 minutos, en ISO 8601.
@override final  String? expiresAt;

/// Create a copy of ProcessEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessEntryDtoCopyWith<_ProcessEntryDto> get copyWith => __$ProcessEntryDtoCopyWithImpl<_ProcessEntryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessEntryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessEntryDto&&(identical(other.entryCase, entryCase) || other.entryCase == entryCase)&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,entryCase,sessionToken,referenceCode,expiresAt);

@override
String toString() {
  return 'ProcessEntryDto(entryCase: $entryCase, sessionToken: $sessionToken, referenceCode: $referenceCode, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$ProcessEntryDtoCopyWith<$Res> implements $ProcessEntryDtoCopyWith<$Res> {
  factory _$ProcessEntryDtoCopyWith(_ProcessEntryDto value, $Res Function(_ProcessEntryDto) _then) = __$ProcessEntryDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'case') String entryCase, String? sessionToken, String? referenceCode, String? expiresAt
});




}
/// @nodoc
class __$ProcessEntryDtoCopyWithImpl<$Res>
    implements _$ProcessEntryDtoCopyWith<$Res> {
  __$ProcessEntryDtoCopyWithImpl(this._self, this._then);

  final _ProcessEntryDto _self;
  final $Res Function(_ProcessEntryDto) _then;

/// Create a copy of ProcessEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entryCase = null,Object? sessionToken = freezed,Object? referenceCode = freezed,Object? expiresAt = freezed,}) {
  return _then(_ProcessEntryDto(
entryCase: null == entryCase ? _self.entryCase : entryCase // ignore: cast_nullable_to_non_nullable
as String,sessionToken: freezed == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String?,referenceCode: freezed == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$StartCertificationRequestDto {

/// `V-12345678`.
 String get identificationSerial;/// La referencia que devolvio abrir el proceso, sin tocarla.
 String get referenceCode;/// El flujo. Sin valor por defecto, como en el backend: un proceso
/// nuevo que lo olvide no compila.
 CertificationOperation get operation;/// `CI`: cedula con su letra.
 String get identificationCode;
/// Create a copy of StartCertificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartCertificationRequestDtoCopyWith<StartCertificationRequestDto> get copyWith => _$StartCertificationRequestDtoCopyWithImpl<StartCertificationRequestDto>(this as StartCertificationRequestDto, _$identity);

  /// Serializes this StartCertificationRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartCertificationRequestDto&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.operation, operation) || other.operation == operation)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationSerial,referenceCode,operation,identificationCode);

@override
String toString() {
  return 'StartCertificationRequestDto(identificationSerial: $identificationSerial, referenceCode: $referenceCode, operation: $operation, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class $StartCertificationRequestDtoCopyWith<$Res>  {
  factory $StartCertificationRequestDtoCopyWith(StartCertificationRequestDto value, $Res Function(StartCertificationRequestDto) _then) = _$StartCertificationRequestDtoCopyWithImpl;
@useResult
$Res call({
 String identificationSerial, String referenceCode, CertificationOperation operation, String identificationCode
});




}
/// @nodoc
class _$StartCertificationRequestDtoCopyWithImpl<$Res>
    implements $StartCertificationRequestDtoCopyWith<$Res> {
  _$StartCertificationRequestDtoCopyWithImpl(this._self, this._then);

  final StartCertificationRequestDto _self;
  final $Res Function(StartCertificationRequestDto) _then;

/// Create a copy of StartCertificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identificationSerial = null,Object? referenceCode = null,Object? operation = null,Object? identificationCode = null,}) {
  return _then(_self.copyWith(
identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,referenceCode: null == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String,operation: null == operation ? _self.operation : operation // ignore: cast_nullable_to_non_nullable
as CertificationOperation,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StartCertificationRequestDto].
extension StartCertificationRequestDtoPatterns on StartCertificationRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartCertificationRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartCertificationRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartCertificationRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _StartCertificationRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartCertificationRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _StartCertificationRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String identificationSerial,  String referenceCode,  CertificationOperation operation,  String identificationCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartCertificationRequestDto() when $default != null:
return $default(_that.identificationSerial,_that.referenceCode,_that.operation,_that.identificationCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String identificationSerial,  String referenceCode,  CertificationOperation operation,  String identificationCode)  $default,) {final _that = this;
switch (_that) {
case _StartCertificationRequestDto():
return $default(_that.identificationSerial,_that.referenceCode,_that.operation,_that.identificationCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String identificationSerial,  String referenceCode,  CertificationOperation operation,  String identificationCode)?  $default,) {final _that = this;
switch (_that) {
case _StartCertificationRequestDto() when $default != null:
return $default(_that.identificationSerial,_that.referenceCode,_that.operation,_that.identificationCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StartCertificationRequestDto implements StartCertificationRequestDto {
  const _StartCertificationRequestDto({required this.identificationSerial, required this.referenceCode, required this.operation, this.identificationCode = 'CI'});
  factory _StartCertificationRequestDto.fromJson(Map<String, dynamic> json) => _$StartCertificationRequestDtoFromJson(json);

/// `V-12345678`.
@override final  String identificationSerial;
/// La referencia que devolvio abrir el proceso, sin tocarla.
@override final  String referenceCode;
/// El flujo. Sin valor por defecto, como en el backend: un proceso
/// nuevo que lo olvide no compila.
@override final  CertificationOperation operation;
/// `CI`: cedula con su letra.
@override@JsonKey() final  String identificationCode;

/// Create a copy of StartCertificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartCertificationRequestDtoCopyWith<_StartCertificationRequestDto> get copyWith => __$StartCertificationRequestDtoCopyWithImpl<_StartCertificationRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StartCertificationRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartCertificationRequestDto&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial)&&(identical(other.referenceCode, referenceCode) || other.referenceCode == referenceCode)&&(identical(other.operation, operation) || other.operation == operation)&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationSerial,referenceCode,operation,identificationCode);

@override
String toString() {
  return 'StartCertificationRequestDto(identificationSerial: $identificationSerial, referenceCode: $referenceCode, operation: $operation, identificationCode: $identificationCode)';
}


}

/// @nodoc
abstract mixin class _$StartCertificationRequestDtoCopyWith<$Res> implements $StartCertificationRequestDtoCopyWith<$Res> {
  factory _$StartCertificationRequestDtoCopyWith(_StartCertificationRequestDto value, $Res Function(_StartCertificationRequestDto) _then) = __$StartCertificationRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String identificationSerial, String referenceCode, CertificationOperation operation, String identificationCode
});




}
/// @nodoc
class __$StartCertificationRequestDtoCopyWithImpl<$Res>
    implements _$StartCertificationRequestDtoCopyWith<$Res> {
  __$StartCertificationRequestDtoCopyWithImpl(this._self, this._then);

  final _StartCertificationRequestDto _self;
  final $Res Function(_StartCertificationRequestDto) _then;

/// Create a copy of StartCertificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identificationSerial = null,Object? referenceCode = null,Object? operation = null,Object? identificationCode = null,}) {
  return _then(_StartCertificationRequestDto(
identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,referenceCode: null == referenceCode ? _self.referenceCode : referenceCode // ignore: cast_nullable_to_non_nullable
as String,operation: null == operation ? _self.operation : operation // ignore: cast_nullable_to_non_nullable
as CertificationOperation,identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CertificationDto {

 String get code; String? get status;
/// Create a copy of CertificationDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CertificationDtoCopyWith<CertificationDto> get copyWith => _$CertificationDtoCopyWithImpl<CertificationDto>(this as CertificationDto, _$identity);

  /// Serializes this CertificationDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CertificationDto&&(identical(other.code, code) || other.code == code)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,status);

@override
String toString() {
  return 'CertificationDto(code: $code, status: $status)';
}


}

/// @nodoc
abstract mixin class $CertificationDtoCopyWith<$Res>  {
  factory $CertificationDtoCopyWith(CertificationDto value, $Res Function(CertificationDto) _then) = _$CertificationDtoCopyWithImpl;
@useResult
$Res call({
 String code, String? status
});




}
/// @nodoc
class _$CertificationDtoCopyWithImpl<$Res>
    implements $CertificationDtoCopyWith<$Res> {
  _$CertificationDtoCopyWithImpl(this._self, this._then);

  final CertificationDto _self;
  final $Res Function(CertificationDto) _then;

/// Create a copy of CertificationDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? status = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CertificationDto].
extension CertificationDtoPatterns on CertificationDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CertificationDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CertificationDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CertificationDto value)  $default,){
final _that = this;
switch (_that) {
case _CertificationDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CertificationDto value)?  $default,){
final _that = this;
switch (_that) {
case _CertificationDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String? status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CertificationDto() when $default != null:
return $default(_that.code,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String? status)  $default,) {final _that = this;
switch (_that) {
case _CertificationDto():
return $default(_that.code,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String? status)?  $default,) {final _that = this;
switch (_that) {
case _CertificationDto() when $default != null:
return $default(_that.code,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CertificationDto implements CertificationDto {
  const _CertificationDto({required this.code, this.status});
  factory _CertificationDto.fromJson(Map<String, dynamic> json) => _$CertificationDtoFromJson(json);

@override final  String code;
@override final  String? status;

/// Create a copy of CertificationDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CertificationDtoCopyWith<_CertificationDto> get copyWith => __$CertificationDtoCopyWithImpl<_CertificationDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CertificationDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CertificationDto&&(identical(other.code, code) || other.code == code)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,status);

@override
String toString() {
  return 'CertificationDto(code: $code, status: $status)';
}


}

/// @nodoc
abstract mixin class _$CertificationDtoCopyWith<$Res> implements $CertificationDtoCopyWith<$Res> {
  factory _$CertificationDtoCopyWith(_CertificationDto value, $Res Function(_CertificationDto) _then) = __$CertificationDtoCopyWithImpl;
@override @useResult
$Res call({
 String code, String? status
});




}
/// @nodoc
class __$CertificationDtoCopyWithImpl<$Res>
    implements _$CertificationDtoCopyWith<$Res> {
  __$CertificationDtoCopyWithImpl(this._self, this._then);

  final _CertificationDto _self;
  final $Res Function(_CertificationDto) _then;

/// Create a copy of CertificationDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? status = freezed,}) {
  return _then(_CertificationDto(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ProcessTokenRequestDto {

 String get sessionToken;
/// Create a copy of ProcessTokenRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessTokenRequestDtoCopyWith<ProcessTokenRequestDto> get copyWith => _$ProcessTokenRequestDtoCopyWithImpl<ProcessTokenRequestDto>(this as ProcessTokenRequestDto, _$identity);

  /// Serializes this ProcessTokenRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessTokenRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken);

@override
String toString() {
  return 'ProcessTokenRequestDto(sessionToken: $sessionToken)';
}


}

/// @nodoc
abstract mixin class $ProcessTokenRequestDtoCopyWith<$Res>  {
  factory $ProcessTokenRequestDtoCopyWith(ProcessTokenRequestDto value, $Res Function(ProcessTokenRequestDto) _then) = _$ProcessTokenRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken
});




}
/// @nodoc
class _$ProcessTokenRequestDtoCopyWithImpl<$Res>
    implements $ProcessTokenRequestDtoCopyWith<$Res> {
  _$ProcessTokenRequestDtoCopyWithImpl(this._self, this._then);

  final ProcessTokenRequestDto _self;
  final $Res Function(ProcessTokenRequestDto) _then;

/// Create a copy of ProcessTokenRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = null,}) {
  return _then(_self.copyWith(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessTokenRequestDto].
extension ProcessTokenRequestDtoPatterns on ProcessTokenRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessTokenRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessTokenRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessTokenRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessTokenRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessTokenRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessTokenRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionToken)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessTokenRequestDto() when $default != null:
return $default(_that.sessionToken);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionToken)  $default,) {final _that = this;
switch (_that) {
case _ProcessTokenRequestDto():
return $default(_that.sessionToken);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionToken)?  $default,) {final _that = this;
switch (_that) {
case _ProcessTokenRequestDto() when $default != null:
return $default(_that.sessionToken);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessTokenRequestDto implements ProcessTokenRequestDto {
  const _ProcessTokenRequestDto({required this.sessionToken});
  factory _ProcessTokenRequestDto.fromJson(Map<String, dynamic> json) => _$ProcessTokenRequestDtoFromJson(json);

@override final  String sessionToken;

/// Create a copy of ProcessTokenRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessTokenRequestDtoCopyWith<_ProcessTokenRequestDto> get copyWith => __$ProcessTokenRequestDtoCopyWithImpl<_ProcessTokenRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessTokenRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessTokenRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken);

@override
String toString() {
  return 'ProcessTokenRequestDto(sessionToken: $sessionToken)';
}


}

/// @nodoc
abstract mixin class _$ProcessTokenRequestDtoCopyWith<$Res> implements $ProcessTokenRequestDtoCopyWith<$Res> {
  factory _$ProcessTokenRequestDtoCopyWith(_ProcessTokenRequestDto value, $Res Function(_ProcessTokenRequestDto) _then) = __$ProcessTokenRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken
});




}
/// @nodoc
class __$ProcessTokenRequestDtoCopyWithImpl<$Res>
    implements _$ProcessTokenRequestDtoCopyWith<$Res> {
  __$ProcessTokenRequestDtoCopyWithImpl(this._self, this._then);

  final _ProcessTokenRequestDto _self;
  final $Res Function(_ProcessTokenRequestDto) _then;

/// Create a copy of ProcessTokenRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,}) {
  return _then(_ProcessTokenRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ProcessContactDto {

 bool get confirmed; String? get masked; String? get value;
/// Create a copy of ProcessContactDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessContactDtoCopyWith<ProcessContactDto> get copyWith => _$ProcessContactDtoCopyWithImpl<ProcessContactDto>(this as ProcessContactDto, _$identity);

  /// Serializes this ProcessContactDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessContactDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.masked, masked) || other.masked == masked)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,masked,value);

@override
String toString() {
  return 'ProcessContactDto(confirmed: $confirmed, masked: $masked, value: $value)';
}


}

/// @nodoc
abstract mixin class $ProcessContactDtoCopyWith<$Res>  {
  factory $ProcessContactDtoCopyWith(ProcessContactDto value, $Res Function(ProcessContactDto) _then) = _$ProcessContactDtoCopyWithImpl;
@useResult
$Res call({
 bool confirmed, String? masked, String? value
});




}
/// @nodoc
class _$ProcessContactDtoCopyWithImpl<$Res>
    implements $ProcessContactDtoCopyWith<$Res> {
  _$ProcessContactDtoCopyWithImpl(this._self, this._then);

  final ProcessContactDto _self;
  final $Res Function(ProcessContactDto) _then;

/// Create a copy of ProcessContactDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmed = null,Object? masked = freezed,Object? value = freezed,}) {
  return _then(_self.copyWith(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,masked: freezed == masked ? _self.masked : masked // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessContactDto].
extension ProcessContactDtoPatterns on ProcessContactDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessContactDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessContactDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessContactDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessContactDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessContactDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessContactDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool confirmed,  String? masked,  String? value)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessContactDto() when $default != null:
return $default(_that.confirmed,_that.masked,_that.value);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool confirmed,  String? masked,  String? value)  $default,) {final _that = this;
switch (_that) {
case _ProcessContactDto():
return $default(_that.confirmed,_that.masked,_that.value);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool confirmed,  String? masked,  String? value)?  $default,) {final _that = this;
switch (_that) {
case _ProcessContactDto() when $default != null:
return $default(_that.confirmed,_that.masked,_that.value);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessContactDto implements ProcessContactDto {
  const _ProcessContactDto({this.confirmed = false, this.masked, this.value});
  factory _ProcessContactDto.fromJson(Map<String, dynamic> json) => _$ProcessContactDtoFromJson(json);

@override@JsonKey() final  bool confirmed;
@override final  String? masked;
@override final  String? value;

/// Create a copy of ProcessContactDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessContactDtoCopyWith<_ProcessContactDto> get copyWith => __$ProcessContactDtoCopyWithImpl<_ProcessContactDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessContactDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessContactDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.masked, masked) || other.masked == masked)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,masked,value);

@override
String toString() {
  return 'ProcessContactDto(confirmed: $confirmed, masked: $masked, value: $value)';
}


}

/// @nodoc
abstract mixin class _$ProcessContactDtoCopyWith<$Res> implements $ProcessContactDtoCopyWith<$Res> {
  factory _$ProcessContactDtoCopyWith(_ProcessContactDto value, $Res Function(_ProcessContactDto) _then) = __$ProcessContactDtoCopyWithImpl;
@override @useResult
$Res call({
 bool confirmed, String? masked, String? value
});




}
/// @nodoc
class __$ProcessContactDtoCopyWithImpl<$Res>
    implements _$ProcessContactDtoCopyWith<$Res> {
  __$ProcessContactDtoCopyWithImpl(this._self, this._then);

  final _ProcessContactDto _self;
  final $Res Function(_ProcessContactDto) _then;

/// Create a copy of ProcessContactDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmed = null,Object? masked = freezed,Object? value = freezed,}) {
  return _then(_ProcessContactDto(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,masked: freezed == masked ? _self.masked : masked // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ProcessIdentityDto {

/// RIF del padron, sin separadores (`V178555506`).
 String get rif;/// Nombre que devolvio el proveedor. `null` si no mando datos
/// biograficos; en dev es el de muestra del proveedor.
 String? get fullName;/// Usuario de la cuenta (contrato propuesto del 2026-11-12). `null`
/// mientras backend no lo devuelva.
 String? get username; ProcessContactDto? get email; ProcessContactDto? get phone;/// Empresas de la persona (B-35, backend `d5fcc6c8`). `null` si no se
/// pudieron leer o la identidad ya estaba confirmada.
@JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) PersonCompanies? get companies;
/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessIdentityDtoCopyWith<ProcessIdentityDto> get copyWith => _$ProcessIdentityDtoCopyWithImpl<ProcessIdentityDto>(this as ProcessIdentityDto, _$identity);

  /// Serializes this ProcessIdentityDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessIdentityDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.companies, companies) || other.companies == companies));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif,fullName,username,email,phone,companies);

@override
String toString() {
  return 'ProcessIdentityDto(rif: $rif, fullName: $fullName, username: $username, email: $email, phone: $phone, companies: $companies)';
}


}

/// @nodoc
abstract mixin class $ProcessIdentityDtoCopyWith<$Res>  {
  factory $ProcessIdentityDtoCopyWith(ProcessIdentityDto value, $Res Function(ProcessIdentityDto) _then) = _$ProcessIdentityDtoCopyWithImpl;
@useResult
$Res call({
 String rif, String? fullName, String? username, ProcessContactDto? email, ProcessContactDto? phone,@JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) PersonCompanies? companies
});


$ProcessContactDtoCopyWith<$Res>? get email;$ProcessContactDtoCopyWith<$Res>? get phone;

}
/// @nodoc
class _$ProcessIdentityDtoCopyWithImpl<$Res>
    implements $ProcessIdentityDtoCopyWith<$Res> {
  _$ProcessIdentityDtoCopyWithImpl(this._self, this._then);

  final ProcessIdentityDto _self;
  final $Res Function(ProcessIdentityDto) _then;

/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = null,Object? fullName = freezed,Object? username = freezed,Object? email = freezed,Object? phone = freezed,Object? companies = freezed,}) {
  return _then(_self.copyWith(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as ProcessContactDto?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as ProcessContactDto?,companies: freezed == companies ? _self.companies : companies // ignore: cast_nullable_to_non_nullable
as PersonCompanies?,
  ));
}
/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProcessContactDtoCopyWith<$Res>? get email {
    if (_self.email == null) {
    return null;
  }

  return $ProcessContactDtoCopyWith<$Res>(_self.email!, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProcessContactDtoCopyWith<$Res>? get phone {
    if (_self.phone == null) {
    return null;
  }

  return $ProcessContactDtoCopyWith<$Res>(_self.phone!, (value) {
    return _then(_self.copyWith(phone: value));
  });
}
}


/// Adds pattern-matching-related methods to [ProcessIdentityDto].
extension ProcessIdentityDtoPatterns on ProcessIdentityDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessIdentityDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessIdentityDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessIdentityDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessIdentityDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessIdentityDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessIdentityDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String rif,  String? fullName,  String? username,  ProcessContactDto? email,  ProcessContactDto? phone, @JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false)  PersonCompanies? companies)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessIdentityDto() when $default != null:
return $default(_that.rif,_that.fullName,_that.username,_that.email,_that.phone,_that.companies);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String rif,  String? fullName,  String? username,  ProcessContactDto? email,  ProcessContactDto? phone, @JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false)  PersonCompanies? companies)  $default,) {final _that = this;
switch (_that) {
case _ProcessIdentityDto():
return $default(_that.rif,_that.fullName,_that.username,_that.email,_that.phone,_that.companies);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String rif,  String? fullName,  String? username,  ProcessContactDto? email,  ProcessContactDto? phone, @JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false)  PersonCompanies? companies)?  $default,) {final _that = this;
switch (_that) {
case _ProcessIdentityDto() when $default != null:
return $default(_that.rif,_that.fullName,_that.username,_that.email,_that.phone,_that.companies);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessIdentityDto extends ProcessIdentityDto {
  const _ProcessIdentityDto({required this.rif, this.fullName, this.username, this.email, this.phone, @JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) this.companies}): super._();
  factory _ProcessIdentityDto.fromJson(Map<String, dynamic> json) => _$ProcessIdentityDtoFromJson(json);

/// RIF del padron, sin separadores (`V178555506`).
@override final  String rif;
/// Nombre que devolvio el proveedor. `null` si no mando datos
/// biograficos; en dev es el de muestra del proveedor.
@override final  String? fullName;
/// Usuario de la cuenta (contrato propuesto del 2026-11-12). `null`
/// mientras backend no lo devuelva.
@override final  String? username;
@override final  ProcessContactDto? email;
@override final  ProcessContactDto? phone;
/// Empresas de la persona (B-35, backend `d5fcc6c8`). `null` si no se
/// pudieron leer o la identidad ya estaba confirmada.
@override@JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) final  PersonCompanies? companies;

/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessIdentityDtoCopyWith<_ProcessIdentityDto> get copyWith => __$ProcessIdentityDtoCopyWithImpl<_ProcessIdentityDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessIdentityDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessIdentityDto&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.companies, companies) || other.companies == companies));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif,fullName,username,email,phone,companies);

@override
String toString() {
  return 'ProcessIdentityDto(rif: $rif, fullName: $fullName, username: $username, email: $email, phone: $phone, companies: $companies)';
}


}

/// @nodoc
abstract mixin class _$ProcessIdentityDtoCopyWith<$Res> implements $ProcessIdentityDtoCopyWith<$Res> {
  factory _$ProcessIdentityDtoCopyWith(_ProcessIdentityDto value, $Res Function(_ProcessIdentityDto) _then) = __$ProcessIdentityDtoCopyWithImpl;
@override @useResult
$Res call({
 String rif, String? fullName, String? username, ProcessContactDto? email, ProcessContactDto? phone,@JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) PersonCompanies? companies
});


@override $ProcessContactDtoCopyWith<$Res>? get email;@override $ProcessContactDtoCopyWith<$Res>? get phone;

}
/// @nodoc
class __$ProcessIdentityDtoCopyWithImpl<$Res>
    implements _$ProcessIdentityDtoCopyWith<$Res> {
  __$ProcessIdentityDtoCopyWithImpl(this._self, this._then);

  final _ProcessIdentityDto _self;
  final $Res Function(_ProcessIdentityDto) _then;

/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = null,Object? fullName = freezed,Object? username = freezed,Object? email = freezed,Object? phone = freezed,Object? companies = freezed,}) {
  return _then(_ProcessIdentityDto(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as ProcessContactDto?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as ProcessContactDto?,companies: freezed == companies ? _self.companies : companies // ignore: cast_nullable_to_non_nullable
as PersonCompanies?,
  ));
}

/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProcessContactDtoCopyWith<$Res>? get email {
    if (_self.email == null) {
    return null;
  }

  return $ProcessContactDtoCopyWith<$Res>(_self.email!, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of ProcessIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProcessContactDtoCopyWith<$Res>? get phone {
    if (_self.phone == null) {
    return null;
  }

  return $ProcessContactDtoCopyWith<$Res>(_self.phone!, (value) {
    return _then(_self.copyWith(phone: value));
  });
}
}


/// @nodoc
mixin _$RecoveryIdentityDto {

/// Nombre del proveedor. `null` si ya no lo devuelve.
 String? get fullName;/// Usuario titular de la cuenta, con su caja. Desde backend `1b3b9374`
/// (develop, 2026-11-12) siempre viene: abrir no deja pasar a quien no
/// tiene titular. Se tolera ausente para no trabar la recuperacion.
 String? get username;/// RIF del padron. Backend `1b3b9374` lo quito y puso [username] en su
/// lugar; se lee solo si un servidor viejo lo manda.
 String? get rif;/// Correo del padron, o `null` si no tiene.
 String? get email;/// Telefono del padron, o `null` si no tiene.
 String? get phone;/// `true` si el correo ya se confirmo en esta recuperacion.
 bool get emailVerified;/// `true` si el telefono ya se confirmo en esta recuperacion.
 bool get phoneVerified;
/// Create a copy of RecoveryIdentityDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecoveryIdentityDtoCopyWith<RecoveryIdentityDto> get copyWith => _$RecoveryIdentityDtoCopyWithImpl<RecoveryIdentityDto>(this as RecoveryIdentityDto, _$identity);

  /// Serializes this RecoveryIdentityDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecoveryIdentityDto&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.phoneVerified, phoneVerified) || other.phoneVerified == phoneVerified));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,username,rif,email,phone,emailVerified,phoneVerified);

@override
String toString() {
  return 'RecoveryIdentityDto(fullName: $fullName, username: $username, rif: $rif, email: $email, phone: $phone, emailVerified: $emailVerified, phoneVerified: $phoneVerified)';
}


}

/// @nodoc
abstract mixin class $RecoveryIdentityDtoCopyWith<$Res>  {
  factory $RecoveryIdentityDtoCopyWith(RecoveryIdentityDto value, $Res Function(RecoveryIdentityDto) _then) = _$RecoveryIdentityDtoCopyWithImpl;
@useResult
$Res call({
 String? fullName, String? username, String? rif, String? email, String? phone, bool emailVerified, bool phoneVerified
});




}
/// @nodoc
class _$RecoveryIdentityDtoCopyWithImpl<$Res>
    implements $RecoveryIdentityDtoCopyWith<$Res> {
  _$RecoveryIdentityDtoCopyWithImpl(this._self, this._then);

  final RecoveryIdentityDto _self;
  final $Res Function(RecoveryIdentityDto) _then;

/// Create a copy of RecoveryIdentityDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullName = freezed,Object? username = freezed,Object? rif = freezed,Object? email = freezed,Object? phone = freezed,Object? emailVerified = null,Object? phoneVerified = null,}) {
  return _then(_self.copyWith(
fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,phoneVerified: null == phoneVerified ? _self.phoneVerified : phoneVerified // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RecoveryIdentityDto].
extension RecoveryIdentityDtoPatterns on RecoveryIdentityDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecoveryIdentityDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecoveryIdentityDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecoveryIdentityDto value)  $default,){
final _that = this;
switch (_that) {
case _RecoveryIdentityDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecoveryIdentityDto value)?  $default,){
final _that = this;
switch (_that) {
case _RecoveryIdentityDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? fullName,  String? username,  String? rif,  String? email,  String? phone,  bool emailVerified,  bool phoneVerified)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecoveryIdentityDto() when $default != null:
return $default(_that.fullName,_that.username,_that.rif,_that.email,_that.phone,_that.emailVerified,_that.phoneVerified);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? fullName,  String? username,  String? rif,  String? email,  String? phone,  bool emailVerified,  bool phoneVerified)  $default,) {final _that = this;
switch (_that) {
case _RecoveryIdentityDto():
return $default(_that.fullName,_that.username,_that.rif,_that.email,_that.phone,_that.emailVerified,_that.phoneVerified);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? fullName,  String? username,  String? rif,  String? email,  String? phone,  bool emailVerified,  bool phoneVerified)?  $default,) {final _that = this;
switch (_that) {
case _RecoveryIdentityDto() when $default != null:
return $default(_that.fullName,_that.username,_that.rif,_that.email,_that.phone,_that.emailVerified,_that.phoneVerified);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecoveryIdentityDto extends RecoveryIdentityDto {
  const _RecoveryIdentityDto({this.fullName, this.username, this.rif, this.email, this.phone, this.emailVerified = false, this.phoneVerified = false}): super._();
  factory _RecoveryIdentityDto.fromJson(Map<String, dynamic> json) => _$RecoveryIdentityDtoFromJson(json);

/// Nombre del proveedor. `null` si ya no lo devuelve.
@override final  String? fullName;
/// Usuario titular de la cuenta, con su caja. Desde backend `1b3b9374`
/// (develop, 2026-11-12) siempre viene: abrir no deja pasar a quien no
/// tiene titular. Se tolera ausente para no trabar la recuperacion.
@override final  String? username;
/// RIF del padron. Backend `1b3b9374` lo quito y puso [username] en su
/// lugar; se lee solo si un servidor viejo lo manda.
@override final  String? rif;
/// Correo del padron, o `null` si no tiene.
@override final  String? email;
/// Telefono del padron, o `null` si no tiene.
@override final  String? phone;
/// `true` si el correo ya se confirmo en esta recuperacion.
@override@JsonKey() final  bool emailVerified;
/// `true` si el telefono ya se confirmo en esta recuperacion.
@override@JsonKey() final  bool phoneVerified;

/// Create a copy of RecoveryIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecoveryIdentityDtoCopyWith<_RecoveryIdentityDto> get copyWith => __$RecoveryIdentityDtoCopyWithImpl<_RecoveryIdentityDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecoveryIdentityDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecoveryIdentityDto&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.phoneVerified, phoneVerified) || other.phoneVerified == phoneVerified));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,username,rif,email,phone,emailVerified,phoneVerified);

@override
String toString() {
  return 'RecoveryIdentityDto(fullName: $fullName, username: $username, rif: $rif, email: $email, phone: $phone, emailVerified: $emailVerified, phoneVerified: $phoneVerified)';
}


}

/// @nodoc
abstract mixin class _$RecoveryIdentityDtoCopyWith<$Res> implements $RecoveryIdentityDtoCopyWith<$Res> {
  factory _$RecoveryIdentityDtoCopyWith(_RecoveryIdentityDto value, $Res Function(_RecoveryIdentityDto) _then) = __$RecoveryIdentityDtoCopyWithImpl;
@override @useResult
$Res call({
 String? fullName, String? username, String? rif, String? email, String? phone, bool emailVerified, bool phoneVerified
});




}
/// @nodoc
class __$RecoveryIdentityDtoCopyWithImpl<$Res>
    implements _$RecoveryIdentityDtoCopyWith<$Res> {
  __$RecoveryIdentityDtoCopyWithImpl(this._self, this._then);

  final _RecoveryIdentityDto _self;
  final $Res Function(_RecoveryIdentityDto) _then;

/// Create a copy of RecoveryIdentityDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullName = freezed,Object? username = freezed,Object? rif = freezed,Object? email = freezed,Object? phone = freezed,Object? emailVerified = null,Object? phoneVerified = null,}) {
  return _then(_RecoveryIdentityDto(
fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,phoneVerified: null == phoneVerified ? _self.phoneVerified : phoneVerified // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$ProcessOtpRequestDto {

 String get sessionToken;/// `EMAIL` o `SMS`, en cualquier orden desde `96cfda87` (develop).
 String get channel;/// Correo o celular. Del celular se toman los ultimos diez digitos.
 String get destination;
/// Create a copy of ProcessOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessOtpRequestDtoCopyWith<ProcessOtpRequestDto> get copyWith => _$ProcessOtpRequestDtoCopyWithImpl<ProcessOtpRequestDto>(this as ProcessOtpRequestDto, _$identity);

  /// Serializes this ProcessOtpRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessOtpRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,channel,destination);

@override
String toString() {
  return 'ProcessOtpRequestDto(sessionToken: $sessionToken, channel: $channel, destination: $destination)';
}


}

/// @nodoc
abstract mixin class $ProcessOtpRequestDtoCopyWith<$Res>  {
  factory $ProcessOtpRequestDtoCopyWith(ProcessOtpRequestDto value, $Res Function(ProcessOtpRequestDto) _then) = _$ProcessOtpRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String channel, String destination
});




}
/// @nodoc
class _$ProcessOtpRequestDtoCopyWithImpl<$Res>
    implements $ProcessOtpRequestDtoCopyWith<$Res> {
  _$ProcessOtpRequestDtoCopyWithImpl(this._self, this._then);

  final ProcessOtpRequestDto _self;
  final $Res Function(ProcessOtpRequestDto) _then;

/// Create a copy of ProcessOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = null,Object? channel = null,Object? destination = null,}) {
  return _then(_self.copyWith(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessOtpRequestDto].
extension ProcessOtpRequestDtoPatterns on ProcessOtpRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessOtpRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessOtpRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessOtpRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessOtpRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionToken,  String channel,  String destination)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessOtpRequestDto() when $default != null:
return $default(_that.sessionToken,_that.channel,_that.destination);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionToken,  String channel,  String destination)  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpRequestDto():
return $default(_that.sessionToken,_that.channel,_that.destination);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionToken,  String channel,  String destination)?  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpRequestDto() when $default != null:
return $default(_that.sessionToken,_that.channel,_that.destination);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessOtpRequestDto implements ProcessOtpRequestDto {
  const _ProcessOtpRequestDto({required this.sessionToken, required this.channel, required this.destination});
  factory _ProcessOtpRequestDto.fromJson(Map<String, dynamic> json) => _$ProcessOtpRequestDtoFromJson(json);

@override final  String sessionToken;
/// `EMAIL` o `SMS`, en cualquier orden desde `96cfda87` (develop).
@override final  String channel;
/// Correo o celular. Del celular se toman los ultimos diez digitos.
@override final  String destination;

/// Create a copy of ProcessOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessOtpRequestDtoCopyWith<_ProcessOtpRequestDto> get copyWith => __$ProcessOtpRequestDtoCopyWithImpl<_ProcessOtpRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessOtpRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessOtpRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,channel,destination);

@override
String toString() {
  return 'ProcessOtpRequestDto(sessionToken: $sessionToken, channel: $channel, destination: $destination)';
}


}

/// @nodoc
abstract mixin class _$ProcessOtpRequestDtoCopyWith<$Res> implements $ProcessOtpRequestDtoCopyWith<$Res> {
  factory _$ProcessOtpRequestDtoCopyWith(_ProcessOtpRequestDto value, $Res Function(_ProcessOtpRequestDto) _then) = __$ProcessOtpRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String channel, String destination
});




}
/// @nodoc
class __$ProcessOtpRequestDtoCopyWithImpl<$Res>
    implements _$ProcessOtpRequestDtoCopyWith<$Res> {
  __$ProcessOtpRequestDtoCopyWithImpl(this._self, this._then);

  final _ProcessOtpRequestDto _self;
  final $Res Function(_ProcessOtpRequestDto) _then;

/// Create a copy of ProcessOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? channel = null,Object? destination = null,}) {
  return _then(_ProcessOtpRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ProcessOtpDto {

/// `true` si el dato ya estaba confirmado: no se envio nada.
 bool get confirmed;/// Lo pide la validacion. `null` cuando [confirmed].
 String? get verificationId;/// Vencimiento, ISO-8601 en UTC.
 String? get expiresAt;/// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
 int? get attemptsLeft;
/// Create a copy of ProcessOtpDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessOtpDtoCopyWith<ProcessOtpDto> get copyWith => _$ProcessOtpDtoCopyWithImpl<ProcessOtpDto>(this as ProcessOtpDto, _$identity);

  /// Serializes this ProcessOtpDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessOtpDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,verificationId,expiresAt,attemptsLeft);

@override
String toString() {
  return 'ProcessOtpDto(confirmed: $confirmed, verificationId: $verificationId, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft)';
}


}

/// @nodoc
abstract mixin class $ProcessOtpDtoCopyWith<$Res>  {
  factory $ProcessOtpDtoCopyWith(ProcessOtpDto value, $Res Function(ProcessOtpDto) _then) = _$ProcessOtpDtoCopyWithImpl;
@useResult
$Res call({
 bool confirmed, String? verificationId, String? expiresAt, int? attemptsLeft
});




}
/// @nodoc
class _$ProcessOtpDtoCopyWithImpl<$Res>
    implements $ProcessOtpDtoCopyWith<$Res> {
  _$ProcessOtpDtoCopyWithImpl(this._self, this._then);

  final ProcessOtpDto _self;
  final $Res Function(ProcessOtpDto) _then;

/// Create a copy of ProcessOtpDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmed = null,Object? verificationId = freezed,Object? expiresAt = freezed,Object? attemptsLeft = freezed,}) {
  return _then(_self.copyWith(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,verificationId: freezed == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessOtpDto].
extension ProcessOtpDtoPatterns on ProcessOtpDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessOtpDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessOtpDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessOtpDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessOtpDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool confirmed,  String? verificationId,  String? expiresAt,  int? attemptsLeft)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessOtpDto() when $default != null:
return $default(_that.confirmed,_that.verificationId,_that.expiresAt,_that.attemptsLeft);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool confirmed,  String? verificationId,  String? expiresAt,  int? attemptsLeft)  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpDto():
return $default(_that.confirmed,_that.verificationId,_that.expiresAt,_that.attemptsLeft);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool confirmed,  String? verificationId,  String? expiresAt,  int? attemptsLeft)?  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpDto() when $default != null:
return $default(_that.confirmed,_that.verificationId,_that.expiresAt,_that.attemptsLeft);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessOtpDto implements ProcessOtpDto {
  const _ProcessOtpDto({this.confirmed = false, this.verificationId, this.expiresAt, this.attemptsLeft});
  factory _ProcessOtpDto.fromJson(Map<String, dynamic> json) => _$ProcessOtpDtoFromJson(json);

/// `true` si el dato ya estaba confirmado: no se envio nada.
@override@JsonKey() final  bool confirmed;
/// Lo pide la validacion. `null` cuando [confirmed].
@override final  String? verificationId;
/// Vencimiento, ISO-8601 en UTC.
@override final  String? expiresAt;
/// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
@override final  int? attemptsLeft;

/// Create a copy of ProcessOtpDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessOtpDtoCopyWith<_ProcessOtpDto> get copyWith => __$ProcessOtpDtoCopyWithImpl<_ProcessOtpDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessOtpDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessOtpDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,verificationId,expiresAt,attemptsLeft);

@override
String toString() {
  return 'ProcessOtpDto(confirmed: $confirmed, verificationId: $verificationId, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft)';
}


}

/// @nodoc
abstract mixin class _$ProcessOtpDtoCopyWith<$Res> implements $ProcessOtpDtoCopyWith<$Res> {
  factory _$ProcessOtpDtoCopyWith(_ProcessOtpDto value, $Res Function(_ProcessOtpDto) _then) = __$ProcessOtpDtoCopyWithImpl;
@override @useResult
$Res call({
 bool confirmed, String? verificationId, String? expiresAt, int? attemptsLeft
});




}
/// @nodoc
class __$ProcessOtpDtoCopyWithImpl<$Res>
    implements _$ProcessOtpDtoCopyWith<$Res> {
  __$ProcessOtpDtoCopyWithImpl(this._self, this._then);

  final _ProcessOtpDto _self;
  final $Res Function(_ProcessOtpDto) _then;

/// Create a copy of ProcessOtpDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmed = null,Object? verificationId = freezed,Object? expiresAt = freezed,Object? attemptsLeft = freezed,}) {
  return _then(_ProcessOtpDto(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,verificationId: freezed == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$ProcessOtpValidationRequestDto {

 String get sessionToken; String get verificationId;/// Seis digitos.
 String get code;
/// Create a copy of ProcessOtpValidationRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProcessOtpValidationRequestDtoCopyWith<ProcessOtpValidationRequestDto> get copyWith => _$ProcessOtpValidationRequestDtoCopyWithImpl<ProcessOtpValidationRequestDto>(this as ProcessOtpValidationRequestDto, _$identity);

  /// Serializes this ProcessOtpValidationRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProcessOtpValidationRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,verificationId,code);

@override
String toString() {
  return 'ProcessOtpValidationRequestDto(sessionToken: $sessionToken, verificationId: $verificationId, code: $code)';
}


}

/// @nodoc
abstract mixin class $ProcessOtpValidationRequestDtoCopyWith<$Res>  {
  factory $ProcessOtpValidationRequestDtoCopyWith(ProcessOtpValidationRequestDto value, $Res Function(ProcessOtpValidationRequestDto) _then) = _$ProcessOtpValidationRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String verificationId, String code
});




}
/// @nodoc
class _$ProcessOtpValidationRequestDtoCopyWithImpl<$Res>
    implements $ProcessOtpValidationRequestDtoCopyWith<$Res> {
  _$ProcessOtpValidationRequestDtoCopyWithImpl(this._self, this._then);

  final ProcessOtpValidationRequestDto _self;
  final $Res Function(ProcessOtpValidationRequestDto) _then;

/// Create a copy of ProcessOtpValidationRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = null,Object? verificationId = null,Object? code = null,}) {
  return _then(_self.copyWith(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,verificationId: null == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProcessOtpValidationRequestDto].
extension ProcessOtpValidationRequestDtoPatterns on ProcessOtpValidationRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProcessOtpValidationRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProcessOtpValidationRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProcessOtpValidationRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionToken,  String verificationId,  String code)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto() when $default != null:
return $default(_that.sessionToken,_that.verificationId,_that.code);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionToken,  String verificationId,  String code)  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto():
return $default(_that.sessionToken,_that.verificationId,_that.code);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionToken,  String verificationId,  String code)?  $default,) {final _that = this;
switch (_that) {
case _ProcessOtpValidationRequestDto() when $default != null:
return $default(_that.sessionToken,_that.verificationId,_that.code);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProcessOtpValidationRequestDto implements ProcessOtpValidationRequestDto {
  const _ProcessOtpValidationRequestDto({required this.sessionToken, required this.verificationId, required this.code});
  factory _ProcessOtpValidationRequestDto.fromJson(Map<String, dynamic> json) => _$ProcessOtpValidationRequestDtoFromJson(json);

@override final  String sessionToken;
@override final  String verificationId;
/// Seis digitos.
@override final  String code;

/// Create a copy of ProcessOtpValidationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProcessOtpValidationRequestDtoCopyWith<_ProcessOtpValidationRequestDto> get copyWith => __$ProcessOtpValidationRequestDtoCopyWithImpl<_ProcessOtpValidationRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProcessOtpValidationRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProcessOtpValidationRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,verificationId,code);

@override
String toString() {
  return 'ProcessOtpValidationRequestDto(sessionToken: $sessionToken, verificationId: $verificationId, code: $code)';
}


}

/// @nodoc
abstract mixin class _$ProcessOtpValidationRequestDtoCopyWith<$Res> implements $ProcessOtpValidationRequestDtoCopyWith<$Res> {
  factory _$ProcessOtpValidationRequestDtoCopyWith(_ProcessOtpValidationRequestDto value, $Res Function(_ProcessOtpValidationRequestDto) _then) = __$ProcessOtpValidationRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String verificationId, String code
});




}
/// @nodoc
class __$ProcessOtpValidationRequestDtoCopyWithImpl<$Res>
    implements _$ProcessOtpValidationRequestDtoCopyWith<$Res> {
  __$ProcessOtpValidationRequestDtoCopyWithImpl(this._self, this._then);

  final _ProcessOtpValidationRequestDto _self;
  final $Res Function(_ProcessOtpValidationRequestDto) _then;

/// Create a copy of ProcessOtpValidationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? verificationId = null,Object? code = null,}) {
  return _then(_ProcessOtpValidationRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,verificationId: null == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CompleteProcessRequestDto {

 String get sessionToken; String get password; String get passwordConfirmation;
/// Create a copy of CompleteProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompleteProcessRequestDtoCopyWith<CompleteProcessRequestDto> get copyWith => _$CompleteProcessRequestDtoCopyWithImpl<CompleteProcessRequestDto>(this as CompleteProcessRequestDto, _$identity);

  /// Serializes this CompleteProcessRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompleteProcessRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.password, password) || other.password == password)&&(identical(other.passwordConfirmation, passwordConfirmation) || other.passwordConfirmation == passwordConfirmation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,password,passwordConfirmation);

@override
String toString() {
  return 'CompleteProcessRequestDto(sessionToken: $sessionToken, password: $password, passwordConfirmation: $passwordConfirmation)';
}


}

/// @nodoc
abstract mixin class $CompleteProcessRequestDtoCopyWith<$Res>  {
  factory $CompleteProcessRequestDtoCopyWith(CompleteProcessRequestDto value, $Res Function(CompleteProcessRequestDto) _then) = _$CompleteProcessRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String password, String passwordConfirmation
});




}
/// @nodoc
class _$CompleteProcessRequestDtoCopyWithImpl<$Res>
    implements $CompleteProcessRequestDtoCopyWith<$Res> {
  _$CompleteProcessRequestDtoCopyWithImpl(this._self, this._then);

  final CompleteProcessRequestDto _self;
  final $Res Function(CompleteProcessRequestDto) _then;

/// Create a copy of CompleteProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = null,Object? password = null,Object? passwordConfirmation = null,}) {
  return _then(_self.copyWith(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,passwordConfirmation: null == passwordConfirmation ? _self.passwordConfirmation : passwordConfirmation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompleteProcessRequestDto].
extension CompleteProcessRequestDtoPatterns on CompleteProcessRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompleteProcessRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompleteProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompleteProcessRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _CompleteProcessRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompleteProcessRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _CompleteProcessRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionToken,  String password,  String passwordConfirmation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompleteProcessRequestDto() when $default != null:
return $default(_that.sessionToken,_that.password,_that.passwordConfirmation);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionToken,  String password,  String passwordConfirmation)  $default,) {final _that = this;
switch (_that) {
case _CompleteProcessRequestDto():
return $default(_that.sessionToken,_that.password,_that.passwordConfirmation);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionToken,  String password,  String passwordConfirmation)?  $default,) {final _that = this;
switch (_that) {
case _CompleteProcessRequestDto() when $default != null:
return $default(_that.sessionToken,_that.password,_that.passwordConfirmation);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CompleteProcessRequestDto implements CompleteProcessRequestDto {
  const _CompleteProcessRequestDto({required this.sessionToken, required this.password, required this.passwordConfirmation});
  factory _CompleteProcessRequestDto.fromJson(Map<String, dynamic> json) => _$CompleteProcessRequestDtoFromJson(json);

@override final  String sessionToken;
@override final  String password;
@override final  String passwordConfirmation;

/// Create a copy of CompleteProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompleteProcessRequestDtoCopyWith<_CompleteProcessRequestDto> get copyWith => __$CompleteProcessRequestDtoCopyWithImpl<_CompleteProcessRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CompleteProcessRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompleteProcessRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.password, password) || other.password == password)&&(identical(other.passwordConfirmation, passwordConfirmation) || other.passwordConfirmation == passwordConfirmation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,password,passwordConfirmation);

@override
String toString() {
  return 'CompleteProcessRequestDto(sessionToken: $sessionToken, password: $password, passwordConfirmation: $passwordConfirmation)';
}


}

/// @nodoc
abstract mixin class _$CompleteProcessRequestDtoCopyWith<$Res> implements $CompleteProcessRequestDtoCopyWith<$Res> {
  factory _$CompleteProcessRequestDtoCopyWith(_CompleteProcessRequestDto value, $Res Function(_CompleteProcessRequestDto) _then) = __$CompleteProcessRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String password, String passwordConfirmation
});




}
/// @nodoc
class __$CompleteProcessRequestDtoCopyWithImpl<$Res>
    implements _$CompleteProcessRequestDtoCopyWith<$Res> {
  __$CompleteProcessRequestDtoCopyWithImpl(this._self, this._then);

  final _CompleteProcessRequestDto _self;
  final $Res Function(_CompleteProcessRequestDto) _then;

/// Create a copy of CompleteProcessRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? password = null,Object? passwordConfirmation = null,}) {
  return _then(_CompleteProcessRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,passwordConfirmation: null == passwordConfirmation ? _self.passwordConfirmation : passwordConfirmation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CompleteProcessDto {

 String get token;
/// Create a copy of CompleteProcessDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompleteProcessDtoCopyWith<CompleteProcessDto> get copyWith => _$CompleteProcessDtoCopyWithImpl<CompleteProcessDto>(this as CompleteProcessDto, _$identity);

  /// Serializes this CompleteProcessDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompleteProcessDto&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token);

@override
String toString() {
  return 'CompleteProcessDto(token: $token)';
}


}

/// @nodoc
abstract mixin class $CompleteProcessDtoCopyWith<$Res>  {
  factory $CompleteProcessDtoCopyWith(CompleteProcessDto value, $Res Function(CompleteProcessDto) _then) = _$CompleteProcessDtoCopyWithImpl;
@useResult
$Res call({
 String token
});




}
/// @nodoc
class _$CompleteProcessDtoCopyWithImpl<$Res>
    implements $CompleteProcessDtoCopyWith<$Res> {
  _$CompleteProcessDtoCopyWithImpl(this._self, this._then);

  final CompleteProcessDto _self;
  final $Res Function(CompleteProcessDto) _then;

/// Create a copy of CompleteProcessDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,}) {
  return _then(_self.copyWith(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompleteProcessDto].
extension CompleteProcessDtoPatterns on CompleteProcessDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompleteProcessDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompleteProcessDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompleteProcessDto value)  $default,){
final _that = this;
switch (_that) {
case _CompleteProcessDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompleteProcessDto value)?  $default,){
final _that = this;
switch (_that) {
case _CompleteProcessDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String token)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompleteProcessDto() when $default != null:
return $default(_that.token);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String token)  $default,) {final _that = this;
switch (_that) {
case _CompleteProcessDto():
return $default(_that.token);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String token)?  $default,) {final _that = this;
switch (_that) {
case _CompleteProcessDto() when $default != null:
return $default(_that.token);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CompleteProcessDto implements CompleteProcessDto {
  const _CompleteProcessDto({required this.token});
  factory _CompleteProcessDto.fromJson(Map<String, dynamic> json) => _$CompleteProcessDtoFromJson(json);

@override final  String token;

/// Create a copy of CompleteProcessDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompleteProcessDtoCopyWith<_CompleteProcessDto> get copyWith => __$CompleteProcessDtoCopyWithImpl<_CompleteProcessDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CompleteProcessDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompleteProcessDto&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token);

@override
String toString() {
  return 'CompleteProcessDto(token: $token)';
}


}

/// @nodoc
abstract mixin class _$CompleteProcessDtoCopyWith<$Res> implements $CompleteProcessDtoCopyWith<$Res> {
  factory _$CompleteProcessDtoCopyWith(_CompleteProcessDto value, $Res Function(_CompleteProcessDto) _then) = __$CompleteProcessDtoCopyWithImpl;
@override @useResult
$Res call({
 String token
});




}
/// @nodoc
class __$CompleteProcessDtoCopyWithImpl<$Res>
    implements _$CompleteProcessDtoCopyWith<$Res> {
  __$CompleteProcessDtoCopyWithImpl(this._self, this._then);

  final _CompleteProcessDto _self;
  final $Res Function(_CompleteProcessDto) _then;

/// Create a copy of CompleteProcessDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,}) {
  return _then(_CompleteProcessDto(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
