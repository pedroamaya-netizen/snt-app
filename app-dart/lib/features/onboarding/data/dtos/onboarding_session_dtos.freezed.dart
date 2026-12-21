// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'onboarding_session_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$IdentificationRequestDto {

/// `CI` para cedula (`V`/`E`), `P` para pasaporte.
 String get identificationCode;/// Letra + guion + documento: `V-17855550`, **no** la cedula pelada.
 String get identificationSerial;
/// Create a copy of IdentificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdentificationRequestDtoCopyWith<IdentificationRequestDto> get copyWith => _$IdentificationRequestDtoCopyWithImpl<IdentificationRequestDto>(this as IdentificationRequestDto, _$identity);

  /// Serializes this IdentificationRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdentificationRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'IdentificationRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class $IdentificationRequestDtoCopyWith<$Res>  {
  factory $IdentificationRequestDtoCopyWith(IdentificationRequestDto value, $Res Function(IdentificationRequestDto) _then) = _$IdentificationRequestDtoCopyWithImpl;
@useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class _$IdentificationRequestDtoCopyWithImpl<$Res>
    implements $IdentificationRequestDtoCopyWith<$Res> {
  _$IdentificationRequestDtoCopyWithImpl(this._self, this._then);

  final IdentificationRequestDto _self;
  final $Res Function(IdentificationRequestDto) _then;

/// Create a copy of IdentificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_self.copyWith(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [IdentificationRequestDto].
extension IdentificationRequestDtoPatterns on IdentificationRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdentificationRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdentificationRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdentificationRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _IdentificationRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdentificationRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _IdentificationRequestDto() when $default != null:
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
case _IdentificationRequestDto() when $default != null:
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
case _IdentificationRequestDto():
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
case _IdentificationRequestDto() when $default != null:
return $default(_that.identificationCode,_that.identificationSerial);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IdentificationRequestDto implements IdentificationRequestDto {
  const _IdentificationRequestDto({required this.identificationCode, required this.identificationSerial});
  factory _IdentificationRequestDto.fromJson(Map<String, dynamic> json) => _$IdentificationRequestDtoFromJson(json);

/// `CI` para cedula (`V`/`E`), `P` para pasaporte.
@override final  String identificationCode;
/// Letra + guion + documento: `V-17855550`, **no** la cedula pelada.
@override final  String identificationSerial;

/// Create a copy of IdentificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdentificationRequestDtoCopyWith<_IdentificationRequestDto> get copyWith => __$IdentificationRequestDtoCopyWithImpl<_IdentificationRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IdentificationRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdentificationRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'IdentificationRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class _$IdentificationRequestDtoCopyWith<$Res> implements $IdentificationRequestDtoCopyWith<$Res> {
  factory _$IdentificationRequestDtoCopyWith(_IdentificationRequestDto value, $Res Function(_IdentificationRequestDto) _then) = __$IdentificationRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class __$IdentificationRequestDtoCopyWithImpl<$Res>
    implements _$IdentificationRequestDtoCopyWith<$Res> {
  __$IdentificationRequestDtoCopyWithImpl(this._self, this._then);

  final _IdentificationRequestDto _self;
  final $Res Function(_IdentificationRequestDto) _then;

/// Create a copy of IdentificationRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_IdentificationRequestDto(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$IdentifiedTaxpayerDto {

 String? get givenName; String? get surname; String? get rif;
/// Create a copy of IdentifiedTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdentifiedTaxpayerDtoCopyWith<IdentifiedTaxpayerDto> get copyWith => _$IdentifiedTaxpayerDtoCopyWithImpl<IdentifiedTaxpayerDto>(this as IdentifiedTaxpayerDto, _$identity);

  /// Serializes this IdentifiedTaxpayerDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdentifiedTaxpayerDto&&(identical(other.givenName, givenName) || other.givenName == givenName)&&(identical(other.surname, surname) || other.surname == surname)&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,givenName,surname,rif);

@override
String toString() {
  return 'IdentifiedTaxpayerDto(givenName: $givenName, surname: $surname, rif: $rif)';
}


}

/// @nodoc
abstract mixin class $IdentifiedTaxpayerDtoCopyWith<$Res>  {
  factory $IdentifiedTaxpayerDtoCopyWith(IdentifiedTaxpayerDto value, $Res Function(IdentifiedTaxpayerDto) _then) = _$IdentifiedTaxpayerDtoCopyWithImpl;
@useResult
$Res call({
 String? givenName, String? surname, String? rif
});




}
/// @nodoc
class _$IdentifiedTaxpayerDtoCopyWithImpl<$Res>
    implements $IdentifiedTaxpayerDtoCopyWith<$Res> {
  _$IdentifiedTaxpayerDtoCopyWithImpl(this._self, this._then);

  final IdentifiedTaxpayerDto _self;
  final $Res Function(IdentifiedTaxpayerDto) _then;

/// Create a copy of IdentifiedTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? givenName = freezed,Object? surname = freezed,Object? rif = freezed,}) {
  return _then(_self.copyWith(
givenName: freezed == givenName ? _self.givenName : givenName // ignore: cast_nullable_to_non_nullable
as String?,surname: freezed == surname ? _self.surname : surname // ignore: cast_nullable_to_non_nullable
as String?,rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [IdentifiedTaxpayerDto].
extension IdentifiedTaxpayerDtoPatterns on IdentifiedTaxpayerDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdentifiedTaxpayerDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdentifiedTaxpayerDto value)  $default,){
final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdentifiedTaxpayerDto value)?  $default,){
final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? givenName,  String? surname,  String? rif)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto() when $default != null:
return $default(_that.givenName,_that.surname,_that.rif);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? givenName,  String? surname,  String? rif)  $default,) {final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto():
return $default(_that.givenName,_that.surname,_that.rif);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? givenName,  String? surname,  String? rif)?  $default,) {final _that = this;
switch (_that) {
case _IdentifiedTaxpayerDto() when $default != null:
return $default(_that.givenName,_that.surname,_that.rif);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IdentifiedTaxpayerDto implements IdentifiedTaxpayerDto {
  const _IdentifiedTaxpayerDto({this.givenName, this.surname, this.rif});
  factory _IdentifiedTaxpayerDto.fromJson(Map<String, dynamic> json) => _$IdentifiedTaxpayerDtoFromJson(json);

@override final  String? givenName;
@override final  String? surname;
@override final  String? rif;

/// Create a copy of IdentifiedTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdentifiedTaxpayerDtoCopyWith<_IdentifiedTaxpayerDto> get copyWith => __$IdentifiedTaxpayerDtoCopyWithImpl<_IdentifiedTaxpayerDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IdentifiedTaxpayerDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdentifiedTaxpayerDto&&(identical(other.givenName, givenName) || other.givenName == givenName)&&(identical(other.surname, surname) || other.surname == surname)&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,givenName,surname,rif);

@override
String toString() {
  return 'IdentifiedTaxpayerDto(givenName: $givenName, surname: $surname, rif: $rif)';
}


}

/// @nodoc
abstract mixin class _$IdentifiedTaxpayerDtoCopyWith<$Res> implements $IdentifiedTaxpayerDtoCopyWith<$Res> {
  factory _$IdentifiedTaxpayerDtoCopyWith(_IdentifiedTaxpayerDto value, $Res Function(_IdentifiedTaxpayerDto) _then) = __$IdentifiedTaxpayerDtoCopyWithImpl;
@override @useResult
$Res call({
 String? givenName, String? surname, String? rif
});




}
/// @nodoc
class __$IdentifiedTaxpayerDtoCopyWithImpl<$Res>
    implements _$IdentifiedTaxpayerDtoCopyWith<$Res> {
  __$IdentifiedTaxpayerDtoCopyWithImpl(this._self, this._then);

  final _IdentifiedTaxpayerDto _self;
  final $Res Function(_IdentifiedTaxpayerDto) _then;

/// Create a copy of IdentifiedTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? givenName = freezed,Object? surname = freezed,Object? rif = freezed,}) {
  return _then(_IdentifiedTaxpayerDto(
givenName: freezed == givenName ? _self.givenName : givenName // ignore: cast_nullable_to_non_nullable
as String?,surname: freezed == surname ? _self.surname : surname // ignore: cast_nullable_to_non_nullable
as String?,rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$IdentificationResponseDto {

/// Si la cedula existe como contribuyente en el padron.
 bool get registered;/// Si paso la verificacion facial del onboarding.
 bool get verified;/// Nombre y RIF. Solo viaja con `registered` y `verified` en `true`:
/// nulo **no** significa que no este en el padron.
 IdentifiedTaxpayerDto? get taxpayer;
/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdentificationResponseDtoCopyWith<IdentificationResponseDto> get copyWith => _$IdentificationResponseDtoCopyWithImpl<IdentificationResponseDto>(this as IdentificationResponseDto, _$identity);

  /// Serializes this IdentificationResponseDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdentificationResponseDto&&(identical(other.registered, registered) || other.registered == registered)&&(identical(other.verified, verified) || other.verified == verified)&&(identical(other.taxpayer, taxpayer) || other.taxpayer == taxpayer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registered,verified,taxpayer);

@override
String toString() {
  return 'IdentificationResponseDto(registered: $registered, verified: $verified, taxpayer: $taxpayer)';
}


}

/// @nodoc
abstract mixin class $IdentificationResponseDtoCopyWith<$Res>  {
  factory $IdentificationResponseDtoCopyWith(IdentificationResponseDto value, $Res Function(IdentificationResponseDto) _then) = _$IdentificationResponseDtoCopyWithImpl;
@useResult
$Res call({
 bool registered, bool verified, IdentifiedTaxpayerDto? taxpayer
});


$IdentifiedTaxpayerDtoCopyWith<$Res>? get taxpayer;

}
/// @nodoc
class _$IdentificationResponseDtoCopyWithImpl<$Res>
    implements $IdentificationResponseDtoCopyWith<$Res> {
  _$IdentificationResponseDtoCopyWithImpl(this._self, this._then);

  final IdentificationResponseDto _self;
  final $Res Function(IdentificationResponseDto) _then;

/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? registered = null,Object? verified = null,Object? taxpayer = freezed,}) {
  return _then(_self.copyWith(
registered: null == registered ? _self.registered : registered // ignore: cast_nullable_to_non_nullable
as bool,verified: null == verified ? _self.verified : verified // ignore: cast_nullable_to_non_nullable
as bool,taxpayer: freezed == taxpayer ? _self.taxpayer : taxpayer // ignore: cast_nullable_to_non_nullable
as IdentifiedTaxpayerDto?,
  ));
}
/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IdentifiedTaxpayerDtoCopyWith<$Res>? get taxpayer {
    if (_self.taxpayer == null) {
    return null;
  }

  return $IdentifiedTaxpayerDtoCopyWith<$Res>(_self.taxpayer!, (value) {
    return _then(_self.copyWith(taxpayer: value));
  });
}
}


/// Adds pattern-matching-related methods to [IdentificationResponseDto].
extension IdentificationResponseDtoPatterns on IdentificationResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdentificationResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdentificationResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdentificationResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _IdentificationResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdentificationResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _IdentificationResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool registered,  bool verified,  IdentifiedTaxpayerDto? taxpayer)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IdentificationResponseDto() when $default != null:
return $default(_that.registered,_that.verified,_that.taxpayer);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool registered,  bool verified,  IdentifiedTaxpayerDto? taxpayer)  $default,) {final _that = this;
switch (_that) {
case _IdentificationResponseDto():
return $default(_that.registered,_that.verified,_that.taxpayer);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool registered,  bool verified,  IdentifiedTaxpayerDto? taxpayer)?  $default,) {final _that = this;
switch (_that) {
case _IdentificationResponseDto() when $default != null:
return $default(_that.registered,_that.verified,_that.taxpayer);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IdentificationResponseDto implements IdentificationResponseDto {
  const _IdentificationResponseDto({this.registered = false, this.verified = false, this.taxpayer});
  factory _IdentificationResponseDto.fromJson(Map<String, dynamic> json) => _$IdentificationResponseDtoFromJson(json);

/// Si la cedula existe como contribuyente en el padron.
@override@JsonKey() final  bool registered;
/// Si paso la verificacion facial del onboarding.
@override@JsonKey() final  bool verified;
/// Nombre y RIF. Solo viaja con `registered` y `verified` en `true`:
/// nulo **no** significa que no este en el padron.
@override final  IdentifiedTaxpayerDto? taxpayer;

/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdentificationResponseDtoCopyWith<_IdentificationResponseDto> get copyWith => __$IdentificationResponseDtoCopyWithImpl<_IdentificationResponseDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IdentificationResponseDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdentificationResponseDto&&(identical(other.registered, registered) || other.registered == registered)&&(identical(other.verified, verified) || other.verified == verified)&&(identical(other.taxpayer, taxpayer) || other.taxpayer == taxpayer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registered,verified,taxpayer);

@override
String toString() {
  return 'IdentificationResponseDto(registered: $registered, verified: $verified, taxpayer: $taxpayer)';
}


}

/// @nodoc
abstract mixin class _$IdentificationResponseDtoCopyWith<$Res> implements $IdentificationResponseDtoCopyWith<$Res> {
  factory _$IdentificationResponseDtoCopyWith(_IdentificationResponseDto value, $Res Function(_IdentificationResponseDto) _then) = __$IdentificationResponseDtoCopyWithImpl;
@override @useResult
$Res call({
 bool registered, bool verified, IdentifiedTaxpayerDto? taxpayer
});


@override $IdentifiedTaxpayerDtoCopyWith<$Res>? get taxpayer;

}
/// @nodoc
class __$IdentificationResponseDtoCopyWithImpl<$Res>
    implements _$IdentificationResponseDtoCopyWith<$Res> {
  __$IdentificationResponseDtoCopyWithImpl(this._self, this._then);

  final _IdentificationResponseDto _self;
  final $Res Function(_IdentificationResponseDto) _then;

/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? registered = null,Object? verified = null,Object? taxpayer = freezed,}) {
  return _then(_IdentificationResponseDto(
registered: null == registered ? _self.registered : registered // ignore: cast_nullable_to_non_nullable
as bool,verified: null == verified ? _self.verified : verified // ignore: cast_nullable_to_non_nullable
as bool,taxpayer: freezed == taxpayer ? _self.taxpayer : taxpayer // ignore: cast_nullable_to_non_nullable
as IdentifiedTaxpayerDto?,
  ));
}

/// Create a copy of IdentificationResponseDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IdentifiedTaxpayerDtoCopyWith<$Res>? get taxpayer {
    if (_self.taxpayer == null) {
    return null;
  }

  return $IdentifiedTaxpayerDtoCopyWith<$Res>(_self.taxpayer!, (value) {
    return _then(_self.copyWith(taxpayer: value));
  });
}
}


