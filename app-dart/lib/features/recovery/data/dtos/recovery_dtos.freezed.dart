// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recovery_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$IdentifyRequestDto {

/// Usuario del SENIAT, sin espacios en los extremos y con su caja (el
/// backend lo compara exacto). El de la empresa en su acceso.
 String get username;/// UUID del captcha ya verificado. Se consume. Opcional desde el captcha
/// por riesgo (2026-11-23): solo viaja cuando el backend lo pidio.
@JsonKey(includeIfNull: false) String? get captchaToken;
/// Create a copy of IdentifyRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdentifyRequestDtoCopyWith<IdentifyRequestDto> get copyWith => _$IdentifyRequestDtoCopyWithImpl<IdentifyRequestDto>(this as IdentifyRequestDto, _$identity);

  /// Serializes this IdentifyRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdentifyRequestDto&&(identical(other.username, username) || other.username == username)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,username,captchaToken);

@override
String toString() {
  return 'IdentifyRequestDto(username: $username, captchaToken: $captchaToken)';
}


}

/// @nodoc
abstract mixin class $IdentifyRequestDtoCopyWith<$Res>  {
  factory $IdentifyRequestDtoCopyWith(IdentifyRequestDto value, $Res Function(IdentifyRequestDto) _then) = _$IdentifyRequestDtoCopyWithImpl;
@useResult
$Res call({
 String username,@JsonKey(includeIfNull: false) String? captchaToken
});




}
/// @nodoc
class _$IdentifyRequestDtoCopyWithImpl<$Res>
    implements $IdentifyRequestDtoCopyWith<$Res> {
  _$IdentifyRequestDtoCopyWithImpl(this._self, this._then);

  final IdentifyRequestDto _self;
  final $Res Function(IdentifyRequestDto) _then;

/// Create a copy of IdentifyRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? username = null,Object? captchaToken = freezed,}) {
  return _then(_self.copyWith(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [IdentifyRequestDto].
extension IdentifyRequestDtoPatterns on IdentifyRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdentifyRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdentifyRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdentifyRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _IdentifyRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdentifyRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _IdentifyRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String username, @JsonKey(includeIfNull: false)  String? captchaToken)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IdentifyRequestDto() when $default != null:
return $default(_that.username,_that.captchaToken);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String username, @JsonKey(includeIfNull: false)  String? captchaToken)  $default,) {final _that = this;
switch (_that) {
case _IdentifyRequestDto():
return $default(_that.username,_that.captchaToken);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String username, @JsonKey(includeIfNull: false)  String? captchaToken)?  $default,) {final _that = this;
switch (_that) {
case _IdentifyRequestDto() when $default != null:
return $default(_that.username,_that.captchaToken);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IdentifyRequestDto implements IdentifyRequestDto {
  const _IdentifyRequestDto({required this.username, @JsonKey(includeIfNull: false) this.captchaToken});
  factory _IdentifyRequestDto.fromJson(Map<String, dynamic> json) => _$IdentifyRequestDtoFromJson(json);

/// Usuario del SENIAT, sin espacios en los extremos y con su caja (el
/// backend lo compara exacto). El de la empresa en su acceso.
@override final  String username;
/// UUID del captcha ya verificado. Se consume. Opcional desde el captcha
/// por riesgo (2026-11-23): solo viaja cuando el backend lo pidio.
@override@JsonKey(includeIfNull: false) final  String? captchaToken;

/// Create a copy of IdentifyRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdentifyRequestDtoCopyWith<_IdentifyRequestDto> get copyWith => __$IdentifyRequestDtoCopyWithImpl<_IdentifyRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IdentifyRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdentifyRequestDto&&(identical(other.username, username) || other.username == username)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,username,captchaToken);

@override
String toString() {
  return 'IdentifyRequestDto(username: $username, captchaToken: $captchaToken)';
}


}

/// @nodoc
abstract mixin class _$IdentifyRequestDtoCopyWith<$Res> implements $IdentifyRequestDtoCopyWith<$Res> {
  factory _$IdentifyRequestDtoCopyWith(_IdentifyRequestDto value, $Res Function(_IdentifyRequestDto) _then) = __$IdentifyRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String username,@JsonKey(includeIfNull: false) String? captchaToken
});




}
/// @nodoc
class __$IdentifyRequestDtoCopyWithImpl<$Res>
    implements _$IdentifyRequestDtoCopyWith<$Res> {
  __$IdentifyRequestDtoCopyWithImpl(this._self, this._then);

  final _IdentifyRequestDto _self;
  final $Res Function(_IdentifyRequestDto) _then;

/// Create a copy of IdentifyRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? username = null,Object? captchaToken = freezed,}) {
  return _then(_IdentifyRequestDto(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OtpRequestDto {

/// Token del paso 2.
 String get recoveryToken;/// `EMAIL` o `SMS`.
 String get channel;/// UUID del captcha ya verificado, solo en un reenvio: desde el
/// 2026-11-30 cada envio despues del primero correcto de la sesion lo
/// exige, tambien si cambia de canal. Se consume.
@JsonKey(includeIfNull: false) String? get captchaToken;
/// Create a copy of OtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OtpRequestDtoCopyWith<OtpRequestDto> get copyWith => _$OtpRequestDtoCopyWithImpl<OtpRequestDto>(this as OtpRequestDto, _$identity);

  /// Serializes this OtpRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OtpRequestDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,channel,captchaToken);

@override
String toString() {
  return 'OtpRequestDto(recoveryToken: $recoveryToken, channel: $channel, captchaToken: $captchaToken)';
}


}

/// @nodoc
abstract mixin class $OtpRequestDtoCopyWith<$Res>  {
  factory $OtpRequestDtoCopyWith(OtpRequestDto value, $Res Function(OtpRequestDto) _then) = _$OtpRequestDtoCopyWithImpl;
@useResult
$Res call({
 String recoveryToken, String channel,@JsonKey(includeIfNull: false) String? captchaToken
});




}
/// @nodoc
class _$OtpRequestDtoCopyWithImpl<$Res>
    implements $OtpRequestDtoCopyWith<$Res> {
  _$OtpRequestDtoCopyWithImpl(this._self, this._then);

  final OtpRequestDto _self;
  final $Res Function(OtpRequestDto) _then;

/// Create a copy of OtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? recoveryToken = null,Object? channel = null,Object? captchaToken = freezed,}) {
  return _then(_self.copyWith(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OtpRequestDto].
extension OtpRequestDtoPatterns on OtpRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OtpRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OtpRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OtpRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _OtpRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OtpRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _OtpRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String recoveryToken,  String channel, @JsonKey(includeIfNull: false)  String? captchaToken)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OtpRequestDto() when $default != null:
return $default(_that.recoveryToken,_that.channel,_that.captchaToken);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String recoveryToken,  String channel, @JsonKey(includeIfNull: false)  String? captchaToken)  $default,) {final _that = this;
switch (_that) {
case _OtpRequestDto():
return $default(_that.recoveryToken,_that.channel,_that.captchaToken);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String recoveryToken,  String channel, @JsonKey(includeIfNull: false)  String? captchaToken)?  $default,) {final _that = this;
switch (_that) {
case _OtpRequestDto() when $default != null:
return $default(_that.recoveryToken,_that.channel,_that.captchaToken);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OtpRequestDto implements OtpRequestDto {
  const _OtpRequestDto({required this.recoveryToken, required this.channel, @JsonKey(includeIfNull: false) this.captchaToken});
  factory _OtpRequestDto.fromJson(Map<String, dynamic> json) => _$OtpRequestDtoFromJson(json);

/// Token del paso 2.
@override final  String recoveryToken;
/// `EMAIL` o `SMS`.
@override final  String channel;
/// UUID del captcha ya verificado, solo en un reenvio: desde el
/// 2026-11-30 cada envio despues del primero correcto de la sesion lo
/// exige, tambien si cambia de canal. Se consume.
@override@JsonKey(includeIfNull: false) final  String? captchaToken;

/// Create a copy of OtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OtpRequestDtoCopyWith<_OtpRequestDto> get copyWith => __$OtpRequestDtoCopyWithImpl<_OtpRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OtpRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OtpRequestDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,channel,captchaToken);

@override
String toString() {
  return 'OtpRequestDto(recoveryToken: $recoveryToken, channel: $channel, captchaToken: $captchaToken)';
}


}

/// @nodoc
abstract mixin class _$OtpRequestDtoCopyWith<$Res> implements $OtpRequestDtoCopyWith<$Res> {
  factory _$OtpRequestDtoCopyWith(_OtpRequestDto value, $Res Function(_OtpRequestDto) _then) = __$OtpRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String recoveryToken, String channel,@JsonKey(includeIfNull: false) String? captchaToken
});




}
/// @nodoc
class __$OtpRequestDtoCopyWithImpl<$Res>
    implements _$OtpRequestDtoCopyWith<$Res> {
  __$OtpRequestDtoCopyWithImpl(this._self, this._then);

  final _OtpRequestDto _self;
  final $Res Function(_OtpRequestDto) _then;

/// Create a copy of OtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? recoveryToken = null,Object? channel = null,Object? captchaToken = freezed,}) {
  return _then(_OtpRequestDto(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
