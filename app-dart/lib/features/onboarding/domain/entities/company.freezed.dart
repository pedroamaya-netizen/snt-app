// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'company.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthorizedPerson {

 String get id; String get fullName; String get role; AuthorizedPersonSource get source;/// Cedula real, para poder validar lo que la persona escribe. No se
/// dibuja nunca: se compara contra lo que la persona escribe.
 String get idNumber;/// Usuario SENIAT personal de esta persona.
///
/// Es su credencial **propia**, distinta de la empresarial con la que se
/// abrio el panel. Hace falta porque tras identificarse el flujo continua
/// en el onboarding de persona natural, que la muestra en el paso 1 y en
/// el paso de contrasena.
 String get username;/// Nacionalidad de la cedula: `V` o `E`.
///
/// La identificacion se resuelve escribiendo la cedula, y el par
/// nacionalidad+numero es lo que se compara.
 String get nationality;
/// Create a copy of AuthorizedPerson
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthorizedPersonCopyWith<AuthorizedPerson> get copyWith => _$AuthorizedPersonCopyWithImpl<AuthorizedPerson>(this as AuthorizedPerson, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthorizedPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.role, role) || other.role == role)&&(identical(other.source, source) || other.source == source)&&(identical(other.idNumber, idNumber) || other.idNumber == idNumber)&&(identical(other.username, username) || other.username == username)&&(identical(other.nationality, nationality) || other.nationality == nationality));
}


@override
int get hashCode => Object.hash(runtimeType,id,fullName,role,source,idNumber,username,nationality);

@override
String toString() {
  return 'AuthorizedPerson(id: $id, fullName: $fullName, role: $role, source: $source, idNumber: $idNumber, username: $username, nationality: $nationality)';
}


}

/// @nodoc
abstract mixin class $AuthorizedPersonCopyWith<$Res>  {
  factory $AuthorizedPersonCopyWith(AuthorizedPerson value, $Res Function(AuthorizedPerson) _then) = _$AuthorizedPersonCopyWithImpl;
@useResult
$Res call({
 String id, String fullName, String role, AuthorizedPersonSource source, String idNumber, String username, String nationality
});




}
/// @nodoc
class _$AuthorizedPersonCopyWithImpl<$Res>
    implements $AuthorizedPersonCopyWith<$Res> {
  _$AuthorizedPersonCopyWithImpl(this._self, this._then);

  final AuthorizedPerson _self;
  final $Res Function(AuthorizedPerson) _then;

/// Create a copy of AuthorizedPerson
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = null,Object? role = null,Object? source = null,Object? idNumber = null,Object? username = null,Object? nationality = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as AuthorizedPersonSource,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AuthorizedPerson].
extension AuthorizedPersonPatterns on AuthorizedPerson {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AuthorizedPerson value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AuthorizedPerson() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AuthorizedPerson value)  $default,){
final _that = this;
switch (_that) {
case _AuthorizedPerson():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AuthorizedPerson value)?  $default,){
final _that = this;
switch (_that) {
case _AuthorizedPerson() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fullName,  String role,  AuthorizedPersonSource source,  String idNumber,  String username,  String nationality)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AuthorizedPerson() when $default != null:
return $default(_that.id,_that.fullName,_that.role,_that.source,_that.idNumber,_that.username,_that.nationality);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fullName,  String role,  AuthorizedPersonSource source,  String idNumber,  String username,  String nationality)  $default,) {final _that = this;
switch (_that) {
case _AuthorizedPerson():
return $default(_that.id,_that.fullName,_that.role,_that.source,_that.idNumber,_that.username,_that.nationality);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fullName,  String role,  AuthorizedPersonSource source,  String idNumber,  String username,  String nationality)?  $default,) {final _that = this;
switch (_that) {
case _AuthorizedPerson() when $default != null:
return $default(_that.id,_that.fullName,_that.role,_that.source,_that.idNumber,_that.username,_that.nationality);case _:
  return null;

}
}

}

/// @nodoc


class _AuthorizedPerson extends AuthorizedPerson {
  const _AuthorizedPerson({required this.id, required this.fullName, required this.role, required this.source, required this.idNumber, this.username = '', this.nationality = 'V'}): super._();
  

@override final  String id;
@override final  String fullName;
@override final  String role;
@override final  AuthorizedPersonSource source;
/// Cedula real, para poder validar lo que la persona escribe. No se
/// dibuja nunca: se compara contra lo que la persona escribe.
@override final  String idNumber;
/// Usuario SENIAT personal de esta persona.
///
/// Es su credencial **propia**, distinta de la empresarial con la que se
/// abrio el panel. Hace falta porque tras identificarse el flujo continua
/// en el onboarding de persona natural, que la muestra en el paso 1 y en
/// el paso de contrasena.
@override@JsonKey() final  String username;
/// Nacionalidad de la cedula: `V` o `E`.
///
/// La identificacion se resuelve escribiendo la cedula, y el par
/// nacionalidad+numero es lo que se compara.
@override@JsonKey() final  String nationality;

/// Create a copy of AuthorizedPerson
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AuthorizedPersonCopyWith<_AuthorizedPerson> get copyWith => __$AuthorizedPersonCopyWithImpl<_AuthorizedPerson>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AuthorizedPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.role, role) || other.role == role)&&(identical(other.source, source) || other.source == source)&&(identical(other.idNumber, idNumber) || other.idNumber == idNumber)&&(identical(other.username, username) || other.username == username)&&(identical(other.nationality, nationality) || other.nationality == nationality));
}


@override
int get hashCode => Object.hash(runtimeType,id,fullName,role,source,idNumber,username,nationality);

@override
String toString() {
  return 'AuthorizedPerson(id: $id, fullName: $fullName, role: $role, source: $source, idNumber: $idNumber, username: $username, nationality: $nationality)';
}


}

