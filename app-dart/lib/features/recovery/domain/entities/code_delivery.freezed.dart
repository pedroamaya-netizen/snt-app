// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'code_delivery.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CodeDelivery {

/// Por donde salio.
 RecoveryChannel get channel;/// A donde salio, enmascarado por el servidor.
 String get destination;/// Cuando vence, si el servidor lo informo.
 DateTime? get expiresAt;/// Reenvios que quedan en la sesion (1 envio + 3 reenvios), o `null` si
/// el servidor no lo informo.
 int? get resendsLeft;/// Desde cuando se puede pedir otro.
 DateTime? get resendAvailableAt;
/// Create a copy of CodeDelivery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CodeDeliveryCopyWith<CodeDelivery> get copyWith => _$CodeDeliveryCopyWithImpl<CodeDelivery>(this as CodeDelivery, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CodeDelivery&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.resendsLeft, resendsLeft) || other.resendsLeft == resendsLeft)&&(identical(other.resendAvailableAt, resendAvailableAt) || other.resendAvailableAt == resendAvailableAt));
}


@override
int get hashCode => Object.hash(runtimeType,channel,destination,expiresAt,resendsLeft,resendAvailableAt);

@override
String toString() {
  return 'CodeDelivery(channel: $channel, destination: $destination, expiresAt: $expiresAt, resendsLeft: $resendsLeft, resendAvailableAt: $resendAvailableAt)';
}


}

/// @nodoc
abstract mixin class $CodeDeliveryCopyWith<$Res>  {
  factory $CodeDeliveryCopyWith(CodeDelivery value, $Res Function(CodeDelivery) _then) = _$CodeDeliveryCopyWithImpl;
@useResult
$Res call({
 RecoveryChannel channel, String destination, DateTime? expiresAt, int? resendsLeft, DateTime? resendAvailableAt
});




}
/// @nodoc
class _$CodeDeliveryCopyWithImpl<$Res>
    implements $CodeDeliveryCopyWith<$Res> {
  _$CodeDeliveryCopyWithImpl(this._self, this._then);

  final CodeDelivery _self;
  final $Res Function(CodeDelivery) _then;

/// Create a copy of CodeDelivery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? channel = null,Object? destination = null,Object? expiresAt = freezed,Object? resendsLeft = freezed,Object? resendAvailableAt = freezed,}) {
  return _then(_self.copyWith(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as RecoveryChannel,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,resendsLeft: freezed == resendsLeft ? _self.resendsLeft : resendsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendAvailableAt: freezed == resendAvailableAt ? _self.resendAvailableAt : resendAvailableAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CodeDelivery].
extension CodeDeliveryPatterns on CodeDelivery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CodeDelivery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CodeDelivery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CodeDelivery value)  $default,){
final _that = this;
switch (_that) {
case _CodeDelivery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CodeDelivery value)?  $default,){
final _that = this;
switch (_that) {
case _CodeDelivery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( RecoveryChannel channel,  String destination,  DateTime? expiresAt,  int? resendsLeft,  DateTime? resendAvailableAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CodeDelivery() when $default != null:
return $default(_that.channel,_that.destination,_that.expiresAt,_that.resendsLeft,_that.resendAvailableAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( RecoveryChannel channel,  String destination,  DateTime? expiresAt,  int? resendsLeft,  DateTime? resendAvailableAt)  $default,) {final _that = this;
switch (_that) {
case _CodeDelivery():
return $default(_that.channel,_that.destination,_that.expiresAt,_that.resendsLeft,_that.resendAvailableAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( RecoveryChannel channel,  String destination,  DateTime? expiresAt,  int? resendsLeft,  DateTime? resendAvailableAt)?  $default,) {final _that = this;
switch (_that) {
case _CodeDelivery() when $default != null:
return $default(_that.channel,_that.destination,_that.expiresAt,_that.resendsLeft,_that.resendAvailableAt);case _:
  return null;

}
}

}

/// @nodoc


class _CodeDelivery implements CodeDelivery {
  const _CodeDelivery({required this.channel, required this.destination, this.expiresAt, this.resendsLeft, this.resendAvailableAt});
  

/// Por donde salio.
@override final  RecoveryChannel channel;
/// A donde salio, enmascarado por el servidor.
@override final  String destination;
/// Cuando vence, si el servidor lo informo.
@override final  DateTime? expiresAt;
/// Reenvios que quedan en la sesion (1 envio + 3 reenvios), o `null` si
/// el servidor no lo informo.
@override final  int? resendsLeft;
/// Desde cuando se puede pedir otro.
@override final  DateTime? resendAvailableAt;

/// Create a copy of CodeDelivery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CodeDeliveryCopyWith<_CodeDelivery> get copyWith => __$CodeDeliveryCopyWithImpl<_CodeDelivery>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CodeDelivery&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.resendsLeft, resendsLeft) || other.resendsLeft == resendsLeft)&&(identical(other.resendAvailableAt, resendAvailableAt) || other.resendAvailableAt == resendAvailableAt));
}


@override
int get hashCode => Object.hash(runtimeType,channel,destination,expiresAt,resendsLeft,resendAvailableAt);

@override
String toString() {
  return 'CodeDelivery(channel: $channel, destination: $destination, expiresAt: $expiresAt, resendsLeft: $resendsLeft, resendAvailableAt: $resendAvailableAt)';
}


}

/// @nodoc
abstract mixin class _$CodeDeliveryCopyWith<$Res> implements $CodeDeliveryCopyWith<$Res> {
  factory _$CodeDeliveryCopyWith(_CodeDelivery value, $Res Function(_CodeDelivery) _then) = __$CodeDeliveryCopyWithImpl;
@override @useResult
$Res call({
 RecoveryChannel channel, String destination, DateTime? expiresAt, int? resendsLeft, DateTime? resendAvailableAt
});




}
/// @nodoc
class __$CodeDeliveryCopyWithImpl<$Res>
    implements _$CodeDeliveryCopyWith<$Res> {
  __$CodeDeliveryCopyWithImpl(this._self, this._then);

  final _CodeDelivery _self;
  final $Res Function(_CodeDelivery) _then;

/// Create a copy of CodeDelivery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? channel = null,Object? destination = null,Object? expiresAt = freezed,Object? resendsLeft = freezed,Object? resendAvailableAt = freezed,}) {
  return _then(_CodeDelivery(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as RecoveryChannel,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,resendsLeft: freezed == resendsLeft ? _self.resendsLeft : resendsLeft // ignore: cast_nullable_to_non_nullable
as int?,resendAvailableAt: freezed == resendAvailableAt ? _self.resendAvailableAt : resendAvailableAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
