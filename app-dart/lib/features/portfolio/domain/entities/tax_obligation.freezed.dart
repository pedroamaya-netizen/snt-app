// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tax_obligation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaxObligation {

/// Identificador estable. Es la clave de la ruta de detalle.
 String get id;/// Que clase de obligacion es.
 ObligationKind get kind;/// Titulo que lee el usuario ("IVA — Período julio 2026").
 String get title;/// Que hay que hacer y por que, en prosa.
 String get description;/// Urgencia.
 ObligationPriority get priority;/// Estado frente al SENIAT.
 ObligationStatus get status;/// Fecha limite ya formateada ("05/08/2026"), si se conoce.
///
/// Llega como texto y no como `DateTime` por la misma razon que en el
/// Inicio: quien decide el formato y la zona horaria fiscal es el backend.
/// Es `null` en los compromisos de pago: `tax-account-service` manda
/// `fechaVencimiento` en `null` en todos los casos conocidos.
 String? get deadline;/// Fecha limite como dia, para ubicarla en el calendario.
///
/// Convive con [deadline] porque la Cartelera muestra el texto tal cual y
/// no se quiso tocar. Es `null` cuando el SENIAT no informa la fecha: los
/// compromisos de pago reales la mandan en `null` hoy, y el calendario los
/// lista aparte en vez de inventar un vencimiento a partir del periodo.
 CalendarDay? get dueDate;/// Cuantos dias faltan, si se conoce la fecha limite. Permite decir
/// "¡Mañana!" en vez de una fecha.
 int? get daysLeft;/// Monto ya formateado ("Bs. 53.420,00"), si aplica.
 String? get amount;/// `true` si [amount] es una estimacion y no la deuda real.
///
/// En las obligaciones de demostracion es un estimado; en un compromiso de
/// pago es lo que el SENIAT registra como adeudado, y rotularlo "estimado"
/// seria decir menos de lo que el dato dice.
 bool get isAmountEstimate;/// Beneficio por cumplir a tiempo, si lo hay.
 String? get benefit;/// Situacion tal como la informa el SENIAT, sin reescribir
/// ("Porcion: 1/1 Pendiente De Cancelacion - Vencido"), si la hay.
 String? get situation;/// Documento que origina la obligacion ("Pago Declaracion N° 2600000101"),
/// si lo hay.
 String? get document;
/// Create a copy of TaxObligation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaxObligationCopyWith<TaxObligation> get copyWith => _$TaxObligationCopyWithImpl<TaxObligation>(this as TaxObligation, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaxObligation&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.status, status) || other.status == status)&&(identical(other.deadline, deadline) || other.deadline == deadline)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.daysLeft, daysLeft) || other.daysLeft == daysLeft)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.isAmountEstimate, isAmountEstimate) || other.isAmountEstimate == isAmountEstimate)&&(identical(other.benefit, benefit) || other.benefit == benefit)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.document, document) || other.document == document));
}


@override
int get hashCode => Object.hash(runtimeType,id,kind,title,description,priority,status,deadline,dueDate,daysLeft,amount,isAmountEstimate,benefit,situation,document);

@override
String toString() {
  return 'TaxObligation(id: $id, kind: $kind, title: $title, description: $description, priority: $priority, status: $status, deadline: $deadline, dueDate: $dueDate, daysLeft: $daysLeft, amount: $amount, isAmountEstimate: $isAmountEstimate, benefit: $benefit, situation: $situation, document: $document)';
}


}