/// @nodoc
mixin _$ContactStatusDto {

/// "Se le mando un codigo", no "esta confirmado".
 bool get confirmed;/// Contacto enmascarado, o `null` si todavia no hay.
 String? get masked;/// Contacto completo, o `null` si todavia no hay.
 String? get value;
/// Create a copy of ContactStatusDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContactStatusDtoCopyWith<ContactStatusDto> get copyWith => _$ContactStatusDtoCopyWithImpl<ContactStatusDto>(this as ContactStatusDto, _$identity);

  /// Serializes this ContactStatusDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContactStatusDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.masked, masked) || other.masked == masked)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,masked,value);

@override
String toString() {
  return 'ContactStatusDto(confirmed: $confirmed, masked: $masked, value: $value)';
}


}

/// @nodoc
abstract mixin class $ContactStatusDtoCopyWith<$Res>  {
  factory $ContactStatusDtoCopyWith(ContactStatusDto value, $Res Function(ContactStatusDto) _then) = _$ContactStatusDtoCopyWithImpl;
@useResult
$Res call({
 bool confirmed, String? masked, String? value
});




}
/// @nodoc
class _$ContactStatusDtoCopyWithImpl<$Res>
    implements $ContactStatusDtoCopyWith<$Res> {
  _$ContactStatusDtoCopyWithImpl(this._self, this._then);

  final ContactStatusDto _self;
  final $Res Function(ContactStatusDto) _then;

/// Create a copy of ContactStatusDto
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


/// Adds pattern-matching-related methods to [ContactStatusDto].
extension ContactStatusDtoPatterns on ContactStatusDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContactStatusDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContactStatusDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContactStatusDto value)  $default,){
final _that = this;
switch (_that) {
case _ContactStatusDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContactStatusDto value)?  $default,){
final _that = this;
switch (_that) {
case _ContactStatusDto() when $default != null:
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
case _ContactStatusDto() when $default != null:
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
case _ContactStatusDto():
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
case _ContactStatusDto() when $default != null:
return $default(_that.confirmed,_that.masked,_that.value);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ContactStatusDto implements ContactStatusDto {
  const _ContactStatusDto({this.confirmed = false, this.masked, this.value});
  factory _ContactStatusDto.fromJson(Map<String, dynamic> json) => _$ContactStatusDtoFromJson(json);

/// "Se le mando un codigo", no "esta confirmado".
@override@JsonKey() final  bool confirmed;
/// Contacto enmascarado, o `null` si todavia no hay.
@override final  String? masked;
/// Contacto completo, o `null` si todavia no hay.
@override final  String? value;

/// Create a copy of ContactStatusDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContactStatusDtoCopyWith<_ContactStatusDto> get copyWith => __$ContactStatusDtoCopyWithImpl<_ContactStatusDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ContactStatusDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContactStatusDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.masked, masked) || other.masked == masked)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,masked,value);

@override
String toString() {
  return 'ContactStatusDto(confirmed: $confirmed, masked: $masked, value: $value)';
}


}

/// @nodoc
abstract mixin class _$ContactStatusDtoCopyWith<$Res> implements $ContactStatusDtoCopyWith<$Res> {
  factory _$ContactStatusDtoCopyWith(_ContactStatusDto value, $Res Function(_ContactStatusDto) _then) = __$ContactStatusDtoCopyWithImpl;
@override @useResult
$Res call({
 bool confirmed, String? masked, String? value
});




}
/// @nodoc
class __$ContactStatusDtoCopyWithImpl<$Res>
    implements _$ContactStatusDtoCopyWith<$Res> {
  __$ContactStatusDtoCopyWithImpl(this._self, this._then);

  final _ContactStatusDto _self;
  final $Res Function(_ContactStatusDto) _then;

/// Create a copy of ContactStatusDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmed = null,Object? masked = freezed,Object? value = freezed,}) {
  return _then(_ContactStatusDto(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,masked: freezed == masked ? _self.masked : masked // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OnboardingSessionDto {

/// Token de la sesion. `null` en el `GET`: quien pregunta ya lo tiene.
 String? get sessionToken;/// ISO-8601 en UTC.
 String? get expiresAt;/// Estado del correo.
 ContactStatusDto? get email;/// Estado del telefono.
 ContactStatusDto? get phone;/// `CONFIRM_EMAIL`, `CONFIRM_PHONE` o `READY_TO_REGISTER`.
 String? get nextStep;
/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OnboardingSessionDtoCopyWith<OnboardingSessionDto> get copyWith => _$OnboardingSessionDtoCopyWithImpl<OnboardingSessionDto>(this as OnboardingSessionDto, _$identity);

  /// Serializes this OnboardingSessionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OnboardingSessionDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.nextStep, nextStep) || other.nextStep == nextStep));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,expiresAt,email,phone,nextStep);

@override
String toString() {
  return 'OnboardingSessionDto(sessionToken: $sessionToken, expiresAt: $expiresAt, email: $email, phone: $phone, nextStep: $nextStep)';
}


}

/// @nodoc
abstract mixin class $OnboardingSessionDtoCopyWith<$Res>  {
  factory $OnboardingSessionDtoCopyWith(OnboardingSessionDto value, $Res Function(OnboardingSessionDto) _then) = _$OnboardingSessionDtoCopyWithImpl;
@useResult
$Res call({
 String? sessionToken, String? expiresAt, ContactStatusDto? email, ContactStatusDto? phone, String? nextStep
});


$ContactStatusDtoCopyWith<$Res>? get email;$ContactStatusDtoCopyWith<$Res>? get phone;

}
/// @nodoc
class _$OnboardingSessionDtoCopyWithImpl<$Res>
    implements $OnboardingSessionDtoCopyWith<$Res> {
  _$OnboardingSessionDtoCopyWithImpl(this._self, this._then);

  final OnboardingSessionDto _self;
  final $Res Function(OnboardingSessionDto) _then;

/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionToken = freezed,Object? expiresAt = freezed,Object? email = freezed,Object? phone = freezed,Object? nextStep = freezed,}) {
  return _then(_self.copyWith(
sessionToken: freezed == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as ContactStatusDto?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as ContactStatusDto?,nextStep: freezed == nextStep ? _self.nextStep : nextStep // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactStatusDtoCopyWith<$Res>? get email {
    if (_self.email == null) {
    return null;
  }

  return $ContactStatusDtoCopyWith<$Res>(_self.email!, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactStatusDtoCopyWith<$Res>? get phone {
    if (_self.phone == null) {
    return null;
  }

  return $ContactStatusDtoCopyWith<$Res>(_self.phone!, (value) {
    return _then(_self.copyWith(phone: value));
  });
}
}


/// Adds pattern-matching-related methods to [OnboardingSessionDto].
extension OnboardingSessionDtoPatterns on OnboardingSessionDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OnboardingSessionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OnboardingSessionDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OnboardingSessionDto value)  $default,){
final _that = this;
switch (_that) {
case _OnboardingSessionDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OnboardingSessionDto value)?  $default,){
final _that = this;
switch (_that) {
case _OnboardingSessionDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? sessionToken,  String? expiresAt,  ContactStatusDto? email,  ContactStatusDto? phone,  String? nextStep)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OnboardingSessionDto() when $default != null:
return $default(_that.sessionToken,_that.expiresAt,_that.email,_that.phone,_that.nextStep);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? sessionToken,  String? expiresAt,  ContactStatusDto? email,  ContactStatusDto? phone,  String? nextStep)  $default,) {final _that = this;
switch (_that) {
case _OnboardingSessionDto():
return $default(_that.sessionToken,_that.expiresAt,_that.email,_that.phone,_that.nextStep);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? sessionToken,  String? expiresAt,  ContactStatusDto? email,  ContactStatusDto? phone,  String? nextStep)?  $default,) {final _that = this;
switch (_that) {
case _OnboardingSessionDto() when $default != null:
return $default(_that.sessionToken,_that.expiresAt,_that.email,_that.phone,_that.nextStep);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OnboardingSessionDto implements OnboardingSessionDto {
  const _OnboardingSessionDto({this.sessionToken, this.expiresAt, this.email, this.phone, this.nextStep});
  factory _OnboardingSessionDto.fromJson(Map<String, dynamic> json) => _$OnboardingSessionDtoFromJson(json);

/// Token de la sesion. `null` en el `GET`: quien pregunta ya lo tiene.
@override final  String? sessionToken;
/// ISO-8601 en UTC.
@override final  String? expiresAt;
/// Estado del correo.
@override final  ContactStatusDto? email;
/// Estado del telefono.
@override final  ContactStatusDto? phone;
/// `CONFIRM_EMAIL`, `CONFIRM_PHONE` o `READY_TO_REGISTER`.
@override final  String? nextStep;

/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OnboardingSessionDtoCopyWith<_OnboardingSessionDto> get copyWith => __$OnboardingSessionDtoCopyWithImpl<_OnboardingSessionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OnboardingSessionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OnboardingSessionDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.nextStep, nextStep) || other.nextStep == nextStep));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,expiresAt,email,phone,nextStep);

@override
String toString() {
  return 'OnboardingSessionDto(sessionToken: $sessionToken, expiresAt: $expiresAt, email: $email, phone: $phone, nextStep: $nextStep)';
}


}

/// @nodoc
abstract mixin class _$OnboardingSessionDtoCopyWith<$Res> implements $OnboardingSessionDtoCopyWith<$Res> {
  factory _$OnboardingSessionDtoCopyWith(_OnboardingSessionDto value, $Res Function(_OnboardingSessionDto) _then) = __$OnboardingSessionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? sessionToken, String? expiresAt, ContactStatusDto? email, ContactStatusDto? phone, String? nextStep
});


