// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inscription_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PreregistrationSearchDto {

/// Ni inscrito ni preinscrito.
 bool get puedeInscribir;/// Existe en el padron definitivo.
 bool get yaInscrito;/// Id del contribuyente definitivo, si [yaInscrito].
 int? get contribuyenteId;/// Tiene un expediente temporal.
 bool get yaPreinscrito;/// Id del expediente temporal, si [yaPreinscrito].
 int? get expedienteId;/// Ruta del expediente temporal.
 String? get expedienteUrl;/// Situacion del expediente temporal, por ejemplo `91`.
 String? get situacionExpediente;
/// Create a copy of PreregistrationSearchDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PreregistrationSearchDtoCopyWith<PreregistrationSearchDto> get copyWith => _$PreregistrationSearchDtoCopyWithImpl<PreregistrationSearchDto>(this as PreregistrationSearchDto, _$identity);

  /// Serializes this PreregistrationSearchDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PreregistrationSearchDto&&(identical(other.puedeInscribir, puedeInscribir) || other.puedeInscribir == puedeInscribir)&&(identical(other.yaInscrito, yaInscrito) || other.yaInscrito == yaInscrito)&&(identical(other.contribuyenteId, contribuyenteId) || other.contribuyenteId == contribuyenteId)&&(identical(other.yaPreinscrito, yaPreinscrito) || other.yaPreinscrito == yaPreinscrito)&&(identical(other.expedienteId, expedienteId) || other.expedienteId == expedienteId)&&(identical(other.expedienteUrl, expedienteUrl) || other.expedienteUrl == expedienteUrl)&&(identical(other.situacionExpediente, situacionExpediente) || other.situacionExpediente == situacionExpediente));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,puedeInscribir,yaInscrito,contribuyenteId,yaPreinscrito,expedienteId,expedienteUrl,situacionExpediente);

@override
String toString() {
  return 'PreregistrationSearchDto(puedeInscribir: $puedeInscribir, yaInscrito: $yaInscrito, contribuyenteId: $contribuyenteId, yaPreinscrito: $yaPreinscrito, expedienteId: $expedienteId, expedienteUrl: $expedienteUrl, situacionExpediente: $situacionExpediente)';
}


}

