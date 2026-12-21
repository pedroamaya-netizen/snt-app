// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignInRequestDto {

/// Usuario: el RIF (`V123456789`) o el del portal SENIAT. **No es un
/// correo**. El backend lo pasa a minusculas.
 String get user;/// Clave en texto plano. Viaja solo sobre https.
 String get password;/// UUID del captcha, ya verificado con `POST /api/captcha`. Opcional
/// desde el captcha por riesgo (2026-11-23): solo viaja cuando el backend
/// lo pidio. Sin el, no se manda la clave.
@JsonKey(includeIfNull: false) String? get captchaToken;/// Canal de la sesion, que el backend guarda en el JWT. Siempre es el de
/// la app: va por defecto para que ningun login pueda salir sin el.
 String get channel;/// El telefono (auth-service, 2026-11-25): lo que se ve en «Dispositivos
/// y sesiones» y lo que dispara el aviso de dispositivo nuevo. Opcional:
/// sin el, la sesion sale como dispositivo desconocido.
@JsonKey(includeIfNull: false) SignInDeviceDto? get device;
/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignInRequestDtoCopyWith<SignInRequestDto> get copyWith => _$SignInRequestDtoCopyWithImpl<SignInRequestDto>(this as SignInRequestDto, _$identity);

  /// Serializes this SignInRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignInRequestDto&&(identical(other.user, user) || other.user == user)&&(identical(other.password, password) || other.password == password)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.device, device) || other.device == device));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,user,password,captchaToken,channel,device);

@override
String toString() {
  return 'SignInRequestDto(user: $user, password: $password, captchaToken: $captchaToken, channel: $channel, device: $device)';
}


}

/// @nodoc
abstract mixin class $SignInRequestDtoCopyWith<$Res>  {
  factory $SignInRequestDtoCopyWith(SignInRequestDto value, $Res Function(SignInRequestDto) _then) = _$SignInRequestDtoCopyWithImpl;
@useResult
$Res call({
 String user, String password,@JsonKey(includeIfNull: false) String? captchaToken, String channel,@JsonKey(includeIfNull: false) SignInDeviceDto? device
});


$SignInDeviceDtoCopyWith<$Res>? get device;

}
/// @nodoc
class _$SignInRequestDtoCopyWithImpl<$Res>
    implements $SignInRequestDtoCopyWith<$Res> {
  _$SignInRequestDtoCopyWithImpl(this._self, this._then);

  final SignInRequestDto _self;
  final $Res Function(SignInRequestDto) _then;

/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? user = null,Object? password = null,Object? captchaToken = freezed,Object? channel = null,Object? device = freezed,}) {
  return _then(_self.copyWith(
user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as SignInDeviceDto?,
  ));
}
/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SignInDeviceDtoCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $SignInDeviceDtoCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}
}


/// Adds pattern-matching-related methods to [SignInRequestDto].
extension SignInRequestDtoPatterns on SignInRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignInRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignInRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignInRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _SignInRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignInRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _SignInRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String user,  String password, @JsonKey(includeIfNull: false)  String? captchaToken,  String channel, @JsonKey(includeIfNull: false)  SignInDeviceDto? device)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SignInRequestDto() when $default != null:
return $default(_that.user,_that.password,_that.captchaToken,_that.channel,_that.device);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String user,  String password, @JsonKey(includeIfNull: false)  String? captchaToken,  String channel, @JsonKey(includeIfNull: false)  SignInDeviceDto? device)  $default,) {final _that = this;
switch (_that) {
case _SignInRequestDto():
return $default(_that.user,_that.password,_that.captchaToken,_that.channel,_that.device);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String user,  String password, @JsonKey(includeIfNull: false)  String? captchaToken,  String channel, @JsonKey(includeIfNull: false)  SignInDeviceDto? device)?  $default,) {final _that = this;
switch (_that) {
case _SignInRequestDto() when $default != null:
return $default(_that.user,_that.password,_that.captchaToken,_that.channel,_that.device);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _SignInRequestDto implements SignInRequestDto {
  const _SignInRequestDto({required this.user, required this.password, @JsonKey(includeIfNull: false) this.captchaToken, this.channel = SignInRequestDto.mobileChannel, @JsonKey(includeIfNull: false) this.device});
  factory _SignInRequestDto.fromJson(Map<String, dynamic> json) => _$SignInRequestDtoFromJson(json);

/// Usuario: el RIF (`V123456789`) o el del portal SENIAT. **No es un
/// correo**. El backend lo pasa a minusculas.
@override final  String user;
/// Clave en texto plano. Viaja solo sobre https.
@override final  String password;
/// UUID del captcha, ya verificado con `POST /api/captcha`. Opcional
/// desde el captcha por riesgo (2026-11-23): solo viaja cuando el backend
/// lo pidio. Sin el, no se manda la clave.
@override@JsonKey(includeIfNull: false) final  String? captchaToken;
/// Canal de la sesion, que el backend guarda en el JWT. Siempre es el de
/// la app: va por defecto para que ningun login pueda salir sin el.
@override@JsonKey() final  String channel;
/// El telefono (auth-service, 2026-11-25): lo que se ve en «Dispositivos
/// y sesiones» y lo que dispara el aviso de dispositivo nuevo. Opcional:
/// sin el, la sesion sale como dispositivo desconocido.
@override@JsonKey(includeIfNull: false) final  SignInDeviceDto? device;

/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignInRequestDtoCopyWith<_SignInRequestDto> get copyWith => __$SignInRequestDtoCopyWithImpl<_SignInRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SignInRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignInRequestDto&&(identical(other.user, user) || other.user == user)&&(identical(other.password, password) || other.password == password)&&(identical(other.captchaToken, captchaToken) || other.captchaToken == captchaToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.device, device) || other.device == device));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,user,password,captchaToken,channel,device);

