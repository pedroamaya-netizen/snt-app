// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'company_work.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CompanyActivityEntry implements DiagnosticableTreeMixin {

/// Quien lo hizo.
 String get person;/// Con que rol.
 String get role;/// Que hizo.
 String get action;/// En que modulo.
 String get module;/// Cuando, ya formateado.
 String get time;/// Como termino.
 String get outcome;
/// Create a copy of CompanyActivityEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanyActivityEntryCopyWith<CompanyActivityEntry> get copyWith => _$CompanyActivityEntryCopyWithImpl<CompanyActivityEntry>(this as CompanyActivityEntry, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyActivityEntry'))
    ..add(DiagnosticsProperty('person', person))..add(DiagnosticsProperty('role', role))..add(DiagnosticsProperty('action', action))..add(DiagnosticsProperty('module', module))..add(DiagnosticsProperty('time', time))..add(DiagnosticsProperty('outcome', outcome));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanyActivityEntry&&(identical(other.person, person) || other.person == person)&&(identical(other.role, role) || other.role == role)&&(identical(other.action, action) || other.action == action)&&(identical(other.module, module) || other.module == module)&&(identical(other.time, time) || other.time == time)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}


@override
int get hashCode => Object.hash(runtimeType,person,role,action,module,time,outcome);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyActivityEntry(person: $person, role: $role, action: $action, module: $module, time: $time, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class $CompanyActivityEntryCopyWith<$Res>  {
  factory $CompanyActivityEntryCopyWith(CompanyActivityEntry value, $Res Function(CompanyActivityEntry) _then) = _$CompanyActivityEntryCopyWithImpl;
@useResult
$Res call({
 String person, String role, String action, String module, String time, String outcome
});




}
/// @nodoc
class _$CompanyActivityEntryCopyWithImpl<$Res>
    implements $CompanyActivityEntryCopyWith<$Res> {
  _$CompanyActivityEntryCopyWithImpl(this._self, this._then);

  final CompanyActivityEntry _self;
  final $Res Function(CompanyActivityEntry) _then;

/// Create a copy of CompanyActivityEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? person = null,Object? role = null,Object? action = null,Object? module = null,Object? time = null,Object? outcome = null,}) {
  return _then(_self.copyWith(
person: null == person ? _self.person : person // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as String,module: null == module ? _self.module : module // ignore: cast_nullable_to_non_nullable
as String,time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanyActivityEntry].
extension CompanyActivityEntryPatterns on CompanyActivityEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompanyActivityEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompanyActivityEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompanyActivityEntry value)  $default,){
final _that = this;
switch (_that) {
case _CompanyActivityEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompanyActivityEntry value)?  $default,){
final _that = this;
switch (_that) {
case _CompanyActivityEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String person,  String role,  String action,  String module,  String time,  String outcome)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompanyActivityEntry() when $default != null:
return $default(_that.person,_that.role,_that.action,_that.module,_that.time,_that.outcome);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String person,  String role,  String action,  String module,  String time,  String outcome)  $default,) {final _that = this;
switch (_that) {
case _CompanyActivityEntry():
return $default(_that.person,_that.role,_that.action,_that.module,_that.time,_that.outcome);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String person,  String role,  String action,  String module,  String time,  String outcome)?  $default,) {final _that = this;
switch (_that) {
case _CompanyActivityEntry() when $default != null:
return $default(_that.person,_that.role,_that.action,_that.module,_that.time,_that.outcome);case _:
  return null;

}
}

}

/// @nodoc


class _CompanyActivityEntry with DiagnosticableTreeMixin implements CompanyActivityEntry {
  const _CompanyActivityEntry({required this.person, required this.role, required this.action, required this.module, required this.time, required this.outcome});
  

/// Quien lo hizo.
@override final  String person;
/// Con que rol.
@override final  String role;
/// Que hizo.
@override final  String action;
/// En que modulo.
@override final  String module;
/// Cuando, ya formateado.
@override final  String time;
/// Como termino.
@override final  String outcome;

/// Create a copy of CompanyActivityEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompanyActivityEntryCopyWith<_CompanyActivityEntry> get copyWith => __$CompanyActivityEntryCopyWithImpl<_CompanyActivityEntry>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyActivityEntry'))
    ..add(DiagnosticsProperty('person', person))..add(DiagnosticsProperty('role', role))..add(DiagnosticsProperty('action', action))..add(DiagnosticsProperty('module', module))..add(DiagnosticsProperty('time', time))..add(DiagnosticsProperty('outcome', outcome));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompanyActivityEntry&&(identical(other.person, person) || other.person == person)&&(identical(other.role, role) || other.role == role)&&(identical(other.action, action) || other.action == action)&&(identical(other.module, module) || other.module == module)&&(identical(other.time, time) || other.time == time)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}


@override
int get hashCode => Object.hash(runtimeType,person,role,action,module,time,outcome);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyActivityEntry(person: $person, role: $role, action: $action, module: $module, time: $time, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$CompanyActivityEntryCopyWith<$Res> implements $CompanyActivityEntryCopyWith<$Res> {
  factory _$CompanyActivityEntryCopyWith(_CompanyActivityEntry value, $Res Function(_CompanyActivityEntry) _then) = __$CompanyActivityEntryCopyWithImpl;
@override @useResult
$Res call({
 String person, String role, String action, String module, String time, String outcome
});




}
/// @nodoc
class __$CompanyActivityEntryCopyWithImpl<$Res>
    implements _$CompanyActivityEntryCopyWith<$Res> {
  __$CompanyActivityEntryCopyWithImpl(this._self, this._then);

  final _CompanyActivityEntry _self;
  final $Res Function(_CompanyActivityEntry) _then;

/// Create a copy of CompanyActivityEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? person = null,Object? role = null,Object? action = null,Object? module = null,Object? time = null,Object? outcome = null,}) {
  return _then(_CompanyActivityEntry(
person: null == person ? _self.person : person // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as String,module: null == module ? _self.module : module // ignore: cast_nullable_to_non_nullable
as String,time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