/// @nodoc
abstract mixin class $TaxObligationCopyWith<$Res>  {
  factory $TaxObligationCopyWith(TaxObligation value, $Res Function(TaxObligation) _then) = _$TaxObligationCopyWithImpl;
@useResult
$Res call({
 String id, ObligationKind kind, String title, String description, ObligationPriority priority, ObligationStatus status, String? deadline, CalendarDay? dueDate, int? daysLeft, String? amount, bool isAmountEstimate, String? benefit, String? situation, String? document
});




}
/// @nodoc
class _$TaxObligationCopyWithImpl<$Res>
    implements $TaxObligationCopyWith<$Res> {
  _$TaxObligationCopyWithImpl(this._self, this._then);

  final TaxObligation _self;
  final $Res Function(TaxObligation) _then;

/// Create a copy of TaxObligation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? title = null,Object? description = null,Object? priority = null,Object? status = null,Object? deadline = freezed,Object? dueDate = freezed,Object? daysLeft = freezed,Object? amount = freezed,Object? isAmountEstimate = null,Object? benefit = freezed,Object? situation = freezed,Object? document = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ObligationKind,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as ObligationPriority,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ObligationStatus,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as CalendarDay?,daysLeft: freezed == daysLeft ? _self.daysLeft : daysLeft // ignore: cast_nullable_to_non_nullable
as int?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,isAmountEstimate: null == isAmountEstimate ? _self.isAmountEstimate : isAmountEstimate // ignore: cast_nullable_to_non_nullable
as bool,benefit: freezed == benefit ? _self.benefit : benefit // ignore: cast_nullable_to_non_nullable
as String?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as String?,document: freezed == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaxObligation].
extension TaxObligationPatterns on TaxObligation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaxObligation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaxObligation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaxObligation value)  $default,){
final _that = this;
switch (_that) {
case _TaxObligation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaxObligation value)?  $default,){
final _that = this;
switch (_that) {
case _TaxObligation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ObligationKind kind,  String title,  String description,  ObligationPriority priority,  ObligationStatus status,  String? deadline,  CalendarDay? dueDate,  int? daysLeft,  String? amount,  bool isAmountEstimate,  String? benefit,  String? situation,  String? document)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaxObligation() when $default != null:
return $default(_that.id,_that.kind,_that.title,_that.description,_that.priority,_that.status,_that.deadline,_that.dueDate,_that.daysLeft,_that.amount,_that.isAmountEstimate,_that.benefit,_that.situation,_that.document);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ObligationKind kind,  String title,  String description,  ObligationPriority priority,  ObligationStatus status,  String? deadline,  CalendarDay? dueDate,  int? daysLeft,  String? amount,  bool isAmountEstimate,  String? benefit,  String? situation,  String? document)  $default,) {final _that = this;
switch (_that) {
case _TaxObligation():
return $default(_that.id,_that.kind,_that.title,_that.description,_that.priority,_that.status,_that.deadline,_that.dueDate,_that.daysLeft,_that.amount,_that.isAmountEstimate,_that.benefit,_that.situation,_that.document);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ObligationKind kind,  String title,  String description,  ObligationPriority priority,  ObligationStatus status,  String? deadline,  CalendarDay? dueDate,  int? daysLeft,  String? amount,  bool isAmountEstimate,  String? benefit,  String? situation,  String? document)?  $default,) {final _that = this;
switch (_that) {
case _TaxObligation() when $default != null:
return $default(_that.id,_that.kind,_that.title,_that.description,_that.priority,_that.status,_that.deadline,_that.dueDate,_that.daysLeft,_that.amount,_that.isAmountEstimate,_that.benefit,_that.situation,_that.document);case _:
  return null;

}
}

}

/// @nodoc


