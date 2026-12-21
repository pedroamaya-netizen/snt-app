// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tax_account_dtos.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PaymentCommitmentDto {

/// Codigo de impuesto ("30").
 String? get impuesto;/// Nombre corto del impuesto ("IVA").
 String? get renta;/// Periodo `MM/YYYY` ("02/2026").
 String? get periodo;/// Tipo de documento ("Pago Declaracion").
 String? get tipoDocumento;/// Numero de documento ("2600000101").
 String? get nroDocumento;/// Concepto ("TOTAL A PAGAR IVA").
 String? get concepto;/// Vencimiento, ISO `yyyy-MM-dd`.
 String? get fechaVencimiento;/// Fecha de operacion, ISO `yyyy-MM-dd`.
 String? get fechaOperacion;/// Canal de origen ("Internet").
 String? get origen;/// Importe en bolivares vigentes.
 num? get monto;/// Situacion en texto libre, sin codigo
/// ("Porcion:  1/1 Pendiente De Cancelacion - Vencido").
 String? get situacion;/// Id del documento de origen.
 int? get idDocumentoOrigen;/// Numero de expediente.
 String? get noExpediente;/// Id del compromiso.
 int? get idCompromiso;
/// Create a copy of PaymentCommitmentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentCommitmentDtoCopyWith<PaymentCommitmentDto> get copyWith => _$PaymentCommitmentDtoCopyWithImpl<PaymentCommitmentDto>(this as PaymentCommitmentDto, _$identity);

  /// Serializes this PaymentCommitmentDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentCommitmentDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.tipoDocumento, tipoDocumento) || other.tipoDocumento == tipoDocumento)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.concepto, concepto) || other.concepto == concepto)&&(identical(other.fechaVencimiento, fechaVencimiento) || other.fechaVencimiento == fechaVencimiento)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.origen, origen) || other.origen == origen)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.situacion, situacion) || other.situacion == situacion)&&(identical(other.idDocumentoOrigen, idDocumentoOrigen) || other.idDocumentoOrigen == idDocumentoOrigen)&&(identical(other.noExpediente, noExpediente) || other.noExpediente == noExpediente)&&(identical(other.idCompromiso, idCompromiso) || other.idCompromiso == idCompromiso));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impuesto,renta,periodo,tipoDocumento,nroDocumento,concepto,fechaVencimiento,fechaOperacion,origen,monto,situacion,idDocumentoOrigen,noExpediente,idCompromiso);

@override
String toString() {
  return 'PaymentCommitmentDto(impuesto: $impuesto, renta: $renta, periodo: $periodo, tipoDocumento: $tipoDocumento, nroDocumento: $nroDocumento, concepto: $concepto, fechaVencimiento: $fechaVencimiento, fechaOperacion: $fechaOperacion, origen: $origen, monto: $monto, situacion: $situacion, idDocumentoOrigen: $idDocumentoOrigen, noExpediente: $noExpediente, idCompromiso: $idCompromiso)';
}


}

