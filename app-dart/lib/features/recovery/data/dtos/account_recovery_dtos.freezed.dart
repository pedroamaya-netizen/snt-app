// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_recovery_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PersonLookupRequestDto {

/// `CI`: cedula con su letra.
 String get identificationCode;/// Letra, guion y documento: `V-12345678`.
 String get identificationSerial;
/// Create a copy of PersonLookupRequestDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonLookupRequestDtoCopyWith<PersonLookupRequestDto> get copyWith => _$PersonLookupRequestDtoCopyWithImpl<PersonLookupRequestDto>(this as PersonLookupRequestDto, _$identity);

  /// Serializes this PersonLookupRequestDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PersonLookupRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'PersonLookupRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class $PersonLookupRequestDtoCopyWith<$Res>  {
  factory $PersonLookupRequestDtoCopyWith(PersonLookupRequestDto value, $Res Function(PersonLookupRequestDto) _then) = _$PersonLookupRequestDtoCopyWithImpl;
@useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class _$PersonLookupRequestDtoCopyWithImpl<$Res>
    implements $PersonLookupRequestDtoCopyWith<$Res> {
  _$PersonLookupRequestDtoCopyWithImpl(this._self, this._then);

  final PersonLookupRequestDto _self;
  final $Res Function(PersonLookupRequestDto) _then;

/// Create a copy of PersonLookupRequestDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_self.copyWith(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PersonLookupRequestDto].
extension PersonLookupRequestDtoPatterns on PersonLookupRequestDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PersonLookupRequestDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PersonLookupRequestDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PersonLookupRequestDto value)  $default,){
final _that = this;
switch (_that) {
case _PersonLookupRequestDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PersonLookupRequestDto value)?  $default,){
final _that = this;
switch (_that) {
case _PersonLookupRequestDto() when $default != null:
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
case _PersonLookupRequestDto() when $default != null:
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
case _PersonLookupRequestDto():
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
case _PersonLookupRequestDto() when $default != null:
return $default(_that.identificationCode,_that.identificationSerial);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PersonLookupRequestDto implements PersonLookupRequestDto {
  const _PersonLookupRequestDto({required this.identificationCode, required this.identificationSerial});
  factory _PersonLookupRequestDto.fromJson(Map<String, dynamic> json) => _$PersonLookupRequestDtoFromJson(json);

/// `CI`: cedula con su letra.
@override final  String identificationCode;
/// Letra, guion y documento: `V-12345678`.
@override final  String identificationSerial;

/// Create a copy of PersonLookupRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonLookupRequestDtoCopyWith<_PersonLookupRequestDto> get copyWith => __$PersonLookupRequestDtoCopyWithImpl<_PersonLookupRequestDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PersonLookupRequestDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PersonLookupRequestDto&&(identical(other.identificationCode, identificationCode) || other.identificationCode == identificationCode)&&(identical(other.identificationSerial, identificationSerial) || other.identificationSerial == identificationSerial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,identificationCode,identificationSerial);

@override
String toString() {
  return 'PersonLookupRequestDto(identificationCode: $identificationCode, identificationSerial: $identificationSerial)';
}


}

/// @nodoc
abstract mixin class _$PersonLookupRequestDtoCopyWith<$Res> implements $PersonLookupRequestDtoCopyWith<$Res> {
  factory _$PersonLookupRequestDtoCopyWith(_PersonLookupRequestDto value, $Res Function(_PersonLookupRequestDto) _then) = __$PersonLookupRequestDtoCopyWithImpl;
@override @useResult
$Res call({
 String identificationCode, String identificationSerial
});




}
/// @nodoc
class __$PersonLookupRequestDtoCopyWithImpl<$Res>
    implements _$PersonLookupRequestDtoCopyWith<$Res> {
  __$PersonLookupRequestDtoCopyWithImpl(this._self, this._then);

  final _PersonLookupRequestDto _self;
  final $Res Function(_PersonLookupRequestDto) _then;

/// Create a copy of PersonLookupRequestDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identificationCode = null,Object? identificationSerial = null,}) {
  return _then(_PersonLookupRequestDto(
identificationCode: null == identificationCode ? _self.identificationCode : identificationCode // ignore: cast_nullable_to_non_nullable
as String,identificationSerial: null == identificationSerial ? _self.identificationSerial : identificationSerial // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$LookedUpTaxpayerDto {

 String? get givenName; String? get surname; String? get rif;
/// Create a copy of LookedUpTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LookedUpTaxpayerDtoCopyWith<LookedUpTaxpayerDto> get copyWith => _$LookedUpTaxpayerDtoCopyWithImpl<LookedUpTaxpayerDto>(this as LookedUpTaxpayerDto, _$identity);

  /// Serializes this LookedUpTaxpayerDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LookedUpTaxpayerDto&&(identical(other.givenName, givenName) || other.givenName == givenName)&&(identical(other.surname, surname) || other.surname == surname)&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,givenName,surname,rif);

@override
String toString() {
  return 'LookedUpTaxpayerDto(givenName: $givenName, surname: $surname, rif: $rif)';
}


}

/// @nodoc
abstract mixin class $LookedUpTaxpayerDtoCopyWith<$Res>  {
  factory $LookedUpTaxpayerDtoCopyWith(LookedUpTaxpayerDto value, $Res Function(LookedUpTaxpayerDto) _then) = _$LookedUpTaxpayerDtoCopyWithImpl;
@useResult
$Res call({
 String? givenName, String? surname, String? rif
});




}
/// @nodoc
class _$LookedUpTaxpayerDtoCopyWithImpl<$Res>
    implements $LookedUpTaxpayerDtoCopyWith<$Res> {
  _$LookedUpTaxpayerDtoCopyWithImpl(this._self, this._then);

  final LookedUpTaxpayerDto _self;
  final $Res Function(LookedUpTaxpayerDto) _then;

/// Create a copy of LookedUpTaxpayerDto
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


/// Adds pattern-matching-related methods to [LookedUpTaxpayerDto].
extension LookedUpTaxpayerDtoPatterns on LookedUpTaxpayerDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LookedUpTaxpayerDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LookedUpTaxpayerDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LookedUpTaxpayerDto value)  $default,){
final _that = this;
switch (_that) {
case _LookedUpTaxpayerDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LookedUpTaxpayerDto value)?  $default,){
final _that = this;
switch (_that) {
case _LookedUpTaxpayerDto() when $default != null:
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
case _LookedUpTaxpayerDto() when $default != null:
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
case _LookedUpTaxpayerDto():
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
case _LookedUpTaxpayerDto() when $default != null:
return $default(_that.givenName,_that.surname,_that.rif);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LookedUpTaxpayerDto implements LookedUpTaxpayerDto {
  const _LookedUpTaxpayerDto({this.givenName, this.surname, this.rif});
  factory _LookedUpTaxpayerDto.fromJson(Map<String, dynamic> json) => _$LookedUpTaxpayerDtoFromJson(json);

@override final  String? givenName;
@override final  String? surname;
@override final  String? rif;

/// Create a copy of LookedUpTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LookedUpTaxpayerDtoCopyWith<_LookedUpTaxpayerDto> get copyWith => __$LookedUpTaxpayerDtoCopyWithImpl<_LookedUpTaxpayerDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LookedUpTaxpayerDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LookedUpTaxpayerDto&&(identical(other.givenName, givenName) || other.givenName == givenName)&&(identical(other.surname, surname) || other.surname == surname)&&(identical(other.rif, rif) || other.rif == rif));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,givenName,surname,rif);

@override
String toString() {
  return 'LookedUpTaxpayerDto(givenName: $givenName, surname: $surname, rif: $rif)';
}


}

/// @nodoc
abstract mixin class _$LookedUpTaxpayerDtoCopyWith<$Res> implements $LookedUpTaxpayerDtoCopyWith<$Res> {
  factory _$LookedUpTaxpayerDtoCopyWith(_LookedUpTaxpayerDto value, $Res Function(_LookedUpTaxpayerDto) _then) = __$LookedUpTaxpayerDtoCopyWithImpl;
@override @useResult
$Res call({
 String? givenName, String? surname, String? rif
});




}
/// @nodoc
class __$LookedUpTaxpayerDtoCopyWithImpl<$Res>
    implements _$LookedUpTaxpayerDtoCopyWith<$Res> {
  __$LookedUpTaxpayerDtoCopyWithImpl(this._self, this._then);

  final _LookedUpTaxpayerDto _self;
  final $Res Function(_LookedUpTaxpayerDto) _then;

/// Create a copy of LookedUpTaxpayerDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? givenName = freezed,Object? surname = freezed,Object? rif = freezed,}) {
  return _then(_LookedUpTaxpayerDto(
givenName: freezed == givenName ? _self.givenName : givenName // ignore: cast_nullable_to_non_nullable
as String?,surname: freezed == surname ? _self.surname : surname // ignore: cast_nullable_to_non_nullable
as String?,rif: freezed == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PersonLookupDto {

/// Tiene fila en el padron.
 bool get registered;/// La cedula paso por SAIME.
 bool get verified;/// Solo viene con [registered] y [verified].
 LookedUpTaxpayerDto? get taxpayer;
/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonLookupDtoCopyWith<PersonLookupDto> get copyWith => _$PersonLookupDtoCopyWithImpl<PersonLookupDto>(this as PersonLookupDto, _$identity);

  /// Serializes this PersonLookupDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PersonLookupDto&&(identical(other.registered, registered) || other.registered == registered)&&(identical(other.verified, verified) || other.verified == verified)&&(identical(other.taxpayer, taxpayer) || other.taxpayer == taxpayer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registered,verified,taxpayer);

@override
String toString() {
  return 'PersonLookupDto(registered: $registered, verified: $verified, taxpayer: $taxpayer)';
}


}

/// @nodoc
abstract mixin class $PersonLookupDtoCopyWith<$Res>  {
  factory $PersonLookupDtoCopyWith(PersonLookupDto value, $Res Function(PersonLookupDto) _then) = _$PersonLookupDtoCopyWithImpl;
@useResult
$Res call({
 bool registered, bool verified, LookedUpTaxpayerDto? taxpayer
});


$LookedUpTaxpayerDtoCopyWith<$Res>? get taxpayer;

}
/// @nodoc
class _$PersonLookupDtoCopyWithImpl<$Res>
    implements $PersonLookupDtoCopyWith<$Res> {
  _$PersonLookupDtoCopyWithImpl(this._self, this._then);

  final PersonLookupDto _self;
  final $Res Function(PersonLookupDto) _then;

/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? registered = null,Object? verified = null,Object? taxpayer = freezed,}) {
  return _then(_self.copyWith(
registered: null == registered ? _self.registered : registered // ignore: cast_nullable_to_non_nullable
as bool,verified: null == verified ? _self.verified : verified // ignore: cast_nullable_to_non_nullable
as bool,taxpayer: freezed == taxpayer ? _self.taxpayer : taxpayer // ignore: cast_nullable_to_non_nullable
as LookedUpTaxpayerDto?,
  ));
}
/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LookedUpTaxpayerDtoCopyWith<$Res>? get taxpayer {
    if (_self.taxpayer == null) {
    return null;
  }

  return $LookedUpTaxpayerDtoCopyWith<$Res>(_self.taxpayer!, (value) {
    return _then(_self.copyWith(taxpayer: value));
  });
}
}


/// Adds pattern-matching-related methods to [PersonLookupDto].
extension PersonLookupDtoPatterns on PersonLookupDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PersonLookupDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PersonLookupDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PersonLookupDto value)  $default,){
final _that = this;
switch (_that) {
case _PersonLookupDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PersonLookupDto value)?  $default,){
final _that = this;
switch (_that) {
case _PersonLookupDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool registered,  bool verified,  LookedUpTaxpayerDto? taxpayer)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PersonLookupDto() when $default != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool registered,  bool verified,  LookedUpTaxpayerDto? taxpayer)  $default,) {final _that = this;
switch (_that) {
case _PersonLookupDto():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool registered,  bool verified,  LookedUpTaxpayerDto? taxpayer)?  $default,) {final _that = this;
switch (_that) {
case _PersonLookupDto() when $default != null:
return $default(_that.registered,_that.verified,_that.taxpayer);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PersonLookupDto implements PersonLookupDto {
  const _PersonLookupDto({this.registered = false, this.verified = false, this.taxpayer});
  factory _PersonLookupDto.fromJson(Map<String, dynamic> json) => _$PersonLookupDtoFromJson(json);

/// Tiene fila en el padron.
@override@JsonKey() final  bool registered;
/// La cedula paso por SAIME.
@override@JsonKey() final  bool verified;
/// Solo viene con [registered] y [verified].
@override final  LookedUpTaxpayerDto? taxpayer;

/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonLookupDtoCopyWith<_PersonLookupDto> get copyWith => __$PersonLookupDtoCopyWithImpl<_PersonLookupDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PersonLookupDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PersonLookupDto&&(identical(other.registered, registered) || other.registered == registered)&&(identical(other.verified, verified) || other.verified == verified)&&(identical(other.taxpayer, taxpayer) || other.taxpayer == taxpayer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registered,verified,taxpayer);

@override
String toString() {
  return 'PersonLookupDto(registered: $registered, verified: $verified, taxpayer: $taxpayer)';
}


}

/// @nodoc
abstract mixin class _$PersonLookupDtoCopyWith<$Res> implements $PersonLookupDtoCopyWith<$Res> {
  factory _$PersonLookupDtoCopyWith(_PersonLookupDto value, $Res Function(_PersonLookupDto) _then) = __$PersonLookupDtoCopyWithImpl;
@override @useResult
$Res call({
 bool registered, bool verified, LookedUpTaxpayerDto? taxpayer
});


@override $LookedUpTaxpayerDtoCopyWith<$Res>? get taxpayer;

}
/// @nodoc
class __$PersonLookupDtoCopyWithImpl<$Res>
    implements _$PersonLookupDtoCopyWith<$Res> {
  __$PersonLookupDtoCopyWithImpl(this._self, this._then);

  final _PersonLookupDto _self;
  final $Res Function(_PersonLookupDto) _then;

/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? registered = null,Object? verified = null,Object? taxpayer = freezed,}) {
  return _then(_PersonLookupDto(
registered: null == registered ? _self.registered : registered // ignore: cast_nullable_to_non_nullable
as bool,verified: null == verified ? _self.verified : verified // ignore: cast_nullable_to_non_nullable
as bool,taxpayer: freezed == taxpayer ? _self.taxpayer : taxpayer // ignore: cast_nullable_to_non_nullable
as LookedUpTaxpayerDto?,
  ));
}

/// Create a copy of PersonLookupDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LookedUpTaxpayerDtoCopyWith<$Res>? get taxpayer {
    if (_self.taxpayer == null) {
    return null;
  }

  return $LookedUpTaxpayerDtoCopyWith<$Res>(_self.taxpayer!, (value) {
    return _then(_self.copyWith(taxpayer: value));
  });
}
}

// dart format on