/// @nodoc
abstract mixin class _$AuthorizedPersonCopyWith<$Res> implements $AuthorizedPersonCopyWith<$Res> {
  factory _$AuthorizedPersonCopyWith(_AuthorizedPerson value, $Res Function(_AuthorizedPerson) _then) = __$AuthorizedPersonCopyWithImpl;
@override @useResult
$Res call({
 String id, String fullName, String role, AuthorizedPersonSource source, String idNumber, String username, String nationality
});




}
/// @nodoc
class __$AuthorizedPersonCopyWithImpl<$Res>
    implements _$AuthorizedPersonCopyWith<$Res> {
  __$AuthorizedPersonCopyWithImpl(this._self, this._then);

  final _AuthorizedPerson _self;
  final $Res Function(_AuthorizedPerson) _then;

/// Create a copy of AuthorizedPerson
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = null,Object? role = null,Object? source = null,Object? idNumber = null,Object? username = null,Object? nationality = null,}) {
  return _then(_AuthorizedPerson(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as AuthorizedPersonSource,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$CompanyProfile {

 String get legalName; String get tradeName; String get rif; String get kind; String get acronym; String get companyClass; String get nationality; String get society; String get office; String get document; String get folio; String get protocol; String get registrationDate; String get incorporationDate; String get activityStartDate; String get economicActivity;
/// Create a copy of CompanyProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanyProfileCopyWith<CompanyProfile> get copyWith => _$CompanyProfileCopyWithImpl<CompanyProfile>(this as CompanyProfile, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanyProfile&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.acronym, acronym) || other.acronym == acronym)&&(identical(other.companyClass, companyClass) || other.companyClass == companyClass)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.society, society) || other.society == society)&&(identical(other.office, office) || other.office == office)&&(identical(other.document, document) || other.document == document)&&(identical(other.folio, folio) || other.folio == folio)&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate)&&(identical(other.incorporationDate, incorporationDate) || other.incorporationDate == incorporationDate)&&(identical(other.activityStartDate, activityStartDate) || other.activityStartDate == activityStartDate)&&(identical(other.economicActivity, economicActivity) || other.economicActivity == economicActivity));
}


@override
int get hashCode => Object.hash(runtimeType,legalName,tradeName,rif,kind,acronym,companyClass,nationality,society,office,document,folio,protocol,registrationDate,incorporationDate,activityStartDate,economicActivity);

@override
String toString() {
  return 'CompanyProfile(legalName: $legalName, tradeName: $tradeName, rif: $rif, kind: $kind, acronym: $acronym, companyClass: $companyClass, nationality: $nationality, society: $society, office: $office, document: $document, folio: $folio, protocol: $protocol, registrationDate: $registrationDate, incorporationDate: $incorporationDate, activityStartDate: $activityStartDate, economicActivity: $economicActivity)';
}


}

/// @nodoc
abstract mixin class $CompanyProfileCopyWith<$Res>  {
  factory $CompanyProfileCopyWith(CompanyProfile value, $Res Function(CompanyProfile) _then) = _$CompanyProfileCopyWithImpl;
@useResult
$Res call({
 String legalName, String tradeName, String rif, String kind, String acronym, String companyClass, String nationality, String society, String office, String document, String folio, String protocol, String registrationDate, String incorporationDate, String activityStartDate, String economicActivity
});




}
/// @nodoc
class _$CompanyProfileCopyWithImpl<$Res>
    implements $CompanyProfileCopyWith<$Res> {
  _$CompanyProfileCopyWithImpl(this._self, this._then);

  final CompanyProfile _self;
  final $Res Function(CompanyProfile) _then;

/// Create a copy of CompanyProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? legalName = null,Object? tradeName = null,Object? rif = null,Object? kind = null,Object? acronym = null,Object? companyClass = null,Object? nationality = null,Object? society = null,Object? office = null,Object? document = null,Object? folio = null,Object? protocol = null,Object? registrationDate = null,Object? incorporationDate = null,Object? activityStartDate = null,Object? economicActivity = null,}) {
  return _then(_self.copyWith(
legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,acronym: null == acronym ? _self.acronym : acronym // ignore: cast_nullable_to_non_nullable
as String,companyClass: null == companyClass ? _self.companyClass : companyClass // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,society: null == society ? _self.society : society // ignore: cast_nullable_to_non_nullable
as String,office: null == office ? _self.office : office // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,folio: null == folio ? _self.folio : folio // ignore: cast_nullable_to_non_nullable
as String,protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String,registrationDate: null == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String,incorporationDate: null == incorporationDate ? _self.incorporationDate : incorporationDate // ignore: cast_nullable_to_non_nullable
as String,activityStartDate: null == activityStartDate ? _self.activityStartDate : activityStartDate // ignore: cast_nullable_to_non_nullable
as String,economicActivity: null == economicActivity ? _self.economicActivity : economicActivity // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompanyProfile].
extension CompanyProfilePatterns on CompanyProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompanyProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompanyProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompanyProfile value)  $default,){
final _that = this;
switch (_that) {
case _CompanyProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompanyProfile value)?  $default,){
final _that = this;
switch (_that) {
case _CompanyProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String legalName,  String tradeName,  String rif,  String kind,  String acronym,  String companyClass,  String nationality,  String society,  String office,  String document,  String folio,  String protocol,  String registrationDate,  String incorporationDate,  String activityStartDate,  String economicActivity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompanyProfile() when $default != null:
return $default(_that.legalName,_that.tradeName,_that.rif,_that.kind,_that.acronym,_that.companyClass,_that.nationality,_that.society,_that.office,_that.document,_that.folio,_that.protocol,_that.registrationDate,_that.incorporationDate,_that.activityStartDate,_that.economicActivity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String legalName,  String tradeName,  String rif,  String kind,  String acronym,  String companyClass,  String nationality,  String society,  String office,  String document,  String folio,  String protocol,  String registrationDate,  String incorporationDate,  String activityStartDate,  String economicActivity)  $default,) {final _that = this;
switch (_that) {
case _CompanyProfile():
return $default(_that.legalName,_that.tradeName,_that.rif,_that.kind,_that.acronym,_that.companyClass,_that.nationality,_that.society,_that.office,_that.document,_that.folio,_that.protocol,_that.registrationDate,_that.incorporationDate,_that.activityStartDate,_that.economicActivity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String legalName,  String tradeName,  String rif,  String kind,  String acronym,  String companyClass,  String nationality,  String society,  String office,  String document,  String folio,  String protocol,  String registrationDate,  String incorporationDate,  String activityStartDate,  String economicActivity)?  $default,) {final _that = this;
switch (_that) {
case _CompanyProfile() when $default != null:
return $default(_that.legalName,_that.tradeName,_that.rif,_that.kind,_that.acronym,_that.companyClass,_that.nationality,_that.society,_that.office,_that.document,_that.folio,_that.protocol,_that.registrationDate,_that.incorporationDate,_that.activityStartDate,_that.economicActivity);case _:
  return null;

}
}

}

/// @nodoc


class _CompanyProfile implements CompanyProfile {
  const _CompanyProfile({required this.legalName, required this.tradeName, required this.rif, required this.kind, required this.acronym, required this.companyClass, required this.nationality, required this.society, required this.office, required this.document, required this.folio, required this.protocol, required this.registrationDate, required this.incorporationDate, required this.activityStartDate, required this.economicActivity});
  

@override final  String legalName;
@override final  String tradeName;
@override final  String rif;
@override final  String kind;
@override final  String acronym;
@override final  String companyClass;
@override final  String nationality;
@override final  String society;
@override final  String office;
@override final  String document;
@override final  String folio;
@override final  String protocol;
@override final  String registrationDate;
@override final  String incorporationDate;
@override final  String activityStartDate;
@override final  String economicActivity;

/// Create a copy of CompanyProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompanyProfileCopyWith<_CompanyProfile> get copyWith => __$CompanyProfileCopyWithImpl<_CompanyProfile>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompanyProfile&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.acronym, acronym) || other.acronym == acronym)&&(identical(other.companyClass, companyClass) || other.companyClass == companyClass)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.society, society) || other.society == society)&&(identical(other.office, office) || other.office == office)&&(identical(other.document, document) || other.document == document)&&(identical(other.folio, folio) || other.folio == folio)&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.registrationDate, registrationDate) || other.registrationDate == registrationDate)&&(identical(other.incorporationDate, incorporationDate) || other.incorporationDate == incorporationDate)&&(identical(other.activityStartDate, activityStartDate) || other.activityStartDate == activityStartDate)&&(identical(other.economicActivity, economicActivity) || other.economicActivity == economicActivity));
}


@override
int get hashCode => Object.hash(runtimeType,legalName,tradeName,rif,kind,acronym,companyClass,nationality,society,office,document,folio,protocol,registrationDate,incorporationDate,activityStartDate,economicActivity);

@override
String toString() {
  return 'CompanyProfile(legalName: $legalName, tradeName: $tradeName, rif: $rif, kind: $kind, acronym: $acronym, companyClass: $companyClass, nationality: $nationality, society: $society, office: $office, document: $document, folio: $folio, protocol: $protocol, registrationDate: $registrationDate, incorporationDate: $incorporationDate, activityStartDate: $activityStartDate, economicActivity: $economicActivity)';
}


}

/// @nodoc
abstract mixin class _$CompanyProfileCopyWith<$Res> implements $CompanyProfileCopyWith<$Res> {
  factory _$CompanyProfileCopyWith(_CompanyProfile value, $Res Function(_CompanyProfile) _then) = __$CompanyProfileCopyWithImpl;
@override @useResult
$Res call({
 String legalName, String tradeName, String rif, String kind, String acronym, String companyClass, String nationality, String society, String office, String document, String folio, String protocol, String registrationDate, String incorporationDate, String activityStartDate, String economicActivity
});




}
/// @nodoc
class __$CompanyProfileCopyWithImpl<$Res>
    implements _$CompanyProfileCopyWith<$Res> {
  __$CompanyProfileCopyWithImpl(this._self, this._then);

  final _CompanyProfile _self;
  final $Res Function(_CompanyProfile) _then;

/// Create a copy of CompanyProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? legalName = null,Object? tradeName = null,Object? rif = null,Object? kind = null,Object? acronym = null,Object? companyClass = null,Object? nationality = null,Object? society = null,Object? office = null,Object? document = null,Object? folio = null,Object? protocol = null,Object? registrationDate = null,Object? incorporationDate = null,Object? activityStartDate = null,Object? economicActivity = null,}) {
  return _then(_CompanyProfile(
legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,acronym: null == acronym ? _self.acronym : acronym // ignore: cast_nullable_to_non_nullable
as String,companyClass: null == companyClass ? _self.companyClass : companyClass // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,society: null == society ? _self.society : society // ignore: cast_nullable_to_non_nullable
as String,office: null == office ? _self.office : office // ignore: cast_nullable_to_non_nullable
as String,document: null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as String,folio: null == folio ? _self.folio : folio // ignore: cast_nullable_to_non_nullable
as String,protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String,registrationDate: null == registrationDate ? _self.registrationDate : registrationDate // ignore: cast_nullable_to_non_nullable
as String,incorporationDate: null == incorporationDate ? _self.incorporationDate : incorporationDate // ignore: cast_nullable_to_non_nullable
as String,activityStartDate: null == activityStartDate ? _self.activityStartDate : activityStartDate // ignore: cast_nullable_to_non_nullable
as String,economicActivity: null == economicActivity ? _self.economicActivity : economicActivity // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$CompanyOnboardingData {

 CompanySituation? get situation; CompanyProfile? get company;/// Lo que devolvio SAREN en el camino del RIF, personas incluidas.
///
/// Su perfil es el mismo que [company]; lo que agrega son las personas,
/// que es contra quien se compara la cedula en los pasos siguientes. En
/// el camino A queda en `null`: ahi la empresa sale de su sesion.
 SarenCompany? get sarenCompany; AuthorizedPerson? get person;/// Si la cedula del panel esta en el padron: `false` si no esta, y `null`
/// si no se sabe. Con `false`, quien no figura en SAREN es un usuario no
/// identificado.
 bool? get personRegistered;/// Estado de la persona respecto a la empresa: el simulado de una cedula
/// de prueba, el que resolvio el backend en el camino A, o `null` si no
/// se sabe. Ver [CompanyAccessStanding].
 CompanyAccessStanding? get accessStanding;/// RIF sin guiones de la empresa para la que el backend resolvio
/// [accessStanding], o `null` si no lo resolvio el backend. Vincular en
/// el camino A exige que sea el de la empresa identificada.
 String? get accessStandingRif;/// Persona del panel para la que el backend resolvio [accessStanding].
/// Vincular en el camino A exige que siga siendo la del panel.
 AuthorizedPerson? get accessStandingPerson;/// `true` si [accessStanding] es `linked` por la relacion que la persona
/// ya tiene en las empresas de su sesion y no por una aprobacion: la
/// empresa no esta activada y no tiene quien apruebe (2026-11-25). Antes
/// de vincular se comprueba otra vez que siga sin activar.
 bool get linkedByRegistry;/// `true` si la cedula del panel es de prueba. La cuenta que inicia sesion
/// no tiene por que ser esa cedula, y nada de esa persona llega al
/// backend: ni SAIME, ni `join-person`, ni `activate-company`.
 bool get isTestPerson;/// `true` mientras la persona activa su cuenta de persona natural desde
/// el login de la empresa: al terminar sigue con la empresa (`retomar`
/// de SeniatApp 2) y no va a su Inicio.
 bool get returnsToCompany;/// `true` si la persona ya hizo «Recuperar mis datos» en modo empresa:
/// despues de su login no se le vuelve a pedir el onboarding.
 bool get personalAccountReady;/// La empresa identificada por `onboarding/legal`, con su token. Si no
/// es `null`, el recorrido es una **activacion**: en el camino A tras
/// el usuario y la clave de la empresa, en el B tras la inscripcion. Sin
/// ella, el panel es el del login con el usuario de la empresa.
 LegalIdentification? get legalIdentification;/// Usuario del portal de la empresa (camino A), para pedir solo la clave
/// si el token vence o si hay que activarla. **La clave no se guarda.**
 String? get companyUsername;/// `true` si el panel es el del login con el usuario de la empresa (la
/// sesion era de la empresa): tras el login de la persona se consulta
/// su vinculo como en el camino A, y la empresa sin activar se activa
/// pidiendo otra vez su clave.
 bool get fromCompanySession;/// `true` si la persona arranco la activacion desde dentro de la app,
/// con su sesion personal ya abierta y su onboarding hecho
/// («Activar mi empresa», 2026-11-23). No hay panel ni login personal:
/// la persona es la de la sesion, y su cedula sale de ella, nunca de un
/// campo escrito.
 bool get fromPersonalSession;/// RIF sin guiones de la empresa que la persona eligio activar desde su
/// sesion, o `null` si no eligio una. El usuario y la clave de otra
/// empresa se rechazan: vincular no se deshace.
 String? get expectedRif;/// Token con el que ya se vinculo a la persona; con otro token hay que
/// vincularla de nuevo, porque activar solo ve las personas de su token.
 String? get linkedWithToken;/// Datos de la empresa nueva del camino B.
 NewCompanyApplication? get application;/// Por que no se pudo inscribir la empresa en el ultimo intento; lo
/// muestra el resumen. `null` antes de intentar o mientras se intenta.
 String? get inscriptionError;
/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompanyOnboardingDataCopyWith<CompanyOnboardingData> get copyWith => _$CompanyOnboardingDataCopyWithImpl<CompanyOnboardingData>(this as CompanyOnboardingData, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompanyOnboardingData&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.company, company) || other.company == company)&&(identical(other.sarenCompany, sarenCompany) || other.sarenCompany == sarenCompany)&&(identical(other.person, person) || other.person == person)&&(identical(other.personRegistered, personRegistered) || other.personRegistered == personRegistered)&&(identical(other.accessStanding, accessStanding) || other.accessStanding == accessStanding)&&(identical(other.accessStandingRif, accessStandingRif) || other.accessStandingRif == accessStandingRif)&&(identical(other.accessStandingPerson, accessStandingPerson) || other.accessStandingPerson == accessStandingPerson)&&(identical(other.linkedByRegistry, linkedByRegistry) || other.linkedByRegistry == linkedByRegistry)&&(identical(other.isTestPerson, isTestPerson) || other.isTestPerson == isTestPerson)&&(identical(other.returnsToCompany, returnsToCompany) || other.returnsToCompany == returnsToCompany)&&(identical(other.personalAccountReady, personalAccountReady) || other.personalAccountReady == personalAccountReady)&&(identical(other.legalIdentification, legalIdentification) || other.legalIdentification == legalIdentification)&&(identical(other.companyUsername, companyUsername) || other.companyUsername == companyUsername)&&(identical(other.fromCompanySession, fromCompanySession) || other.fromCompanySession == fromCompanySession)&&(identical(other.fromPersonalSession, fromPersonalSession) || other.fromPersonalSession == fromPersonalSession)&&(identical(other.expectedRif, expectedRif) || other.expectedRif == expectedRif)&&(identical(other.linkedWithToken, linkedWithToken) || other.linkedWithToken == linkedWithToken)&&(identical(other.application, application) || other.application == application)&&(identical(other.inscriptionError, inscriptionError) || other.inscriptionError == inscriptionError));
}


@override
int get hashCode => Object.hashAll([runtimeType,situation,company,sarenCompany,person,personRegistered,accessStanding,accessStandingRif,accessStandingPerson,linkedByRegistry,isTestPerson,returnsToCompany,personalAccountReady,legalIdentification,companyUsername,fromCompanySession,fromPersonalSession,expectedRif,linkedWithToken,application,inscriptionError]);

@override
String toString() {
  return 'CompanyOnboardingData(situation: $situation, company: $company, sarenCompany: $sarenCompany, person: $person, personRegistered: $personRegistered, accessStanding: $accessStanding, accessStandingRif: $accessStandingRif, accessStandingPerson: $accessStandingPerson, linkedByRegistry: $linkedByRegistry, isTestPerson: $isTestPerson, returnsToCompany: $returnsToCompany, personalAccountReady: $personalAccountReady, legalIdentification: $legalIdentification, companyUsername: $companyUsername, fromCompanySession: $fromCompanySession, fromPersonalSession: $fromPersonalSession, expectedRif: $expectedRif, linkedWithToken: $linkedWithToken, application: $application, inscriptionError: $inscriptionError)';
}


}

/// @nodoc
abstract mixin class $CompanyOnboardingDataCopyWith<$Res>  {
  factory $CompanyOnboardingDataCopyWith(CompanyOnboardingData value, $Res Function(CompanyOnboardingData) _then) = _$CompanyOnboardingDataCopyWithImpl;
@useResult
$Res call({
 CompanySituation? situation, CompanyProfile? company, SarenCompany? sarenCompany, AuthorizedPerson? person, bool? personRegistered, CompanyAccessStanding? accessStanding, String? accessStandingRif, AuthorizedPerson? accessStandingPerson, bool linkedByRegistry, bool isTestPerson, bool returnsToCompany, bool personalAccountReady, LegalIdentification? legalIdentification, String? companyUsername, bool fromCompanySession, bool fromPersonalSession, String? expectedRif, String? linkedWithToken, NewCompanyApplication? application, String? inscriptionError
});


$CompanyProfileCopyWith<$Res>? get company;$AuthorizedPersonCopyWith<$Res>? get person;$AuthorizedPersonCopyWith<$Res>? get accessStandingPerson;$NewCompanyApplicationCopyWith<$Res>? get application;

}
/// @nodoc
class _$CompanyOnboardingDataCopyWithImpl<$Res>
    implements $CompanyOnboardingDataCopyWith<$Res> {
  _$CompanyOnboardingDataCopyWithImpl(this._self, this._then);

  final CompanyOnboardingData _self;
  final $Res Function(CompanyOnboardingData) _then;

/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? situation = freezed,Object? company = freezed,Object? sarenCompany = freezed,Object? person = freezed,Object? personRegistered = freezed,Object? accessStanding = freezed,Object? accessStandingRif = freezed,Object? accessStandingPerson = freezed,Object? linkedByRegistry = null,Object? isTestPerson = null,Object? returnsToCompany = null,Object? personalAccountReady = null,Object? legalIdentification = freezed,Object? companyUsername = freezed,Object? fromCompanySession = null,Object? fromPersonalSession = null,Object? expectedRif = freezed,Object? linkedWithToken = freezed,Object? application = freezed,Object? inscriptionError = freezed,}) {
  return _then(_self.copyWith(
situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as CompanySituation?,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as CompanyProfile?,sarenCompany: freezed == sarenCompany ? _self.sarenCompany : sarenCompany // ignore: cast_nullable_to_non_nullable
as SarenCompany?,person: freezed == person ? _self.person : person // ignore: cast_nullable_to_non_nullable
as AuthorizedPerson?,personRegistered: freezed == personRegistered ? _self.personRegistered : personRegistered // ignore: cast_nullable_to_non_nullable
as bool?,accessStanding: freezed == accessStanding ? _self.accessStanding : accessStanding // ignore: cast_nullable_to_non_nullable
as CompanyAccessStanding?,accessStandingRif: freezed == accessStandingRif ? _self.accessStandingRif : accessStandingRif // ignore: cast_nullable_to_non_nullable
as String?,accessStandingPerson: freezed == accessStandingPerson ? _self.accessStandingPerson : accessStandingPerson // ignore: cast_nullable_to_non_nullable
as AuthorizedPerson?,linkedByRegistry: null == linkedByRegistry ? _self.linkedByRegistry : linkedByRegistry // ignore: cast_nullable_to_non_nullable
as bool,isTestPerson: null == isTestPerson ? _self.isTestPerson : isTestPerson // ignore: cast_nullable_to_non_nullable
as bool,returnsToCompany: null == returnsToCompany ? _self.returnsToCompany : returnsToCompany // ignore: cast_nullable_to_non_nullable
as bool,personalAccountReady: null == personalAccountReady ? _self.personalAccountReady : personalAccountReady // ignore: cast_nullable_to_non_nullable
as bool,legalIdentification: freezed == legalIdentification ? _self.legalIdentification : legalIdentification // ignore: cast_nullable_to_non_nullable
as LegalIdentification?,companyUsername: freezed == companyUsername ? _self.companyUsername : companyUsername // ignore: cast_nullable_to_non_nullable
as String?,fromCompanySession: null == fromCompanySession ? _self.fromCompanySession : fromCompanySession // ignore: cast_nullable_to_non_nullable
as bool,fromPersonalSession: null == fromPersonalSession ? _self.fromPersonalSession : fromPersonalSession // ignore: cast_nullable_to_non_nullable
as bool,expectedRif: freezed == expectedRif ? _self.expectedRif : expectedRif // ignore: cast_nullable_to_non_nullable
as String?,linkedWithToken: freezed == linkedWithToken ? _self.linkedWithToken : linkedWithToken // ignore: cast_nullable_to_non_nullable
as String?,application: freezed == application ? _self.application : application // ignore: cast_nullable_to_non_nullable
as NewCompanyApplication?,inscriptionError: freezed == inscriptionError ? _self.inscriptionError : inscriptionError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompanyProfileCopyWith<$Res>? get company {
    if (_self.company == null) {
    return null;
  }

  return $CompanyProfileCopyWith<$Res>(_self.company!, (value) {
    return _then(_self.copyWith(company: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AuthorizedPersonCopyWith<$Res>? get person {
    if (_self.person == null) {
    return null;
  }

  return $AuthorizedPersonCopyWith<$Res>(_self.person!, (value) {
    return _then(_self.copyWith(person: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AuthorizedPersonCopyWith<$Res>? get accessStandingPerson {
    if (_self.accessStandingPerson == null) {
    return null;
  }

  return $AuthorizedPersonCopyWith<$Res>(_self.accessStandingPerson!, (value) {
    return _then(_self.copyWith(accessStandingPerson: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NewCompanyApplicationCopyWith<$Res>? get application {
    if (_self.application == null) {
    return null;
  }

  return $NewCompanyApplicationCopyWith<$Res>(_self.application!, (value) {
    return _then(_self.copyWith(application: value));
  });
}
}


/// Adds pattern-matching-related methods to [CompanyOnboardingData].
extension CompanyOnboardingDataPatterns on CompanyOnboardingData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompanyOnboardingData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompanyOnboardingData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompanyOnboardingData value)  $default,){
final _that = this;
switch (_that) {
case _CompanyOnboardingData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompanyOnboardingData value)?  $default,){
final _that = this;
switch (_that) {
case _CompanyOnboardingData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CompanySituation? situation,  CompanyProfile? company,  SarenCompany? sarenCompany,  AuthorizedPerson? person,  bool? personRegistered,  CompanyAccessStanding? accessStanding,  String? accessStandingRif,  AuthorizedPerson? accessStandingPerson,  bool linkedByRegistry,  bool isTestPerson,  bool returnsToCompany,  bool personalAccountReady,  LegalIdentification? legalIdentification,  String? companyUsername,  bool fromCompanySession,  bool fromPersonalSession,  String? expectedRif,  String? linkedWithToken,  NewCompanyApplication? application,  String? inscriptionError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompanyOnboardingData() when $default != null:
return $default(_that.situation,_that.company,_that.sarenCompany,_that.person,_that.personRegistered,_that.accessStanding,_that.accessStandingRif,_that.accessStandingPerson,_that.linkedByRegistry,_that.isTestPerson,_that.returnsToCompany,_that.personalAccountReady,_that.legalIdentification,_that.companyUsername,_that.fromCompanySession,_that.fromPersonalSession,_that.expectedRif,_that.linkedWithToken,_that.application,_that.inscriptionError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CompanySituation? situation,  CompanyProfile? company,  SarenCompany? sarenCompany,  AuthorizedPerson? person,  bool? personRegistered,  CompanyAccessStanding? accessStanding,  String? accessStandingRif,  AuthorizedPerson? accessStandingPerson,  bool linkedByRegistry,  bool isTestPerson,  bool returnsToCompany,  bool personalAccountReady,  LegalIdentification? legalIdentification,  String? companyUsername,  bool fromCompanySession,  bool fromPersonalSession,  String? expectedRif,  String? linkedWithToken,  NewCompanyApplication? application,  String? inscriptionError)  $default,) {final _that = this;
switch (_that) {
case _CompanyOnboardingData():
return $default(_that.situation,_that.company,_that.sarenCompany,_that.person,_that.personRegistered,_that.accessStanding,_that.accessStandingRif,_that.accessStandingPerson,_that.linkedByRegistry,_that.isTestPerson,_that.returnsToCompany,_that.personalAccountReady,_that.legalIdentification,_that.companyUsername,_that.fromCompanySession,_that.fromPersonalSession,_that.expectedRif,_that.linkedWithToken,_that.application,_that.inscriptionError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CompanySituation? situation,  CompanyProfile? company,  SarenCompany? sarenCompany,  AuthorizedPerson? person,  bool? personRegistered,  CompanyAccessStanding? accessStanding,  String? accessStandingRif,  AuthorizedPerson? accessStandingPerson,  bool linkedByRegistry,  bool isTestPerson,  bool returnsToCompany,  bool personalAccountReady,  LegalIdentification? legalIdentification,  String? companyUsername,  bool fromCompanySession,  bool fromPersonalSession,  String? expectedRif,  String? linkedWithToken,  NewCompanyApplication? application,  String? inscriptionError)?  $default,) {final _that = this;
switch (_that) {
case _CompanyOnboardingData() when $default != null:
return $default(_that.situation,_that.company,_that.sarenCompany,_that.person,_that.personRegistered,_that.accessStanding,_that.accessStandingRif,_that.accessStandingPerson,_that.linkedByRegistry,_that.isTestPerson,_that.returnsToCompany,_that.personalAccountReady,_that.legalIdentification,_that.companyUsername,_that.fromCompanySession,_that.fromPersonalSession,_that.expectedRif,_that.linkedWithToken,_that.application,_that.inscriptionError);case _:
  return null;

}
}

}

/// @nodoc


class _CompanyOnboardingData extends CompanyOnboardingData {
  const _CompanyOnboardingData({this.situation, this.company, this.sarenCompany, this.person, this.personRegistered, this.accessStanding, this.accessStandingRif, this.accessStandingPerson, this.linkedByRegistry = false, this.isTestPerson = false, this.returnsToCompany = false, this.personalAccountReady = false, this.legalIdentification, this.companyUsername, this.fromCompanySession = false, this.fromPersonalSession = false, this.expectedRif, this.linkedWithToken, this.application, this.inscriptionError}): super._();
  

@override final  CompanySituation? situation;
@override final  CompanyProfile? company;
/// Lo que devolvio SAREN en el camino del RIF, personas incluidas.
///
/// Su perfil es el mismo que [company]; lo que agrega son las personas,
/// que es contra quien se compara la cedula en los pasos siguientes. En
/// el camino A queda en `null`: ahi la empresa sale de su sesion.
@override final  SarenCompany? sarenCompany;
@override final  AuthorizedPerson? person;
/// Si la cedula del panel esta en el padron: `false` si no esta, y `null`
/// si no se sabe. Con `false`, quien no figura en SAREN es un usuario no
/// identificado.
@override final  bool? personRegistered;
/// Estado de la persona respecto a la empresa: el simulado de una cedula
/// de prueba, el que resolvio el backend en el camino A, o `null` si no
/// se sabe. Ver [CompanyAccessStanding].
@override final  CompanyAccessStanding? accessStanding;
/// RIF sin guiones de la empresa para la que el backend resolvio
/// [accessStanding], o `null` si no lo resolvio el backend. Vincular en
/// el camino A exige que sea el de la empresa identificada.
@override final  String? accessStandingRif;
/// Persona del panel para la que el backend resolvio [accessStanding].
/// Vincular en el camino A exige que siga siendo la del panel.
@override final  AuthorizedPerson? accessStandingPerson;
/// `true` si [accessStanding] es `linked` por la relacion que la persona
/// ya tiene en las empresas de su sesion y no por una aprobacion: la
/// empresa no esta activada y no tiene quien apruebe (2026-11-25). Antes
/// de vincular se comprueba otra vez que siga sin activar.
@override@JsonKey() final  bool linkedByRegistry;
/// `true` si la cedula del panel es de prueba. La cuenta que inicia sesion
/// no tiene por que ser esa cedula, y nada de esa persona llega al
/// backend: ni SAIME, ni `join-person`, ni `activate-company`.
@override@JsonKey() final  bool isTestPerson;
/// `true` mientras la persona activa su cuenta de persona natural desde
/// el login de la empresa: al terminar sigue con la empresa (`retomar`
/// de SeniatApp 2) y no va a su Inicio.
@override@JsonKey() final  bool returnsToCompany;
/// `true` si la persona ya hizo «Recuperar mis datos» en modo empresa:
/// despues de su login no se le vuelve a pedir el onboarding.
@override@JsonKey() final  bool personalAccountReady;
/// La empresa identificada por `onboarding/legal`, con su token. Si no
/// es `null`, el recorrido es una **activacion**: en el camino A tras
/// el usuario y la clave de la empresa, en el B tras la inscripcion. Sin
/// ella, el panel es el del login con el usuario de la empresa.
@override final  LegalIdentification? legalIdentification;
/// Usuario del portal de la empresa (camino A), para pedir solo la clave
/// si el token vence o si hay que activarla. **La clave no se guarda.**
@override final  String? companyUsername;
/// `true` si el panel es el del login con el usuario de la empresa (la
/// sesion era de la empresa): tras el login de la persona se consulta
/// su vinculo como en el camino A, y la empresa sin activar se activa
/// pidiendo otra vez su clave.
@override@JsonKey() final  bool fromCompanySession;
/// `true` si la persona arranco la activacion desde dentro de la app,
/// con su sesion personal ya abierta y su onboarding hecho
/// («Activar mi empresa», 2026-11-23). No hay panel ni login personal:
/// la persona es la de la sesion, y su cedula sale de ella, nunca de un
/// campo escrito.
@override@JsonKey() final  bool fromPersonalSession;
/// RIF sin guiones de la empresa que la persona eligio activar desde su
/// sesion, o `null` si no eligio una. El usuario y la clave de otra
/// empresa se rechazan: vincular no se deshace.
@override final  String? expectedRif;
/// Token con el que ya se vinculo a la persona; con otro token hay que
/// vincularla de nuevo, porque activar solo ve las personas de su token.
@override final  String? linkedWithToken;
/// Datos de la empresa nueva del camino B.
@override final  NewCompanyApplication? application;
/// Por que no se pudo inscribir la empresa en el ultimo intento; lo
/// muestra el resumen. `null` antes de intentar o mientras se intenta.
@override final  String? inscriptionError;

/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompanyOnboardingDataCopyWith<_CompanyOnboardingData> get copyWith => __$CompanyOnboardingDataCopyWithImpl<_CompanyOnboardingData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompanyOnboardingData&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.company, company) || other.company == company)&&(identical(other.sarenCompany, sarenCompany) || other.sarenCompany == sarenCompany)&&(identical(other.person, person) || other.person == person)&&(identical(other.personRegistered, personRegistered) || other.personRegistered == personRegistered)&&(identical(other.accessStanding, accessStanding) || other.accessStanding == accessStanding)&&(identical(other.accessStandingRif, accessStandingRif) || other.accessStandingRif == accessStandingRif)&&(identical(other.accessStandingPerson, accessStandingPerson) || other.accessStandingPerson == accessStandingPerson)&&(identical(other.linkedByRegistry, linkedByRegistry) || other.linkedByRegistry == linkedByRegistry)&&(identical(other.isTestPerson, isTestPerson) || other.isTestPerson == isTestPerson)&&(identical(other.returnsToCompany, returnsToCompany) || other.returnsToCompany == returnsToCompany)&&(identical(other.personalAccountReady, personalAccountReady) || other.personalAccountReady == personalAccountReady)&&(identical(other.legalIdentification, legalIdentification) || other.legalIdentification == legalIdentification)&&(identical(other.companyUsername, companyUsername) || other.companyUsername == companyUsername)&&(identical(other.fromCompanySession, fromCompanySession) || other.fromCompanySession == fromCompanySession)&&(identical(other.fromPersonalSession, fromPersonalSession) || other.fromPersonalSession == fromPersonalSession)&&(identical(other.expectedRif, expectedRif) || other.expectedRif == expectedRif)&&(identical(other.linkedWithToken, linkedWithToken) || other.linkedWithToken == linkedWithToken)&&(identical(other.application, application) || other.application == application)&&(identical(other.inscriptionError, inscriptionError) || other.inscriptionError == inscriptionError));
}


@override
int get hashCode => Object.hashAll([runtimeType,situation,company,sarenCompany,person,personRegistered,accessStanding,accessStandingRif,accessStandingPerson,linkedByRegistry,isTestPerson,returnsToCompany,personalAccountReady,legalIdentification,companyUsername,fromCompanySession,fromPersonalSession,expectedRif,linkedWithToken,application,inscriptionError]);

@override
String toString() {
  return 'CompanyOnboardingData(situation: $situation, company: $company, sarenCompany: $sarenCompany, person: $person, personRegistered: $personRegistered, accessStanding: $accessStanding, accessStandingRif: $accessStandingRif, accessStandingPerson: $accessStandingPerson, linkedByRegistry: $linkedByRegistry, isTestPerson: $isTestPerson, returnsToCompany: $returnsToCompany, personalAccountReady: $personalAccountReady, legalIdentification: $legalIdentification, companyUsername: $companyUsername, fromCompanySession: $fromCompanySession, fromPersonalSession: $fromPersonalSession, expectedRif: $expectedRif, linkedWithToken: $linkedWithToken, application: $application, inscriptionError: $inscriptionError)';
}


}

/// @nodoc
abstract mixin class _$CompanyOnboardingDataCopyWith<$Res> implements $CompanyOnboardingDataCopyWith<$Res> {
  factory _$CompanyOnboardingDataCopyWith(_CompanyOnboardingData value, $Res Function(_CompanyOnboardingData) _then) = __$CompanyOnboardingDataCopyWithImpl;
@override @useResult
$Res call({
 CompanySituation? situation, CompanyProfile? company, SarenCompany? sarenCompany, AuthorizedPerson? person, bool? personRegistered, CompanyAccessStanding? accessStanding, String? accessStandingRif, AuthorizedPerson? accessStandingPerson, bool linkedByRegistry, bool isTestPerson, bool returnsToCompany, bool personalAccountReady, LegalIdentification? legalIdentification, String? companyUsername, bool fromCompanySession, bool fromPersonalSession, String? expectedRif, String? linkedWithToken, NewCompanyApplication? application, String? inscriptionError
});


@override $CompanyProfileCopyWith<$Res>? get company;@override $AuthorizedPersonCopyWith<$Res>? get person;@override $AuthorizedPersonCopyWith<$Res>? get accessStandingPerson;@override $NewCompanyApplicationCopyWith<$Res>? get application;

}
/// @nodoc
class __$CompanyOnboardingDataCopyWithImpl<$Res>
    implements _$CompanyOnboardingDataCopyWith<$Res> {
  __$CompanyOnboardingDataCopyWithImpl(this._self, this._then);

  final _CompanyOnboardingData _self;
  final $Res Function(_CompanyOnboardingData) _then;

/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? situation = freezed,Object? company = freezed,Object? sarenCompany = freezed,Object? person = freezed,Object? personRegistered = freezed,Object? accessStanding = freezed,Object? accessStandingRif = freezed,Object? accessStandingPerson = freezed,Object? linkedByRegistry = null,Object? isTestPerson = null,Object? returnsToCompany = null,Object? personalAccountReady = null,Object? legalIdentification = freezed,Object? companyUsername = freezed,Object? fromCompanySession = null,Object? fromPersonalSession = null,Object? expectedRif = freezed,Object? linkedWithToken = freezed,Object? application = freezed,Object? inscriptionError = freezed,}) {
  return _then(_CompanyOnboardingData(
situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as CompanySituation?,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as CompanyProfile?,sarenCompany: freezed == sarenCompany ? _self.sarenCompany : sarenCompany // ignore: cast_nullable_to_non_nullable
as SarenCompany?,person: freezed == person ? _self.person : person // ignore: cast_nullable_to_non_nullable
as AuthorizedPerson?,personRegistered: freezed == personRegistered ? _self.personRegistered : personRegistered // ignore: cast_nullable_to_non_nullable
as bool?,accessStanding: freezed == accessStanding ? _self.accessStanding : accessStanding // ignore: cast_nullable_to_non_nullable
as CompanyAccessStanding?,accessStandingRif: freezed == accessStandingRif ? _self.accessStandingRif : accessStandingRif // ignore: cast_nullable_to_non_nullable
as String?,accessStandingPerson: freezed == accessStandingPerson ? _self.accessStandingPerson : accessStandingPerson // ignore: cast_nullable_to_non_nullable
as AuthorizedPerson?,linkedByRegistry: null == linkedByRegistry ? _self.linkedByRegistry : linkedByRegistry // ignore: cast_nullable_to_non_nullable
as bool,isTestPerson: null == isTestPerson ? _self.isTestPerson : isTestPerson // ignore: cast_nullable_to_non_nullable
as bool,returnsToCompany: null == returnsToCompany ? _self.returnsToCompany : returnsToCompany // ignore: cast_nullable_to_non_nullable
as bool,personalAccountReady: null == personalAccountReady ? _self.personalAccountReady : personalAccountReady // ignore: cast_nullable_to_non_nullable
as bool,legalIdentification: freezed == legalIdentification ? _self.legalIdentification : legalIdentification // ignore: cast_nullable_to_non_nullable
as LegalIdentification?,companyUsername: freezed == companyUsername ? _self.companyUsername : companyUsername // ignore: cast_nullable_to_non_nullable
as String?,fromCompanySession: null == fromCompanySession ? _self.fromCompanySession : fromCompanySession // ignore: cast_nullable_to_non_nullable
as bool,fromPersonalSession: null == fromPersonalSession ? _self.fromPersonalSession : fromPersonalSession // ignore: cast_nullable_to_non_nullable
as bool,expectedRif: freezed == expectedRif ? _self.expectedRif : expectedRif // ignore: cast_nullable_to_non_nullable
as String?,linkedWithToken: freezed == linkedWithToken ? _self.linkedWithToken : linkedWithToken // ignore: cast_nullable_to_non_nullable
as String?,application: freezed == application ? _self.application : application // ignore: cast_nullable_to_non_nullable
as NewCompanyApplication?,inscriptionError: freezed == inscriptionError ? _self.inscriptionError : inscriptionError // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompanyProfileCopyWith<$Res>? get company {
    if (_self.company == null) {
    return null;
  }

  return $CompanyProfileCopyWith<$Res>(_self.company!, (value) {
    return _then(_self.copyWith(company: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AuthorizedPersonCopyWith<$Res>? get person {
    if (_self.person == null) {
    return null;
  }

  return $AuthorizedPersonCopyWith<$Res>(_self.person!, (value) {
    return _then(_self.copyWith(person: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AuthorizedPersonCopyWith<$Res>? get accessStandingPerson {
    if (_self.accessStandingPerson == null) {
    return null;
  }

  return $AuthorizedPersonCopyWith<$Res>(_self.accessStandingPerson!, (value) {
    return _then(_self.copyWith(accessStandingPerson: value));
  });
}/// Create a copy of CompanyOnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NewCompanyApplicationCopyWith<$Res>? get application {
    if (_self.application == null) {
    return null;
  }

  return $NewCompanyApplicationCopyWith<$Res>(_self.application!, (value) {
    return _then(_self.copyWith(application: value));
  });
}
}

// dart format on
