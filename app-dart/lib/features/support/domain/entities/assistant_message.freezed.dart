// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'assistant_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AssistantMessage {

/// Quien lo escribio.
 MessageAuthor get author;/// Texto plano. **Sin markdown**: la demo mete `**negritas**` y despues las
/// borra con una expresion regular al renderizar, que es una forma
/// complicada de escribir texto plano.
 String get text;/// Destino sugerido, si la respuesta lleva a una pantalla.
 AssistantAction? get action;
/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AssistantMessageCopyWith<AssistantMessage> get copyWith => _$AssistantMessageCopyWithImpl<AssistantMessage>(this as AssistantMessage, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AssistantMessage&&(identical(other.author, author) || other.author == author)&&(identical(other.text, text) || other.text == text)&&(identical(other.action, action) || other.action == action));
}


@override
int get hashCode => Object.hash(runtimeType,author,text,action);

@override
String toString() {
  return 'AssistantMessage(author: $author, text: $text, action: $action)';
}


}

/// @nodoc
abstract mixin class $AssistantMessageCopyWith<$Res>  {
  factory $AssistantMessageCopyWith(AssistantMessage value, $Res Function(AssistantMessage) _then) = _$AssistantMessageCopyWithImpl;
@useResult
$Res call({
 MessageAuthor author, String text, AssistantAction? action
});




}
/// @nodoc
class _$AssistantMessageCopyWithImpl<$Res>
    implements $AssistantMessageCopyWith<$Res> {
  _$AssistantMessageCopyWithImpl(this._self, this._then);

  final AssistantMessage _self;
  final $Res Function(AssistantMessage) _then;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? author = null,Object? text = null,Object? action = freezed,}) {
  return _then(_self.copyWith(
author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as MessageAuthor,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction?,
  ));
}

}


/// Adds pattern-matching-related methods to [AssistantMessage].
extension AssistantMessagePatterns on AssistantMessage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AssistantMessage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AssistantMessage value)  $default,){
final _that = this;
switch (_that) {
case _AssistantMessage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AssistantMessage value)?  $default,){
final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( MessageAuthor author,  String text,  AssistantAction? action)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that.author,_that.text,_that.action);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( MessageAuthor author,  String text,  AssistantAction? action)  $default,) {final _that = this;
switch (_that) {
case _AssistantMessage():
return $default(_that.author,_that.text,_that.action);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( MessageAuthor author,  String text,  AssistantAction? action)?  $default,) {final _that = this;
switch (_that) {
case _AssistantMessage() when $default != null:
return $default(_that.author,_that.text,_that.action);case _:
  return null;

}
}

}

/// @nodoc


class _AssistantMessage implements AssistantMessage {
  const _AssistantMessage({required this.author, required this.text, this.action});
  

/// Quien lo escribio.
@override final  MessageAuthor author;
/// Texto plano. **Sin markdown**: la demo mete `**negritas**` y despues las
/// borra con una expresion regular al renderizar, que es una forma
/// complicada de escribir texto plano.
@override final  String text;
/// Destino sugerido, si la respuesta lleva a una pantalla.
@override final  AssistantAction? action;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AssistantMessageCopyWith<_AssistantMessage> get copyWith => __$AssistantMessageCopyWithImpl<_AssistantMessage>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AssistantMessage&&(identical(other.author, author) || other.author == author)&&(identical(other.text, text) || other.text == text)&&(identical(other.action, action) || other.action == action));
}


@override
int get hashCode => Object.hash(runtimeType,author,text,action);

@override
String toString() {
  return 'AssistantMessage(author: $author, text: $text, action: $action)';
}


}

/// @nodoc
abstract mixin class _$AssistantMessageCopyWith<$Res> implements $AssistantMessageCopyWith<$Res> {
  factory _$AssistantMessageCopyWith(_AssistantMessage value, $Res Function(_AssistantMessage) _then) = __$AssistantMessageCopyWithImpl;
@override @useResult
$Res call({
 MessageAuthor author, String text, AssistantAction? action
});




}
/// @nodoc
class __$AssistantMessageCopyWithImpl<$Res>
    implements _$AssistantMessageCopyWith<$Res> {
  __$AssistantMessageCopyWithImpl(this._self, this._then);

  final _AssistantMessage _self;
  final $Res Function(_AssistantMessage) _then;

/// Create a copy of AssistantMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? author = null,Object? text = null,Object? action = freezed,}) {
  return _then(_AssistantMessage(
author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as MessageAuthor,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction?,
  ));
}


}