/// @nodoc
abstract mixin class $PreregistrationSearchDtoCopyWith<$Res>  {
  factory $PreregistrationSearchDtoCopyWith(PreregistrationSearchDto value, $Res Function(PreregistrationSearchDto) _then) = _$PreregistrationSearchDtoCopyWithImpl;
@useResult
$Res call({
 bool puedeInscribir, bool yaInscrito, int? contribuyenteId, bool yaPreinscrito, int? expedienteId, String? expedienteUrl, String? situacionExpediente
});




}
/// @nodoc
class _$PreregistrationSearchDtoCopyWithImpl<$Res>
    implements $PreregistrationSearchDtoCopyWith<$Res> {
  _$PreregistrationSearchDtoCopyWithImpl(this._self, this._then);

  final PreregistrationSearchDto _self;
  final $Res Function(PreregistrationSearchDto) _then;

/// Create a copy of PreregistrationSearchDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? puedeInscribir = null,Object? yaInscrito = null,Object? contribuyenteId = freezed,Object? yaPreinscrito = null,Object? expedienteId = freezed,Object? expedienteUrl = freezed,Object? situacionExpediente = freezed,}) {
  return _then(_self.copyWith(
puedeInscribir: null == puedeInscribir ? _self.puedeInscribir : puedeInscribir // ignore: cast_nullable_to_non_nullable
as bool,yaInscrito: null == yaInscrito ? _self.yaInscrito : yaInscrito // ignore: cast_nullable_to_non_nullable
as bool,contribuyenteId: freezed == contribuyenteId ? _self.contribuyenteId : contribuyenteId // ignore: cast_nullable_to_non_nullable
as int?,yaPreinscrito: null == yaPreinscrito ? _self.yaPreinscrito : yaPreinscrito // ignore: cast_nullable_to_non_nullable
as bool,expedienteId: freezed == expedienteId ? _self.expedienteId : expedienteId // ignore: cast_nullable_to_non_nullable
as int?,expedienteUrl: freezed == expedienteUrl ? _self.expedienteUrl : expedienteUrl // ignore: cast_nullable_to_non_nullable
as String?,situacionExpediente: freezed == situacionExpediente ? _self.situacionExpediente : situacionExpediente // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PreregistrationSearchDto].
extension PreregistrationSearchDtoPatterns on PreregistrationSearchDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PreregistrationSearchDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PreregistrationSearchDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PreregistrationSearchDto value)  $default,){
final _that = this;
switch (_that) {
case _PreregistrationSearchDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PreregistrationSearchDto value)?  $default,){
final _that = this;
switch (_that) {
case _PreregistrationSearchDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool puedeInscribir,  bool yaInscrito,  int? contribuyenteId,  bool yaPreinscrito,  int? expedienteId,  String? expedienteUrl,  String? situacionExpediente)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PreregistrationSearchDto() when $default != null:
return $default(_that.puedeInscribir,_that.yaInscrito,_that.contribuyenteId,_that.yaPreinscrito,_that.expedienteId,_that.expedienteUrl,_that.situacionExpediente);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool puedeInscribir,  bool yaInscrito,  int? contribuyenteId,  bool yaPreinscrito,  int? expedienteId,  String? expedienteUrl,  String? situacionExpediente)  $default,) {final _that = this;
switch (_that) {
case _PreregistrationSearchDto():
return $default(_that.puedeInscribir,_that.yaInscrito,_that.contribuyenteId,_that.yaPreinscrito,_that.expedienteId,_that.expedienteUrl,_that.situacionExpediente);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool puedeInscribir,  bool yaInscrito,  int? contribuyenteId,  bool yaPreinscrito,  int? expedienteId,  String? expedienteUrl,  String? situacionExpediente)?  $default,) {final _that = this;
switch (_that) {
case _PreregistrationSearchDto() when $default != null:
return $default(_that.puedeInscribir,_that.yaInscrito,_that.contribuyenteId,_that.yaPreinscrito,_that.expedienteId,_that.expedienteUrl,_that.situacionExpediente);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PreregistrationSearchDto implements PreregistrationSearchDto {
  const _PreregistrationSearchDto({this.puedeInscribir = false, this.yaInscrito = false, this.contribuyenteId, this.yaPreinscrito = false, this.expedienteId, this.expedienteUrl, this.situacionExpediente});
  factory _PreregistrationSearchDto.fromJson(Map<String, dynamic> json) => _$PreregistrationSearchDtoFromJson(json);

/// Ni inscrito ni preinscrito.
@override@JsonKey() final  bool puedeInscribir;
/// Existe en el padron definitivo.
@override@JsonKey() final  bool yaInscrito;
/// Id del contribuyente definitivo, si [yaInscrito].
@override final  int? contribuyenteId;
/// Tiene un expediente temporal.
@override@JsonKey() final  bool yaPreinscrito;
/// Id del expediente temporal, si [yaPreinscrito].
@override final  int? expedienteId;
/// Ruta del expediente temporal.
@override final  String? expedienteUrl;
/// Situacion del expediente temporal, por ejemplo `91`.
@override final  String? situacionExpediente;

/// Create a copy of PreregistrationSearchDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PreregistrationSearchDtoCopyWith<_PreregistrationSearchDto> get copyWith => __$PreregistrationSearchDtoCopyWithImpl<_PreregistrationSearchDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PreregistrationSearchDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PreregistrationSearchDto&&(identical(other.puedeInscribir, puedeInscribir) || other.puedeInscribir == puedeInscribir)&&(identical(other.yaInscrito, yaInscrito) || other.yaInscrito == yaInscrito)&&(identical(other.contribuyenteId, contribuyenteId) || other.contribuyenteId == contribuyenteId)&&(identical(other.yaPreinscrito, yaPreinscrito) || other.yaPreinscrito == yaPreinscrito)&&(identical(other.expedienteId, expedienteId) || other.expedienteId == expedienteId)&&(identical(other.expedienteUrl, expedienteUrl) || other.expedienteUrl == expedienteUrl)&&(identical(other.situacionExpediente, situacionExpediente) || other.situacionExpediente == situacionExpediente));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,puedeInscribir,yaInscrito,contribuyenteId,yaPreinscrito,expedienteId,expedienteUrl,situacionExpediente);

@override
String toString() {
  return 'PreregistrationSearchDto(puedeInscribir: $puedeInscribir, yaInscrito: $yaInscrito, contribuyenteId: $contribuyenteId, yaPreinscrito: $yaPreinscrito, expedienteId: $expedienteId, expedienteUrl: $expedienteUrl, situacionExpediente: $situacionExpediente)';
}


}

/// @nodoc
abstract mixin class _$PreregistrationSearchDtoCopyWith<$Res> implements $PreregistrationSearchDtoCopyWith<$Res> {
  factory _$PreregistrationSearchDtoCopyWith(_PreregistrationSearchDto value, $Res Function(_PreregistrationSearchDto) _then) = __$PreregistrationSearchDtoCopyWithImpl;
@override @useResult
$Res call({
 bool puedeInscribir, bool yaInscrito, int? contribuyenteId, bool yaPreinscrito, int? expedienteId, String? expedienteUrl, String? situacionExpediente
});




}
/// @nodoc
class __$PreregistrationSearchDtoCopyWithImpl<$Res>
    implements _$PreregistrationSearchDtoCopyWith<$Res> {
  __$PreregistrationSearchDtoCopyWithImpl(this._self, this._then);

  final _PreregistrationSearchDto _self;
  final $Res Function(_PreregistrationSearchDto) _then;

/// Create a copy of PreregistrationSearchDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? puedeInscribir = null,Object? yaInscrito = null,Object? contribuyenteId = freezed,Object? yaPreinscrito = null,Object? expedienteId = freezed,Object? expedienteUrl = freezed,Object? situacionExpediente = freezed,}) {
  return _then(_PreregistrationSearchDto(
puedeInscribir: null == puedeInscribir ? _self.puedeInscribir : puedeInscribir // ignore: cast_nullable_to_non_nullable
as bool,yaInscrito: null == yaInscrito ? _self.yaInscrito : yaInscrito // ignore: cast_nullable_to_non_nullable
as bool,contribuyenteId: freezed == contribuyenteId ? _self.contribuyenteId : contribuyenteId // ignore: cast_nullable_to_non_nullable
as int?,yaPreinscrito: null == yaPreinscrito ? _self.yaPreinscrito : yaPreinscrito // ignore: cast_nullable_to_non_nullable
as bool,expedienteId: freezed == expedienteId ? _self.expedienteId : expedienteId // ignore: cast_nullable_to_non_nullable
as int?,expedienteUrl: freezed == expedienteUrl ? _self.expedienteUrl : expedienteUrl // ignore: cast_nullable_to_non_nullable
as String?,situacionExpediente: freezed == situacionExpediente ? _self.situacionExpediente : situacionExpediente // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