@override
String toString() {
  return 'SignInRequestDto(user: $user, password: $password, captchaToken: $captchaToken, channel: $channel, device: $device)';
}


}

/// @nodoc
abstract mixin class _$SignInRequestDtoCopyWith<$Res> implements $SignInRequestDtoCopyWith<$Res> {
  factory _$SignInRequestDtoCopyWith(_SignInRequestDto value, $Res Function(_SignInRequestDto) _then) = __$SignInRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String user, String password,@JsonKey(includeIfNull: false) String? captchaToken, String channel,@JsonKey(includeIfNull: false) SignInDeviceDto? device
});


@override $SignInDeviceDtoCopyWith<$Res>? get device;

}
/// @nodoc
class __$SignInRequestDtoCopyWithImpl<$Res>
    implements _$SignInRequestDtoCopyWith<$Res> {
  __$SignInRequestDtoCopyWithImpl(this._self, this._then);

  final _SignInRequestDto _self;
  final $Res Function(_SignInRequestDto) _then;

/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? user = null,Object? password = null,Object? captchaToken = freezed,Object? channel = null,Object? device = freezed,}) {
  return _then(_SignInRequestDto(
user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,captchaToken: freezed == captchaToken ? _self.captchaToken : captchaToken // ignore: cast_nullable_to_non_nullable
as String?,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,device: freezed == device ? _self.device : device // ignore: cast_nullable_to_non_nullable
as SignInDeviceDto?,
  ));
}

/// Create a copy of SignInRequestDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SignInDeviceDtoCopyWith<$Res>? get device {
    if (_self.device == null) {
    return null;
  }

  return $SignInDeviceDtoCopyWith<$Res>(_self.device!, (value) {
    return _then(_self.copyWith(device: value));
  });
}
}


/// @nodoc
mixin _$SignInDeviceDto {

/// «iPhone 16 Pro», «Galaxy S23». Hasta 100 caracteres.
 String get name;/// «iOS 18», «Android 15». Hasta 50 caracteres.
 String get os;/// Version de la app. Hasta 20 caracteres.
@JsonKey(includeIfNull: false) String? get appVersion;
/// Create a copy of SignInDeviceDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignInDeviceDtoCopyWith<SignInDeviceDto> get copyWith => _$SignInDeviceDtoCopyWithImpl<SignInDeviceDto>(this as SignInDeviceDto, _$identity);

  /// Serializes this SignInDeviceDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignInDeviceDto&&(identical(other.name, name) || other.name == name)&&(identical(other.os, os) || other.os == os)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,os,appVersion);

@override
String toString() {
  return 'SignInDeviceDto(name: $name, os: $os, appVersion: $appVersion)';
}


}