/// @nodoc
mixin _$AssistantPreset {

/// La pregunta, tal como aparece en la pastilla.
 String get question;/// Que responde el asistente.
 String get answer;/// Destino sugerido, si lo hay.
 AssistantAction? get action;
/// Create a copy of AssistantPreset
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AssistantPresetCopyWith<AssistantPreset> get copyWith => _$AssistantPresetCopyWithImpl<AssistantPreset>(this as AssistantPreset, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AssistantPreset&&(identical(other.question, question) || other.question == question)&&(identical(other.answer, answer) || other.answer == answer)&&(identical(other.action, action) || other.action == action));
}


@override
int get hashCode => Object.hash(runtimeType,question,answer,action);

@override
String toString() {
  return 'AssistantPreset(question: $question, answer: $answer, action: $action)';
}


}

/// @nodoc
abstract mixin class $AssistantPresetCopyWith<$Res>  {
  factory $AssistantPresetCopyWith(AssistantPreset value, $Res Function(AssistantPreset) _then) = _$AssistantPresetCopyWithImpl;
@useResult
$Res call({
 String question, String answer, AssistantAction? action
});




}
/// @nodoc
class _$AssistantPresetCopyWithImpl<$Res>
    implements $AssistantPresetCopyWith<$Res> {
  _$AssistantPresetCopyWithImpl(this._self, this._then);

  final AssistantPreset _self;
  final $Res Function(AssistantPreset) _then;

/// Create a copy of AssistantPreset
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? question = null,Object? answer = null,Object? action = freezed,}) {
  return _then(_self.copyWith(
question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,answer: null == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction?,
  ));
}

}


/// Adds pattern-matching-related methods to [AssistantPreset].
extension AssistantPresetPatterns on AssistantPreset {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AssistantPreset value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AssistantPreset() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AssistantPreset value)  $default,){
final _that = this;
switch (_that) {
case _AssistantPreset():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AssistantPreset value)?  $default,){
final _that = this;
switch (_that) {
case _AssistantPreset() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String question,  String answer,  AssistantAction? action)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AssistantPreset() when $default != null:
return $default(_that.question,_that.answer,_that.action);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String question,  String answer,  AssistantAction? action)  $default,) {final _that = this;
switch (_that) {
case _AssistantPreset():
return $default(_that.question,_that.answer,_that.action);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String question,  String answer,  AssistantAction? action)?  $default,) {final _that = this;
switch (_that) {
case _AssistantPreset() when $default != null:
return $default(_that.question,_that.answer,_that.action);case _:
  return null;

}
}

}

/// @nodoc


class _AssistantPreset implements AssistantPreset {
  const _AssistantPreset({required this.question, required this.answer, this.action});
  

/// La pregunta, tal como aparece en la pastilla.
@override final  String question;
/// Que responde el asistente.
@override final  String answer;
/// Destino sugerido, si lo hay.
@override final  AssistantAction? action;

/// Create a copy of AssistantPreset
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AssistantPresetCopyWith<_AssistantPreset> get copyWith => __$AssistantPresetCopyWithImpl<_AssistantPreset>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AssistantPreset&&(identical(other.question, question) || other.question == question)&&(identical(other.answer, answer) || other.answer == answer)&&(identical(other.action, action) || other.action == action));
}


@override
int get hashCode => Object.hash(runtimeType,question,answer,action);

@override
String toString() {
  return 'AssistantPreset(question: $question, answer: $answer, action: $action)';
}


}

/// @nodoc
abstract mixin class _$AssistantPresetCopyWith<$Res> implements $AssistantPresetCopyWith<$Res> {
  factory _$AssistantPresetCopyWith(_AssistantPreset value, $Res Function(_AssistantPreset) _then) = __$AssistantPresetCopyWithImpl;
@override @useResult
$Res call({
 String question, String answer, AssistantAction? action
});




}
/// @nodoc
class __$AssistantPresetCopyWithImpl<$Res>
    implements _$AssistantPresetCopyWith<$Res> {
  __$AssistantPresetCopyWithImpl(this._self, this._then);

  final _AssistantPreset _self;
  final $Res Function(_AssistantPreset) _then;

/// Create a copy of AssistantPreset
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? question = null,Object? answer = null,Object? action = freezed,}) {
  return _then(_AssistantPreset(
question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,answer: null == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String,action: freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction?,
  ));
}


}

// dart format on
