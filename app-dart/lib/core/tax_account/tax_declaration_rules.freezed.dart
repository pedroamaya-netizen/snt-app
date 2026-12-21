// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tax_declaration_rules.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FiledDeclaration {

/// Id estable en la app ("declaracion-30-2600001119").
 String get id;/// "IVA — Período agosto 2026" o "ISLR — Ejercicio 2025".
 String get title;/// Estado segun lo que habia que pagar.
 DeclarationPaymentState get paymentState;/// Bolivares por pagar todavia sin conciliar.
 num get amountDue;/// Bolivares a pagar ya conciliados.
 num get amountPaid;/// Credito a favor que declaro, siempre positivo.
 num get credit;/// Numero de la declaracion (`nroDocumento`), el que figura en la
/// planilla; `null` si no vino.
 String? get documentNumber;/// Codigo de impuesto ("30"), para agruparla por `TaxGroup`.
 String? get taxCode;
/// Create a copy of FiledDeclaration
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FiledDeclarationCopyWith<FiledDeclaration> get copyWith => _$FiledDeclarationCopyWithImpl<FiledDeclaration>(this as FiledDeclaration, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FiledDeclaration&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.paymentState, paymentState) || other.paymentState == paymentState)&&(identical(other.amountDue, amountDue) || other.amountDue == amountDue)&&(identical(other.amountPaid, amountPaid) || other.amountPaid == amountPaid)&&(identical(other.credit, credit) || other.credit == credit)&&(identical(other.documentNumber, documentNumber) || other.documentNumber == documentNumber)&&(identical(other.taxCode, taxCode) || other.taxCode == taxCode));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,paymentState,amountDue,amountPaid,credit,documentNumber,taxCode);

@override
String toString() {
  return 'FiledDeclaration(id: $id, title: $title, paymentState: $paymentState, amountDue: $amountDue, amountPaid: $amountPaid, credit: $credit, documentNumber: $documentNumber, taxCode: $taxCode)';
}


}

