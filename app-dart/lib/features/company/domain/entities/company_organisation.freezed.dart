// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'company_organisation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CompanyShareholder implements DiagnosticableTreeMixin {

/// Nombre completo.
 String get name;/// Documento de identidad.
 String get document;/// Participacion ya formateada.
 String get share;/// `true` si esta declarado como beneficiario final.
 bool get isBeneficialOwner;/// Estado de su cuenta digital.
 String get accountStatus;
/// Create a copy of CompanyShareholder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanyShareholderCopyWith<CompanyShareholder> get copyWith => _$CompanyShareholderCopyWithImpl<CompanyShareholder>(this as CompanyShareholder, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyShareholder'))
    ..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('document', document))..add(DiagnosticsProperty('share', share))..add(DiagnosticsProperty('isBeneficialOwner', isBeneficialOwner))..add(DiagnosticsProperty('accountStatus', accountStatus));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanyShareholder&&(identical(other.name, name) || other.name == name)&&(identical(other.document, document) || other.document == document)&&(identical(other.share, share) || other.share == share)&&(identical(other.isBeneficialOwner, isBeneficialOwner) || other.isBeneficialOwner == isBeneficialOwner)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,name,document,share,isBeneficialOwner,accountStatus);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyShareholder(name: $name, document: $document, share: $share, isBeneficialOwner: $isBeneficialOwner, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class $CompanyShareholderCopyWith<$Res>  {
  factory $CompanyShareholderCopyWith(CompanyShareholder value, $Res Function(CompanyShareholder) _then) = _$CompanyShareholderCopyWithImpl;
@useResult
$Res call({
 String name, String document, String share, bool isBeneficialOwner, String accountStatus
});




}
/// @nodoc
class _$CompanyShareholderCopyWithImpl<$Res>
    implements $CompanyShareholderCopyWith<$Res> {
  _$CompanyShareholderCopyWithImpl(this._self, this._then);

  final CompanyShareholder _self;
  final $Res Function(CompanyShareholder) _then;

/// Create a copy of CompanyShareholder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? document = null,Object? share = null,Object? isBeneficialOwner = null,Object? accountStatus = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,share: null == share ? _self.share : share // ignore: cast_nullable_to_non_nullable
as String,isBeneficialOwner: null == isBeneficialOwner ? _self.isBeneficialOwner : isBeneficialOwner // ignore: cast_nullable_to_non_nullable
as bool,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanyShareholder].
extension CompanyShareholderPatterns on CompanyShareholder {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompanyShareholder value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompanyShareholder() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompanyShareholder value)  $default,){
final _that = this;
switch (_that) {
case _CompanyShareholder():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompanyShareholder value)?  $default,){
final _that = this;
switch (_that) {
case _CompanyShareholder() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String document,  String share,  bool isBeneficialOwner,  String accountStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompanyShareholder() when $default != null:
return $default(_that.name,_that.document,_that.share,_that.isBeneficialOwner,_that.accountStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String document,  String share,  bool isBeneficialOwner,  String accountStatus)  $default,) {final _that = this;
switch (_that) {
case _CompanyShareholder():
return $default(_that.name,_that.document,_that.share,_that.isBeneficialOwner,_that.accountStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String document,  String share,  bool isBeneficialOwner,  String accountStatus)?  $default,) {final _that = this;
switch (_that) {
case _CompanyShareholder() when $default != null:
return $default(_that.name,_that.document,_that.share,_that.isBeneficialOwner,_that.accountStatus);case _:
  return null;

}
}

}

/// @nodoc


class _CompanyShareholder extends CompanyShareholder with DiagnosticableTreeMixin {
  const _CompanyShareholder({required this.name, required this.document, required this.share, required this.isBeneficialOwner, required this.accountStatus}): super._();
  

/// Nombre completo.
@override final  String name;
/// Documento de identidad.
@override final  String document;
/// Participacion ya formateada.
@override final  String share;
/// `true` si esta declarado como beneficiario final.
@override final  bool isBeneficialOwner;
/// Estado de su cuenta digital.
@override final  String accountStatus;

/// Create a copy of CompanyShareholder
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompanyShareholderCopyWith<_CompanyShareholder> get copyWith => __$CompanyShareholderCopyWithImpl<_CompanyShareholder>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyShareholder'))
    ..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('document', document))..add(DiagnosticsProperty('share', share))..add(DiagnosticsProperty('isBeneficialOwner', isBeneficialOwner))..add(DiagnosticsProperty('accountStatus', accountStatus));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompanyShareholder&&(identical(other.name, name) || other.name == name)&&(identical(other.document, document) || other.document == document)&&(identical(other.share, share) || other.share == share)&&(identical(other.isBeneficialOwner, isBeneficialOwner) || other.isBeneficialOwner == isBeneficialOwner)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,name,document,share,isBeneficialOwner,accountStatus);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyShareholder(name: $name, document: $document, share: $share, isBeneficialOwner: $isBeneficialOwner, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class _$CompanyShareholderCopyWith<$Res> implements $CompanyShareholderCopyWith<$Res> {
  factory _$CompanyShareholderCopyWith(_CompanyShareholder value, $Res Function(_CompanyShareholder) _then) = __$CompanyShareholderCopyWithImpl;
@override @useResult
$Res call({
 String name, String document, String share, bool isBeneficialOwner, String accountStatus
});




}
/// @nodoc
class __$CompanyShareholderCopyWithImpl<$Res>
    implements _$CompanyShareholderCopyWith<$Res> {
  __$CompanyShareholderCopyWithImpl(this._self, this._then);

  final _CompanyShareholder _self;
  final $Res Function(_CompanyShareholder) _then;

/// Create a copy of CompanyShareholder
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? document = null,Object? share = null,Object? isBeneficialOwner = null,Object? accountStatus = null,}) {
  return _then(_CompanyShareholder(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,share: null == share ? _self.share : share // ignore: cast_nullable_to_non_nullable
as String,isBeneficialOwner: null == isBeneficialOwner ? _self.isBeneficialOwner : isBeneficialOwner // ignore: cast_nullable_to_non_nullable
as bool,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$CompanyRepresentative implements DiagnosticableTreeMixin {

/// Nombre completo.
 String get name;/// Documento de identidad.
 String get document;/// Cargo.
 String get position;/// Vigencia del poder.
 String get term;/// Estado de su cuenta digital.
 String get accountStatus;
/// Create a copy of CompanyRepresentative
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanyRepresentativeCopyWith<CompanyRepresentative> get copyWith => _$CompanyRepresentativeCopyWithImpl<CompanyRepresentative>(this as CompanyRepresentative, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyRepresentative'))
    ..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('document', document))..add(DiagnosticsProperty('position', position))..add(DiagnosticsProperty('term', term))..add(DiagnosticsProperty('accountStatus', accountStatus));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanyRepresentative&&(identical(other.name, name) || other.name == name)&&(identical(other.document, document) || other.document == document)&&(identical(other.position, position) || other.position == position)&&(identical(other.term, term) || other.term == term)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,name,document,position,term,accountStatus);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyRepresentative(name: $name, document: $document, position: $position, term: $term, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class $CompanyRepresentativeCopyWith<$Res>  {
  factory $CompanyRepresentativeCopyWith(CompanyRepresentative value, $Res Function(CompanyRepresentative) _then) = _$CompanyRepresentativeCopyWithImpl;
@useResult
$Res call({
 String name, String document, String position, String term, String accountStatus
});




}
/// @nodoc
class _$CompanyRepresentativeCopyWithImpl<$Res>
    implements $CompanyRepresentativeCopyWith<$Res> {
  _$CompanyRepresentativeCopyWithImpl(this._self, this._then);

  final CompanyRepresentative _self;
  final $Res Function(CompanyRepresentative) _then;

/// Create a copy of CompanyRepresentative
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? document = null,Object? position = null,Object? term = null,Object? accountStatus = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as String,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanyRepresentative].
extension CompanyRepresentativePatterns on CompanyRepresentative {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompanyRepresentative value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompanyRepresentative() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompanyRepresentative value)  $default,){
final _that = this;
switch (_that) {
case _CompanyRepresentative():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompanyRepresentative value)?  $default,){
final _that = this;
switch (_that) {
case _CompanyRepresentative() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String document,  String position,  String term,  String accountStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompanyRepresentative() when $default != null:
return $default(_that.name,_that.document,_that.position,_that.term,_that.accountStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String document,  String position,  String term,  String accountStatus)  $default,) {final _that = this;
switch (_that) {
case _CompanyRepresentative():
return $default(_that.name,_that.document,_that.position,_that.term,_that.accountStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String document,  String position,  String term,  String accountStatus)?  $default,) {final _that = this;
switch (_that) {
case _CompanyRepresentative() when $default != null:
return $default(_that.name,_that.document,_that.position,_that.term,_that.accountStatus);case _:
  return null;

}
}

}

/// @nodoc


class _CompanyRepresentative with DiagnosticableTreeMixin implements CompanyRepresentative {
  const _CompanyRepresentative({required this.name, required this.document, required this.position, required this.term, required this.accountStatus});
  

/// Nombre completo.
@override final  String name;
/// Documento de identidad.
@override final  String document;
/// Cargo.
@override final  String position;
/// Vigencia del poder.
@override final  String term;
/// Estado de su cuenta digital.
@override final  String accountStatus;

/// Create a copy of CompanyRepresentative
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompanyRepresentativeCopyWith<_CompanyRepresentative> get copyWith => __$CompanyRepresentativeCopyWithImpl<_CompanyRepresentative>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'CompanyRepresentative'))
    ..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('document', document))..add(DiagnosticsProperty('position', position))..add(DiagnosticsProperty('term', term))..add(DiagnosticsProperty('accountStatus', accountStatus));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompanyRepresentative&&(identical(other.name, name) || other.name == name)&&(identical(other.document, document) || other.document == document)&&(identical(other.position, position) || other.position == position)&&(identical(other.term, term) || other.term == term)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,name,document,position,term,accountStatus);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'CompanyRepresentative(name: $name, document: $document, position: $position, term: $term, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class _$CompanyRepresentativeCopyWith<$Res> implements $CompanyRepresentativeCopyWith<$Res> {
  factory _$CompanyRepresentativeCopyWith(_CompanyRepresentative value, $Res Function(_CompanyRepresentative) _then) = __$CompanyRepresentativeCopyWithImpl;
@override @useResult
$Res call({
 String name, String document, String position, String term, String accountStatus
});




}
/// @nodoc
class __$CompanyRepresentativeCopyWithImpl<$Res>
    implements _$CompanyRepresentativeCopyWith<$Res> {
  __$CompanyRepresentativeCopyWithImpl(this._self, this._then);

  final _CompanyRepresentative _self;
  final $Res Function(_CompanyRepresentative) _then;

/// Create a copy of CompanyRepresentative
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? document = null,Object? position = null,Object? term = null,Object? accountStatus = null,}) {
  return _then(_CompanyRepresentative(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as String,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$Establishment implements DiagnosticableTreeMixin {

/// Identificador de la fila en el padron.
 String get id;/// "Sede principal", o el tipo con la ciudad ("Sucursal, Maracay").
 String get name;/// `true` en la sede: el domicilio fiscal.
 bool get isMain;/// Tipo para la etiqueta: "Principal", "Sucursal" o el que diga el
/// padron.
 String get kind;/// Direccion en una linea.
 String get address;/// Punto de referencia, si lo tiene.
 String? get reference;/// Telefono principal, si lo tiene.
 String? get phone;/// Correo de esa direccion, si lo tiene.
 String? get email;
/// Create a copy of Establishment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EstablishmentCopyWith<Establishment> get copyWith => _$EstablishmentCopyWithImpl<Establishment>(this as Establishment, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'Establishment'))
    ..add(DiagnosticsProperty('id', id))..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('isMain', isMain))..add(DiagnosticsProperty('kind', kind))..add(DiagnosticsProperty('address', address))..add(DiagnosticsProperty('reference', reference))..add(DiagnosticsProperty('phone', phone))..add(DiagnosticsProperty('email', email));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Establishment&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.isMain, isMain) || other.isMain == isMain)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.address, address) || other.address == address)&&(identical(other.reference, reference) || other.reference == reference)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,isMain,kind,address,reference,phone,email);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'Establishment(id: $id, name: $name, isMain: $isMain, kind: $kind, address: $address, reference: $reference, phone: $phone, email: $email)';
}


}