class _TaxObligation extends TaxObligation {
  const _TaxObligation({required this.id, required this.kind, required this.title, required this.description, required this.priority, required this.status, this.deadline, this.dueDate, this.daysLeft, this.amount, this.isAmountEstimate = true, this.benefit, this.situation, this.document}): super._();
  

/// Identificador estable. Es la clave de la ruta de detalle.
@override final  String id;
/// Que clase de obligacion es.
@override final  ObligationKind kind;
/// Titulo que lee el usuario ("IVA — Período julio 2026").
@override final  String title;
/// Que hay que hacer y por que, en prosa.
@override final  String description;
/// Urgencia.
@override final  ObligationPriority priority;
/// Estado frente al SENIAT.
@override final  ObligationStatus status;
/// Fecha limite ya formateada ("05/08/2026"), si se conoce.
///
/// Llega como texto y no como `DateTime` por la misma razon que en el
/// Inicio: quien decide el formato y la zona horaria fiscal es el backend.
/// Es `null` en los compromisos de pago: `tax-account-service` manda
/// `fechaVencimiento` en `null` en todos los casos conocidos.
@override final  String? deadline;
/// Fecha limite como dia, para ubicarla en el calendario.
///
/// Convive con [deadline] porque la Cartelera muestra el texto tal cual y
/// no se quiso tocar. Es `null` cuando el SENIAT no informa la fecha: los
/// compromisos de pago reales la mandan en `null` hoy, y el calendario los
/// lista aparte en vez de inventar un vencimiento a partir del periodo.
@override final  CalendarDay? dueDate;
/// Cuantos dias faltan, si se conoce la fecha limite. Permite decir
/// "¡Mañana!" en vez de una fecha.
@override final  int? daysLeft;
/// Monto ya formateado ("Bs. 53.420,00"), si aplica.
@override final  String? amount;
/// `true` si [amount] es una estimacion y no la deuda real.
///
/// En las obligaciones de demostracion es un estimado; en un compromiso de
/// pago es lo que el SENIAT registra como adeudado, y rotularlo "estimado"
/// seria decir menos de lo que el dato dice.
@override@JsonKey() final  bool isAmountEstimate;
/// Beneficio por cumplir a tiempo, si lo hay.
@override final  String? benefit;
/// Situacion tal como la informa el SENIAT, sin reescribir
/// ("Porcion: 1/1 Pendiente De Cancelacion - Vencido"), si la hay.
@override final  String? situation;
/// Documento que origina la obligacion ("Pago Declaracion N° 2600000101"),
/// si lo hay.
@override final  String? document;

/// Create a copy of TaxObligation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaxObligationCopyWith<_TaxObligation> get copyWith => __$TaxObligationCopyWithImpl<_TaxObligation>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaxObligation&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.status, status) || other.status == status)&&(identical(other.deadline, deadline) || other.deadline == deadline)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.daysLeft, daysLeft) || other.daysLeft == daysLeft)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.isAmountEstimate, isAmountEstimate) || other.isAmountEstimate == isAmountEstimate)&&(identical(other.benefit, benefit) || other.benefit == benefit)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.document, document) || other.document == document));
}


@override
int get hashCode => Object.hash(runtimeType,id,kind,title,description,priority,status,deadline,dueDate,daysLeft,amount,isAmountEstimate,benefit,situation,document);

@override
String toString() {
  return 'TaxObligation(id: $id, kind: $kind, title: $title, description: $description, priority: $priority, status: $status, deadline: $deadline, dueDate: $dueDate, daysLeft: $daysLeft, amount: $amount, isAmountEstimate: $isAmountEstimate, benefit: $benefit, situation: $situation, document: $document)';
}


}

/// @nodoc
abstract mixin class _$TaxObligationCopyWith<$Res> implements $TaxObligationCopyWith<$Res> {
  factory _$TaxObligationCopyWith(_TaxObligation value, $Res Function(_TaxObligation) _then) = __$TaxObligationCopyWithImpl;
@override @useResult
$Res call({
 String id, ObligationKind kind, String title, String description, ObligationPriority priority, ObligationStatus status, String? deadline, CalendarDay? dueDate, int? daysLeft, String? amount, bool isAmountEstimate, String? benefit, String? situation, String? document
});




}
/// @nodoc
class __$TaxObligationCopyWithImpl<$Res>
    implements _$TaxObligationCopyWith<$Res> {
  __$TaxObligationCopyWithImpl(this._self, this._then);

  final _TaxObligation _self;
  final $Res Function(_TaxObligation) _then;

/// Create a copy of TaxObligation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? title = null,Object? description = null,Object? priority = null,Object? status = null,Object? deadline = freezed,Object? dueDate = freezed,Object? daysLeft = freezed,Object? amount = freezed,Object? isAmountEstimate = null,Object? benefit = freezed,Object? situation = freezed,Object? document = freezed,}) {
  return _then(_TaxObligation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ObligationKind,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as ObligationPriority,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ObligationStatus,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as CalendarDay?,daysLeft: freezed == daysLeft ? _self.daysLeft : daysLeft // ignore: cast_nullable_to_non_nullable
as int?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,isAmountEstimate: null == isAmountEstimate ? _self.isAmountEstimate : isAmountEstimate // ignore: cast_nullable_to_non_nullable
as bool,benefit: freezed == benefit ? _self.benefit : benefit // ignore: cast_nullable_to_non_nullable
as String?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as String?,document: freezed == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
