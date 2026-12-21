// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'rif_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RifUpdate {

/// Domicilio nuevo.
 FiscalAddress? get address;/// Escritura del domicilio.
 WriteOutcome get addressOutcome;/// `true` mientras se escribe.
 bool get isSubmitting;
/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RifUpdateCopyWith<RifUpdate> get copyWith => _$RifUpdateCopyWithImpl<RifUpdate>(this as RifUpdate, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RifUpdate&&(identical(other.address, address) || other.address == address)&&(identical(other.addressOutcome, addressOutcome) || other.addressOutcome == addressOutcome)&&(identical(other.isSubmitting, isSubmitting) || other.isSubmitting == isSubmitting));
}


@override
int get hashCode => Object.hash(runtimeType,address,addressOutcome,isSubmitting);

@override
String toString() {
  return 'RifUpdate(address: $address, addressOutcome: $addressOutcome, isSubmitting: $isSubmitting)';
}


}

/// @nodoc
abstract mixin class $RifUpdateCopyWith<$Res>  {
  factory $RifUpdateCopyWith(RifUpdate value, $Res Function(RifUpdate) _then) = _$RifUpdateCopyWithImpl;
@useResult
$Res call({
 FiscalAddress? address, WriteOutcome addressOutcome, bool isSubmitting
});


$FiscalAddressCopyWith<$Res>? get address;

}
/// @nodoc
class _$RifUpdateCopyWithImpl<$Res>
    implements $RifUpdateCopyWith<$Res> {
  _$RifUpdateCopyWithImpl(this._self, this._then);

  final RifUpdate _self;
  final $Res Function(RifUpdate) _then;

/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? address = freezed,Object? addressOutcome = null,Object? isSubmitting = null,}) {
  return _then(_self.copyWith(
address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress?,addressOutcome: null == addressOutcome ? _self.addressOutcome : addressOutcome // ignore: cast_nullable_to_non_nullable
as WriteOutcome,isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res>? get address {
    if (_self.address == null) {
    return null;
  }

  return $FiscalAddressCopyWith<$Res>(_self.address!, (value) {
    return _then(_self.copyWith(address: value));
  });
}
}


/// Adds pattern-matching-related methods to [RifUpdate].
extension RifUpdatePatterns on RifUpdate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RifUpdate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RifUpdate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RifUpdate value)  $default,){
final _that = this;
switch (_that) {
case _RifUpdate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RifUpdate value)?  $default,){
final _that = this;
switch (_that) {
case _RifUpdate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( FiscalAddress? address,  WriteOutcome addressOutcome,  bool isSubmitting)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RifUpdate() when $default != null:
return $default(_that.address,_that.addressOutcome,_that.isSubmitting);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( FiscalAddress? address,  WriteOutcome addressOutcome,  bool isSubmitting)  $default,) {final _that = this;
switch (_that) {
case _RifUpdate():
return $default(_that.address,_that.addressOutcome,_that.isSubmitting);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( FiscalAddress? address,  WriteOutcome addressOutcome,  bool isSubmitting)?  $default,) {final _that = this;
switch (_that) {
case _RifUpdate() when $default != null:
return $default(_that.address,_that.addressOutcome,_that.isSubmitting);case _:
  return null;

}
}

}

/// @nodoc


class _RifUpdate extends RifUpdate {
  const _RifUpdate({this.address, this.addressOutcome = const WritePending(), this.isSubmitting = false}): super._();
  

/// Domicilio nuevo.
@override final  FiscalAddress? address;
/// Escritura del domicilio.
@override@JsonKey() final  WriteOutcome addressOutcome;
/// `true` mientras se escribe.
@override@JsonKey() final  bool isSubmitting;

/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RifUpdateCopyWith<_RifUpdate> get copyWith => __$RifUpdateCopyWithImpl<_RifUpdate>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RifUpdate&&(identical(other.address, address) || other.address == address)&&(identical(other.addressOutcome, addressOutcome) || other.addressOutcome == addressOutcome)&&(identical(other.isSubmitting, isSubmitting) || other.isSubmitting == isSubmitting));
}


@override
int get hashCode => Object.hash(runtimeType,address,addressOutcome,isSubmitting);

@override
String toString() {
  return 'RifUpdate(address: $address, addressOutcome: $addressOutcome, isSubmitting: $isSubmitting)';
}


}

/// @nodoc
abstract mixin class _$RifUpdateCopyWith<$Res> implements $RifUpdateCopyWith<$Res> {
  factory _$RifUpdateCopyWith(_RifUpdate value, $Res Function(_RifUpdate) _then) = __$RifUpdateCopyWithImpl;
@override @useResult
$Res call({
 FiscalAddress? address, WriteOutcome addressOutcome, bool isSubmitting
});


@override $FiscalAddressCopyWith<$Res>? get address;

}
/// @nodoc
class __$RifUpdateCopyWithImpl<$Res>
    implements _$RifUpdateCopyWith<$Res> {
  __$RifUpdateCopyWithImpl(this._self, this._then);

  final _RifUpdate _self;
  final $Res Function(_RifUpdate) _then;

/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? address = freezed,Object? addressOutcome = null,Object? isSubmitting = null,}) {
  return _then(_RifUpdate(
address: freezed == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress?,addressOutcome: null == addressOutcome ? _self.addressOutcome : addressOutcome // ignore: cast_nullable_to_non_nullable
as WriteOutcome,isSubmitting: null == isSubmitting ? _self.isSubmitting : isSubmitting // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of RifUpdate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res>? get address {
    if (_self.address == null) {
    return null;
  }

  return $FiscalAddressCopyWith<$Res>(_self.address!, (value) {
    return _then(_self.copyWith(address: value));
  });
}
}

// dart format on
