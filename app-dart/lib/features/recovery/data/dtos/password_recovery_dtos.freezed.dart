// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'password_recovery_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PasswordRecoveryStartedDto {

/// Token de la sesion, 15 minutos.
 String get recoveryToken;/// Correo enmascarado, o `null` si el padron no tiene.
 String? get maskedEmail;/// Celular enmascarado, o `null` si el padron no tiene.
 String? get maskedPhone;/// Vencimiento de la sesion en ISO 8601. La app no lo muestra.
 String? get expiresAt;
/// Create a copy of PasswordRecoveryStartedDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordRecoveryStartedDtoCopyWith<PasswordRecoveryStartedDto> get copyWith => _$PasswordRecoveryStartedDtoCopyWithImpl<PasswordRecoveryStartedDto>(this as PasswordRecoveryStartedDto, _$identity);

  /// Serializes this PasswordRecoveryStartedDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordRecoveryStartedDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.maskedEmail, maskedEmail) || other.maskedEmail == maskedEmail)&&(identical(other.maskedPhone, maskedPhone) || other.maskedPhone == maskedPhone)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,maskedEmail,maskedPhone,expiresAt);

@override
String toString() {
  return 'PasswordRecoveryStartedDto(recoveryToken: $recoveryToken, maskedEmail: $maskedEmail, maskedPhone: $maskedPhone, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $PasswordRecoveryStartedDtoCopyWith<$Res>  {
  factory $PasswordRecoveryStartedDtoCopyWith(PasswordRecoveryStartedDto value, $Res Function(PasswordRecoveryStartedDto) _then) = _$PasswordRecoveryStartedDtoCopyWithImpl;
@useResult
$Res call({
 String recoveryToken, String? maskedEmail, String? maskedPhone, String? expiresAt
});




}
/// @nodoc
class _$PasswordRecoveryStartedDtoCopyWithImpl<$Res>
    implements $PasswordRecoveryStartedDtoCopyWith<$Res> {
  _$PasswordRecoveryStartedDtoCopyWithImpl(this._self, this._then);

  final PasswordRecoveryStartedDto _self;
  final $Res Function(PasswordRecoveryStartedDto) _then;

/// Create a copy of PasswordRecoveryStartedDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? recoveryToken = null,Object? maskedEmail = freezed,Object? maskedPhone = freezed,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,maskedEmail: freezed == maskedEmail ? _self.maskedEmail : maskedEmail // ignore: cast_nullable_to_non_nullable
as String?,maskedPhone: freezed == maskedPhone ? _self.maskedPhone : maskedPhone // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordRecoveryStartedDto].
extension PasswordRecoveryStartedDtoPatterns on PasswordRecoveryStartedDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordRecoveryStartedDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordRecoveryStartedDto value)  $default,){
final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordRecoveryStartedDto value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String recoveryToken,  String? maskedEmail,  String? maskedPhone,  String? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto() when $default != null:
return $default(_that.recoveryToken,_that.maskedEmail,_that.maskedPhone,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String recoveryToken,  String? maskedEmail,  String? maskedPhone,  String? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto():
return $default(_that.recoveryToken,_that.maskedEmail,_that.maskedPhone,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String recoveryToken,  String? maskedEmail,  String? maskedPhone,  String? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _PasswordRecoveryStartedDto() when $default != null:
return $default(_that.recoveryToken,_that.maskedEmail,_that.maskedPhone,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PasswordRecoveryStartedDto implements PasswordRecoveryStartedDto {
  const _PasswordRecoveryStartedDto({required this.recoveryToken, this.maskedEmail, this.maskedPhone, this.expiresAt});
  factory _PasswordRecoveryStartedDto.fromJson(Map<String, dynamic> json) => _$PasswordRecoveryStartedDtoFromJson(json);

/// Token de la sesion, 15 minutos.
@override final  String recoveryToken;
/// Correo enmascarado, o `null` si el padron no tiene.
@override final  String? maskedEmail;
/// Celular enmascarado, o `null` si el padron no tiene.
@override final  String? maskedPhone;
/// Vencimiento de la sesion en ISO 8601. La app no lo muestra.
@override final  String? expiresAt;

/// Create a copy of PasswordRecoveryStartedDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordRecoveryStartedDtoCopyWith<_PasswordRecoveryStartedDto> get copyWith => __$PasswordRecoveryStartedDtoCopyWithImpl<_PasswordRecoveryStartedDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PasswordRecoveryStartedDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordRecoveryStartedDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.maskedEmail, maskedEmail) || other.maskedEmail == maskedEmail)&&(identical(other.maskedPhone, maskedPhone) || other.maskedPhone == maskedPhone)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,maskedEmail,maskedPhone,expiresAt);

@override
String toString() {
  return 'PasswordRecoveryStartedDto(recoveryToken: $recoveryToken, maskedEmail: $maskedEmail, maskedPhone: $maskedPhone, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$PasswordRecoveryStartedDtoCopyWith<$Res> implements $PasswordRecoveryStartedDtoCopyWith<$Res> {
  factory _$PasswordRecoveryStartedDtoCopyWith(_PasswordRecoveryStartedDto value, $Res Function(_PasswordRecoveryStartedDto) _then) = __$PasswordRecoveryStartedDtoCopyWithImpl;
@override @useResult
$Res call({
 String recoveryToken, String? maskedEmail, String? maskedPhone, String? expiresAt
});




}
/// @nodoc
class __$PasswordRecoveryStartedDtoCopyWithImpl<$Res>
    implements _$PasswordRecoveryStartedDtoCopyWith<$Res> {
  __$PasswordRecoveryStartedDtoCopyWithImpl(this._self, this._then);

  final _PasswordRecoveryStartedDto _self;
  final $Res Function(_PasswordRecoveryStartedDto) _then;

/// Create a copy of PasswordRecoveryStartedDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? recoveryToken = null,Object? maskedEmail = freezed,Object? maskedPhone = freezed,Object? expiresAt = freezed,}) {
  return _then(_PasswordRecoveryStartedDto(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,maskedEmail: freezed == maskedEmail ? _self.maskedEmail : maskedEmail // ignore: cast_nullable_to_non_nullable
as String?,maskedPhone: freezed == maskedPhone ? _self.maskedPhone : maskedPhone // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PasswordCodeSentDto {

/// `EMAIL` o `SMS`.
 String get channel;/// Destino del padron, enmascarado.
 String get maskedDestination;/// Vencimiento del codigo en ISO 8601.
 String? get expiresAt;/// Intentos de validar que le quedan a la sesion. La app no lo muestra:
/// el servidor lo dice en el error.
 int? get attemptsLeft;/// Reenvios que quedan.
 int? get resendsLeft;/// Desde cuando se puede pedir otro, en ISO 8601.
 String? get resendAvailableAt;
/// Create a copy of PasswordCodeSentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordCodeSentDtoCopyWith<PasswordCodeSentDto> get copyWith => _$PasswordCodeSentDtoCopyWithImpl<PasswordCodeSentDto>(this as PasswordCodeSentDto, _$identity);

  /// Serializes this PasswordCodeSentDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordCodeSentDto&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedDestination, maskedDestination) || other.maskedDestination == maskedDestination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft)&&(identical(other.resendsLeft, resendsLeft) || other.resendsLeft == resendsLeft)&&(identical(other.resendAvailableAt, resendAvailableAt) || other.resendAvailableAt == resendAvailableAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,maskedDestination,expiresAt,attemptsLeft,resendsLeft,resendAvailableAt);

@override
String toString() {
  return 'PasswordCodeSentDto(channel: $channel, maskedDestination: $maskedDestination, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft, resendsLeft: $resendsLeft, resendAvailableAt: $resendAvailableAt)';
}


}

/// @nodoc
abstract mixin class $PasswordCodeSentDtoCopyWith<$Res>  {
  factory $PasswordCodeSentDtoCopyWith(PasswordCodeSentDto value, $Res Function(PasswordCodeSentDto) _then) = _$PasswordCodeSentDtoCopyWithImpl;
@useResult
$Res call({
 String channel, String maskedDestination, String? expiresAt, int? attemptsLeft, int? resendsLeft, String? resendAvailableAt
});




}
/// @nodoc
class _$PasswordCodeSentDtoCopyWithImpl<$Res>
    implements $PasswordCodeSentDtoCopyWith<$Res> {
  _$PasswordCodeSentDtoCopyWithImpl(this._self, this._then);

  final PasswordCodeSentDto _self;
  final $Res Function(PasswordCodeSentDto) _then;

/// Create a copy of PasswordCodeSentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? channel = null,Object? maskedDestination = null,Object? expiresAt = freezed,Object? attemptsLeft = freezed,Object? resendsLeft = freezed,Object? resendAvailableAt = freezed,}) {
  return _then(_self.copyWith(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,maskedDestination: null == maskedDestination ? _self.maskedDestination : maskedDestination // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendsLeft: freezed == resendsLeft ? _self.resendsLeft : resendsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendAvailableAt: freezed == resendAvailableAt ? _self.resendAvailableAt : resendAvailableAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordCodeSentDto].
extension PasswordCodeSentDtoPatterns on PasswordCodeSentDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordCodeSentDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordCodeSentDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordCodeSentDto value)  $default,){
final _that = this;
switch (_that) {
case _PasswordCodeSentDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordCodeSentDto value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordCodeSentDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String channel,  String maskedDestination,  String? expiresAt,  int? attemptsLeft,  int? resendsLeft,  String? resendAvailableAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordCodeSentDto() when $default != null:
return $default(_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft,_that.resendsLeft,_that.resendAvailableAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String channel,  String maskedDestination,  String? expiresAt,  int? attemptsLeft,  int? resendsLeft,  String? resendAvailableAt)  $default,) {final _that = this;
switch (_that) {
case _PasswordCodeSentDto():
return $default(_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft,_that.resendsLeft,_that.resendAvailableAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String channel,  String maskedDestination,  String? expiresAt,  int? attemptsLeft,  int? resendsLeft,  String? resendAvailableAt)?  $default,) {final _that = this;
switch (_that) {
case _PasswordCodeSentDto() when $default != null:
return $default(_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft,_that.resendsLeft,_that.resendAvailableAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PasswordCodeSentDto implements PasswordCodeSentDto {
  const _PasswordCodeSentDto({required this.channel, required this.maskedDestination, this.expiresAt, this.attemptsLeft, this.resendsLeft, this.resendAvailableAt});
  factory _PasswordCodeSentDto.fromJson(Map<String, dynamic> json) => _$PasswordCodeSentDtoFromJson(json);

/// `EMAIL` o `SMS`.
@override final  String channel;
/// Destino del padron, enmascarado.
@override final  String maskedDestination;
/// Vencimiento del codigo en ISO 8601.
@override final  String? expiresAt;
/// Intentos de validar que le quedan a la sesion. La app no lo muestra:
/// el servidor lo dice en el error.
@override final  int? attemptsLeft;
/// Reenvios que quedan.
@override final  int? resendsLeft;
/// Desde cuando se puede pedir otro, en ISO 8601.
@override final  String? resendAvailableAt;

/// Create a copy of PasswordCodeSentDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordCodeSentDtoCopyWith<_PasswordCodeSentDto> get copyWith => __$PasswordCodeSentDtoCopyWithImpl<_PasswordCodeSentDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PasswordCodeSentDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordCodeSentDto&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedDestination, maskedDestination) || other.maskedDestination == maskedDestination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft)&&(identical(other.resendsLeft, resendsLeft) || other.resendsLeft == resendsLeft)&&(identical(other.resendAvailableAt, resendAvailableAt) || other.resendAvailableAt == resendAvailableAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,maskedDestination,expiresAt,attemptsLeft,resendsLeft,resendAvailableAt);

@override
String toString() {
  return 'PasswordCodeSentDto(channel: $channel, maskedDestination: $maskedDestination, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft, resendsLeft: $resendsLeft, resendAvailableAt: $resendAvailableAt)';
}


}

/// @nodoc
abstract mixin class _$PasswordCodeSentDtoCopyWith<$Res> implements $PasswordCodeSentDtoCopyWith<$Res> {
  factory _$PasswordCodeSentDtoCopyWith(_PasswordCodeSentDto value, $Res Function(_PasswordCodeSentDto) _then) = __$PasswordCodeSentDtoCopyWithImpl;
@override @useResult
$Res call({
 String channel, String maskedDestination, String? expiresAt, int? attemptsLeft, int? resendsLeft, String? resendAvailableAt
});




}
/// @nodoc
class __$PasswordCodeSentDtoCopyWithImpl<$Res>
    implements _$PasswordCodeSentDtoCopyWith<$Res> {
  __$PasswordCodeSentDtoCopyWithImpl(this._self, this._then);

  final _PasswordCodeSentDto _self;
  final $Res Function(_PasswordCodeSentDto) _then;

/// Create a copy of PasswordCodeSentDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? channel = null,Object? maskedDestination = null,Object? expiresAt = freezed,Object? attemptsLeft = freezed,Object? resendsLeft = freezed,Object? resendAvailableAt = freezed,}) {
  return _then(_PasswordCodeSentDto(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,maskedDestination: null == maskedDestination ? _self.maskedDestination : maskedDestination // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendsLeft: freezed == resendsLeft ? _self.resendsLeft : resendsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendAvailableAt: freezed == resendAvailableAt ? _self.resendAvailableAt : resendAvailableAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PasswordCodeValidateRequestDto {

/// Token del paso 1.
 String get recoveryToken;/// El canal del **ultimo** envio. Otro canal da "no se envio por ese
/// canal" sin gastar intento.
 String get channel;/// Seis digitos.
 String get code;
/// Create a copy of PasswordCodeValidateRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordCodeValidateRequestDtoCopyWith<PasswordCodeValidateRequestDto> get copyWith => _$PasswordCodeValidateRequestDtoCopyWithImpl<PasswordCodeValidateRequestDto>(this as PasswordCodeValidateRequestDto, _$identity);

  /// Serializes this PasswordCodeValidateRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordCodeValidateRequestDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,channel,code);

@override
String toString() {
  return 'PasswordCodeValidateRequestDto(recoveryToken: $recoveryToken, channel: $channel, code: $code)';
}


}

/// @nodoc
abstract mixin class $PasswordCodeValidateRequestDtoCopyWith<$Res>  {
  factory $PasswordCodeValidateRequestDtoCopyWith(PasswordCodeValidateRequestDto value, $Res Function(PasswordCodeValidateRequestDto) _then) = _$PasswordCodeValidateRequestDtoCopyWithImpl;
@useResult
$Res call({
 String recoveryToken, String channel, String code
});




}
/// @nodoc
class _$PasswordCodeValidateRequestDtoCopyWithImpl<$Res>
    implements $PasswordCodeValidateRequestDtoCopyWith<$Res> {
  _$PasswordCodeValidateRequestDtoCopyWithImpl(this._self, this._then);

  final PasswordCodeValidateRequestDto _self;
  final $Res Function(PasswordCodeValidateRequestDto) _then;

/// Create a copy of PasswordCodeValidateRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? recoveryToken = null,Object? channel = null,Object? code = null,}) {
  return _then(_self.copyWith(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordCodeValidateRequestDto].
extension PasswordCodeValidateRequestDtoPatterns on PasswordCodeValidateRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordCodeValidateRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordCodeValidateRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordCodeValidateRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String recoveryToken,  String channel,  String code)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto() when $default != null:
return $default(_that.recoveryToken,_that.channel,_that.code);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String recoveryToken,  String channel,  String code)  $default,) {final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto():
return $default(_that.recoveryToken,_that.channel,_that.code);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String recoveryToken,  String channel,  String code)?  $default,) {final _that = this;
switch (_that) {
case _PasswordCodeValidateRequestDto() when $default != null:
return $default(_that.recoveryToken,_that.channel,_that.code);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PasswordCodeValidateRequestDto implements PasswordCodeValidateRequestDto {
  const _PasswordCodeValidateRequestDto({required this.recoveryToken, required this.channel, required this.code});
  factory _PasswordCodeValidateRequestDto.fromJson(Map<String, dynamic> json) => _$PasswordCodeValidateRequestDtoFromJson(json);

/// Token del paso 1.
@override final  String recoveryToken;
/// El canal del **ultimo** envio. Otro canal da "no se envio por ese
/// canal" sin gastar intento.
@override final  String channel;
/// Seis digitos.
@override final  String code;

/// Create a copy of PasswordCodeValidateRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordCodeValidateRequestDtoCopyWith<_PasswordCodeValidateRequestDto> get copyWith => __$PasswordCodeValidateRequestDtoCopyWithImpl<_PasswordCodeValidateRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PasswordCodeValidateRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordCodeValidateRequestDto&&(identical(other.recoveryToken, recoveryToken) || other.recoveryToken == recoveryToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,recoveryToken,channel,code);

@override
String toString() {
  return 'PasswordCodeValidateRequestDto(recoveryToken: $recoveryToken, channel: $channel, code: $code)';
}


}

/// @nodoc
abstract mixin class _$PasswordCodeValidateRequestDtoCopyWith<$Res> implements $PasswordCodeValidateRequestDtoCopyWith<$Res> {
  factory _$PasswordCodeValidateRequestDtoCopyWith(_PasswordCodeValidateRequestDto value, $Res Function(_PasswordCodeValidateRequestDto) _then) = __$PasswordCodeValidateRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String recoveryToken, String channel, String code
});




}
/// @nodoc
class __$PasswordCodeValidateRequestDtoCopyWithImpl<$Res>
    implements _$PasswordCodeValidateRequestDtoCopyWith<$Res> {
  __$PasswordCodeValidateRequestDtoCopyWithImpl(this._self, this._then);

  final _PasswordCodeValidateRequestDto _self;
  final $Res Function(_PasswordCodeValidateRequestDto) _then;

/// Create a copy of PasswordCodeValidateRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? recoveryToken = null,Object? channel = null,Object? code = null,}) {
  return _then(_PasswordCodeValidateRequestDto(
recoveryToken: null == recoveryToken ? _self.recoveryToken : recoveryToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PasswordResetTicketDto {

/// Permiso de 5 minutos para el paso 4.
 String get passwordResetToken;/// Usuario cuya clave se va a fijar.
 String? get username;/// Vencimiento del permiso en ISO 8601.
 String? get expiresAt;
/// Create a copy of PasswordResetTicketDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordResetTicketDtoCopyWith<PasswordResetTicketDto> get copyWith => _$PasswordResetTicketDtoCopyWithImpl<PasswordResetTicketDto>(this as PasswordResetTicketDto, _$identity);

  /// Serializes this PasswordResetTicketDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordResetTicketDto&&(identical(other.passwordResetToken, passwordResetToken) || other.passwordResetToken == passwordResetToken)&&(identical(other.username, username) || other.username == username)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,passwordResetToken,username,expiresAt);

@override
String toString() {
  return 'PasswordResetTicketDto(passwordResetToken: $passwordResetToken, username: $username, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $PasswordResetTicketDtoCopyWith<$Res>  {
  factory $PasswordResetTicketDtoCopyWith(PasswordResetTicketDto value, $Res Function(PasswordResetTicketDto) _then) = _$PasswordResetTicketDtoCopyWithImpl;
@useResult
$Res call({
 String passwordResetToken, String? username, String? expiresAt
});




}
/// @nodoc
class _$PasswordResetTicketDtoCopyWithImpl<$Res>
    implements $PasswordResetTicketDtoCopyWith<$Res> {
  _$PasswordResetTicketDtoCopyWithImpl(this._self, this._then);

  final PasswordResetTicketDto _self;
  final $Res Function(PasswordResetTicketDto) _then;

/// Create a copy of PasswordResetTicketDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? passwordResetToken = null,Object? username = freezed,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
passwordResetToken: null == passwordResetToken ? _self.passwordResetToken : passwordResetToken // ignore: cast_nullable_to_non_nullable
as String,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordResetTicketDto].
extension PasswordResetTicketDtoPatterns on PasswordResetTicketDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordResetTicketDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordResetTicketDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordResetTicketDto value)  $default,){
final _that = this;
switch (_that) {
case _PasswordResetTicketDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordResetTicketDto value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordResetTicketDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String passwordResetToken,  String? username,  String? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordResetTicketDto() when $default != null:
return $default(_that.passwordResetToken,_that.username,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String passwordResetToken,  String? username,  String? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _PasswordResetTicketDto():
return $default(_that.passwordResetToken,_that.username,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String passwordResetToken,  String? username,  String? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _PasswordResetTicketDto() when $default != null:
return $default(_that.passwordResetToken,_that.username,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PasswordResetTicketDto implements PasswordResetTicketDto {
  const _PasswordResetTicketDto({required this.passwordResetToken, this.username, this.expiresAt});
  factory _PasswordResetTicketDto.fromJson(Map<String, dynamic> json) => _$PasswordResetTicketDtoFromJson(json);

/// Permiso de 5 minutos para el paso 4.
@override final  String passwordResetToken;
/// Usuario cuya clave se va a fijar.
@override final  String? username;
/// Vencimiento del permiso en ISO 8601.
@override final  String? expiresAt;

/// Create a copy of PasswordResetTicketDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordResetTicketDtoCopyWith<_PasswordResetTicketDto> get copyWith => __$PasswordResetTicketDtoCopyWithImpl<_PasswordResetTicketDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PasswordResetTicketDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordResetTicketDto&&(identical(other.passwordResetToken, passwordResetToken) || other.passwordResetToken == passwordResetToken)&&(identical(other.username, username) || other.username == username)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,passwordResetToken,username,expiresAt);

@override
String toString() {
  return 'PasswordResetTicketDto(passwordResetToken: $passwordResetToken, username: $username, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$PasswordResetTicketDtoCopyWith<$Res> implements $PasswordResetTicketDtoCopyWith<$Res> {
  factory _$PasswordResetTicketDtoCopyWith(_PasswordResetTicketDto value, $Res Function(_PasswordResetTicketDto) _then) = __$PasswordResetTicketDtoCopyWithImpl;
@override @useResult
$Res call({
 String passwordResetToken, String? username, String? expiresAt
});




}
/// @nodoc
class __$PasswordResetTicketDtoCopyWithImpl<$Res>
    implements _$PasswordResetTicketDtoCopyWith<$Res> {
  __$PasswordResetTicketDtoCopyWithImpl(this._self, this._then);

  final _PasswordResetTicketDto _self;
  final $Res Function(_PasswordResetTicketDto) _then;

/// Create a copy of PasswordResetTicketDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? passwordResetToken = null,Object? username = freezed,Object? expiresAt = freezed,}) {
  return _then(_PasswordResetTicketDto(
passwordResetToken: null == passwordResetToken ? _self.passwordResetToken : passwordResetToken // ignore: cast_nullable_to_non_nullable
as String,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PasswordChangeRequestDto {

/// Permiso del paso 3.
 String get passwordResetToken;/// Clave nueva, con las reglas fuertes.
 String get password;/// Igual a `password`: la pantalla ya exige que coincidan.
 String get passwordConfirmation;
/// Create a copy of PasswordChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordChangeRequestDtoCopyWith<PasswordChangeRequestDto> get copyWith => _$PasswordChangeRequestDtoCopyWithImpl<PasswordChangeRequestDto>(this as PasswordChangeRequestDto, _$identity);

  /// Serializes this PasswordChangeRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordChangeRequestDto&&(identical(other.passwordResetToken, passwordResetToken) || other.passwordResetToken == passwordResetToken)&&(identical(other.password, password) || other.password == password)&&(identical(other.passwordConfirmation, passwordConfirmation) || other.passwordConfirmation == passwordConfirmation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,passwordResetToken,password,passwordConfirmation);

@override
String toString() {
  return 'PasswordChangeRequestDto(passwordResetToken: $passwordResetToken, password: $password, passwordConfirmation: $passwordConfirmation)';
}


}

/// @nodoc
abstract mixin class $PasswordChangeRequestDtoCopyWith<$Res>  {
  factory $PasswordChangeRequestDtoCopyWith(PasswordChangeRequestDto value, $Res Function(PasswordChangeRequestDto) _then) = _$PasswordChangeRequestDtoCopyWithImpl;
@useResult
$Res call({
 String passwordResetToken, String password, String passwordConfirmation
});




}
/// @nodoc
class _$PasswordChangeRequestDtoCopyWithImpl<$Res>
    implements $PasswordChangeRequestDtoCopyWith<$Res> {
  _$PasswordChangeRequestDtoCopyWithImpl(this._self, this._then);

  final PasswordChangeRequestDto _self;
  final $Res Function(PasswordChangeRequestDto) _then;

/// Create a copy of PasswordChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? passwordResetToken = null,Object? password = null,Object? passwordConfirmation = null,}) {
  return _then(_self.copyWith(
passwordResetToken: null == passwordResetToken ? _self.passwordResetToken : passwordResetToken // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,passwordConfirmation: null == passwordConfirmation ? _self.passwordConfirmation : passwordConfirmation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordChangeRequestDto].
extension PasswordChangeRequestDtoPatterns on PasswordChangeRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordChangeRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordChangeRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordChangeRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _PasswordChangeRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordChangeRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordChangeRequestDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String passwordResetToken,  String password,  String passwordConfirmation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordChangeRequestDto() when $default != null:
return $default(_that.passwordResetToken,_that.password,_that.passwordConfirmation);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String passwordResetToken,  String password,  String passwordConfirmation)  $default,) {final _that = this;
switch (_that) {
case _PasswordChangeRequestDto():
return $default(_that.passwordResetToken,_that.password,_that.passwordConfirmation);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String passwordResetToken,  String password,  String passwordConfirmation)?  $default,) {final _that = this;
switch (_that) {
case _PasswordChangeRequestDto() when $default != null:
return $default(_that.passwordResetToken,_that.password,_that.passwordConfirmation);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PasswordChangeRequestDto implements PasswordChangeRequestDto {
  const _PasswordChangeRequestDto({required this.passwordResetToken, required this.password, required this.passwordConfirmation});
  factory _PasswordChangeRequestDto.fromJson(Map<String, dynamic> json) => _$PasswordChangeRequestDtoFromJson(json);

/// Permiso del paso 3.
@override final  String passwordResetToken;
/// Clave nueva, con las reglas fuertes.
@override final  String password;
/// Igual a `password`: la pantalla ya exige que coincidan.
@override final  String passwordConfirmation;

/// Create a copy of PasswordChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordChangeRequestDtoCopyWith<_PasswordChangeRequestDto> get copyWith => __$PasswordChangeRequestDtoCopyWithImpl<_PasswordChangeRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PasswordChangeRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordChangeRequestDto&&(identical(other.passwordResetToken, passwordResetToken) || other.passwordResetToken == passwordResetToken)&&(identical(other.password, password) || other.password == password)&&(identical(other.passwordConfirmation, passwordConfirmation) || other.passwordConfirmation == passwordConfirmation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,passwordResetToken,password,passwordConfirmation);

@override
String toString() {
  return 'PasswordChangeRequestDto(passwordResetToken: $passwordResetToken, password: $password, passwordConfirmation: $passwordConfirmation)';
}


}

/// @nodoc
abstract mixin class _$PasswordChangeRequestDtoCopyWith<$Res> implements $PasswordChangeRequestDtoCopyWith<$Res> {
  factory _$PasswordChangeRequestDtoCopyWith(_PasswordChangeRequestDto value, $Res Function(_PasswordChangeRequestDto) _then) = __$PasswordChangeRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String passwordResetToken, String password, String passwordConfirmation
});




}
/// @nodoc
class __$PasswordChangeRequestDtoCopyWithImpl<$Res>
    implements _$PasswordChangeRequestDtoCopyWith<$Res> {
  __$PasswordChangeRequestDtoCopyWithImpl(this._self, this._then);

  final _PasswordChangeRequestDto _self;
  final $Res Function(_PasswordChangeRequestDto) _then;

/// Create a copy of PasswordChangeRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? passwordResetToken = null,Object? password = null,Object? passwordConfirmation = null,}) {
  return _then(_PasswordChangeRequestDto(
passwordResetToken: null == passwordResetToken ? _self.passwordResetToken : passwordResetToken // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,passwordConfirmation: null == passwordConfirmation ? _self.passwordConfirmation : passwordConfirmation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