@override $ContactStatusDtoCopyWith<$Res>? get email;@override $ContactStatusDtoCopyWith<$Res>? get phone;

}
/// @nodoc
class __$OnboardingSessionDtoCopyWithImpl<$Res>
    implements _$OnboardingSessionDtoCopyWith<$Res> {
  __$OnboardingSessionDtoCopyWithImpl(this._self, this._then);

  final _OnboardingSessionDto _self;
  final $Res Function(_OnboardingSessionDto) _then;

/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = freezed,Object? expiresAt = freezed,Object? email = freezed,Object? phone = freezed,Object? nextStep = freezed,}) {
  return _then(_OnboardingSessionDto(
sessionToken: freezed == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as ContactStatusDto?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as ContactStatusDto?,nextStep: freezed == nextStep ? _self.nextStep : nextStep // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactStatusDtoCopyWith<$Res>? get email {
    if (_self.email == null) {
    return null;
  }

  return $ContactStatusDtoCopyWith<$Res>(_self.email!, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of OnboardingSessionDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactStatusDtoCopyWith<$Res>? get phone {
    if (_self.phone == null) {
    return null;
  }

  return $ContactStatusDtoCopyWith<$Res>(_self.phone!, (value) {
    return _then(_self.copyWith(phone: value));
  });
}
}


/// @nodoc
mixin _$ContactRequestDto {

/// Token de la sesion de inscripcion.
 String get sessionToken;/// `EMAIL` o `SMS`.
 String get channel;/// Correo o celular propuesto.
 String get destination;
/// Create a copy of ContactRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContactRequestDtoCopyWith<ContactRequestDto> get copyWith => _$ContactRequestDtoCopyWithImpl<ContactRequestDto>(this as ContactRequestDto, _$identity);

  /// Serializes this ContactRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContactRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,channel,destination);

@override
String toString() {
  return 'ContactRequestDto(sessionToken: $sessionToken, channel: $channel, destination: $destination)';
}


}

/// @nodoc
abstract mixin class $ContactRequestDtoCopyWith<$Res>  {
  factory $ContactRequestDtoCopyWith(ContactRequestDto value, $Res Function(ContactRequestDto) _then) = _$ContactRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String channel, String destination
});




}
/// @nodoc
class _$ContactRequestDtoCopyWithImpl<$Res>
    implements $ContactRequestDtoCopyWith<$Res> {
  _$ContactRequestDtoCopyWithImpl(this._self, this._then);

  final ContactRequestDto _self;
  final $Res Function(ContactRequestDto) _then;

/// Create a copy of ContactRequestDto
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


/// Adds pattern-matching-related methods to [ContactRequestDto].
extension ContactRequestDtoPatterns on ContactRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContactRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContactRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContactRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ContactRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContactRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ContactRequestDto() when $default != null:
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
case _ContactRequestDto() when $default != null:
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
case _ContactRequestDto():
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
case _ContactRequestDto() when $default != null:
return $default(_that.sessionToken,_that.channel,_that.destination);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ContactRequestDto implements ContactRequestDto {
  const _ContactRequestDto({required this.sessionToken, required this.channel, required this.destination});
  factory _ContactRequestDto.fromJson(Map<String, dynamic> json) => _$ContactRequestDtoFromJson(json);

/// Token de la sesion de inscripcion.
@override final  String sessionToken;
/// `EMAIL` o `SMS`.
@override final  String channel;
/// Correo o celular propuesto.
@override final  String destination;

/// Create a copy of ContactRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContactRequestDtoCopyWith<_ContactRequestDto> get copyWith => __$ContactRequestDtoCopyWithImpl<_ContactRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ContactRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContactRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destination, destination) || other.destination == destination));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,channel,destination);

@override
String toString() {
  return 'ContactRequestDto(sessionToken: $sessionToken, channel: $channel, destination: $destination)';
}


}

/// @nodoc
abstract mixin class _$ContactRequestDtoCopyWith<$Res> implements $ContactRequestDtoCopyWith<$Res> {
  factory _$ContactRequestDtoCopyWith(_ContactRequestDto value, $Res Function(_ContactRequestDto) _then) = __$ContactRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String channel, String destination
});




}
/// @nodoc
class __$ContactRequestDtoCopyWithImpl<$Res>
    implements _$ContactRequestDtoCopyWith<$Res> {
  __$ContactRequestDtoCopyWithImpl(this._self, this._then);

  final _ContactRequestDto _self;
  final $Res Function(_ContactRequestDto) _then;

/// Create a copy of ContactRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? channel = null,Object? destination = null,}) {
  return _then(_ContactRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ContactAvailabilityDto {

/// Si el contacto sirve.
 bool get available;/// `INVALID_FORMAT`, `DISPOSABLE_DOMAIN`, `ALREADY_LINKED` o `null`.
 String? get reason;
/// Create a copy of ContactAvailabilityDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContactAvailabilityDtoCopyWith<ContactAvailabilityDto> get copyWith => _$ContactAvailabilityDtoCopyWithImpl<ContactAvailabilityDto>(this as ContactAvailabilityDto, _$identity);

  /// Serializes this ContactAvailabilityDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContactAvailabilityDto&&(identical(other.available, available) || other.available == available)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,available,reason);

@override
String toString() {
  return 'ContactAvailabilityDto(available: $available, reason: $reason)';
}


}

/// @nodoc
abstract mixin class $ContactAvailabilityDtoCopyWith<$Res>  {
  factory $ContactAvailabilityDtoCopyWith(ContactAvailabilityDto value, $Res Function(ContactAvailabilityDto) _then) = _$ContactAvailabilityDtoCopyWithImpl;
@useResult
$Res call({
 bool available, String? reason
});




}
/// @nodoc
class _$ContactAvailabilityDtoCopyWithImpl<$Res>
    implements $ContactAvailabilityDtoCopyWith<$Res> {
  _$ContactAvailabilityDtoCopyWithImpl(this._self, this._then);

  final ContactAvailabilityDto _self;
  final $Res Function(ContactAvailabilityDto) _then;

/// Create a copy of ContactAvailabilityDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? available = null,Object? reason = freezed,}) {
  return _then(_self.copyWith(
available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ContactAvailabilityDto].
extension ContactAvailabilityDtoPatterns on ContactAvailabilityDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContactAvailabilityDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContactAvailabilityDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContactAvailabilityDto value)  $default,){
final _that = this;
switch (_that) {
case _ContactAvailabilityDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContactAvailabilityDto value)?  $default,){
final _that = this;
switch (_that) {
case _ContactAvailabilityDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool available,  String? reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ContactAvailabilityDto() when $default != null:
return $default(_that.available,_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool available,  String? reason)  $default,) {final _that = this;
switch (_that) {
case _ContactAvailabilityDto():
return $default(_that.available,_that.reason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool available,  String? reason)?  $default,) {final _that = this;
switch (_that) {
case _ContactAvailabilityDto() when $default != null:
return $default(_that.available,_that.reason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ContactAvailabilityDto implements ContactAvailabilityDto {
  const _ContactAvailabilityDto({required this.available, this.reason});
  factory _ContactAvailabilityDto.fromJson(Map<String, dynamic> json) => _$ContactAvailabilityDtoFromJson(json);

/// Si el contacto sirve.
@override final  bool available;
/// `INVALID_FORMAT`, `DISPOSABLE_DOMAIN`, `ALREADY_LINKED` o `null`.
@override final  String? reason;

/// Create a copy of ContactAvailabilityDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContactAvailabilityDtoCopyWith<_ContactAvailabilityDto> get copyWith => __$ContactAvailabilityDtoCopyWithImpl<_ContactAvailabilityDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ContactAvailabilityDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContactAvailabilityDto&&(identical(other.available, available) || other.available == available)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,available,reason);

@override
String toString() {
  return 'ContactAvailabilityDto(available: $available, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$ContactAvailabilityDtoCopyWith<$Res> implements $ContactAvailabilityDtoCopyWith<$Res> {
  factory _$ContactAvailabilityDtoCopyWith(_ContactAvailabilityDto value, $Res Function(_ContactAvailabilityDto) _then) = __$ContactAvailabilityDtoCopyWithImpl;
@override @useResult
$Res call({
 bool available, String? reason
});




}
/// @nodoc
class __$ContactAvailabilityDtoCopyWithImpl<$Res>
    implements _$ContactAvailabilityDtoCopyWith<$Res> {
  __$ContactAvailabilityDtoCopyWithImpl(this._self, this._then);

  final _ContactAvailabilityDto _self;
  final $Res Function(_ContactAvailabilityDto) _then;

/// Create a copy of ContactAvailabilityDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? available = null,Object? reason = freezed,}) {
  return _then(_ContactAvailabilityDto(
available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OtpChallengeDto {

/// Identificador que consume la validacion.
@JsonKey(fromJson: _opaqueId) String get verificationId;/// `EMAIL` o `SMS`.
 String? get channel;/// Destino enmascarado.
 String? get maskedDestination;/// ISO-8601 en UTC.
 String? get expiresAt;/// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
 int? get attemptsLeft;
/// Create a copy of OtpChallengeDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OtpChallengeDtoCopyWith<OtpChallengeDto> get copyWith => _$OtpChallengeDtoCopyWithImpl<OtpChallengeDto>(this as OtpChallengeDto, _$identity);

  /// Serializes this OtpChallengeDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OtpChallengeDto&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedDestination, maskedDestination) || other.maskedDestination == maskedDestination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,verificationId,channel,maskedDestination,expiresAt,attemptsLeft);

@override
String toString() {
  return 'OtpChallengeDto(verificationId: $verificationId, channel: $channel, maskedDestination: $maskedDestination, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft)';
}


}

/// @nodoc
abstract mixin class $OtpChallengeDtoCopyWith<$Res>  {
  factory $OtpChallengeDtoCopyWith(OtpChallengeDto value, $Res Function(OtpChallengeDto) _then) = _$OtpChallengeDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _opaqueId) String verificationId, String? channel, String? maskedDestination, String? expiresAt, int? attemptsLeft
});




}
/// @nodoc
class _$OtpChallengeDtoCopyWithImpl<$Res>
    implements $OtpChallengeDtoCopyWith<$Res> {
  _$OtpChallengeDtoCopyWithImpl(this._self, this._then);

  final OtpChallengeDto _self;
  final $Res Function(OtpChallengeDto) _then;

/// Create a copy of OtpChallengeDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? verificationId = null,Object? channel = freezed,Object? maskedDestination = freezed,Object? expiresAt = freezed,Object? attemptsLeft = freezed,}) {
  return _then(_self.copyWith(
verificationId: null == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,maskedDestination: freezed == maskedDestination ? _self.maskedDestination : maskedDestination // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [OtpChallengeDto].
extension OtpChallengeDtoPatterns on OtpChallengeDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OtpChallengeDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OtpChallengeDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OtpChallengeDto value)  $default,){
final _that = this;
switch (_that) {
case _OtpChallengeDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OtpChallengeDto value)?  $default,){
final _that = this;
switch (_that) {
case _OtpChallengeDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _opaqueId)  String verificationId,  String? channel,  String? maskedDestination,  String? expiresAt,  int? attemptsLeft)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OtpChallengeDto() when $default != null:
return $default(_that.verificationId,_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _opaqueId)  String verificationId,  String? channel,  String? maskedDestination,  String? expiresAt,  int? attemptsLeft)  $default,) {final _that = this;
switch (_that) {
case _OtpChallengeDto():
return $default(_that.verificationId,_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _opaqueId)  String verificationId,  String? channel,  String? maskedDestination,  String? expiresAt,  int? attemptsLeft)?  $default,) {final _that = this;
switch (_that) {
case _OtpChallengeDto() when $default != null:
return $default(_that.verificationId,_that.channel,_that.maskedDestination,_that.expiresAt,_that.attemptsLeft);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OtpChallengeDto implements OtpChallengeDto {
  const _OtpChallengeDto({@JsonKey(fromJson: _opaqueId) required this.verificationId, this.channel, this.maskedDestination, this.expiresAt, this.attemptsLeft});
  factory _OtpChallengeDto.fromJson(Map<String, dynamic> json) => _$OtpChallengeDtoFromJson(json);

/// Identificador que consume la validacion.
@override@JsonKey(fromJson: _opaqueId) final  String verificationId;
/// `EMAIL` o `SMS`.
@override final  String? channel;
/// Destino enmascarado.
@override final  String? maskedDestination;
/// ISO-8601 en UTC.
@override final  String? expiresAt;
/// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
@override final  int? attemptsLeft;

/// Create a copy of OtpChallengeDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OtpChallengeDtoCopyWith<_OtpChallengeDto> get copyWith => __$OtpChallengeDtoCopyWithImpl<_OtpChallengeDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OtpChallengeDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OtpChallengeDto&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedDestination, maskedDestination) || other.maskedDestination == maskedDestination)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.attemptsLeft, attemptsLeft) || other.attemptsLeft == attemptsLeft));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,verificationId,channel,maskedDestination,expiresAt,attemptsLeft);

@override
String toString() {
  return 'OtpChallengeDto(verificationId: $verificationId, channel: $channel, maskedDestination: $maskedDestination, expiresAt: $expiresAt, attemptsLeft: $attemptsLeft)';
}


}

/// @nodoc
abstract mixin class _$OtpChallengeDtoCopyWith<$Res> implements $OtpChallengeDtoCopyWith<$Res> {
  factory _$OtpChallengeDtoCopyWith(_OtpChallengeDto value, $Res Function(_OtpChallengeDto) _then) = __$OtpChallengeDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _opaqueId) String verificationId, String? channel, String? maskedDestination, String? expiresAt, int? attemptsLeft
});




}
/// @nodoc
class __$OtpChallengeDtoCopyWithImpl<$Res>
    implements _$OtpChallengeDtoCopyWith<$Res> {
  __$OtpChallengeDtoCopyWithImpl(this._self, this._then);

  final _OtpChallengeDto _self;
  final $Res Function(_OtpChallengeDto) _then;

/// Create a copy of OtpChallengeDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? verificationId = null,Object? channel = freezed,Object? maskedDestination = freezed,Object? expiresAt = freezed,Object? attemptsLeft = freezed,}) {
  return _then(_OtpChallengeDto(
verificationId: null == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,maskedDestination: freezed == maskedDestination ? _self.maskedDestination : maskedDestination // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,attemptsLeft: freezed == attemptsLeft ? _self.attemptsLeft : attemptsLeft // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$ValidateOtpRequestDto {

/// Token de la sesion de inscripcion.
 String get sessionToken;/// El que devolvio pedir el codigo.
 String get verificationId;/// Seis digitos (`^\d{6}$`).
 String get code;
/// Create a copy of ValidateOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ValidateOtpRequestDtoCopyWith<ValidateOtpRequestDto> get copyWith => _$ValidateOtpRequestDtoCopyWithImpl<ValidateOtpRequestDto>(this as ValidateOtpRequestDto, _$identity);

  /// Serializes this ValidateOtpRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ValidateOtpRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,verificationId,code);

@override
String toString() {
  return 'ValidateOtpRequestDto(sessionToken: $sessionToken, verificationId: $verificationId, code: $code)';
}


}

/// @nodoc
abstract mixin class $ValidateOtpRequestDtoCopyWith<$Res>  {
  factory $ValidateOtpRequestDtoCopyWith(ValidateOtpRequestDto value, $Res Function(ValidateOtpRequestDto) _then) = _$ValidateOtpRequestDtoCopyWithImpl;
@useResult
$Res call({
 String sessionToken, String verificationId, String code
});




}
/// @nodoc
class _$ValidateOtpRequestDtoCopyWithImpl<$Res>
    implements $ValidateOtpRequestDtoCopyWith<$Res> {
  _$ValidateOtpRequestDtoCopyWithImpl(this._self, this._then);

  final ValidateOtpRequestDto _self;
  final $Res Function(ValidateOtpRequestDto) _then;

/// Create a copy of ValidateOtpRequestDto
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


/// Adds pattern-matching-related methods to [ValidateOtpRequestDto].
extension ValidateOtpRequestDtoPatterns on ValidateOtpRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ValidateOtpRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ValidateOtpRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ValidateOtpRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _ValidateOtpRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ValidateOtpRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _ValidateOtpRequestDto() when $default != null:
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
case _ValidateOtpRequestDto() when $default != null:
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
case _ValidateOtpRequestDto():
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
case _ValidateOtpRequestDto() when $default != null:
return $default(_that.sessionToken,_that.verificationId,_that.code);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ValidateOtpRequestDto implements ValidateOtpRequestDto {
  const _ValidateOtpRequestDto({required this.sessionToken, required this.verificationId, required this.code});
  factory _ValidateOtpRequestDto.fromJson(Map<String, dynamic> json) => _$ValidateOtpRequestDtoFromJson(json);

/// Token de la sesion de inscripcion.
@override final  String sessionToken;
/// El que devolvio pedir el codigo.
@override final  String verificationId;
/// Seis digitos (`^\d{6}$`).
@override final  String code;

/// Create a copy of ValidateOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ValidateOtpRequestDtoCopyWith<_ValidateOtpRequestDto> get copyWith => __$ValidateOtpRequestDtoCopyWithImpl<_ValidateOtpRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ValidateOtpRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ValidateOtpRequestDto&&(identical(other.sessionToken, sessionToken) || other.sessionToken == sessionToken)&&(identical(other.verificationId, verificationId) || other.verificationId == verificationId)&&(identical(other.code, code) || other.code == code));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionToken,verificationId,code);

@override
String toString() {
  return 'ValidateOtpRequestDto(sessionToken: $sessionToken, verificationId: $verificationId, code: $code)';
}


}

/// @nodoc
abstract mixin class _$ValidateOtpRequestDtoCopyWith<$Res> implements $ValidateOtpRequestDtoCopyWith<$Res> {
  factory _$ValidateOtpRequestDtoCopyWith(_ValidateOtpRequestDto value, $Res Function(_ValidateOtpRequestDto) _then) = __$ValidateOtpRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String sessionToken, String verificationId, String code
});




}
/// @nodoc
class __$ValidateOtpRequestDtoCopyWithImpl<$Res>
    implements _$ValidateOtpRequestDtoCopyWith<$Res> {
  __$ValidateOtpRequestDtoCopyWithImpl(this._self, this._then);

  final _ValidateOtpRequestDto _self;
  final $Res Function(_ValidateOtpRequestDto) _then;

/// Create a copy of ValidateOtpRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionToken = null,Object? verificationId = null,Object? code = null,}) {
  return _then(_ValidateOtpRequestDto(
sessionToken: null == sessionToken ? _self.sessionToken : sessionToken // ignore: cast_nullable_to_non_nullable
as String,verificationId: null == verificationId ? _self.verificationId : verificationId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$OtpValidationDto {

/// Siempre `true` en un 200.
 bool get confirmed;/// Paso que falta despues de validar.
 String? get nextStep;
/// Create a copy of OtpValidationDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OtpValidationDtoCopyWith<OtpValidationDto> get copyWith => _$OtpValidationDtoCopyWithImpl<OtpValidationDto>(this as OtpValidationDto, _$identity);

  /// Serializes this OtpValidationDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OtpValidationDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.nextStep, nextStep) || other.nextStep == nextStep));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,nextStep);

@override
String toString() {
  return 'OtpValidationDto(confirmed: $confirmed, nextStep: $nextStep)';
}


}

/// @nodoc
abstract mixin class $OtpValidationDtoCopyWith<$Res>  {
  factory $OtpValidationDtoCopyWith(OtpValidationDto value, $Res Function(OtpValidationDto) _then) = _$OtpValidationDtoCopyWithImpl;
@useResult
$Res call({
 bool confirmed, String? nextStep
});




}
/// @nodoc
class _$OtpValidationDtoCopyWithImpl<$Res>
    implements $OtpValidationDtoCopyWith<$Res> {
  _$OtpValidationDtoCopyWithImpl(this._self, this._then);

  final OtpValidationDto _self;
  final $Res Function(OtpValidationDto) _then;

/// Create a copy of OtpValidationDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmed = null,Object? nextStep = freezed,}) {
  return _then(_self.copyWith(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,nextStep: freezed == nextStep ? _self.nextStep : nextStep // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OtpValidationDto].
extension OtpValidationDtoPatterns on OtpValidationDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OtpValidationDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OtpValidationDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OtpValidationDto value)  $default,){
final _that = this;
switch (_that) {
case _OtpValidationDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OtpValidationDto value)?  $default,){
final _that = this;
switch (_that) {
case _OtpValidationDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool confirmed,  String? nextStep)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OtpValidationDto() when $default != null:
return $default(_that.confirmed,_that.nextStep);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool confirmed,  String? nextStep)  $default,) {final _that = this;
switch (_that) {
case _OtpValidationDto():
return $default(_that.confirmed,_that.nextStep);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool confirmed,  String? nextStep)?  $default,) {final _that = this;
switch (_that) {
case _OtpValidationDto() when $default != null:
return $default(_that.confirmed,_that.nextStep);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OtpValidationDto implements OtpValidationDto {
  const _OtpValidationDto({this.confirmed = false, this.nextStep});
  factory _OtpValidationDto.fromJson(Map<String, dynamic> json) => _$OtpValidationDtoFromJson(json);

/// Siempre `true` en un 200.
@override@JsonKey() final  bool confirmed;
/// Paso que falta despues de validar.
@override final  String? nextStep;

/// Create a copy of OtpValidationDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OtpValidationDtoCopyWith<_OtpValidationDto> get copyWith => __$OtpValidationDtoCopyWithImpl<_OtpValidationDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OtpValidationDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OtpValidationDto&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed)&&(identical(other.nextStep, nextStep) || other.nextStep == nextStep));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmed,nextStep);

@override
String toString() {
  return 'OtpValidationDto(confirmed: $confirmed, nextStep: $nextStep)';
}


}

/// @nodoc
abstract mixin class _$OtpValidationDtoCopyWith<$Res> implements $OtpValidationDtoCopyWith<$Res> {
  factory _$OtpValidationDtoCopyWith(_OtpValidationDto value, $Res Function(_OtpValidationDto) _then) = __$OtpValidationDtoCopyWithImpl;
@override @useResult
$Res call({
 bool confirmed, String? nextStep
});




}
/// @nodoc
class __$OtpValidationDtoCopyWithImpl<$Res>
    implements _$OtpValidationDtoCopyWith<$Res> {
  __$OtpValidationDtoCopyWithImpl(this._self, this._then);

  final _OtpValidationDto _self;
  final $Res Function(_OtpValidationDto) _then;

/// Create a copy of OtpValidationDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmed = null,Object? nextStep = freezed,}) {
  return _then(_OtpValidationDto(
confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,nextStep: freezed == nextStep ? _self.nextStep : nextStep // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