/// @nodoc
abstract mixin class $FiledDeclarationCopyWith<$Res>  {
  factory $FiledDeclarationCopyWith(FiledDeclaration value, $Res Function(FiledDeclaration) _then) = _$FiledDeclarationCopyWithImpl;
@useResult
$Res call({
 String id, String title, DeclarationPaymentState paymentState, num amountDue, num amountPaid, num credit, String? documentNumber, String? taxCode
});




}
/// @nodoc
class _$FiledDeclarationCopyWithImpl<$Res>
    implements $FiledDeclarationCopyWith<$Res> {
  _$FiledDeclarationCopyWithImpl(this._self, this._then);

  final FiledDeclaration _self;
  final $Res Function(FiledDeclaration) _then;

/// Create a copy of FiledDeclaration
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? paymentState = null,Object? amountDue = null,Object? amountPaid = null,Object? credit = null,Object? documentNumber = freezed,Object? taxCode = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,paymentState: null == paymentState ? _self.paymentState : paymentState // ignore: cast_nullable_to_non_nullable
as DeclarationPaymentState,amountDue: null == amountDue ? _self.amountDue : amountDue // ignore: cast_nullable_to_non_nullable
as num,amountPaid: null == amountPaid ? _self.amountPaid : amountPaid // ignore: cast_nullable_to_non_nullable
as num,credit: null == credit ? _self.credit : credit // ignore: cast_nullable_to_non_nullable
as num,documentNumber: freezed == documentNumber ? _self.documentNumber : documentNumber // ignore: cast_nullable_to_non_nullable
as String?,taxCode: freezed == taxCode ? _self.taxCode : taxCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FiledDeclaration].
extension FiledDeclarationPatterns on FiledDeclaration {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FiledDeclaration value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FiledDeclaration() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FiledDeclaration value)  $default,){
final _that = this;
switch (_that) {
case _FiledDeclaration():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FiledDeclaration value)?  $default,){
final _that = this;
switch (_that) {
case _FiledDeclaration() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  DeclarationPaymentState paymentState,  num amountDue,  num amountPaid,  num credit,  String? documentNumber,  String? taxCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FiledDeclaration() when $default != null:
return $default(_that.id,_that.title,_that.paymentState,_that.amountDue,_that.amountPaid,_that.credit,_that.documentNumber,_that.taxCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  DeclarationPaymentState paymentState,  num amountDue,  num amountPaid,  num credit,  String? documentNumber,  String? taxCode)  $default,) {final _that = this;
switch (_that) {
case _FiledDeclaration():
return $default(_that.id,_that.title,_that.paymentState,_that.amountDue,_that.amountPaid,_that.credit,_that.documentNumber,_that.taxCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  DeclarationPaymentState paymentState,  num amountDue,  num amountPaid,  num credit,  String? documentNumber,  String? taxCode)?  $default,) {final _that = this;
switch (_that) {
case _FiledDeclaration() when $default != null:
return $default(_that.id,_that.title,_that.paymentState,_that.amountDue,_that.amountPaid,_that.credit,_that.documentNumber,_that.taxCode);case _:
  return null;

}
}

}

/// @nodoc


class _FiledDeclaration implements FiledDeclaration {
  const _FiledDeclaration({required this.id, required this.title, required this.paymentState, required this.amountDue, required this.amountPaid, required this.credit, this.documentNumber, this.taxCode});
  

/// Id estable en la app ("declaracion-30-2600001119").
@override final  String id;
/// "IVA — Período agosto 2026" o "ISLR — Ejercicio 2025".
@override final  String title;
/// Estado segun lo que habia que pagar.
@override final  DeclarationPaymentState paymentState;
/// Bolivares por pagar todavia sin conciliar.
@override final  num amountDue;
/// Bolivares a pagar ya conciliados.
@override final  num amountPaid;
/// Credito a favor que declaro, siempre positivo.
@override final  num credit;
/// Numero de la declaracion (`nroDocumento`), el que figura en la
/// planilla; `null` si no vino.
@override final  String? documentNumber;
/// Codigo de impuesto ("30"), para agruparla por `TaxGroup`.
@override final  String? taxCode;

/// Create a copy of FiledDeclaration
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FiledDeclarationCopyWith<_FiledDeclaration> get copyWith => __$FiledDeclarationCopyWithImpl<_FiledDeclaration>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FiledDeclaration&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.paymentState, paymentState) || other.paymentState == paymentState)&&(identical(other.amountDue, amountDue) || other.amountDue == amountDue)&&(identical(other.amountPaid, amountPaid) || other.amountPaid == amountPaid)&&(identical(other.credit, credit) || other.credit == credit)&&(identical(other.documentNumber, documentNumber) || other.documentNumber == documentNumber)&&(identical(other.taxCode, taxCode) || other.taxCode == taxCode));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,paymentState,amountDue,amountPaid,credit,documentNumber,taxCode);

@override
String toString() {
  return 'FiledDeclaration(id: $id, title: $title, paymentState: $paymentState, amountDue: $amountDue, amountPaid: $amountPaid, credit: $credit, documentNumber: $documentNumber, taxCode: $taxCode)';
}


}

/// @nodoc
abstract mixin class _$FiledDeclarationCopyWith<$Res> implements $FiledDeclarationCopyWith<$Res> {
  factory _$FiledDeclarationCopyWith(_FiledDeclaration value, $Res Function(_FiledDeclaration) _then) = __$FiledDeclarationCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, DeclarationPaymentState paymentState, num amountDue, num amountPaid, num credit, String? documentNumber, String? taxCode
});




}
/// @nodoc
class __$FiledDeclarationCopyWithImpl<$Res>
    implements _$FiledDeclarationCopyWith<$Res> {
  __$FiledDeclarationCopyWithImpl(this._self, this._then);

  final _FiledDeclaration _self;
  final $Res Function(_FiledDeclaration) _then;

/// Create a copy of FiledDeclaration
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? paymentState = null,Object? amountDue = null,Object? amountPaid = null,Object? credit = null,Object? documentNumber = freezed,Object? taxCode = freezed,}) {
  return _then(_FiledDeclaration(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,paymentState: null == paymentState ? _self.paymentState : paymentState // ignore: cast_nullable_to_non_nullable
as DeclarationPaymentState,amountDue: null == amountDue ? _self.amountDue : amountDue // ignore: cast_nullable_to_non_nullable
as num,amountPaid: null == amountPaid ? _self.amountPaid : amountPaid // ignore: cast_nullable_to_non_nullable
as num,credit: null == credit ? _self.credit : credit // ignore: cast_nullable_to_non_nullable
as num,documentNumber: freezed == documentNumber ? _self.documentNumber : documentNumber // ignore: cast_nullable_to_non_nullable
as String?,taxCode: freezed == taxCode ? _self.taxCode : taxCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
