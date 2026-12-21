// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'onboarding_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IdentitySummary {

 String get fullName; String get username; String get nationality; String get maskedIdNumber; String get fullIdNumber; String get source; String get accountStatus;
/// Create a copy of IdentitySummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IdentitySummaryCopyWith<IdentitySummary> get copyWith => _$IdentitySummaryCopyWithImpl<IdentitySummary>(this as IdentitySummary, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IdentitySummary&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.maskedIdNumber, maskedIdNumber) || other.maskedIdNumber == maskedIdNumber)&&(identical(other.fullIdNumber, fullIdNumber) || other.fullIdNumber == fullIdNumber)&&(identical(other.source, source) || other.source == source)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,fullName,username,nationality,maskedIdNumber,fullIdNumber,source,accountStatus);

@override
String toString() {
  return 'IdentitySummary(fullName: $fullName, username: $username, nationality: $nationality, maskedIdNumber: $maskedIdNumber, fullIdNumber: $fullIdNumber, source: $source, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class $IdentitySummaryCopyWith<$Res>  {
  factory $IdentitySummaryCopyWith(IdentitySummary value, $Res Function(IdentitySummary) _then) = _$IdentitySummaryCopyWithImpl;
@useResult
$Res call({
 String fullName, String username, String nationality, String maskedIdNumber, String fullIdNumber, String source, String accountStatus
});




}
/// @nodoc
class _$IdentitySummaryCopyWithImpl<$Res>
    implements $IdentitySummaryCopyWith<$Res> {
  _$IdentitySummaryCopyWithImpl(this._self, this._then);

  final IdentitySummary _self;
  final $Res Function(IdentitySummary) _then;

/// Create a copy of IdentitySummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullName = null,Object? username = null,Object? nationality = null,Object? maskedIdNumber = null,Object? fullIdNumber = null,Object? source = null,Object? accountStatus = null,}) {
  return _then(_self.copyWith(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,maskedIdNumber: null == maskedIdNumber ? _self.maskedIdNumber : maskedIdNumber // ignore: cast_nullable_to_non_nullable
as String,fullIdNumber: null == fullIdNumber ? _self.fullIdNumber : fullIdNumber // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [IdentitySummary].
extension IdentitySummaryPatterns on IdentitySummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IdentitySummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IdentitySummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IdentitySummary value)  $default,){
final _that = this;
switch (_that) {
case _IdentitySummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IdentitySummary value)?  $default,){
final _that = this;
switch (_that) {
case _IdentitySummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fullName,  String username,  String nationality,  String maskedIdNumber,  String fullIdNumber,  String source,  String accountStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IdentitySummary() when $default != null:
return $default(_that.fullName,_that.username,_that.nationality,_that.maskedIdNumber,_that.fullIdNumber,_that.source,_that.accountStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fullName,  String username,  String nationality,  String maskedIdNumber,  String fullIdNumber,  String source,  String accountStatus)  $default,) {final _that = this;
switch (_that) {
case _IdentitySummary():
return $default(_that.fullName,_that.username,_that.nationality,_that.maskedIdNumber,_that.fullIdNumber,_that.source,_that.accountStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fullName,  String username,  String nationality,  String maskedIdNumber,  String fullIdNumber,  String source,  String accountStatus)?  $default,) {final _that = this;
switch (_that) {
case _IdentitySummary() when $default != null:
return $default(_that.fullName,_that.username,_that.nationality,_that.maskedIdNumber,_that.fullIdNumber,_that.source,_that.accountStatus);case _:
  return null;

}
}

}

/// @nodoc


class _IdentitySummary implements IdentitySummary {
  const _IdentitySummary({required this.fullName, required this.username, required this.nationality, required this.maskedIdNumber, required this.fullIdNumber, required this.source, required this.accountStatus});
  

@override final  String fullName;
@override final  String username;
@override final  String nationality;
@override final  String maskedIdNumber;
@override final  String fullIdNumber;
@override final  String source;
@override final  String accountStatus;

/// Create a copy of IdentitySummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IdentitySummaryCopyWith<_IdentitySummary> get copyWith => __$IdentitySummaryCopyWithImpl<_IdentitySummary>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IdentitySummary&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.username, username) || other.username == username)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.maskedIdNumber, maskedIdNumber) || other.maskedIdNumber == maskedIdNumber)&&(identical(other.fullIdNumber, fullIdNumber) || other.fullIdNumber == fullIdNumber)&&(identical(other.source, source) || other.source == source)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus));
}


@override
int get hashCode => Object.hash(runtimeType,fullName,username,nationality,maskedIdNumber,fullIdNumber,source,accountStatus);

@override
String toString() {
  return 'IdentitySummary(fullName: $fullName, username: $username, nationality: $nationality, maskedIdNumber: $maskedIdNumber, fullIdNumber: $fullIdNumber, source: $source, accountStatus: $accountStatus)';
}


}

/// @nodoc
abstract mixin class _$IdentitySummaryCopyWith<$Res> implements $IdentitySummaryCopyWith<$Res> {
  factory _$IdentitySummaryCopyWith(_IdentitySummary value, $Res Function(_IdentitySummary) _then) = __$IdentitySummaryCopyWithImpl;
@override @useResult
$Res call({
 String fullName, String username, String nationality, String maskedIdNumber, String fullIdNumber, String source, String accountStatus
});




}
/// @nodoc
class __$IdentitySummaryCopyWithImpl<$Res>
    implements _$IdentitySummaryCopyWith<$Res> {
  __$IdentitySummaryCopyWithImpl(this._self, this._then);

  final _IdentitySummary _self;
  final $Res Function(_IdentitySummary) _then;

/// Create a copy of IdentitySummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullName = null,Object? username = null,Object? nationality = null,Object? maskedIdNumber = null,Object? fullIdNumber = null,Object? source = null,Object? accountStatus = null,}) {
  return _then(_IdentitySummary(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,maskedIdNumber: null == maskedIdNumber ? _self.maskedIdNumber : maskedIdNumber // ignore: cast_nullable_to_non_nullable
as String,fullIdNumber: null == fullIdNumber ? _self.fullIdNumber : fullIdNumber // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$VerifiedContact {

 String get value; bool get isVerified;/// `true` cuando el servidor acepto el codigo de este contacto.
///
/// Separado de [isVerified] (guardado en el padron) porque un codigo
/// aceptado queda consumido: si guardar falla despues, reintentar tiene
/// que saltarse la validacion, que ya no serviria.
 bool get codeAccepted;
/// Create a copy of VerifiedContact
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VerifiedContactCopyWith<VerifiedContact> get copyWith => _$VerifiedContactCopyWithImpl<VerifiedContact>(this as VerifiedContact, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VerifiedContact&&(identical(other.value, value) || other.value == value)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.codeAccepted, codeAccepted) || other.codeAccepted == codeAccepted));
}


@override
int get hashCode => Object.hash(runtimeType,value,isVerified,codeAccepted);

@override
String toString() {
  return 'VerifiedContact(value: $value, isVerified: $isVerified, codeAccepted: $codeAccepted)';
}


}