/// @nodoc
abstract mixin class $SignInDeviceDtoCopyWith<$Res>  {
  factory $SignInDeviceDtoCopyWith(SignInDeviceDto value, $Res Function(SignInDeviceDto) _then) = _$SignInDeviceDtoCopyWithImpl;
@useResult
$Res call({
 String name, String os,@JsonKey(includeIfNull: false) String? appVersion
});




}
/// @nodoc
class _$SignInDeviceDtoCopyWithImpl<$Res>
    implements $SignInDeviceDtoCopyWith<$Res> {
  _$SignInDeviceDtoCopyWithImpl(this._self, this._then);

  final SignInDeviceDto _self;
  final $Res Function(SignInDeviceDto) _then;

/// Create a copy of SignInDeviceDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? os = null,Object? appVersion = freezed,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SignInDeviceDto].
extension SignInDeviceDtoPatterns on SignInDeviceDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignInDeviceDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignInDeviceDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignInDeviceDto value)  $default,){
final _that = this;
switch (_that) {
case _SignInDeviceDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignInDeviceDto value)?  $default,){
final _that = this;
switch (_that) {
case _SignInDeviceDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String os, @JsonKey(includeIfNull: false)  String? appVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SignInDeviceDto() when $default != null:
return $default(_that.name,_that.os,_that.appVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String os, @JsonKey(includeIfNull: false)  String? appVersion)  $default,) {final _that = this;
switch (_that) {
case _SignInDeviceDto():
return $default(_that.name,_that.os,_that.appVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String os, @JsonKey(includeIfNull: false)  String? appVersion)?  $default,) {final _that = this;
switch (_that) {
case _SignInDeviceDto() when $default != null:
return $default(_that.name,_that.os,_that.appVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SignInDeviceDto implements SignInDeviceDto {
  const _SignInDeviceDto({required this.name, required this.os, @JsonKey(includeIfNull: false) this.appVersion});
  factory _SignInDeviceDto.fromJson(Map<String, dynamic> json) => _$SignInDeviceDtoFromJson(json);

/// «iPhone 16 Pro», «Galaxy S23». Hasta 100 caracteres.
@override final  String name;
/// «iOS 18», «Android 15». Hasta 50 caracteres.
@override final  String os;
/// Version de la app. Hasta 20 caracteres.
@override@JsonKey(includeIfNull: false) final  String? appVersion;

/// Create a copy of SignInDeviceDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignInDeviceDtoCopyWith<_SignInDeviceDto> get copyWith => __$SignInDeviceDtoCopyWithImpl<_SignInDeviceDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SignInDeviceDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignInDeviceDto&&(identical(other.name, name) || other.name == name)&&(identical(other.os, os) || other.os == os)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,os,appVersion);

@override
String toString() {
  return 'SignInDeviceDto(name: $name, os: $os, appVersion: $appVersion)';
}


}

/// @nodoc
abstract mixin class _$SignInDeviceDtoCopyWith<$Res> implements $SignInDeviceDtoCopyWith<$Res> {
  factory _$SignInDeviceDtoCopyWith(_SignInDeviceDto value, $Res Function(_SignInDeviceDto) _then) = __$SignInDeviceDtoCopyWithImpl;
@override @useResult
$Res call({
 String name, String os,@JsonKey(includeIfNull: false) String? appVersion
});




}
/// @nodoc
class __$SignInDeviceDtoCopyWithImpl<$Res>
    implements _$SignInDeviceDtoCopyWith<$Res> {
  __$SignInDeviceDtoCopyWithImpl(this._self, this._then);

  final _SignInDeviceDto _self;
  final $Res Function(_SignInDeviceDto) _then;

/// Create a copy of SignInDeviceDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? os = null,Object? appVersion = freezed,}) {
  return _then(_SignInDeviceDto(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,appVersion: freezed == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SignInResponseDto {

/// Token de sesion opaco, de unos 43 caracteres. No se decodifica.
 String get token;
/// Create a copy of SignInResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignInResponseDtoCopyWith<SignInResponseDto> get copyWith => _$SignInResponseDtoCopyWithImpl<SignInResponseDto>(this as SignInResponseDto, _$identity);

  /// Serializes this SignInResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignInResponseDto&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token);

@override
String toString() {
  return 'SignInResponseDto(token: $token)';
}


}

/// @nodoc
abstract mixin class $SignInResponseDtoCopyWith<$Res>  {
  factory $SignInResponseDtoCopyWith(SignInResponseDto value, $Res Function(SignInResponseDto) _then) = _$SignInResponseDtoCopyWithImpl;
@useResult
$Res call({
 String token
});




}
/// @nodoc
class _$SignInResponseDtoCopyWithImpl<$Res>
    implements $SignInResponseDtoCopyWith<$Res> {
  _$SignInResponseDtoCopyWithImpl(this._self, this._then);

  final SignInResponseDto _self;
  final $Res Function(SignInResponseDto) _then;

/// Create a copy of SignInResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,}) {
  return _then(_self.copyWith(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SignInResponseDto].
extension SignInResponseDtoPatterns on SignInResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignInResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignInResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignInResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _SignInResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignInResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _SignInResponseDto() when $default != null:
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
case _SignInResponseDto() when $default != null:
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
case _SignInResponseDto():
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
case _SignInResponseDto() when $default != null:
return $default(_that.token);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SignInResponseDto implements SignInResponseDto {
  const _SignInResponseDto({required this.token});
  factory _SignInResponseDto.fromJson(Map<String, dynamic> json) => _$SignInResponseDtoFromJson(json);

/// Token de sesion opaco, de unos 43 caracteres. No se decodifica.
@override final  String token;

/// Create a copy of SignInResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignInResponseDtoCopyWith<_SignInResponseDto> get copyWith => __$SignInResponseDtoCopyWithImpl<_SignInResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SignInResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignInResponseDto&&(identical(other.token, token) || other.token == token));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,token);

@override
String toString() {
  return 'SignInResponseDto(token: $token)';
}


}

/// @nodoc
abstract mixin class _$SignInResponseDtoCopyWith<$Res> implements $SignInResponseDtoCopyWith<$Res> {
  factory _$SignInResponseDtoCopyWith(_SignInResponseDto value, $Res Function(_SignInResponseDto) _then) = __$SignInResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 String token
});




}
/// @nodoc
class __$SignInResponseDtoCopyWithImpl<$Res>
    implements _$SignInResponseDtoCopyWith<$Res> {
  __$SignInResponseDtoCopyWithImpl(this._self, this._then);

  final _SignInResponseDto _self;
  final $Res Function(_SignInResponseDto) _then;

/// Create a copy of SignInResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,}) {
  return _then(_SignInResponseDto(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SessionActiveResponseDto {

/// `true` si un `signin` en ese canal cerraria una sesion abierta.
 bool get active;
/// Create a copy of SessionActiveResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionActiveResponseDtoCopyWith<SessionActiveResponseDto> get copyWith => _$SessionActiveResponseDtoCopyWithImpl<SessionActiveResponseDto>(this as SessionActiveResponseDto, _$identity);

  /// Serializes this SessionActiveResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionActiveResponseDto&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,active);

@override
String toString() {
  return 'SessionActiveResponseDto(active: $active)';
}


}

/// @nodoc
abstract mixin class $SessionActiveResponseDtoCopyWith<$Res>  {
  factory $SessionActiveResponseDtoCopyWith(SessionActiveResponseDto value, $Res Function(SessionActiveResponseDto) _then) = _$SessionActiveResponseDtoCopyWithImpl;
@useResult
$Res call({
 bool active
});




}
/// @nodoc
class _$SessionActiveResponseDtoCopyWithImpl<$Res>
    implements $SessionActiveResponseDtoCopyWith<$Res> {
  _$SessionActiveResponseDtoCopyWithImpl(this._self, this._then);

  final SessionActiveResponseDto _self;
  final $Res Function(SessionActiveResponseDto) _then;

/// Create a copy of SessionActiveResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,}) {
  return _then(_self.copyWith(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionActiveResponseDto].
extension SessionActiveResponseDtoPatterns on SessionActiveResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionActiveResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionActiveResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionActiveResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _SessionActiveResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionActiveResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _SessionActiveResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionActiveResponseDto() when $default != null:
return $default(_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool active)  $default,) {final _that = this;
switch (_that) {
case _SessionActiveResponseDto():
return $default(_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool active)?  $default,) {final _that = this;
switch (_that) {
case _SessionActiveResponseDto() when $default != null:
return $default(_that.active);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SessionActiveResponseDto implements SessionActiveResponseDto {
  const _SessionActiveResponseDto({required this.active});
  factory _SessionActiveResponseDto.fromJson(Map<String, dynamic> json) => _$SessionActiveResponseDtoFromJson(json);

/// `true` si un `signin` en ese canal cerraria una sesion abierta.
@override final  bool active;

/// Create a copy of SessionActiveResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionActiveResponseDtoCopyWith<_SessionActiveResponseDto> get copyWith => __$SessionActiveResponseDtoCopyWithImpl<_SessionActiveResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionActiveResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionActiveResponseDto&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,active);

@override
String toString() {
  return 'SessionActiveResponseDto(active: $active)';
}


}

/// @nodoc
abstract mixin class _$SessionActiveResponseDtoCopyWith<$Res> implements $SessionActiveResponseDtoCopyWith<$Res> {
  factory _$SessionActiveResponseDtoCopyWith(_SessionActiveResponseDto value, $Res Function(_SessionActiveResponseDto) _then) = __$SessionActiveResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 bool active
});




}
/// @nodoc
class __$SessionActiveResponseDtoCopyWithImpl<$Res>
    implements _$SessionActiveResponseDtoCopyWith<$Res> {
  __$SessionActiveResponseDtoCopyWithImpl(this._self, this._then);

  final _SessionActiveResponseDto _self;
  final $Res Function(_SessionActiveResponseDto) _then;

/// Create a copy of SessionActiveResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,}) {
  return _then(_SessionActiveResponseDto(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SwitchSessionRequestDto {

/// RIF de la empresa, sin guiones y en mayusculas (`J401084400`).
 String get rif;
/// Create a copy of SwitchSessionRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SwitchSessionRequestDtoCopyWith<SwitchSessionRequestDto> get copyWith => _$SwitchSessionRequestDtoCopyWithImpl<SwitchSessionRequestDto>(this as SwitchSessionRequestDto, _$identity);

  /// Serializes this SwitchSessionRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SwitchSessionRequestDto&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif);

@override
String toString() {
  return 'SwitchSessionRequestDto(rif: $rif)';
}


}

/// @nodoc
abstract mixin class $SwitchSessionRequestDtoCopyWith<$Res>  {
  factory $SwitchSessionRequestDtoCopyWith(SwitchSessionRequestDto value, $Res Function(SwitchSessionRequestDto) _then) = _$SwitchSessionRequestDtoCopyWithImpl;
@useResult
$Res call({
 String rif
});




}
/// @nodoc
class _$SwitchSessionRequestDtoCopyWithImpl<$Res>
    implements $SwitchSessionRequestDtoCopyWith<$Res> {
  _$SwitchSessionRequestDtoCopyWithImpl(this._self, this._then);

  final SwitchSessionRequestDto _self;
  final $Res Function(SwitchSessionRequestDto) _then;

/// Create a copy of SwitchSessionRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = null,}) {
  return _then(_self.copyWith(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SwitchSessionRequestDto].
extension SwitchSessionRequestDtoPatterns on SwitchSessionRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SwitchSessionRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SwitchSessionRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SwitchSessionRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _SwitchSessionRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SwitchSessionRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _SwitchSessionRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String rif)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SwitchSessionRequestDto() when $default != null:
return $default(_that.rif);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String rif)  $default,) {final _that = this;
switch (_that) {
case _SwitchSessionRequestDto():
return $default(_that.rif);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String rif)?  $default,) {final _that = this;
switch (_that) {
case _SwitchSessionRequestDto() when $default != null:
return $default(_that.rif);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SwitchSessionRequestDto implements SwitchSessionRequestDto {
  const _SwitchSessionRequestDto({required this.rif});
  factory _SwitchSessionRequestDto.fromJson(Map<String, dynamic> json) => _$SwitchSessionRequestDtoFromJson(json);

/// RIF de la empresa, sin guiones y en mayusculas (`J401084400`).
@override final  String rif;

/// Create a copy of SwitchSessionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SwitchSessionRequestDtoCopyWith<_SwitchSessionRequestDto> get copyWith => __$SwitchSessionRequestDtoCopyWithImpl<_SwitchSessionRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SwitchSessionRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SwitchSessionRequestDto&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rif);

@override
String toString() {
  return 'SwitchSessionRequestDto(rif: $rif)';
}


}

/// @nodoc
abstract mixin class _$SwitchSessionRequestDtoCopyWith<$Res> implements $SwitchSessionRequestDtoCopyWith<$Res> {
  factory _$SwitchSessionRequestDtoCopyWith(_SwitchSessionRequestDto value, $Res Function(_SwitchSessionRequestDto) _then) = __$SwitchSessionRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String rif
});




}
/// @nodoc
class __$SwitchSessionRequestDtoCopyWithImpl<$Res>
    implements _$SwitchSessionRequestDtoCopyWith<$Res> {
  __$SwitchSessionRequestDtoCopyWithImpl(this._self, this._then);

  final _SwitchSessionRequestDto _self;
  final $Res Function(_SwitchSessionRequestDto) _then;

/// Create a copy of SwitchSessionRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = null,}) {
  return _then(_SwitchSessionRequestDto(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
