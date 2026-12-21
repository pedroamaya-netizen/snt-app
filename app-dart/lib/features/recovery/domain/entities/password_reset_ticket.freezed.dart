// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'password_reset_ticket.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PasswordResetTicket {

/// Token del permiso (`passwordResetToken`).
 String get token;/// Usuario cuya clave se va a fijar. El contribuyente tiene uno solo.
 String? get username;/// Cuando vence, si el servidor lo informo.
 DateTime? get expiresAt;
/// Create a copy of PasswordResetTicket
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PasswordResetTicketCopyWith<PasswordResetTicket> get copyWith => _$PasswordResetTicketCopyWithImpl<PasswordResetTicket>(this as PasswordResetTicket, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PasswordResetTicket&&(identical(other.token, token) || other.token == token)&&(identical(other.username, username) || other.username == username)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,token,username,expiresAt);

@override
String toString() {
  return 'PasswordResetTicket(token: $token, username: $username, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class $PasswordResetTicketCopyWith<$Res>  {
  factory $PasswordResetTicketCopyWith(PasswordResetTicket value, $Res Function(PasswordResetTicket) _then) = _$PasswordResetTicketCopyWithImpl;
@useResult
$Res call({
 String token, String? username, DateTime? expiresAt
});




}
/// @nodoc
class _$PasswordResetTicketCopyWithImpl<$Res>
    implements $PasswordResetTicketCopyWith<$Res> {
  _$PasswordResetTicketCopyWithImpl(this._self, this._then);

  final PasswordResetTicket _self;
  final $Res Function(PasswordResetTicket) _then;

/// Create a copy of PasswordResetTicket
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? token = null,Object? username = freezed,Object? expiresAt = freezed,}) {
  return _then(_self.copyWith(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PasswordResetTicket].
extension PasswordResetTicketPatterns on PasswordResetTicket {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PasswordResetTicket value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PasswordResetTicket() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PasswordResetTicket value)  $default,){
final _that = this;
switch (_that) {
case _PasswordResetTicket():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PasswordResetTicket value)?  $default,){
final _that = this;
switch (_that) {
case _PasswordResetTicket() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String token,  String? username,  DateTime? expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PasswordResetTicket() when $default != null:
return $default(_that.token,_that.username,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String token,  String? username,  DateTime? expiresAt)  $default,) {final _that = this;
switch (_that) {
case _PasswordResetTicket():
return $default(_that.token,_that.username,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String token,  String? username,  DateTime? expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _PasswordResetTicket() when $default != null:
return $default(_that.token,_that.username,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _PasswordResetTicket implements PasswordResetTicket {
  const _PasswordResetTicket({required this.token, this.username, this.expiresAt});
  

/// Token del permiso (`passwordResetToken`).
@override final  String token;
/// Usuario cuya clave se va a fijar. El contribuyente tiene uno solo.
@override final  String? username;
/// Cuando vence, si el servidor lo informo.
@override final  DateTime? expiresAt;

/// Create a copy of PasswordResetTicket
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PasswordResetTicketCopyWith<_PasswordResetTicket> get copyWith => __$PasswordResetTicketCopyWithImpl<_PasswordResetTicket>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PasswordResetTicket&&(identical(other.token, token) || other.token == token)&&(identical(other.username, username) || other.username == username)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode => Object.hash(runtimeType,token,username,expiresAt);

@override
String toString() {
  return 'PasswordResetTicket(token: $token, username: $username, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$PasswordResetTicketCopyWith<$Res> implements $PasswordResetTicketCopyWith<$Res> {
  factory _$PasswordResetTicketCopyWith(_PasswordResetTicket value, $Res Function(_PasswordResetTicket) _then) = __$PasswordResetTicketCopyWithImpl;
@override @useResult
$Res call({
 String token, String? username, DateTime? expiresAt
});




}
/// @nodoc
class __$PasswordResetTicketCopyWithImpl<$Res>
    implements _$PasswordResetTicketCopyWith<$Res> {
  __$PasswordResetTicketCopyWithImpl(this._self, this._then);

  final _PasswordResetTicket _self;
  final $Res Function(_PasswordResetTicket) _then;

/// Create a copy of PasswordResetTicket
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? token = null,Object? username = freezed,Object? expiresAt = freezed,}) {
  return _then(_PasswordResetTicket(
token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