/// @nodoc
abstract mixin class $EstablishmentCopyWith<$Res>  {
  factory $EstablishmentCopyWith(Establishment value, $Res Function(Establishment) _then) = _$EstablishmentCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool isMain, String kind, String address, String? reference, String? phone, String? email
});




}
/// @nodoc
class _$EstablishmentCopyWithImpl<$Res>
    implements $EstablishmentCopyWith<$Res> {
  _$EstablishmentCopyWithImpl(this._self, this._then);

  final Establishment _self;
  final $Res Function(Establishment) _then;

/// Create a copy of Establishment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? isMain = null,Object? kind = null,Object? address = null,Object? reference = freezed,Object? phone = freezed,Object? email = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isMain: null == isMain ? _self.isMain : isMain // ignore: cast_nullable_to_non_nullable
as bool,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,reference: freezed == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Establishment].
extension EstablishmentPatterns on Establishment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Establishment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Establishment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Establishment value)  $default,){
final _that = this;
switch (_that) {
case _Establishment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Establishment value)?  $default,){
final _that = this;
switch (_that) {
case _Establishment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool isMain,  String kind,  String address,  String? reference,  String? phone,  String? email)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Establishment() when $default != null:
return $default(_that.id,_that.name,_that.isMain,_that.kind,_that.address,_that.reference,_that.phone,_that.email);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool isMain,  String kind,  String address,  String? reference,  String? phone,  String? email)  $default,) {final _that = this;
switch (_that) {
case _Establishment():
return $default(_that.id,_that.name,_that.isMain,_that.kind,_that.address,_that.reference,_that.phone,_that.email);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool isMain,  String kind,  String address,  String? reference,  String? phone,  String? email)?  $default,) {final _that = this;
switch (_that) {
case _Establishment() when $default != null:
return $default(_that.id,_that.name,_that.isMain,_that.kind,_that.address,_that.reference,_that.phone,_that.email);case _:
  return null;

}
}

}