/// @nodoc
abstract mixin class $VerifiedContactCopyWith<$Res>  {
  factory $VerifiedContactCopyWith(VerifiedContact value, $Res Function(VerifiedContact) _then) = _$VerifiedContactCopyWithImpl;
@useResult
$Res call({
 String value, bool isVerified, bool codeAccepted
});




}
/// @nodoc
class _$VerifiedContactCopyWithImpl<$Res>
    implements $VerifiedContactCopyWith<$Res> {
  _$VerifiedContactCopyWithImpl(this._self, this._then);

  final VerifiedContact _self;
  final $Res Function(VerifiedContact) _then;

/// Create a copy of VerifiedContact
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? value = null,Object? isVerified = null,Object? codeAccepted = null,}) {
  return _then(_self.copyWith(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,codeAccepted: null == codeAccepted ? _self.codeAccepted : codeAccepted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [VerifiedContact].
extension VerifiedContactPatterns on VerifiedContact {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VerifiedContact value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VerifiedContact() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VerifiedContact value)  $default,){
final _that = this;
switch (_that) {
case _VerifiedContact():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VerifiedContact value)?  $default,){
final _that = this;
switch (_that) {
case _VerifiedContact() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String value,  bool isVerified,  bool codeAccepted)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VerifiedContact() when $default != null:
return $default(_that.value,_that.isVerified,_that.codeAccepted);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String value,  bool isVerified,  bool codeAccepted)  $default,) {final _that = this;
switch (_that) {
case _VerifiedContact():
return $default(_that.value,_that.isVerified,_that.codeAccepted);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String value,  bool isVerified,  bool codeAccepted)?  $default,) {final _that = this;
switch (_that) {
case _VerifiedContact() when $default != null:
return $default(_that.value,_that.isVerified,_that.codeAccepted);case _:
  return null;

}
}

}

/// @nodoc


class _VerifiedContact implements VerifiedContact {
  const _VerifiedContact({this.value = '', this.isVerified = false, this.codeAccepted = false});
  

@override@JsonKey() final  String value;
@override@JsonKey() final  bool isVerified;
/// `true` cuando el servidor acepto el codigo de este contacto.
///
/// Separado de [isVerified] (guardado en el padron) porque un codigo
/// aceptado queda consumido: si guardar falla despues, reintentar tiene
/// que saltarse la validacion, que ya no serviria.
@override@JsonKey() final  bool codeAccepted;

/// Create a copy of VerifiedContact
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VerifiedContactCopyWith<_VerifiedContact> get copyWith => __$VerifiedContactCopyWithImpl<_VerifiedContact>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VerifiedContact&&(identical(other.value, value) || other.value == value)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.codeAccepted, codeAccepted) || other.codeAccepted == codeAccepted));
}


@override
int get hashCode => Object.hash(runtimeType,value,isVerified,codeAccepted);

@override
String toString() {
  return 'VerifiedContact(value: $value, isVerified: $isVerified, codeAccepted: $codeAccepted)';
}


}

