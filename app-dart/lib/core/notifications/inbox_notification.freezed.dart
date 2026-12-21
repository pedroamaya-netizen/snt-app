// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_notification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InboxNotification {

/// Identificador del backend (un `long`), como texto: es lo que viaja en
/// el `notificationId` de un push y en la URL del Centro.
 String get id;/// Titular, hasta 150 caracteres.
 String get title;/// Texto del aviso, hasta 1000 caracteres.
 String get description;/// Tipo crudo del backend (`INFORMATIVA`, `SOLICITUD`, `SEGURIDAD`,
/// `OFICIAL`). Uno desconocido se muestra como informativo.
 String get type;/// Cuando se creo, en UTC.
 DateTime get createdAt;/// Clave del icono (`info`), o `null`. Una clave desconocida usa el
/// icono por defecto.
 String? get icon;/// Cuando se vio, en UTC, o `null` si no se ha leido.
 DateTime? get viewedAt;/// Categoria cruda (`EMPRESAS`, `SEGURIDAD`...), o `null` si el backend
/// no la manda (el mock viejo de auth-service no la tenia).
 String? get category;/// Codigo de la pantalla a la que lleva (`COMPANY_ACCESS_REQUESTS`), o
/// `null` si no lleva a ninguna. Uno desconocido se ignora.
 String? get target;/// Texto extra para el detalle, hasta 250 bytes, o `null`.
 String? get detail;/// Origen crudo (`SENIAT_DIGITAL`, `SEGURIDAD_SENIAT`), o `null`. El texto
/// visible lo pone la app.
 String? get source;
/// Create a copy of InboxNotification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxNotificationCopyWith<InboxNotification> get copyWith => _$InboxNotificationCopyWithImpl<InboxNotification>(this as InboxNotification, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxNotification&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.type, type) || other.type == type)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.viewedAt, viewedAt) || other.viewedAt == viewedAt)&&(identical(other.category, category) || other.category == category)&&(identical(other.target, target) || other.target == target)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.source, source) || other.source == source));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,type,createdAt,icon,viewedAt,category,target,detail,source);

@override
String toString() {
  return 'InboxNotification(id: $id, title: $title, description: $description, type: $type, createdAt: $createdAt, icon: $icon, viewedAt: $viewedAt, category: $category, target: $target, detail: $detail, source: $source)';
}


}

/// @nodoc
abstract mixin class $InboxNotificationCopyWith<$Res>  {
  factory $InboxNotificationCopyWith(InboxNotification value, $Res Function(InboxNotification) _then) = _$InboxNotificationCopyWithImpl;
@useResult
$Res call({
 String id, String title, String description, String type, DateTime createdAt, String? icon, DateTime? viewedAt, String? category, String? target, String? detail, String? source
});




}
/// @nodoc
class _$InboxNotificationCopyWithImpl<$Res>
    implements $InboxNotificationCopyWith<$Res> {
  _$InboxNotificationCopyWithImpl(this._self, this._then);

  final InboxNotification _self;
  final $Res Function(InboxNotification) _then;

/// Create a copy of InboxNotification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? description = null,Object? type = null,Object? createdAt = null,Object? icon = freezed,Object? viewedAt = freezed,Object? category = freezed,Object? target = freezed,Object? detail = freezed,Object? source = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,viewedAt: freezed == viewedAt ? _self.viewedAt : viewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String?,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [InboxNotification].
extension InboxNotificationPatterns on InboxNotification {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InboxNotification value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InboxNotification() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InboxNotification value)  $default,){
final _that = this;
switch (_that) {
case _InboxNotification():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InboxNotification value)?  $default,){
final _that = this;
switch (_that) {
case _InboxNotification() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String description,  String type,  DateTime createdAt,  String? icon,  DateTime? viewedAt,  String? category,  String? target,  String? detail,  String? source)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InboxNotification() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.type,_that.createdAt,_that.icon,_that.viewedAt,_that.category,_that.target,_that.detail,_that.source);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String description,  String type,  DateTime createdAt,  String? icon,  DateTime? viewedAt,  String? category,  String? target,  String? detail,  String? source)  $default,) {final _that = this;
switch (_that) {
case _InboxNotification():
return $default(_that.id,_that.title,_that.description,_that.type,_that.createdAt,_that.icon,_that.viewedAt,_that.category,_that.target,_that.detail,_that.source);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String description,  String type,  DateTime createdAt,  String? icon,  DateTime? viewedAt,  String? category,  String? target,  String? detail,  String? source)?  $default,) {final _that = this;
switch (_that) {
case _InboxNotification() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.type,_that.createdAt,_that.icon,_that.viewedAt,_that.category,_that.target,_that.detail,_that.source);case _:
  return null;

}
}

}