/// @nodoc


class _Establishment with DiagnosticableTreeMixin implements Establishment {
  const _Establishment({required this.id, required this.name, required this.isMain, required this.kind, required this.address, this.reference, this.phone, this.email});
  

/// Identificador de la fila en el padron.
@override final  String id;
/// "Sede principal", o el tipo con la ciudad ("Sucursal, Maracay").
@override final  String name;
/// `true` en la sede: el domicilio fiscal.
@override final  bool isMain;
/// Tipo para la etiqueta: "Principal", "Sucursal" o el que diga el
/// padron.
@override final  String kind;
/// Direccion en una linea.
@override final  String address;
/// Punto de referencia, si lo tiene.
@override final  String? reference;
/// Telefono principal, si lo tiene.
@override final  String? phone;
/// Correo de esa direccion, si lo tiene.
@override final  String? email;

/// Create a copy of Establishment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EstablishmentCopyWith<_Establishment> get copyWith => __$EstablishmentCopyWithImpl<_Establishment>(this, _$identity);


@override
void debugFillProperties(DiagnosticPropertiesBuilder properties) {
  properties
    ..add(DiagnosticsProperty('type', 'Establishment'))
    ..add(DiagnosticsProperty('id', id))..add(DiagnosticsProperty('name', name))..add(DiagnosticsProperty('isMain', isMain))..add(DiagnosticsProperty('kind', kind))..add(DiagnosticsProperty('address', address))..add(DiagnosticsProperty('reference', reference))..add(DiagnosticsProperty('phone', phone))..add(DiagnosticsProperty('email', email));
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Establishment&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.isMain, isMain) || other.isMain == isMain)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.address, address) || other.address == address)&&(identical(other.reference, reference) || other.reference == reference)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.email, email) || other.email == email));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,isMain,kind,address,reference,phone,email);

@override
String toString({ DiagnosticLevel minLevel = DiagnosticLevel.info }) {
  return 'Establishment(id: $id, name: $name, isMain: $isMain, kind: $kind, address: $address, reference: $reference, phone: $phone, email: $email)';
}


}

/// @nodoc
abstract mixin class _$EstablishmentCopyWith<$Res> implements $EstablishmentCopyWith<$Res> {
  factory _$EstablishmentCopyWith(_Establishment value, $Res Function(_Establishment) _then) = __$EstablishmentCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool isMain, String kind, String address, String? reference, String? phone, String? email
});




}
/// @nodoc
class __$EstablishmentCopyWithImpl<$Res>
    implements _$EstablishmentCopyWith<$Res> {
  __$EstablishmentCopyWithImpl(this._self, this._then);

  final _Establishment _self;
  final $Res Function(_Establishment) _then;

/// Create a copy of Establishment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? isMain = null,Object? kind = null,Object? address = null,Object? reference = freezed,Object? phone = freezed,Object? email = freezed,}) {
  return _then(_Establishment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isMain: null == isMain ? _self.isMain : isMain // ignore: cast_nullable_to_non_nullable
as bool,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,reference: freezed == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