/// @nodoc
abstract mixin class _$VerifiedContactCopyWith<$Res> implements $VerifiedContactCopyWith<$Res> {
  factory _$VerifiedContactCopyWith(_VerifiedContact value, $Res Function(_VerifiedContact) _then) = __$VerifiedContactCopyWithImpl;
@override @useResult
$Res call({
 String value, bool isVerified, bool codeAccepted
});




}
/// @nodoc
class __$VerifiedContactCopyWithImpl<$Res>
    implements _$VerifiedContactCopyWith<$Res> {
  __$VerifiedContactCopyWithImpl(this._self, this._then);

  final _VerifiedContact _self;
  final $Res Function(_VerifiedContact) _then;

/// Create a copy of VerifiedContact
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,Object? isVerified = null,Object? codeAccepted = null,}) {
  return _then(_VerifiedContact(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,codeAccepted: null == codeAccepted ? _self.codeAccepted : codeAccepted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$OnboardingData {

 AccountProfile? get profile; AccountSituation? get situation; IdentitySummary? get identity; VerifiedContact get email; VerifiedContact get phone; FiscalAddress get address; bool get addressConfirmed; bool get biometricsEnabled;/// Donde esta la persona en el padron, segun la busqueda por RIF que se
/// hace al cargar la cuenta. `null` en el camino "soy nuevo" y antes de
/// buscar. Decide si el correo, el
/// telefono y el domicilio se escriben de verdad: ver [writesToRegistry].
 RegistryStatus? get registryStatus;// Solo del camino "soy nuevo": la cedula que se valida al empezar y el
// usuario que se crea al final. En el camino del usuario existente ambos
// salen de `identity`, que llega ya resuelto desde el login.
 String get nationality; String get idNumber; String? get createdUsername;/// RIF crudo de la empresa a la que la sesion se cambia al terminar, en
/// el camino A ("la empresa ya tiene usuario SENIAT").
///
/// La persona escribio su cedula en el panel de la empresa, inicio sesion
/// con su usuario y hace el onboarding de persona natural **tal cual**,
/// con verificacion real. Lo unico que cambia es el final: la pantalla de
/// exito marca la empresa como activada y pide el cambio a ella. En el
/// camino B queda en `null`: la empresa todavia no esta inscrita y la
/// persona termina en su Inicio personal.
 String? get switchToCompanyRif;/// `true` si este onboarding lo arranco el flujo de una empresa
/// (`startAsCompanyOperator`). El estado de ese flujo vive mas que un
/// recorrido: sin esta marca, lo de uno abandonado se colaria en el
/// onboarding comun de otra persona.
 bool get startedFromCompany;/// Camino de empresa que sigue cuando la persona termina su onboarding:
/// en el A, asociarla a la empresa y activarla; en el B, inscribir la
/// empresa. `null` fuera de una activacion de empresa (2026-10-29).
 CompanySituation? get companyActivation;/// Lo que SAIME informo de la persona al aprobar la prueba de vida, en
/// el camino "soy nuevo". `null` si no informo nada.
 SaimeIdentity? get saimeIdentity;/// Code de la verificacion de SAIME aprobada, para volver a consultarla
/// si no trajo los datos de la persona.
 String? get saimeTransactionCode;/// Sesion de inscripcion de `auth-service`, abierta con captcha tras la
/// verificacion facial. Solo en memoria: perderla cuesta un captcha.
 OnboardingSession? get onboardingSession;/// Codigo pendiente del correo. Se borra cuando deja de servir: al
/// acertar, con el tercer error o si el servidor lo da por vencido.
 OtpChallenge? get emailChallenge;/// Codigo pendiente del telefono. Mismo criterio que [emailChallenge].
 OtpChallenge? get phoneChallenge;/// RIF que asigno el cierre. **No se puede volver a consultar**: es lo
/// unico que queda del expediente despues de cerrarlo.
 String? get assignedRif;/// RIF ya asignado y sin cuenta en "soy nuevo" (el 409 de `registration`
/// con `nextAction: COMPLETE`): "Cree su clave" lo muestra y `completion`
/// crea la cuenta.
 String? get pendingRif;/// Campo personal que el SAIME no trajo y el registro exige
/// (`onboarding.new_person.field_required`), o `null`. Mientras tenga
/// valor, «Soy nuevo» pide sus datos personales antes de la clave.
 String? get missingPersonalField;/// Empresas de la persona que trajo `new-person/identity` (B-35), o
/// `null` si no se pudieron leer. Una identidad repetida no las borra.
 PersonCompanies? get companies;/// Datos personales de "soy nuevo", que viajan en `registration`.
 PersonalData? get personalData;/// Nacionalidad de una cedula `E` en "soy nuevo", del catalogo de
/// paises. Una `V` no la lleva: el servidor pone `VE`.
 CatalogOption? get nationalityCountry;
/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OnboardingDataCopyWith<OnboardingData> get copyWith => _$OnboardingDataCopyWithImpl<OnboardingData>(this as OnboardingData, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OnboardingData&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.identity, identity) || other.identity == identity)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.addressConfirmed, addressConfirmed) || other.addressConfirmed == addressConfirmed)&&(identical(other.biometricsEnabled, biometricsEnabled) || other.biometricsEnabled == biometricsEnabled)&&(identical(other.registryStatus, registryStatus) || other.registryStatus == registryStatus)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.idNumber, idNumber) || other.idNumber == idNumber)&&(identical(other.createdUsername, createdUsername) || other.createdUsername == createdUsername)&&(identical(other.switchToCompanyRif, switchToCompanyRif) || other.switchToCompanyRif == switchToCompanyRif)&&(identical(other.startedFromCompany, startedFromCompany) || other.startedFromCompany == startedFromCompany)&&(identical(other.companyActivation, companyActivation) || other.companyActivation == companyActivation)&&(identical(other.saimeIdentity, saimeIdentity) || other.saimeIdentity == saimeIdentity)&&(identical(other.saimeTransactionCode, saimeTransactionCode) || other.saimeTransactionCode == saimeTransactionCode)&&(identical(other.onboardingSession, onboardingSession) || other.onboardingSession == onboardingSession)&&(identical(other.emailChallenge, emailChallenge) || other.emailChallenge == emailChallenge)&&(identical(other.phoneChallenge, phoneChallenge) || other.phoneChallenge == phoneChallenge)&&(identical(other.assignedRif, assignedRif) || other.assignedRif == assignedRif)&&(identical(other.pendingRif, pendingRif) || other.pendingRif == pendingRif)&&(identical(other.missingPersonalField, missingPersonalField) || other.missingPersonalField == missingPersonalField)&&(identical(other.companies, companies) || other.companies == companies)&&(identical(other.personalData, personalData) || other.personalData == personalData)&&(identical(other.nationalityCountry, nationalityCountry) || other.nationalityCountry == nationalityCountry));
}


@override
int get hashCode => Object.hashAll([runtimeType,profile,situation,identity,email,phone,address,addressConfirmed,biometricsEnabled,registryStatus,nationality,idNumber,createdUsername,switchToCompanyRif,startedFromCompany,companyActivation,saimeIdentity,saimeTransactionCode,onboardingSession,emailChallenge,phoneChallenge,assignedRif,pendingRif,missingPersonalField,companies,personalData,nationalityCountry]);