/// @nodoc


class _InboxNotification extends InboxNotification {
  const _InboxNotification({required this.id, required this.title, required this.description, required this.type, required this.createdAt, this.icon, this.viewedAt, this.category, this.target, this.detail, this.source}): super._();
  

/// Identificador del backend (un `long`), como texto: es lo que viaja en
/// el `notificationId` de un push y en la URL del Centro.
@override final  String id;
/// Titular, hasta 150 caracteres.
@override final  String title;
/// Texto del aviso, hasta 1000 caracteres.
@override final  String description;
/// Tipo crudo del backend (`INFORMATIVA`, `SOLICITUD`, `SEGURIDAD`,
/// `OFICIAL`). Uno desconocido se muestra como informativo.
@override final  String type;
/// Cuando se creo, en UTC.
@override final  DateTime createdAt;
/// Clave del icono (`info`), o `null`. Una clave desconocida usa el
/// icono por defecto.
@override final  String? icon;
/// Cuando se vio, en UTC, o `null` si no se ha leido.
@override final  DateTime? viewedAt;
/// Categoria cruda (`EMPRESAS`, `SEGURIDAD`...), o `null` si el backend
/// no la manda (el mock viejo de auth-service no la tenia).
@override final  String? category;
/// Codigo de la pantalla a la que lleva (`COMPANY_ACCESS_REQUESTS`), o
/// `null` si no lleva a ninguna. Uno desconocido se ignora.
@override final  String? target;
/// Texto extra para el detalle, hasta 250 bytes, o `null`.
@override final  String? detail;
/// Origen crudo (`SENIAT_DIGITAL`, `SEGURIDAD_SENIAT`), o `null`. El texto
/// visible lo pone la app.
@override final  String? source;

/// Create a copy of InboxNotification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InboxNotificationCopyWith<_InboxNotification> get copyWith => __$InboxNotificationCopyWithImpl<_InboxNotification>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InboxNotification&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.type, type) || other.type == type)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.viewedAt, viewedAt) || other.viewedAt == viewedAt)&&(identical(other.category, category) || other.category == category)&&(identical(other.target, target) || other.target == target)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.source, source) || other.source == source));
}


@override
int get hashCode => Object.hash(runtimeType,id,title,description,type,createdAt,icon,viewedAt,category,target,detail,source);

@override
String toString() {
  return 'InboxNotification(id: $id, title: $title, description: $description, type: $type, createdAt: $createdAt, icon: $icon, viewedAt: $viewedAt, category: $category, target: $target, detail: $detail, source: $source)';
}


}

/// @nodoc
abstract mixin class _$InboxNotificationCopyWith<$Res> implements $InboxNotificationCopyWith<$Res> {
  factory _$InboxNotificationCopyWith(_InboxNotification value, $Res Function(_InboxNotification) _then) = __$InboxNotificationCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String description, String type, DateTime createdAt, String? icon, DateTime? viewedAt, String? category, String? target, String? detail, String? source
});




}
/// @nodoc
class __$InboxNotificationCopyWithImpl<$Res>
    implements _$InboxNotificationCopyWith<$Res> {
  __$InboxNotificationCopyWithImpl(this._self, this._then);

  final _InboxNotification _self;
  final $Res Function(_InboxNotification) _then;

/// Create a copy of InboxNotification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? description = null,Object? type = null,Object? createdAt = null,Object? icon = freezed,Object? viewedAt = freezed,Object? category = freezed,Object? target = freezed,Object? detail = freezed,Object? source = freezed,}) {
  return _then(_InboxNotification(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,viewedAt: freezed == viewedAt ? _self.viewedAt : viewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String?,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
