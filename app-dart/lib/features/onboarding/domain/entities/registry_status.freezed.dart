// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'registry_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RegistryStatus {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistryStatus);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'RegistryStatus()';
}


}

/// @nodoc
class $RegistryStatusCopyWith<$Res>  {
$RegistryStatusCopyWith(RegistryStatus _, $Res Function(RegistryStatus) __);
}


/// Adds pattern-matching-related methods to [RegistryStatus].
extension RegistryStatusPatterns on RegistryStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( RegisteredTaxpayer value)?  registered,TResult Function( PreregisteredTaxpayer value)?  preregistered,TResult Function( UnregisteredTaxpayer value)?  notFound,required TResult orElse(),}){
final _that = this;
switch (_that) {
case RegisteredTaxpayer() when registered != null:
return registered(_that);case PreregisteredTaxpayer() when preregistered != null:
return preregistered(_that);case UnregisteredTaxpayer() when notFound != null:
return notFound(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( RegisteredTaxpayer value)  registered,required TResult Function( PreregisteredTaxpayer value)  preregistered,required TResult Function( UnregisteredTaxpayer value)  notFound,}){
final _that = this;
switch (_that) {
case RegisteredTaxpayer():
return registered(_that);case PreregisteredTaxpayer():
return preregistered(_that);case UnregisteredTaxpayer():
return notFound(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( RegisteredTaxpayer value)?  registered,TResult? Function( PreregisteredTaxpayer value)?  preregistered,TResult? Function( UnregisteredTaxpayer value)?  notFound,}){
final _that = this;
switch (_that) {
case RegisteredTaxpayer() when registered != null:
return registered(_that);case PreregisteredTaxpayer() when preregistered != null:
return preregistered(_that);case UnregisteredTaxpayer() when notFound != null:
return notFound(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int taxpayerId)?  registered,TResult Function( int fileId,  String? situation)?  preregistered,TResult Function()?  notFound,required TResult orElse(),}) {final _that = this;
switch (_that) {
case RegisteredTaxpayer() when registered != null:
return registered(_that.taxpayerId);case PreregisteredTaxpayer() when preregistered != null:
return preregistered(_that.fileId,_that.situation);case UnregisteredTaxpayer() when notFound != null:
return notFound();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int taxpayerId)  registered,required TResult Function( int fileId,  String? situation)  preregistered,required TResult Function()  notFound,}) {final _that = this;
switch (_that) {
case RegisteredTaxpayer():
return registered(_that.taxpayerId);case PreregisteredTaxpayer():
return preregistered(_that.fileId,_that.situation);case UnregisteredTaxpayer():
return notFound();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int taxpayerId)?  registered,TResult? Function( int fileId,  String? situation)?  preregistered,TResult? Function()?  notFound,}) {final _that = this;
switch (_that) {
case RegisteredTaxpayer() when registered != null:
return registered(_that.taxpayerId);case PreregisteredTaxpayer() when preregistered != null:
return preregistered(_that.fileId,_that.situation);case UnregisteredTaxpayer() when notFound != null:
return notFound();case _:
  return null;

}
}

}

/// @nodoc


class RegisteredTaxpayer implements RegistryStatus {
  const RegisteredTaxpayer({required this.taxpayerId});
  

 final  int taxpayerId;

/// Create a copy of RegistryStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegisteredTaxpayerCopyWith<RegisteredTaxpayer> get copyWith => _$RegisteredTaxpayerCopyWithImpl<RegisteredTaxpayer>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegisteredTaxpayer&&(identical(other.taxpayerId, taxpayerId) || other.taxpayerId == taxpayerId));
}


@override
int get hashCode => Object.hash(runtimeType,taxpayerId);

@override
String toString() {
  return 'RegistryStatus.registered(taxpayerId: $taxpayerId)';
}


}

/// @nodoc
abstract mixin class $RegisteredTaxpayerCopyWith<$Res> implements $RegistryStatusCopyWith<$Res> {
  factory $RegisteredTaxpayerCopyWith(RegisteredTaxpayer value, $Res Function(RegisteredTaxpayer) _then) = _$RegisteredTaxpayerCopyWithImpl;
@useResult
$Res call({
 int taxpayerId
});




}
/// @nodoc
class _$RegisteredTaxpayerCopyWithImpl<$Res>
    implements $RegisteredTaxpayerCopyWith<$Res> {
  _$RegisteredTaxpayerCopyWithImpl(this._self, this._then);

  final RegisteredTaxpayer _self;
  final $Res Function(RegisteredTaxpayer) _then;

/// Create a copy of RegistryStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? taxpayerId = null,}) {
  return _then(RegisteredTaxpayer(
taxpayerId: null == taxpayerId ? _self.taxpayerId : taxpayerId // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class PreregisteredTaxpayer implements RegistryStatus {
  const PreregisteredTaxpayer({required this.fileId, this.situation});
  

 final  int fileId;
 final  String? situation;

/// Create a copy of RegistryStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PreregisteredTaxpayerCopyWith<PreregisteredTaxpayer> get copyWith => _$PreregisteredTaxpayerCopyWithImpl<PreregisteredTaxpayer>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PreregisteredTaxpayer&&(identical(other.fileId, fileId) || other.fileId == fileId)&&(identical(other.situation, situation) || other.situation == situation));
}


@override
int get hashCode => Object.hash(runtimeType,fileId,situation);

@override
String toString() {
  return 'RegistryStatus.preregistered(fileId: $fileId, situation: $situation)';
}


}

/// @nodoc
abstract mixin class $PreregisteredTaxpayerCopyWith<$Res> implements $RegistryStatusCopyWith<$Res> {
  factory $PreregisteredTaxpayerCopyWith(PreregisteredTaxpayer value, $Res Function(PreregisteredTaxpayer) _then) = _$PreregisteredTaxpayerCopyWithImpl;
@useResult
$Res call({
 int fileId, String? situation
});




}
/// @nodoc
class _$PreregisteredTaxpayerCopyWithImpl<$Res>
    implements $PreregisteredTaxpayerCopyWith<$Res> {
  _$PreregisteredTaxpayerCopyWithImpl(this._self, this._then);

  final PreregisteredTaxpayer _self;
  final $Res Function(PreregisteredTaxpayer) _then;

/// Create a copy of RegistryStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? fileId = null,Object? situation = freezed,}) {
  return _then(PreregisteredTaxpayer(
fileId: null == fileId ? _self.fileId : fileId // ignore: cast_nullable_to_non_nullable
as int,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class UnregisteredTaxpayer implements RegistryStatus {
  const UnregisteredTaxpayer();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UnregisteredTaxpayer);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'RegistryStatus.notFound()';
}


}




// dart format on
