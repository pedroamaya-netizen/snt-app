// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'catalog_entry_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CatalogEntryDto {

/// Codigo que se envia al padron. Relativo al padre en los geograficos.
 String? get codigo;/// Texto para mostrar.
 String? get descripcion;/// Si el codigo ya sirve para el expediente. Siempre `true` en los planos.
 bool? get terminal;
/// Create a copy of CatalogEntryDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CatalogEntryDtoCopyWith<CatalogEntryDto> get copyWith => _$CatalogEntryDtoCopyWithImpl<CatalogEntryDto>(this as CatalogEntryDto, _$identity);

  /// Serializes this CatalogEntryDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CatalogEntryDto&&(identical(other.codigo, codigo) || other.codigo == codigo)&&(identical(other.descripcion, descripcion) || other.descripcion == descripcion)&&(identical(other.terminal, terminal) || other.terminal == terminal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,codigo,descripcion,terminal);

@override
String toString() {
  return 'CatalogEntryDto(codigo: $codigo, descripcion: $descripcion, terminal: $terminal)';
}


}

/// @nodoc
abstract mixin class $CatalogEntryDtoCopyWith<$Res>  {
  factory $CatalogEntryDtoCopyWith(CatalogEntryDto value, $Res Function(CatalogEntryDto) _then) = _$CatalogEntryDtoCopyWithImpl;
@useResult
$Res call({
 String? codigo, String? descripcion, bool? terminal
});




}
/// @nodoc
class _$CatalogEntryDtoCopyWithImpl<$Res>
    implements $CatalogEntryDtoCopyWith<$Res> {
  _$CatalogEntryDtoCopyWithImpl(this._self, this._then);

  final CatalogEntryDto _self;
  final $Res Function(CatalogEntryDto) _then;

/// Create a copy of CatalogEntryDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? codigo = freezed,Object? descripcion = freezed,Object? terminal = freezed,}) {
  return _then(_self.copyWith(
codigo: freezed == codigo ? _self.codigo : codigo // ignore: cast_nullable_to_non_nullable
as String?,descripcion: freezed == descripcion ? _self.descripcion : descripcion // ignore: cast_nullable_to_non_nullable
as String?,terminal: freezed == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [CatalogEntryDto].
extension CatalogEntryDtoPatterns on CatalogEntryDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CatalogEntryDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CatalogEntryDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CatalogEntryDto value)  $default,){
final _that = this;
switch (_that) {
case _CatalogEntryDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CatalogEntryDto value)?  $default,){
final _that = this;
switch (_that) {
case _CatalogEntryDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? codigo,  String? descripcion,  bool? terminal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CatalogEntryDto() when $default != null:
return $default(_that.codigo,_that.descripcion,_that.terminal);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? codigo,  String? descripcion,  bool? terminal)  $default,) {final _that = this;
switch (_that) {
case _CatalogEntryDto():
return $default(_that.codigo,_that.descripcion,_that.terminal);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? codigo,  String? descripcion,  bool? terminal)?  $default,) {final _that = this;
switch (_that) {
case _CatalogEntryDto() when $default != null:
return $default(_that.codigo,_that.descripcion,_that.terminal);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CatalogEntryDto implements CatalogEntryDto {
  const _CatalogEntryDto({this.codigo, this.descripcion, this.terminal});
  factory _CatalogEntryDto.fromJson(Map<String, dynamic> json) => _$CatalogEntryDtoFromJson(json);

/// Codigo que se envia al padron. Relativo al padre en los geograficos.
@override final  String? codigo;
/// Texto para mostrar.
@override final  String? descripcion;
/// Si el codigo ya sirve para el expediente. Siempre `true` en los planos.
@override final  bool? terminal;

/// Create a copy of CatalogEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CatalogEntryDtoCopyWith<_CatalogEntryDto> get copyWith => __$CatalogEntryDtoCopyWithImpl<_CatalogEntryDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CatalogEntryDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CatalogEntryDto&&(identical(other.codigo, codigo) || other.codigo == codigo)&&(identical(other.descripcion, descripcion) || other.descripcion == descripcion)&&(identical(other.terminal, terminal) || other.terminal == terminal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,codigo,descripcion,terminal);

@override
String toString() {
  return 'CatalogEntryDto(codigo: $codigo, descripcion: $descripcion, terminal: $terminal)';
}


}

/// @nodoc
abstract mixin class _$CatalogEntryDtoCopyWith<$Res> implements $CatalogEntryDtoCopyWith<$Res> {
  factory _$CatalogEntryDtoCopyWith(_CatalogEntryDto value, $Res Function(_CatalogEntryDto) _then) = __$CatalogEntryDtoCopyWithImpl;
@override @useResult
$Res call({
 String? codigo, String? descripcion, bool? terminal
});




}
/// @nodoc
class __$CatalogEntryDtoCopyWithImpl<$Res>
    implements _$CatalogEntryDtoCopyWith<$Res> {
  __$CatalogEntryDtoCopyWithImpl(this._self, this._then);

  final _CatalogEntryDto _self;
  final $Res Function(_CatalogEntryDto) _then;

/// Create a copy of CatalogEntryDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? codigo = freezed,Object? descripcion = freezed,Object? terminal = freezed,}) {
  return _then(_CatalogEntryDto(
codigo: freezed == codigo ? _self.codigo : codigo // ignore: cast_nullable_to_non_nullable
as String?,descripcion: freezed == descripcion ? _self.descripcion : descripcion // ignore: cast_nullable_to_non_nullable
as String?,terminal: freezed == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}

// dart format on
