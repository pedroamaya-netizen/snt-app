// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'password_recovery_start.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PasswordRecoveryStart {

/// Token de la sesion. Vive 15 minutos y se cierra al acertar las
/// preguntas.
 String get token;/// Correo enmascarado (`vic********@gmail.com`), o `null` si el padron
/// no tiene correo: ese canal no se puede elegir.
 String? get maskedEmail;/// Celular enmascarado (`0414*****34`), o `null` si el padron no tiene.
 String? get maskedPhone;
/// Create a copy of PasswordRecoveryStart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordRecoveryStartCopyWith<PasswordRecoveryStart> get copyWith => _$PasswordRecoveryStartCopyWithImpl<PasswordRecoveryStart>(this as PasswordRecoveryStart, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordRecoveryStart&&(identical(other.token, token) || other.token == token)&&(identical(other.maskedEmail, maskedEmail) || other.maskedEmail == maskedEmail)&&(identical(other.maskedPhone, maskedPhone) || other.maskedPhone == maskedPhone));
}


@override
int get hashCode => Object.hash(runtimeType,token,maskedEmail,maskedPhone);

@override
String toString() {
  return 'PasswordRecoveryStart(token: $token, maskedEmail: $maskedEmail, maskedPhone: $maskedPhone)';
}


}

/// @nodoc
abstract mixin class $PasswordRecoveryStartCopyWith<$Res>  {
  factory $PasswordRecoveryStartCopyWith(PasswordRecoveryStart value, $Res Function(PasswordRecoveryStart) _then) = _$PasswordRecoveryStartCopyWithImpl;
@useResult
$Res call({
 String token, String? maskedEmail, String? maskedPhone
});




}
/// @nodoc
class _$PasswordRecoveryStartCopyWithImpl<$Res>
    implements $PasswordRecoveryStartCopyWith<$Res> {
  _$PasswordRecoveryStartCopyWithImpl(this._self, this._then);

  final PasswordRecoveryStart _self;
  final $Res Function(PasswordRecoveryStart) _then;

/// Create a copy of PasswordRecoveryStart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,Object? maskedEmail = freezed,Object? maskedPhone = freezed,}) {
  return _then(_self.copyWith(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,maskedEmail: freezed == maskedEmail ? _self.maskedEmail : maskedEmail // ignore: cast_nullable_to_non_nullable
as String?,maskedPhone: freezed == maskedPhone ? _self.maskedPhone : maskedPhone // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordRecoveryStart].
extension PasswordRecoveryStartPatterns on PasswordRecoveryStart {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordRecoveryStart value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordRecoveryStart() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordRecoveryStart value)  $default,){
final _that = this;
switch (_that) {
case _PasswordRecoveryStart():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordRecoveryStart value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordRecoveryStart() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String token,  String? maskedEmail,  String? maskedPhone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordRecoveryStart() when $default != null:
return $default(_that.token,_that.maskedEmail,_that.maskedPhone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String token,  String? maskedEmail,  String? maskedPhone)  $default,) {final _that = this;
switch (_that) {
case _PasswordRecoveryStart():
return $default(_that.token,_that.maskedEmail,_that.maskedPhone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String token,  String? maskedEmail,  String? maskedPhone)?  $default,) {final _that = this;
switch (_that) {
case _PasswordRecoveryStart() when $default != null:
return $default(_that.token,_that.maskedEmail,_that.maskedPhone);case _:
  return null;

}
}

}

/// @nodoc


class _PasswordRecoveryStart implements PasswordRecoveryStart {
  const _PasswordRecoveryStart({required this.token, this.maskedEmail, this.maskedPhone});
  

/// Token de la sesion. Vive 15 minutos y se cierra al acertar las
/// preguntas.
@override final  String token;
/// Correo enmascarado (`vic********@gmail.com`), o `null` si el padron
/// no tiene correo: ese canal no se puede elegir.
@override final  String? maskedEmail;
/// Celular enmascarado (`0414*****34`), o `null` si el padron no tiene.
@override final  String? maskedPhone;

/// Create a copy of PasswordRecoveryStart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordRecoveryStartCopyWith<_PasswordRecoveryStart> get copyWith => __$PasswordRecoveryStartCopyWithImpl<_PasswordRecoveryStart>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordRecoveryStart&&(identical(other.token, token) || other.token == token)&&(identical(other.maskedEmail, maskedEmail) || other.maskedEmail == maskedEmail)&&(identical(other.maskedPhone, maskedPhone) || other.maskedPhone == maskedPhone));
}


@override
int get hashCode => Object.hash(runtimeType,token,maskedEmail,maskedPhone);

@override
String toString() {
  return 'PasswordRecoveryStart(token: $token, maskedEmail: $maskedEmail, maskedPhone: $maskedPhone)';
}


}

/// @nodoc
abstract mixin class _$PasswordRecoveryStartCopyWith<$Res> implements $PasswordRecoveryStartCopyWith<$Res> {
  factory _$PasswordRecoveryStartCopyWith(_PasswordRecoveryStart value, $Res Function(_PasswordRecoveryStart) _then) = __$PasswordRecoveryStartCopyWithImpl;
@override @useResult
$Res call({
 String token, String? maskedEmail, String? maskedPhone
});




}
/// @nodoc
class __$PasswordRecoveryStartCopyWithImpl<$Res>
    implements _$PasswordRecoveryStartCopyWith<$Res> {
  __$PasswordRecoveryStartCopyWithImpl(this._self, this._then);

  final _PasswordRecoveryStart _self;
  final $Res Function(_PasswordRecoveryStart) _then;

/// Create a copy of PasswordRecoveryStart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,Object? maskedEmail = freezed,Object? maskedPhone = freezed,}) {
  return _then(_PasswordRecoveryStart(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,maskedEmail: freezed == maskedEmail ? _self.maskedEmail : maskedEmail // ignore: cast_nullable_to_non_nullable
as String?,maskedPhone: freezed == maskedPhone ? _self.maskedPhone : maskedPhone // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