@override
String toString() {
  return 'OnboardingData(profile: $profile, situation: $situation, identity: $identity, email: $email, phone: $phone, address: $address, addressConfirmed: $addressConfirmed, biometricsEnabled: $biometricsEnabled, registryStatus: $registryStatus, nationality: $nationality, idNumber: $idNumber, createdUsername: $createdUsername, switchToCompanyRif: $switchToCompanyRif, startedFromCompany: $startedFromCompany, companyActivation: $companyActivation, saimeIdentity: $saimeIdentity, saimeTransactionCode: $saimeTransactionCode, onboardingSession: $onboardingSession, emailChallenge: $emailChallenge, phoneChallenge: $phoneChallenge, assignedRif: $assignedRif, pendingRif: $pendingRif, missingPersonalField: $missingPersonalField, companies: $companies, personalData: $personalData, nationalityCountry: $nationalityCountry)';
}


}

/// @nodoc
abstract mixin class $OnboardingDataCopyWith<$Res>  {
  factory $OnboardingDataCopyWith(OnboardingData value, $Res Function(OnboardingData) _then) = _$OnboardingDataCopyWithImpl;
@useResult
$Res call({
 AccountProfile? profile, AccountSituation? situation, IdentitySummary? identity, VerifiedContact email, VerifiedContact phone, FiscalAddress address, bool addressConfirmed, bool biometricsEnabled, RegistryStatus? registryStatus, String nationality, String idNumber, String? createdUsername, String? switchToCompanyRif, bool startedFromCompany, CompanySituation? companyActivation, SaimeIdentity? saimeIdentity, String? saimeTransactionCode, OnboardingSession? onboardingSession, OtpChallenge? emailChallenge, OtpChallenge? phoneChallenge, String? assignedRif, String? pendingRif, String? missingPersonalField, PersonCompanies? companies, PersonalData? personalData, CatalogOption? nationalityCountry
});


$IdentitySummaryCopyWith<$Res>? get identity;$VerifiedContactCopyWith<$Res> get email;$VerifiedContactCopyWith<$Res> get phone;$FiscalAddressCopyWith<$Res> get address;$RegistryStatusCopyWith<$Res>? get registryStatus;$SaimeIdentityCopyWith<$Res>? get saimeIdentity;$PersonalDataCopyWith<$Res>? get personalData;$CatalogOptionCopyWith<$Res>? get nationalityCountry;

}
/// @nodoc
class _$OnboardingDataCopyWithImpl<$Res>
    implements $OnboardingDataCopyWith<$Res> {
  _$OnboardingDataCopyWithImpl(this._self, this._then);

  final OnboardingData _self;
  final $Res Function(OnboardingData) _then;

/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profile = freezed,Object? situation = freezed,Object? identity = freezed,Object? email = null,Object? phone = null,Object? address = null,Object? addressConfirmed = null,Object? biometricsEnabled = null,Object? registryStatus = freezed,Object? nationality = null,Object? idNumber = null,Object? createdUsername = freezed,Object? switchToCompanyRif = freezed,Object? startedFromCompany = null,Object? companyActivation = freezed,Object? saimeIdentity = freezed,Object? saimeTransactionCode = freezed,Object? onboardingSession = freezed,Object? emailChallenge = freezed,Object? phoneChallenge = freezed,Object? assignedRif = freezed,Object? pendingRif = freezed,Object? missingPersonalField = freezed,Object? companies = freezed,Object? personalData = freezed,Object? nationalityCountry = freezed,}) {
  return _then(_self.copyWith(
profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as AccountProfile?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as AccountSituation?,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as IdentitySummary?,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as VerifiedContact,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as VerifiedContact,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress,addressConfirmed: null == addressConfirmed ? _self.addressConfirmed : addressConfirmed // ignore: cast_nullable_to_non_nullable
as bool,biometricsEnabled: null == biometricsEnabled ? _self.biometricsEnabled : biometricsEnabled // ignore: cast_nullable_to_non_nullable
as bool,registryStatus: freezed == registryStatus ? _self.registryStatus : registryStatus // ignore: cast_nullable_to_non_nullable
as RegistryStatus?,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,createdUsername: freezed == createdUsername ? _self.createdUsername : createdUsername // ignore: cast_nullable_to_non_nullable
as String?,switchToCompanyRif: freezed == switchToCompanyRif ? _self.switchToCompanyRif : switchToCompanyRif // ignore: cast_nullable_to_non_nullable
as String?,startedFromCompany: null == startedFromCompany ? _self.startedFromCompany : startedFromCompany // ignore: cast_nullable_to_non_nullable
as bool,companyActivation: freezed == companyActivation ? _self.companyActivation : companyActivation // ignore: cast_nullable_to_non_nullable
as CompanySituation?,saimeIdentity: freezed == saimeIdentity ? _self.saimeIdentity : saimeIdentity // ignore: cast_nullable_to_non_nullable
as SaimeIdentity?,saimeTransactionCode: freezed == saimeTransactionCode ? _self.saimeTransactionCode : saimeTransactionCode // ignore: cast_nullable_to_non_nullable
as String?,onboardingSession: freezed == onboardingSession ? _self.onboardingSession : onboardingSession // ignore: cast_nullable_to_non_nullable
as OnboardingSession?,emailChallenge: freezed == emailChallenge ? _self.emailChallenge : emailChallenge // ignore: cast_nullable_to_non_nullable
as OtpChallenge?,phoneChallenge: freezed == phoneChallenge ? _self.phoneChallenge : phoneChallenge // ignore: cast_nullable_to_non_nullable
as OtpChallenge?,assignedRif: freezed == assignedRif ? _self.assignedRif : assignedRif // ignore: cast_nullable_to_non_nullable
as String?,pendingRif: freezed == pendingRif ? _self.pendingRif : pendingRif // ignore: cast_nullable_to_non_nullable
as String?,missingPersonalField: freezed == missingPersonalField ? _self.missingPersonalField : missingPersonalField // ignore: cast_nullable_to_non_nullable
as String?,companies: freezed == companies ? _self.companies : companies // ignore: cast_nullable_to_non_nullable
as PersonCompanies?,personalData: freezed == personalData ? _self.personalData : personalData // ignore: cast_nullable_to_non_nullable
as PersonalData?,nationalityCountry: freezed == nationalityCountry ? _self.nationalityCountry : nationalityCountry // ignore: cast_nullable_to_non_nullable
as CatalogOption?,
  ));
}
/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IdentitySummaryCopyWith<$Res>? get identity {
    if (_self.identity == null) {
    return null;
  }

  return $IdentitySummaryCopyWith<$Res>(_self.identity!, (value) {
    return _then(_self.copyWith(identity: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VerifiedContactCopyWith<$Res> get email {
  
  return $VerifiedContactCopyWith<$Res>(_self.email, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VerifiedContactCopyWith<$Res> get phone {
  
  return $VerifiedContactCopyWith<$Res>(_self.phone, (value) {
    return _then(_self.copyWith(phone: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res> get address {
  
  return $FiscalAddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RegistryStatusCopyWith<$Res>? get registryStatus {
    if (_self.registryStatus == null) {
    return null;
  }

  return $RegistryStatusCopyWith<$Res>(_self.registryStatus!, (value) {
    return _then(_self.copyWith(registryStatus: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SaimeIdentityCopyWith<$Res>? get saimeIdentity {
    if (_self.saimeIdentity == null) {
    return null;
  }

  return $SaimeIdentityCopyWith<$Res>(_self.saimeIdentity!, (value) {
    return _then(_self.copyWith(saimeIdentity: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PersonalDataCopyWith<$Res>? get personalData {
    if (_self.personalData == null) {
    return null;
  }

  return $PersonalDataCopyWith<$Res>(_self.personalData!, (value) {
    return _then(_self.copyWith(personalData: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get nationalityCountry {
    if (_self.nationalityCountry == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.nationalityCountry!, (value) {
    return _then(_self.copyWith(nationalityCountry: value));
  });
}
}


/// Adds pattern-matching-related methods to [OnboardingData].
extension OnboardingDataPatterns on OnboardingData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OnboardingData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OnboardingData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OnboardingData value)  $default,){
final _that = this;
switch (_that) {
case _OnboardingData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OnboardingData value)?  $default,){
final _that = this;
switch (_that) {
case _OnboardingData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AccountProfile? profile,  AccountSituation? situation,  IdentitySummary? identity,  VerifiedContact email,  VerifiedContact phone,  FiscalAddress address,  bool addressConfirmed,  bool biometricsEnabled,  RegistryStatus? registryStatus,  String nationality,  String idNumber,  String? createdUsername,  String? switchToCompanyRif,  bool startedFromCompany,  CompanySituation? companyActivation,  SaimeIdentity? saimeIdentity,  String? saimeTransactionCode,  OnboardingSession? onboardingSession,  OtpChallenge? emailChallenge,  OtpChallenge? phoneChallenge,  String? assignedRif,  String? pendingRif,  String? missingPersonalField,  PersonCompanies? companies,  PersonalData? personalData,  CatalogOption? nationalityCountry)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OnboardingData() when $default != null:
return $default(_that.profile,_that.situation,_that.identity,_that.email,_that.phone,_that.address,_that.addressConfirmed,_that.biometricsEnabled,_that.registryStatus,_that.nationality,_that.idNumber,_that.createdUsername,_that.switchToCompanyRif,_that.startedFromCompany,_that.companyActivation,_that.saimeIdentity,_that.saimeTransactionCode,_that.onboardingSession,_that.emailChallenge,_that.phoneChallenge,_that.assignedRif,_that.pendingRif,_that.missingPersonalField,_that.companies,_that.personalData,_that.nationalityCountry);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AccountProfile? profile,  AccountSituation? situation,  IdentitySummary? identity,  VerifiedContact email,  VerifiedContact phone,  FiscalAddress address,  bool addressConfirmed,  bool biometricsEnabled,  RegistryStatus? registryStatus,  String nationality,  String idNumber,  String? createdUsername,  String? switchToCompanyRif,  bool startedFromCompany,  CompanySituation? companyActivation,  SaimeIdentity? saimeIdentity,  String? saimeTransactionCode,  OnboardingSession? onboardingSession,  OtpChallenge? emailChallenge,  OtpChallenge? phoneChallenge,  String? assignedRif,  String? pendingRif,  String? missingPersonalField,  PersonCompanies? companies,  PersonalData? personalData,  CatalogOption? nationalityCountry)  $default,) {final _that = this;
switch (_that) {
case _OnboardingData():
return $default(_that.profile,_that.situation,_that.identity,_that.email,_that.phone,_that.address,_that.addressConfirmed,_that.biometricsEnabled,_that.registryStatus,_that.nationality,_that.idNumber,_that.createdUsername,_that.switchToCompanyRif,_that.startedFromCompany,_that.companyActivation,_that.saimeIdentity,_that.saimeTransactionCode,_that.onboardingSession,_that.emailChallenge,_that.phoneChallenge,_that.assignedRif,_that.pendingRif,_that.missingPersonalField,_that.companies,_that.personalData,_that.nationalityCountry);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AccountProfile? profile,  AccountSituation? situation,  IdentitySummary? identity,  VerifiedContact email,  VerifiedContact phone,  FiscalAddress address,  bool addressConfirmed,  bool biometricsEnabled,  RegistryStatus? registryStatus,  String nationality,  String idNumber,  String? createdUsername,  String? switchToCompanyRif,  bool startedFromCompany,  CompanySituation? companyActivation,  SaimeIdentity? saimeIdentity,  String? saimeTransactionCode,  OnboardingSession? onboardingSession,  OtpChallenge? emailChallenge,  OtpChallenge? phoneChallenge,  String? assignedRif,  String? pendingRif,  String? missingPersonalField,  PersonCompanies? companies,  PersonalData? personalData,  CatalogOption? nationalityCountry)?  $default,) {final _that = this;
switch (_that) {
case _OnboardingData() when $default != null:
return $default(_that.profile,_that.situation,_that.identity,_that.email,_that.phone,_that.address,_that.addressConfirmed,_that.biometricsEnabled,_that.registryStatus,_that.nationality,_that.idNumber,_that.createdUsername,_that.switchToCompanyRif,_that.startedFromCompany,_that.companyActivation,_that.saimeIdentity,_that.saimeTransactionCode,_that.onboardingSession,_that.emailChallenge,_that.phoneChallenge,_that.assignedRif,_that.pendingRif,_that.missingPersonalField,_that.companies,_that.personalData,_that.nationalityCountry);case _:
  return null;

}
}

}

/// @nodoc


class _OnboardingData extends OnboardingData {
  const _OnboardingData({this.profile, this.situation, this.identity, this.email = const VerifiedContact(), this.phone = const VerifiedContact(), this.address = const FiscalAddress(), this.addressConfirmed = false, this.biometricsEnabled = false, this.registryStatus, this.nationality = '', this.idNumber = '', this.createdUsername, this.switchToCompanyRif, this.startedFromCompany = false, this.companyActivation, this.saimeIdentity, this.saimeTransactionCode, this.onboardingSession, this.emailChallenge, this.phoneChallenge, this.assignedRif, this.pendingRif, this.missingPersonalField, this.companies, this.personalData, this.nationalityCountry}): super._();
  

@override final  AccountProfile? profile;
@override final  AccountSituation? situation;
@override final  IdentitySummary? identity;
@override@JsonKey() final  VerifiedContact email;
@override@JsonKey() final  VerifiedContact phone;
@override@JsonKey() final  FiscalAddress address;
@override@JsonKey() final  bool addressConfirmed;
@override@JsonKey() final  bool biometricsEnabled;
/// Donde esta la persona en el padron, segun la busqueda por RIF que se
/// hace al cargar la cuenta. `null` en el camino "soy nuevo" y antes de
/// buscar. Decide si el correo, el
/// telefono y el domicilio se escriben de verdad: ver [writesToRegistry].
@override final  RegistryStatus? registryStatus;
// Solo del camino "soy nuevo": la cedula que se valida al empezar y el
// usuario que se crea al final. En el camino del usuario existente ambos
// salen de `identity`, que llega ya resuelto desde el login.
@override@JsonKey() final  String nationality;
@override@JsonKey() final  String idNumber;
@override final  String? createdUsername;
/// RIF crudo de la empresa a la que la sesion se cambia al terminar, en
/// el camino A ("la empresa ya tiene usuario SENIAT").
///
/// La persona escribio su cedula en el panel de la empresa, inicio sesion
/// con su usuario y hace el onboarding de persona natural **tal cual**,
/// con verificacion real. Lo unico que cambia es el final: la pantalla de
/// exito marca la empresa como activada y pide el cambio a ella. En el
/// camino B queda en `null`: la empresa todavia no esta inscrita y la
/// persona termina en su Inicio personal.
@override final  String? switchToCompanyRif;
/// `true` si este onboarding lo arranco el flujo de una empresa
/// (`startAsCompanyOperator`). El estado de ese flujo vive mas que un
/// recorrido: sin esta marca, lo de uno abandonado se colaria en el
/// onboarding comun de otra persona.
@override@JsonKey() final  bool startedFromCompany;
/// Camino de empresa que sigue cuando la persona termina su onboarding:
/// en el A, asociarla a la empresa y activarla; en el B, inscribir la
/// empresa. `null` fuera de una activacion de empresa (2026-10-29).
@override final  CompanySituation? companyActivation;
/// Lo que SAIME informo de la persona al aprobar la prueba de vida, en
/// el camino "soy nuevo". `null` si no informo nada.
@override final  SaimeIdentity? saimeIdentity;
/// Code de la verificacion de SAIME aprobada, para volver a consultarla
/// si no trajo los datos de la persona.
@override final  String? saimeTransactionCode;
/// Sesion de inscripcion de `auth-service`, abierta con captcha tras la
/// verificacion facial. Solo en memoria: perderla cuesta un captcha.
@override final  OnboardingSession? onboardingSession;
/// Codigo pendiente del correo. Se borra cuando deja de servir: al
/// acertar, con el tercer error o si el servidor lo da por vencido.
@override final  OtpChallenge? emailChallenge;
/// Codigo pendiente del telefono. Mismo criterio que [emailChallenge].
@override final  OtpChallenge? phoneChallenge;
/// RIF que asigno el cierre. **No se puede volver a consultar**: es lo
/// unico que queda del expediente despues de cerrarlo.
@override final  String? assignedRif;
/// RIF ya asignado y sin cuenta en "soy nuevo" (el 409 de `registration`
/// con `nextAction: COMPLETE`): "Cree su clave" lo muestra y `completion`
/// crea la cuenta.
@override final  String? pendingRif;
/// Campo personal que el SAIME no trajo y el registro exige
/// (`onboarding.new_person.field_required`), o `null`. Mientras tenga
/// valor, «Soy nuevo» pide sus datos personales antes de la clave.
@override final  String? missingPersonalField;
/// Empresas de la persona que trajo `new-person/identity` (B-35), o
/// `null` si no se pudieron leer. Una identidad repetida no las borra.
@override final  PersonCompanies? companies;
/// Datos personales de "soy nuevo", que viajan en `registration`.
@override final  PersonalData? personalData;
/// Nacionalidad de una cedula `E` en "soy nuevo", del catalogo de
/// paises. Una `V` no la lleva: el servidor pone `VE`.
@override final  CatalogOption? nationalityCountry;

/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OnboardingDataCopyWith<_OnboardingData> get copyWith => __$OnboardingDataCopyWithImpl<_OnboardingData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OnboardingData&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.situation, situation) || other.situation == situation)&&(identical(other.identity, identity) || other.identity == identity)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.addressConfirmed, addressConfirmed) || other.addressConfirmed == addressConfirmed)&&(identical(other.biometricsEnabled, biometricsEnabled) || other.biometricsEnabled == biometricsEnabled)&&(identical(other.registryStatus, registryStatus) || other.registryStatus == registryStatus)&&(identical(other.nationality, nationality) || other.nationality == nationality)&&(identical(other.idNumber, idNumber) || other.idNumber == idNumber)&&(identical(other.createdUsername, createdUsername) || other.createdUsername == createdUsername)&&(identical(other.switchToCompanyRif, switchToCompanyRif) || other.switchToCompanyRif == switchToCompanyRif)&&(identical(other.startedFromCompany, startedFromCompany) || other.startedFromCompany == startedFromCompany)&&(identical(other.companyActivation, companyActivation) || other.companyActivation == companyActivation)&&(identical(other.saimeIdentity, saimeIdentity) || other.saimeIdentity == saimeIdentity)&&(identical(other.saimeTransactionCode, saimeTransactionCode) || other.saimeTransactionCode == saimeTransactionCode)&&(identical(other.onboardingSession, onboardingSession) || other.onboardingSession == onboardingSession)&&(identical(other.emailChallenge, emailChallenge) || other.emailChallenge == emailChallenge)&&(identical(other.phoneChallenge, phoneChallenge) || other.phoneChallenge == phoneChallenge)&&(identical(other.assignedRif, assignedRif) || other.assignedRif == assignedRif)&&(identical(other.pendingRif, pendingRif) || other.pendingRif == pendingRif)&&(identical(other.missingPersonalField, missingPersonalField) || other.missingPersonalField == missingPersonalField)&&(identical(other.companies, companies) || other.companies == companies)&&(identical(other.personalData, personalData) || other.personalData == personalData)&&(identical(other.nationalityCountry, nationalityCountry) || other.nationalityCountry == nationalityCountry));
}


@override
int get hashCode => Object.hashAll([runtimeType,profile,situation,identity,email,phone,address,addressConfirmed,biometricsEnabled,registryStatus,nationality,idNumber,createdUsername,switchToCompanyRif,startedFromCompany,companyActivation,saimeIdentity,saimeTransactionCode,onboardingSession,emailChallenge,phoneChallenge,assignedRif,pendingRif,missingPersonalField,companies,personalData,nationalityCountry]);

@override
String toString() {
  return 'OnboardingData(profile: $profile, situation: $situation, identity: $identity, email: $email, phone: $phone, address: $address, addressConfirmed: $addressConfirmed, biometricsEnabled: $biometricsEnabled, registryStatus: $registryStatus, nationality: $nationality, idNumber: $idNumber, createdUsername: $createdUsername, switchToCompanyRif: $switchToCompanyRif, startedFromCompany: $startedFromCompany, companyActivation: $companyActivation, saimeIdentity: $saimeIdentity, saimeTransactionCode: $saimeTransactionCode, onboardingSession: $onboardingSession, emailChallenge: $emailChallenge, phoneChallenge: $phoneChallenge, assignedRif: $assignedRif, pendingRif: $pendingRif, missingPersonalField: $missingPersonalField, companies: $companies, personalData: $personalData, nationalityCountry: $nationalityCountry)';
}


}

/// @nodoc
abstract mixin class _$OnboardingDataCopyWith<$Res> implements $OnboardingDataCopyWith<$Res> {
  factory _$OnboardingDataCopyWith(_OnboardingData value, $Res Function(_OnboardingData) _then) = __$OnboardingDataCopyWithImpl;
@override @useResult
$Res call({
 AccountProfile? profile, AccountSituation? situation, IdentitySummary? identity, VerifiedContact email, VerifiedContact phone, FiscalAddress address, bool addressConfirmed, bool biometricsEnabled, RegistryStatus? registryStatus, String nationality, String idNumber, String? createdUsername, String? switchToCompanyRif, bool startedFromCompany, CompanySituation? companyActivation, SaimeIdentity? saimeIdentity, String? saimeTransactionCode, OnboardingSession? onboardingSession, OtpChallenge? emailChallenge, OtpChallenge? phoneChallenge, String? assignedRif, String? pendingRif, String? missingPersonalField, PersonCompanies? companies, PersonalData? personalData, CatalogOption? nationalityCountry
});


@override $IdentitySummaryCopyWith<$Res>? get identity;@override $VerifiedContactCopyWith<$Res> get email;@override $VerifiedContactCopyWith<$Res> get phone;@override $FiscalAddressCopyWith<$Res> get address;@override $RegistryStatusCopyWith<$Res>? get registryStatus;@override $SaimeIdentityCopyWith<$Res>? get saimeIdentity;@override $PersonalDataCopyWith<$Res>? get personalData;@override $CatalogOptionCopyWith<$Res>? get nationalityCountry;

}
/// @nodoc
class __$OnboardingDataCopyWithImpl<$Res>
    implements _$OnboardingDataCopyWith<$Res> {
  __$OnboardingDataCopyWithImpl(this._self, this._then);

  final _OnboardingData _self;
  final $Res Function(_OnboardingData) _then;

/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profile = freezed,Object? situation = freezed,Object? identity = freezed,Object? email = null,Object? phone = null,Object? address = null,Object? addressConfirmed = null,Object? biometricsEnabled = null,Object? registryStatus = freezed,Object? nationality = null,Object? idNumber = null,Object? createdUsername = freezed,Object? switchToCompanyRif = freezed,Object? startedFromCompany = null,Object? companyActivation = freezed,Object? saimeIdentity = freezed,Object? saimeTransactionCode = freezed,Object? onboardingSession = freezed,Object? emailChallenge = freezed,Object? phoneChallenge = freezed,Object? assignedRif = freezed,Object? pendingRif = freezed,Object? missingPersonalField = freezed,Object? companies = freezed,Object? personalData = freezed,Object? nationalityCountry = freezed,}) {
  return _then(_OnboardingData(
profile: freezed == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as AccountProfile?,situation: freezed == situation ? _self.situation : situation // ignore: cast_nullable_to_non_nullable
as AccountSituation?,identity: freezed == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as IdentitySummary?,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as VerifiedContact,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as VerifiedContact,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress,addressConfirmed: null == addressConfirmed ? _self.addressConfirmed : addressConfirmed // ignore: cast_nullable_to_non_nullable
as bool,biometricsEnabled: null == biometricsEnabled ? _self.biometricsEnabled : biometricsEnabled // ignore: cast_nullable_to_non_nullable
as bool,registryStatus: freezed == registryStatus ? _self.registryStatus : registryStatus // ignore: cast_nullable_to_non_nullable
as RegistryStatus?,nationality: null == nationality ? _self.nationality : nationality // ignore: cast_nullable_to_non_nullable
as String,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,createdUsername: freezed == createdUsername ? _self.createdUsername : createdUsername // ignore: cast_nullable_to_non_nullable
as String?,switchToCompanyRif: freezed == switchToCompanyRif ? _self.switchToCompanyRif : switchToCompanyRif // ignore: cast_nullable_to_non_nullable
as String?,startedFromCompany: null == startedFromCompany ? _self.startedFromCompany : startedFromCompany // ignore: cast_nullable_to_non_nullable
as bool,companyActivation: freezed == companyActivation ? _self.companyActivation : companyActivation // ignore: cast_nullable_to_non_nullable
as CompanySituation?,saimeIdentity: freezed == saimeIdentity ? _self.saimeIdentity : saimeIdentity // ignore: cast_nullable_to_non_nullable
as SaimeIdentity?,saimeTransactionCode: freezed == saimeTransactionCode ? _self.saimeTransactionCode : saimeTransactionCode // ignore: cast_nullable_to_non_nullable
as String?,onboardingSession: freezed == onboardingSession ? _self.onboardingSession : onboardingSession // ignore: cast_nullable_to_non_nullable
as OnboardingSession?,emailChallenge: freezed == emailChallenge ? _self.emailChallenge : emailChallenge // ignore: cast_nullable_to_non_nullable
as OtpChallenge?,phoneChallenge: freezed == phoneChallenge ? _self.phoneChallenge : phoneChallenge // ignore: cast_nullable_to_non_nullable
as OtpChallenge?,assignedRif: freezed == assignedRif ? _self.assignedRif : assignedRif // ignore: cast_nullable_to_non_nullable
as String?,pendingRif: freezed == pendingRif ? _self.pendingRif : pendingRif // ignore: cast_nullable_to_non_nullable
as String?,missingPersonalField: freezed == missingPersonalField ? _self.missingPersonalField : missingPersonalField // ignore: cast_nullable_to_non_nullable
as String?,companies: freezed == companies ? _self.companies : companies // ignore: cast_nullable_to_non_nullable
as PersonCompanies?,personalData: freezed == personalData ? _self.personalData : personalData // ignore: cast_nullable_to_non_nullable
as PersonalData?,nationalityCountry: freezed == nationalityCountry ? _self.nationalityCountry : nationalityCountry // ignore: cast_nullable_to_non_nullable
as CatalogOption?,
  ));
}

/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IdentitySummaryCopyWith<$Res>? get identity {
    if (_self.identity == null) {
    return null;
  }

  return $IdentitySummaryCopyWith<$Res>(_self.identity!, (value) {
    return _then(_self.copyWith(identity: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VerifiedContactCopyWith<$Res> get email {
  
  return $VerifiedContactCopyWith<$Res>(_self.email, (value) {
    return _then(_self.copyWith(email: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VerifiedContactCopyWith<$Res> get phone {
  
  return $VerifiedContactCopyWith<$Res>(_self.phone, (value) {
    return _then(_self.copyWith(phone: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res> get address {
  
  return $FiscalAddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RegistryStatusCopyWith<$Res>? get registryStatus {
    if (_self.registryStatus == null) {
    return null;
  }

  return $RegistryStatusCopyWith<$Res>(_self.registryStatus!, (value) {
    return _then(_self.copyWith(registryStatus: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SaimeIdentityCopyWith<$Res>? get saimeIdentity {
    if (_self.saimeIdentity == null) {
    return null;
  }

  return $SaimeIdentityCopyWith<$Res>(_self.saimeIdentity!, (value) {
    return _then(_self.copyWith(saimeIdentity: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PersonalDataCopyWith<$Res>? get personalData {
    if (_self.personalData == null) {
    return null;
  }

  return $PersonalDataCopyWith<$Res>(_self.personalData!, (value) {
    return _then(_self.copyWith(personalData: value));
  });
}/// Create a copy of OnboardingData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get nationalityCountry {
    if (_self.nationalityCountry == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.nationalityCountry!, (value) {
    return _then(_self.copyWith(nationalityCountry: value));
  });
}
}

// dart format on