/// @nodoc
abstract mixin class $PaymentCommitmentDtoCopyWith<$Res>  {
  factory $PaymentCommitmentDtoCopyWith(PaymentCommitmentDto value, $Res Function(PaymentCommitmentDto) _then) = _$PaymentCommitmentDtoCopyWithImpl;
@useResult
$Res call({
 String? impuesto, String? renta, String? periodo, String? tipoDocumento, String? nroDocumento, String? concepto, String? fechaVencimiento, String? fechaOperacion, String? origen, num? monto, String? situacion, int? idDocumentoOrigen, String? noExpediente, int? idCompromiso
});




}
/// @nodoc
class _$PaymentCommitmentDtoCopyWithImpl<$Res>
    implements $PaymentCommitmentDtoCopyWith<$Res> {
  _$PaymentCommitmentDtoCopyWithImpl(this._self, this._then);

  final PaymentCommitmentDto _self;
  final $Res Function(PaymentCommitmentDto) _then;

/// Create a copy of PaymentCommitmentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? periodo = freezed,Object? tipoDocumento = freezed,Object? nroDocumento = freezed,Object? concepto = freezed,Object? fechaVencimiento = freezed,Object? fechaOperacion = freezed,Object? origen = freezed,Object? monto = freezed,Object? situacion = freezed,Object? idDocumentoOrigen = freezed,Object? noExpediente = freezed,Object? idCompromiso = freezed,}) {
  return _then(_self.copyWith(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,tipoDocumento: freezed == tipoDocumento ? _self.tipoDocumento : tipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,concepto: freezed == concepto ? _self.concepto : concepto // ignore: cast_nullable_to_non_nullable
as String?,fechaVencimiento: freezed == fechaVencimiento ? _self.fechaVencimiento : fechaVencimiento // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,origen: freezed == origen ? _self.origen : origen // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,situacion: freezed == situacion ? _self.situacion : situacion // ignore: cast_nullable_to_non_nullable
as String?,idDocumentoOrigen: freezed == idDocumentoOrigen ? _self.idDocumentoOrigen : idDocumentoOrigen // ignore: cast_nullable_to_non_nullable
as int?,noExpediente: freezed == noExpediente ? _self.noExpediente : noExpediente // ignore: cast_nullable_to_non_nullable
as String?,idCompromiso: freezed == idCompromiso ? _self.idCompromiso : idCompromiso // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentCommitmentDto].
extension PaymentCommitmentDtoPatterns on PaymentCommitmentDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentCommitmentDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentCommitmentDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentCommitmentDto value)  $default,){
final _that = this;
switch (_that) {
case _PaymentCommitmentDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentCommitmentDto value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentCommitmentDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? nroDocumento,  String? concepto,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  int? idDocumentoOrigen,  String? noExpediente,  int? idCompromiso)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentCommitmentDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.nroDocumento,_that.concepto,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.idDocumentoOrigen,_that.noExpediente,_that.idCompromiso);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? nroDocumento,  String? concepto,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  int? idDocumentoOrigen,  String? noExpediente,  int? idCompromiso)  $default,) {final _that = this;
switch (_that) {
case _PaymentCommitmentDto():
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.nroDocumento,_that.concepto,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.idDocumentoOrigen,_that.noExpediente,_that.idCompromiso);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? nroDocumento,  String? concepto,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  int? idDocumentoOrigen,  String? noExpediente,  int? idCompromiso)?  $default,) {final _that = this;
switch (_that) {
case _PaymentCommitmentDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.nroDocumento,_that.concepto,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.idDocumentoOrigen,_that.noExpediente,_that.idCompromiso);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentCommitmentDto implements PaymentCommitmentDto {
  const _PaymentCommitmentDto({this.impuesto, this.renta, this.periodo, this.tipoDocumento, this.nroDocumento, this.concepto, this.fechaVencimiento, this.fechaOperacion, this.origen, this.monto, this.situacion, this.idDocumentoOrigen, this.noExpediente, this.idCompromiso});
  factory _PaymentCommitmentDto.fromJson(Map<String, dynamic> json) => _$PaymentCommitmentDtoFromJson(json);

/// Codigo de impuesto ("30").
@override final  String? impuesto;
/// Nombre corto del impuesto ("IVA").
@override final  String? renta;
/// Periodo `MM/YYYY` ("02/2026").
@override final  String? periodo;
/// Tipo de documento ("Pago Declaracion").
@override final  String? tipoDocumento;
/// Numero de documento ("2600000101").
@override final  String? nroDocumento;
/// Concepto ("TOTAL A PAGAR IVA").
@override final  String? concepto;
/// Vencimiento, ISO `yyyy-MM-dd`.
@override final  String? fechaVencimiento;
/// Fecha de operacion, ISO `yyyy-MM-dd`.
@override final  String? fechaOperacion;
/// Canal de origen ("Internet").
@override final  String? origen;
/// Importe en bolivares vigentes.
@override final  num? monto;
/// Situacion en texto libre, sin codigo
/// ("Porcion:  1/1 Pendiente De Cancelacion - Vencido").
@override final  String? situacion;
/// Id del documento de origen.
@override final  int? idDocumentoOrigen;
/// Numero de expediente.
@override final  String? noExpediente;
/// Id del compromiso.
@override final  int? idCompromiso;

/// Create a copy of PaymentCommitmentDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentCommitmentDtoCopyWith<_PaymentCommitmentDto> get copyWith => __$PaymentCommitmentDtoCopyWithImpl<_PaymentCommitmentDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentCommitmentDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentCommitmentDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.tipoDocumento, tipoDocumento) || other.tipoDocumento == tipoDocumento)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.concepto, concepto) || other.concepto == concepto)&&(identical(other.fechaVencimiento, fechaVencimiento) || other.fechaVencimiento == fechaVencimiento)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.origen, origen) || other.origen == origen)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.situacion, situacion) || other.situacion == situacion)&&(identical(other.idDocumentoOrigen, idDocumentoOrigen) || other.idDocumentoOrigen == idDocumentoOrigen)&&(identical(other.noExpediente, noExpediente) || other.noExpediente == noExpediente)&&(identical(other.idCompromiso, idCompromiso) || other.idCompromiso == idCompromiso));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impuesto,renta,periodo,tipoDocumento,nroDocumento,concepto,fechaVencimiento,fechaOperacion,origen,monto,situacion,idDocumentoOrigen,noExpediente,idCompromiso);

@override
String toString() {
  return 'PaymentCommitmentDto(impuesto: $impuesto, renta: $renta, periodo: $periodo, tipoDocumento: $tipoDocumento, nroDocumento: $nroDocumento, concepto: $concepto, fechaVencimiento: $fechaVencimiento, fechaOperacion: $fechaOperacion, origen: $origen, monto: $monto, situacion: $situacion, idDocumentoOrigen: $idDocumentoOrigen, noExpediente: $noExpediente, idCompromiso: $idCompromiso)';
}


}

/// @nodoc
abstract mixin class _$PaymentCommitmentDtoCopyWith<$Res> implements $PaymentCommitmentDtoCopyWith<$Res> {
  factory _$PaymentCommitmentDtoCopyWith(_PaymentCommitmentDto value, $Res Function(_PaymentCommitmentDto) _then) = __$PaymentCommitmentDtoCopyWithImpl;
@override @useResult
$Res call({
 String? impuesto, String? renta, String? periodo, String? tipoDocumento, String? nroDocumento, String? concepto, String? fechaVencimiento, String? fechaOperacion, String? origen, num? monto, String? situacion, int? idDocumentoOrigen, String? noExpediente, int? idCompromiso
});




}
/// @nodoc
class __$PaymentCommitmentDtoCopyWithImpl<$Res>
    implements _$PaymentCommitmentDtoCopyWith<$Res> {
  __$PaymentCommitmentDtoCopyWithImpl(this._self, this._then);

  final _PaymentCommitmentDto _self;
  final $Res Function(_PaymentCommitmentDto) _then;

/// Create a copy of PaymentCommitmentDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? periodo = freezed,Object? tipoDocumento = freezed,Object? nroDocumento = freezed,Object? concepto = freezed,Object? fechaVencimiento = freezed,Object? fechaOperacion = freezed,Object? origen = freezed,Object? monto = freezed,Object? situacion = freezed,Object? idDocumentoOrigen = freezed,Object? noExpediente = freezed,Object? idCompromiso = freezed,}) {
  return _then(_PaymentCommitmentDto(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,tipoDocumento: freezed == tipoDocumento ? _self.tipoDocumento : tipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,concepto: freezed == concepto ? _self.concepto : concepto // ignore: cast_nullable_to_non_nullable
as String?,fechaVencimiento: freezed == fechaVencimiento ? _self.fechaVencimiento : fechaVencimiento // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,origen: freezed == origen ? _self.origen : origen // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,situacion: freezed == situacion ? _self.situacion : situacion // ignore: cast_nullable_to_non_nullable
as String?,idDocumentoOrigen: freezed == idDocumentoOrigen ? _self.idDocumentoOrigen : idDocumentoOrigen // ignore: cast_nullable_to_non_nullable
as int?,noExpediente: freezed == noExpediente ? _self.noExpediente : noExpediente // ignore: cast_nullable_to_non_nullable
as String?,idCompromiso: freezed == idCompromiso ? _self.idCompromiso : idCompromiso // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$AccountTransactionDto {

/// Codigo de impuesto ("30").
 String? get impuesto;/// Nombre corto del impuesto ("IVA").
 String? get renta;/// Periodo `MM/YYYY`.
 String? get periodo;/// Tipo de documento ("Declaracion").
 String? get tipoDocumento;/// Codigo del tipo de documento ("00").
 String? get codTipoDocumento;/// Numero de documento.
 String? get nroDocumento;/// Concepto ("Total A Pagar Iva").
 String? get concepto;/// Codigo del concepto ("1628").
 String? get codConcepto;/// Descripcion larga del movimiento.
 String? get descripcionTransaccion;/// Vencimiento, ISO `yyyy-MM-dd`.
 String? get fechaVencimiento;/// Fecha de operacion, ISO `yyyy-MM-dd`.
 String? get fechaOperacion;/// Canal de origen ("Internet").
 String? get origen;/// Importe en bolivares vigentes.
 num? get monto;/// Situacion en texto ("Conciliado").
 String? get situacion;/// Codigo de situacion: `00` pendiente de conciliacion, `20` conciliado.
 String? get codSituacion;/// Id del documento de origen.
 int? get idDocumentoOrigen;/// Id de origen de la transaccion.
 int? get idOrigen;/// Naturaleza del movimiento ("DB").
 String? get naturaleza;/// Numero de expediente.
 String? get noExpediente;/// Si la fila ofrece numero de certificado. Lo deriva el backend.
 bool? get mostrarNumeroCertificado;
/// Create a copy of AccountTransactionDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountTransactionDtoCopyWith<AccountTransactionDto> get copyWith => _$AccountTransactionDtoCopyWithImpl<AccountTransactionDto>(this as AccountTransactionDto, _$identity);

  /// Serializes this AccountTransactionDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountTransactionDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.tipoDocumento, tipoDocumento) || other.tipoDocumento == tipoDocumento)&&(identical(other.codTipoDocumento, codTipoDocumento) || other.codTipoDocumento == codTipoDocumento)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.concepto, concepto) || other.concepto == concepto)&&(identical(other.codConcepto, codConcepto) || other.codConcepto == codConcepto)&&(identical(other.descripcionTransaccion, descripcionTransaccion) || other.descripcionTransaccion == descripcionTransaccion)&&(identical(other.fechaVencimiento, fechaVencimiento) || other.fechaVencimiento == fechaVencimiento)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.origen, origen) || other.origen == origen)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.situacion, situacion) || other.situacion == situacion)&&(identical(other.codSituacion, codSituacion) || other.codSituacion == codSituacion)&&(identical(other.idDocumentoOrigen, idDocumentoOrigen) || other.idDocumentoOrigen == idDocumentoOrigen)&&(identical(other.idOrigen, idOrigen) || other.idOrigen == idOrigen)&&(identical(other.naturaleza, naturaleza) || other.naturaleza == naturaleza)&&(identical(other.noExpediente, noExpediente) || other.noExpediente == noExpediente)&&(identical(other.mostrarNumeroCertificado, mostrarNumeroCertificado) || other.mostrarNumeroCertificado == mostrarNumeroCertificado));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,impuesto,renta,periodo,tipoDocumento,codTipoDocumento,nroDocumento,concepto,codConcepto,descripcionTransaccion,fechaVencimiento,fechaOperacion,origen,monto,situacion,codSituacion,idDocumentoOrigen,idOrigen,naturaleza,noExpediente,mostrarNumeroCertificado]);

@override
String toString() {
  return 'AccountTransactionDto(impuesto: $impuesto, renta: $renta, periodo: $periodo, tipoDocumento: $tipoDocumento, codTipoDocumento: $codTipoDocumento, nroDocumento: $nroDocumento, concepto: $concepto, codConcepto: $codConcepto, descripcionTransaccion: $descripcionTransaccion, fechaVencimiento: $fechaVencimiento, fechaOperacion: $fechaOperacion, origen: $origen, monto: $monto, situacion: $situacion, codSituacion: $codSituacion, idDocumentoOrigen: $idDocumentoOrigen, idOrigen: $idOrigen, naturaleza: $naturaleza, noExpediente: $noExpediente, mostrarNumeroCertificado: $mostrarNumeroCertificado)';
}


}

/// @nodoc
abstract mixin class $AccountTransactionDtoCopyWith<$Res>  {
  factory $AccountTransactionDtoCopyWith(AccountTransactionDto value, $Res Function(AccountTransactionDto) _then) = _$AccountTransactionDtoCopyWithImpl;
@useResult
$Res call({
 String? impuesto, String? renta, String? periodo, String? tipoDocumento, String? codTipoDocumento, String? nroDocumento, String? concepto, String? codConcepto, String? descripcionTransaccion, String? fechaVencimiento, String? fechaOperacion, String? origen, num? monto, String? situacion, String? codSituacion, int? idDocumentoOrigen, int? idOrigen, String? naturaleza, String? noExpediente, bool? mostrarNumeroCertificado
});




}
/// @nodoc
class _$AccountTransactionDtoCopyWithImpl<$Res>
    implements $AccountTransactionDtoCopyWith<$Res> {
  _$AccountTransactionDtoCopyWithImpl(this._self, this._then);

  final AccountTransactionDto _self;
  final $Res Function(AccountTransactionDto) _then;

/// Create a copy of AccountTransactionDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? periodo = freezed,Object? tipoDocumento = freezed,Object? codTipoDocumento = freezed,Object? nroDocumento = freezed,Object? concepto = freezed,Object? codConcepto = freezed,Object? descripcionTransaccion = freezed,Object? fechaVencimiento = freezed,Object? fechaOperacion = freezed,Object? origen = freezed,Object? monto = freezed,Object? situacion = freezed,Object? codSituacion = freezed,Object? idDocumentoOrigen = freezed,Object? idOrigen = freezed,Object? naturaleza = freezed,Object? noExpediente = freezed,Object? mostrarNumeroCertificado = freezed,}) {
  return _then(_self.copyWith(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,tipoDocumento: freezed == tipoDocumento ? _self.tipoDocumento : tipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,codTipoDocumento: freezed == codTipoDocumento ? _self.codTipoDocumento : codTipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,concepto: freezed == concepto ? _self.concepto : concepto // ignore: cast_nullable_to_non_nullable
as String?,codConcepto: freezed == codConcepto ? _self.codConcepto : codConcepto // ignore: cast_nullable_to_non_nullable
as String?,descripcionTransaccion: freezed == descripcionTransaccion ? _self.descripcionTransaccion : descripcionTransaccion // ignore: cast_nullable_to_non_nullable
as String?,fechaVencimiento: freezed == fechaVencimiento ? _self.fechaVencimiento : fechaVencimiento // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,origen: freezed == origen ? _self.origen : origen // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,situacion: freezed == situacion ? _self.situacion : situacion // ignore: cast_nullable_to_non_nullable
as String?,codSituacion: freezed == codSituacion ? _self.codSituacion : codSituacion // ignore: cast_nullable_to_non_nullable
as String?,idDocumentoOrigen: freezed == idDocumentoOrigen ? _self.idDocumentoOrigen : idDocumentoOrigen // ignore: cast_nullable_to_non_nullable
as int?,idOrigen: freezed == idOrigen ? _self.idOrigen : idOrigen // ignore: cast_nullable_to_non_nullable
as int?,naturaleza: freezed == naturaleza ? _self.naturaleza : naturaleza // ignore: cast_nullable_to_non_nullable
as String?,noExpediente: freezed == noExpediente ? _self.noExpediente : noExpediente // ignore: cast_nullable_to_non_nullable
as String?,mostrarNumeroCertificado: freezed == mostrarNumeroCertificado ? _self.mostrarNumeroCertificado : mostrarNumeroCertificado // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountTransactionDto].
extension AccountTransactionDtoPatterns on AccountTransactionDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountTransactionDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountTransactionDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountTransactionDto value)  $default,){
final _that = this;
switch (_that) {
case _AccountTransactionDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountTransactionDto value)?  $default,){
final _that = this;
switch (_that) {
case _AccountTransactionDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? codTipoDocumento,  String? nroDocumento,  String? concepto,  String? codConcepto,  String? descripcionTransaccion,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  String? codSituacion,  int? idDocumentoOrigen,  int? idOrigen,  String? naturaleza,  String? noExpediente,  bool? mostrarNumeroCertificado)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountTransactionDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.codTipoDocumento,_that.nroDocumento,_that.concepto,_that.codConcepto,_that.descripcionTransaccion,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.codSituacion,_that.idDocumentoOrigen,_that.idOrigen,_that.naturaleza,_that.noExpediente,_that.mostrarNumeroCertificado);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? codTipoDocumento,  String? nroDocumento,  String? concepto,  String? codConcepto,  String? descripcionTransaccion,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  String? codSituacion,  int? idDocumentoOrigen,  int? idOrigen,  String? naturaleza,  String? noExpediente,  bool? mostrarNumeroCertificado)  $default,) {final _that = this;
switch (_that) {
case _AccountTransactionDto():
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.codTipoDocumento,_that.nroDocumento,_that.concepto,_that.codConcepto,_that.descripcionTransaccion,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.codSituacion,_that.idDocumentoOrigen,_that.idOrigen,_that.naturaleza,_that.noExpediente,_that.mostrarNumeroCertificado);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? impuesto,  String? renta,  String? periodo,  String? tipoDocumento,  String? codTipoDocumento,  String? nroDocumento,  String? concepto,  String? codConcepto,  String? descripcionTransaccion,  String? fechaVencimiento,  String? fechaOperacion,  String? origen,  num? monto,  String? situacion,  String? codSituacion,  int? idDocumentoOrigen,  int? idOrigen,  String? naturaleza,  String? noExpediente,  bool? mostrarNumeroCertificado)?  $default,) {final _that = this;
switch (_that) {
case _AccountTransactionDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.periodo,_that.tipoDocumento,_that.codTipoDocumento,_that.nroDocumento,_that.concepto,_that.codConcepto,_that.descripcionTransaccion,_that.fechaVencimiento,_that.fechaOperacion,_that.origen,_that.monto,_that.situacion,_that.codSituacion,_that.idDocumentoOrigen,_that.idOrigen,_that.naturaleza,_that.noExpediente,_that.mostrarNumeroCertificado);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AccountTransactionDto implements AccountTransactionDto {
  const _AccountTransactionDto({this.impuesto, this.renta, this.periodo, this.tipoDocumento, this.codTipoDocumento, this.nroDocumento, this.concepto, this.codConcepto, this.descripcionTransaccion, this.fechaVencimiento, this.fechaOperacion, this.origen, this.monto, this.situacion, this.codSituacion, this.idDocumentoOrigen, this.idOrigen, this.naturaleza, this.noExpediente, this.mostrarNumeroCertificado});
  factory _AccountTransactionDto.fromJson(Map<String, dynamic> json) => _$AccountTransactionDtoFromJson(json);

/// Codigo de impuesto ("30").
@override final  String? impuesto;
/// Nombre corto del impuesto ("IVA").
@override final  String? renta;
/// Periodo `MM/YYYY`.
@override final  String? periodo;
/// Tipo de documento ("Declaracion").
@override final  String? tipoDocumento;
/// Codigo del tipo de documento ("00").
@override final  String? codTipoDocumento;
/// Numero de documento.
@override final  String? nroDocumento;
/// Concepto ("Total A Pagar Iva").
@override final  String? concepto;
/// Codigo del concepto ("1628").
@override final  String? codConcepto;
/// Descripcion larga del movimiento.
@override final  String? descripcionTransaccion;
/// Vencimiento, ISO `yyyy-MM-dd`.
@override final  String? fechaVencimiento;
/// Fecha de operacion, ISO `yyyy-MM-dd`.
@override final  String? fechaOperacion;
/// Canal de origen ("Internet").
@override final  String? origen;
/// Importe en bolivares vigentes.
@override final  num? monto;
/// Situacion en texto ("Conciliado").
@override final  String? situacion;
/// Codigo de situacion: `00` pendiente de conciliacion, `20` conciliado.
@override final  String? codSituacion;
/// Id del documento de origen.
@override final  int? idDocumentoOrigen;
/// Id de origen de la transaccion.
@override final  int? idOrigen;
/// Naturaleza del movimiento ("DB").
@override final  String? naturaleza;
/// Numero de expediente.
@override final  String? noExpediente;
/// Si la fila ofrece numero de certificado. Lo deriva el backend.
@override final  bool? mostrarNumeroCertificado;

/// Create a copy of AccountTransactionDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountTransactionDtoCopyWith<_AccountTransactionDto> get copyWith => __$AccountTransactionDtoCopyWithImpl<_AccountTransactionDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountTransactionDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountTransactionDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.tipoDocumento, tipoDocumento) || other.tipoDocumento == tipoDocumento)&&(identical(other.codTipoDocumento, codTipoDocumento) || other.codTipoDocumento == codTipoDocumento)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.concepto, concepto) || other.concepto == concepto)&&(identical(other.codConcepto, codConcepto) || other.codConcepto == codConcepto)&&(identical(other.descripcionTransaccion, descripcionTransaccion) || other.descripcionTransaccion == descripcionTransaccion)&&(identical(other.fechaVencimiento, fechaVencimiento) || other.fechaVencimiento == fechaVencimiento)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.origen, origen) || other.origen == origen)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.situacion, situacion) || other.situacion == situacion)&&(identical(other.codSituacion, codSituacion) || other.codSituacion == codSituacion)&&(identical(other.idDocumentoOrigen, idDocumentoOrigen) || other.idDocumentoOrigen == idDocumentoOrigen)&&(identical(other.idOrigen, idOrigen) || other.idOrigen == idOrigen)&&(identical(other.naturaleza, naturaleza) || other.naturaleza == naturaleza)&&(identical(other.noExpediente, noExpediente) || other.noExpediente == noExpediente)&&(identical(other.mostrarNumeroCertificado, mostrarNumeroCertificado) || other.mostrarNumeroCertificado == mostrarNumeroCertificado));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,impuesto,renta,periodo,tipoDocumento,codTipoDocumento,nroDocumento,concepto,codConcepto,descripcionTransaccion,fechaVencimiento,fechaOperacion,origen,monto,situacion,codSituacion,idDocumentoOrigen,idOrigen,naturaleza,noExpediente,mostrarNumeroCertificado]);

@override
String toString() {
  return 'AccountTransactionDto(impuesto: $impuesto, renta: $renta, periodo: $periodo, tipoDocumento: $tipoDocumento, codTipoDocumento: $codTipoDocumento, nroDocumento: $nroDocumento, concepto: $concepto, codConcepto: $codConcepto, descripcionTransaccion: $descripcionTransaccion, fechaVencimiento: $fechaVencimiento, fechaOperacion: $fechaOperacion, origen: $origen, monto: $monto, situacion: $situacion, codSituacion: $codSituacion, idDocumentoOrigen: $idDocumentoOrigen, idOrigen: $idOrigen, naturaleza: $naturaleza, noExpediente: $noExpediente, mostrarNumeroCertificado: $mostrarNumeroCertificado)';
}


}

/// @nodoc
abstract mixin class _$AccountTransactionDtoCopyWith<$Res> implements $AccountTransactionDtoCopyWith<$Res> {
  factory _$AccountTransactionDtoCopyWith(_AccountTransactionDto value, $Res Function(_AccountTransactionDto) _then) = __$AccountTransactionDtoCopyWithImpl;
@override @useResult
$Res call({
 String? impuesto, String? renta, String? periodo, String? tipoDocumento, String? codTipoDocumento, String? nroDocumento, String? concepto, String? codConcepto, String? descripcionTransaccion, String? fechaVencimiento, String? fechaOperacion, String? origen, num? monto, String? situacion, String? codSituacion, int? idDocumentoOrigen, int? idOrigen, String? naturaleza, String? noExpediente, bool? mostrarNumeroCertificado
});




}
/// @nodoc
class __$AccountTransactionDtoCopyWithImpl<$Res>
    implements _$AccountTransactionDtoCopyWith<$Res> {
  __$AccountTransactionDtoCopyWithImpl(this._self, this._then);

  final _AccountTransactionDto _self;
  final $Res Function(_AccountTransactionDto) _then;

/// Create a copy of AccountTransactionDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? periodo = freezed,Object? tipoDocumento = freezed,Object? codTipoDocumento = freezed,Object? nroDocumento = freezed,Object? concepto = freezed,Object? codConcepto = freezed,Object? descripcionTransaccion = freezed,Object? fechaVencimiento = freezed,Object? fechaOperacion = freezed,Object? origen = freezed,Object? monto = freezed,Object? situacion = freezed,Object? codSituacion = freezed,Object? idDocumentoOrigen = freezed,Object? idOrigen = freezed,Object? naturaleza = freezed,Object? noExpediente = freezed,Object? mostrarNumeroCertificado = freezed,}) {
  return _then(_AccountTransactionDto(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,tipoDocumento: freezed == tipoDocumento ? _self.tipoDocumento : tipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,codTipoDocumento: freezed == codTipoDocumento ? _self.codTipoDocumento : codTipoDocumento // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,concepto: freezed == concepto ? _self.concepto : concepto // ignore: cast_nullable_to_non_nullable
as String?,codConcepto: freezed == codConcepto ? _self.codConcepto : codConcepto // ignore: cast_nullable_to_non_nullable
as String?,descripcionTransaccion: freezed == descripcionTransaccion ? _self.descripcionTransaccion : descripcionTransaccion // ignore: cast_nullable_to_non_nullable
as String?,fechaVencimiento: freezed == fechaVencimiento ? _self.fechaVencimiento : fechaVencimiento // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,origen: freezed == origen ? _self.origen : origen // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,situacion: freezed == situacion ? _self.situacion : situacion // ignore: cast_nullable_to_non_nullable
as String?,codSituacion: freezed == codSituacion ? _self.codSituacion : codSituacion // ignore: cast_nullable_to_non_nullable
as String?,idDocumentoOrigen: freezed == idDocumentoOrigen ? _self.idDocumentoOrigen : idDocumentoOrigen // ignore: cast_nullable_to_non_nullable
as int?,idOrigen: freezed == idOrigen ? _self.idOrigen : idOrigen // ignore: cast_nullable_to_non_nullable
as int?,naturaleza: freezed == naturaleza ? _self.naturaleza : naturaleza // ignore: cast_nullable_to_non_nullable
as String?,noExpediente: freezed == noExpediente ? _self.noExpediente : noExpediente // ignore: cast_nullable_to_non_nullable
as String?,mostrarNumeroCertificado: freezed == mostrarNumeroCertificado ? _self.mostrarNumeroCertificado : mostrarNumeroCertificado // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$UnreconciledPaymentDto {

/// Codigo de impuesto.
 String? get impuesto;/// Nombre corto del impuesto.
 String? get renta;/// Numero de documento.
 String? get nroDocumento;/// Periodo `MM/YYYY`.
 String? get periodo;/// Fecha de recaudacion, ISO `yyyy-MM-dd`.
 String? get fechaRecaudacion;/// Fecha de operacion, ISO `yyyy-MM-dd`.
 String? get fechaOperacion;/// Importe en bolivares vigentes.
 num? get monto;/// Descripcion del pago.
 String? get descripcion;/// Codigo del banco del pago (`191`), o `null` si el pago no tiene
/// banco. Desde T6 (develop, 2026-12).
 int? get codigoBanco;/// Nombre del banco, en mayusculas
/// («BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA, S.A)»), o `null`.
 String? get nombreBanco;
/// Create a copy of UnreconciledPaymentDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UnreconciledPaymentDtoCopyWith<UnreconciledPaymentDto> get copyWith => _$UnreconciledPaymentDtoCopyWithImpl<UnreconciledPaymentDto>(this as UnreconciledPaymentDto, _$identity);

  /// Serializes this UnreconciledPaymentDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UnreconciledPaymentDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.fechaRecaudacion, fechaRecaudacion) || other.fechaRecaudacion == fechaRecaudacion)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.descripcion, descripcion) || other.descripcion == descripcion)&&(identical(other.codigoBanco, codigoBanco) || other.codigoBanco == codigoBanco)&&(identical(other.nombreBanco, nombreBanco) || other.nombreBanco == nombreBanco));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impuesto,renta,nroDocumento,periodo,fechaRecaudacion,fechaOperacion,monto,descripcion,codigoBanco,nombreBanco);

@override
String toString() {
  return 'UnreconciledPaymentDto(impuesto: $impuesto, renta: $renta, nroDocumento: $nroDocumento, periodo: $periodo, fechaRecaudacion: $fechaRecaudacion, fechaOperacion: $fechaOperacion, monto: $monto, descripcion: $descripcion, codigoBanco: $codigoBanco, nombreBanco: $nombreBanco)';
}


}

/// @nodoc
abstract mixin class $UnreconciledPaymentDtoCopyWith<$Res>  {
  factory $UnreconciledPaymentDtoCopyWith(UnreconciledPaymentDto value, $Res Function(UnreconciledPaymentDto) _then) = _$UnreconciledPaymentDtoCopyWithImpl;
@useResult
$Res call({
 String? impuesto, String? renta, String? nroDocumento, String? periodo, String? fechaRecaudacion, String? fechaOperacion, num? monto, String? descripcion, int? codigoBanco, String? nombreBanco
});




}
/// @nodoc
class _$UnreconciledPaymentDtoCopyWithImpl<$Res>
    implements $UnreconciledPaymentDtoCopyWith<$Res> {
  _$UnreconciledPaymentDtoCopyWithImpl(this._self, this._then);

  final UnreconciledPaymentDto _self;
  final $Res Function(UnreconciledPaymentDto) _then;

/// Create a copy of UnreconciledPaymentDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? nroDocumento = freezed,Object? periodo = freezed,Object? fechaRecaudacion = freezed,Object? fechaOperacion = freezed,Object? monto = freezed,Object? descripcion = freezed,Object? codigoBanco = freezed,Object? nombreBanco = freezed,}) {
  return _then(_self.copyWith(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,fechaRecaudacion: freezed == fechaRecaudacion ? _self.fechaRecaudacion : fechaRecaudacion // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,descripcion: freezed == descripcion ? _self.descripcion : descripcion // ignore: cast_nullable_to_non_nullable
as String?,codigoBanco: freezed == codigoBanco ? _self.codigoBanco : codigoBanco // ignore: cast_nullable_to_non_nullable
as int?,nombreBanco: freezed == nombreBanco ? _self.nombreBanco : nombreBanco // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UnreconciledPaymentDto].
extension UnreconciledPaymentDtoPatterns on UnreconciledPaymentDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UnreconciledPaymentDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UnreconciledPaymentDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UnreconciledPaymentDto value)  $default,){
final _that = this;
switch (_that) {
case _UnreconciledPaymentDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UnreconciledPaymentDto value)?  $default,){
final _that = this;
switch (_that) {
case _UnreconciledPaymentDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? nroDocumento,  String? periodo,  String? fechaRecaudacion,  String? fechaOperacion,  num? monto,  String? descripcion,  int? codigoBanco,  String? nombreBanco)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UnreconciledPaymentDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.nroDocumento,_that.periodo,_that.fechaRecaudacion,_that.fechaOperacion,_that.monto,_that.descripcion,_that.codigoBanco,_that.nombreBanco);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? impuesto,  String? renta,  String? nroDocumento,  String? periodo,  String? fechaRecaudacion,  String? fechaOperacion,  num? monto,  String? descripcion,  int? codigoBanco,  String? nombreBanco)  $default,) {final _that = this;
switch (_that) {
case _UnreconciledPaymentDto():
return $default(_that.impuesto,_that.renta,_that.nroDocumento,_that.periodo,_that.fechaRecaudacion,_that.fechaOperacion,_that.monto,_that.descripcion,_that.codigoBanco,_that.nombreBanco);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? impuesto,  String? renta,  String? nroDocumento,  String? periodo,  String? fechaRecaudacion,  String? fechaOperacion,  num? monto,  String? descripcion,  int? codigoBanco,  String? nombreBanco)?  $default,) {final _that = this;
switch (_that) {
case _UnreconciledPaymentDto() when $default != null:
return $default(_that.impuesto,_that.renta,_that.nroDocumento,_that.periodo,_that.fechaRecaudacion,_that.fechaOperacion,_that.monto,_that.descripcion,_that.codigoBanco,_that.nombreBanco);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UnreconciledPaymentDto implements UnreconciledPaymentDto {
  const _UnreconciledPaymentDto({this.impuesto, this.renta, this.nroDocumento, this.periodo, this.fechaRecaudacion, this.fechaOperacion, this.monto, this.descripcion, this.codigoBanco, this.nombreBanco});
  factory _UnreconciledPaymentDto.fromJson(Map<String, dynamic> json) => _$UnreconciledPaymentDtoFromJson(json);

/// Codigo de impuesto.
@override final  String? impuesto;
/// Nombre corto del impuesto.
@override final  String? renta;
/// Numero de documento.
@override final  String? nroDocumento;
/// Periodo `MM/YYYY`.
@override final  String? periodo;
/// Fecha de recaudacion, ISO `yyyy-MM-dd`.
@override final  String? fechaRecaudacion;
/// Fecha de operacion, ISO `yyyy-MM-dd`.
@override final  String? fechaOperacion;
/// Importe en bolivares vigentes.
@override final  num? monto;
/// Descripcion del pago.
@override final  String? descripcion;
/// Codigo del banco del pago (`191`), o `null` si el pago no tiene
/// banco. Desde T6 (develop, 2026-12).
@override final  int? codigoBanco;
/// Nombre del banco, en mayusculas
/// («BANCO NACIONAL DE CREDITO C.A. (TEQUENDAMA, S.A)»), o `null`.
@override final  String? nombreBanco;

/// Create a copy of UnreconciledPaymentDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UnreconciledPaymentDtoCopyWith<_UnreconciledPaymentDto> get copyWith => __$UnreconciledPaymentDtoCopyWithImpl<_UnreconciledPaymentDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UnreconciledPaymentDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UnreconciledPaymentDto&&(identical(other.impuesto, impuesto) || other.impuesto == impuesto)&&(identical(other.renta, renta) || other.renta == renta)&&(identical(other.nroDocumento, nroDocumento) || other.nroDocumento == nroDocumento)&&(identical(other.periodo, periodo) || other.periodo == periodo)&&(identical(other.fechaRecaudacion, fechaRecaudacion) || other.fechaRecaudacion == fechaRecaudacion)&&(identical(other.fechaOperacion, fechaOperacion) || other.fechaOperacion == fechaOperacion)&&(identical(other.monto, monto) || other.monto == monto)&&(identical(other.descripcion, descripcion) || other.descripcion == descripcion)&&(identical(other.codigoBanco, codigoBanco) || other.codigoBanco == codigoBanco)&&(identical(other.nombreBanco, nombreBanco) || other.nombreBanco == nombreBanco));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impuesto,renta,nroDocumento,periodo,fechaRecaudacion,fechaOperacion,monto,descripcion,codigoBanco,nombreBanco);

@override
String toString() {
  return 'UnreconciledPaymentDto(impuesto: $impuesto, renta: $renta, nroDocumento: $nroDocumento, periodo: $periodo, fechaRecaudacion: $fechaRecaudacion, fechaOperacion: $fechaOperacion, monto: $monto, descripcion: $descripcion, codigoBanco: $codigoBanco, nombreBanco: $nombreBanco)';
}


}

/// @nodoc
abstract mixin class _$UnreconciledPaymentDtoCopyWith<$Res> implements $UnreconciledPaymentDtoCopyWith<$Res> {
  factory _$UnreconciledPaymentDtoCopyWith(_UnreconciledPaymentDto value, $Res Function(_UnreconciledPaymentDto) _then) = __$UnreconciledPaymentDtoCopyWithImpl;
@override @useResult
$Res call({
 String? impuesto, String? renta, String? nroDocumento, String? periodo, String? fechaRecaudacion, String? fechaOperacion, num? monto, String? descripcion, int? codigoBanco, String? nombreBanco
});




}
/// @nodoc
class __$UnreconciledPaymentDtoCopyWithImpl<$Res>
    implements _$UnreconciledPaymentDtoCopyWith<$Res> {
  __$UnreconciledPaymentDtoCopyWithImpl(this._self, this._then);

  final _UnreconciledPaymentDto _self;
  final $Res Function(_UnreconciledPaymentDto) _then;

/// Create a copy of UnreconciledPaymentDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impuesto = freezed,Object? renta = freezed,Object? nroDocumento = freezed,Object? periodo = freezed,Object? fechaRecaudacion = freezed,Object? fechaOperacion = freezed,Object? monto = freezed,Object? descripcion = freezed,Object? codigoBanco = freezed,Object? nombreBanco = freezed,}) {
  return _then(_UnreconciledPaymentDto(
impuesto: freezed == impuesto ? _self.impuesto : impuesto // ignore: cast_nullable_to_non_nullable
as String?,renta: freezed == renta ? _self.renta : renta // ignore: cast_nullable_to_non_nullable
as String?,nroDocumento: freezed == nroDocumento ? _self.nroDocumento : nroDocumento // ignore: cast_nullable_to_non_nullable
as String?,periodo: freezed == periodo ? _self.periodo : periodo // ignore: cast_nullable_to_non_nullable
as String?,fechaRecaudacion: freezed == fechaRecaudacion ? _self.fechaRecaudacion : fechaRecaudacion // ignore: cast_nullable_to_non_nullable
as String?,fechaOperacion: freezed == fechaOperacion ? _self.fechaOperacion : fechaOperacion // ignore: cast_nullable_to_non_nullable
as String?,monto: freezed == monto ? _self.monto : monto // ignore: cast_nullable_to_non_nullable
as num?,descripcion: freezed == descripcion ? _self.descripcion : descripcion // ignore: cast_nullable_to_non_nullable
as String?,codigoBanco: freezed == codigoBanco ? _self.codigoBanco : codigoBanco // ignore: cast_nullable_to_non_nullable
as int?,nombreBanco: freezed == nombreBanco ? _self.nombreBanco : nombreBanco // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
