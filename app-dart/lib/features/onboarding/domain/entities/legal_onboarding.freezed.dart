// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'legal_onboarding.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NewCompanyApplication {

/// RIF crudo (`J456789004`), el que se escribio en el camino B.
 String get rif; String get legalName;/// Opcional: sin el, el backend usa la razon social.
 String get tradeName;/// Correo **de la empresa**. No puede ser el de otro contribuyente.
 String get email; CatalogOption? get societyType; CatalogOption? get companyClass;/// Oficina del catalogo del padron, no la de SAREN: sus codigos no
/// coinciden.
 CatalogOption? get registryOffice; String get registryNumber; String get registryVolume; String get registryFolio; String get registryProtocol; DateTime? get incorporationDate; FiscalAddress get address;/// Nodo terminal del arbol de actividades: su codigo es el CIIU.
 CatalogOption? get activity; String get activityIdentification; String get mainActivity; CompanySector? get sector;
/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NewCompanyApplicationCopyWith<NewCompanyApplication> get copyWith => _$NewCompanyApplicationCopyWithImpl<NewCompanyApplication>(this as NewCompanyApplication, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NewCompanyApplication&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.email, email) || other.email == email)&&(identical(other.societyType, societyType) || other.societyType == societyType)&&(identical(other.companyClass, companyClass) || other.companyClass == companyClass)&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.registryNumber, registryNumber) || other.registryNumber == registryNumber)&&(identical(other.registryVolume, registryVolume) || other.registryVolume == registryVolume)&&(identical(other.registryFolio, registryFolio) || other.registryFolio == registryFolio)&&(identical(other.registryProtocol, registryProtocol) || other.registryProtocol == registryProtocol)&&(identical(other.incorporationDate, incorporationDate) || other.incorporationDate == incorporationDate)&&(identical(other.address, address) || other.address == address)&&(identical(other.activity, activity) || other.activity == activity)&&(identical(other.activityIdentification, activityIdentification) || other.activityIdentification == activityIdentification)&&(identical(other.mainActivity, mainActivity) || other.mainActivity == mainActivity)&&(identical(other.sector, sector) || other.sector == sector));
}


@override
int get hashCode => Object.hash(runtimeType,rif,legalName,tradeName,email,societyType,companyClass,registryOffice,registryNumber,registryVolume,registryFolio,registryProtocol,incorporationDate,address,activity,activityIdentification,mainActivity,sector);

@override
String toString() {
  return 'NewCompanyApplication(rif: $rif, legalName: $legalName, tradeName: $tradeName, email: $email, societyType: $societyType, companyClass: $companyClass, registryOffice: $registryOffice, registryNumber: $registryNumber, registryVolume: $registryVolume, registryFolio: $registryFolio, registryProtocol: $registryProtocol, incorporationDate: $incorporationDate, address: $address, activity: $activity, activityIdentification: $activityIdentification, mainActivity: $mainActivity, sector: $sector)';
}


}

/// @nodoc
abstract mixin class $NewCompanyApplicationCopyWith<$Res>  {
  factory $NewCompanyApplicationCopyWith(NewCompanyApplication value, $Res Function(NewCompanyApplication) _then) = _$NewCompanyApplicationCopyWithImpl;
@useResult
$Res call({
 String rif, String legalName, String tradeName, String email, CatalogOption? societyType, CatalogOption? companyClass, CatalogOption? registryOffice, String registryNumber, String registryVolume, String registryFolio, String registryProtocol, DateTime? incorporationDate, FiscalAddress address, CatalogOption? activity, String activityIdentification, String mainActivity, CompanySector? sector
});


$CatalogOptionCopyWith<$Res>? get societyType;$CatalogOptionCopyWith<$Res>? get companyClass;$CatalogOptionCopyWith<$Res>? get registryOffice;$FiscalAddressCopyWith<$Res> get address;$CatalogOptionCopyWith<$Res>? get activity;

}
/// @nodoc
class _$NewCompanyApplicationCopyWithImpl<$Res>
    implements $NewCompanyApplicationCopyWith<$Res> {
  _$NewCompanyApplicationCopyWithImpl(this._self, this._then);

  final NewCompanyApplication _self;
  final $Res Function(NewCompanyApplication) _then;

/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rif = null,Object? legalName = null,Object? tradeName = null,Object? email = null,Object? societyType = freezed,Object? companyClass = freezed,Object? registryOffice = freezed,Object? registryNumber = null,Object? registryVolume = null,Object? registryFolio = null,Object? registryProtocol = null,Object? incorporationDate = freezed,Object? address = null,Object? activity = freezed,Object? activityIdentification = null,Object? mainActivity = null,Object? sector = freezed,}) {
  return _then(_self.copyWith(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,societyType: freezed == societyType ? _self.societyType : societyType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,companyClass: freezed == companyClass ? _self.companyClass : companyClass // ignore: cast_nullable_to_non_nullable
as CatalogOption?,registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as CatalogOption?,registryNumber: null == registryNumber ? _self.registryNumber : registryNumber // ignore: cast_nullable_to_non_nullable
as String,registryVolume: null == registryVolume ? _self.registryVolume : registryVolume // ignore: cast_nullable_to_non_nullable
as String,registryFolio: null == registryFolio ? _self.registryFolio : registryFolio // ignore: cast_nullable_to_non_nullable
as String,registryProtocol: null == registryProtocol ? _self.registryProtocol : registryProtocol // ignore: cast_nullable_to_non_nullable
as String,incorporationDate: freezed == incorporationDate ? _self.incorporationDate : incorporationDate // ignore: cast_nullable_to_non_nullable
as DateTime?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress,activity: freezed == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as CatalogOption?,activityIdentification: null == activityIdentification ? _self.activityIdentification : activityIdentification // ignore: cast_nullable_to_non_nullable
as String,mainActivity: null == mainActivity ? _self.mainActivity : mainActivity // ignore: cast_nullable_to_non_nullable
as String,sector: freezed == sector ? _self.sector : sector // ignore: cast_nullable_to_non_nullable
as CompanySector?,
  ));
}
/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get societyType {
    if (_self.societyType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.societyType!, (value) {
    return _then(_self.copyWith(societyType: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get companyClass {
    if (_self.companyClass == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.companyClass!, (value) {
    return _then(_self.copyWith(companyClass: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get registryOffice {
    if (_self.registryOffice == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.registryOffice!, (value) {
    return _then(_self.copyWith(registryOffice: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res> get address {
  
  return $FiscalAddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get activity {
    if (_self.activity == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.activity!, (value) {
    return _then(_self.copyWith(activity: value));
  });
}
}


/// Adds pattern-matching-related methods to [NewCompanyApplication].
extension NewCompanyApplicationPatterns on NewCompanyApplication {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NewCompanyApplication value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NewCompanyApplication() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NewCompanyApplication value)  $default,){
final _that = this;
switch (_that) {
case _NewCompanyApplication():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NewCompanyApplication value)?  $default,){
final _that = this;
switch (_that) {
case _NewCompanyApplication() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String rif,  String legalName,  String tradeName,  String email,  CatalogOption? societyType,  CatalogOption? companyClass,  CatalogOption? registryOffice,  String registryNumber,  String registryVolume,  String registryFolio,  String registryProtocol,  DateTime? incorporationDate,  FiscalAddress address,  CatalogOption? activity,  String activityIdentification,  String mainActivity,  CompanySector? sector)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NewCompanyApplication() when $default != null:
return $default(_that.rif,_that.legalName,_that.tradeName,_that.email,_that.societyType,_that.companyClass,_that.registryOffice,_that.registryNumber,_that.registryVolume,_that.registryFolio,_that.registryProtocol,_that.incorporationDate,_that.address,_that.activity,_that.activityIdentification,_that.mainActivity,_that.sector);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String rif,  String legalName,  String tradeName,  String email,  CatalogOption? societyType,  CatalogOption? companyClass,  CatalogOption? registryOffice,  String registryNumber,  String registryVolume,  String registryFolio,  String registryProtocol,  DateTime? incorporationDate,  FiscalAddress address,  CatalogOption? activity,  String activityIdentification,  String mainActivity,  CompanySector? sector)  $default,) {final _that = this;
switch (_that) {
case _NewCompanyApplication():
return $default(_that.rif,_that.legalName,_that.tradeName,_that.email,_that.societyType,_that.companyClass,_that.registryOffice,_that.registryNumber,_that.registryVolume,_that.registryFolio,_that.registryProtocol,_that.incorporationDate,_that.address,_that.activity,_that.activityIdentification,_that.mainActivity,_that.sector);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String rif,  String legalName,  String tradeName,  String email,  CatalogOption? societyType,  CatalogOption? companyClass,  CatalogOption? registryOffice,  String registryNumber,  String registryVolume,  String registryFolio,  String registryProtocol,  DateTime? incorporationDate,  FiscalAddress address,  CatalogOption? activity,  String activityIdentification,  String mainActivity,  CompanySector? sector)?  $default,) {final _that = this;
switch (_that) {
case _NewCompanyApplication() when $default != null:
return $default(_that.rif,_that.legalName,_that.tradeName,_that.email,_that.societyType,_that.companyClass,_that.registryOffice,_that.registryNumber,_that.registryVolume,_that.registryFolio,_that.registryProtocol,_that.incorporationDate,_that.address,_that.activity,_that.activityIdentification,_that.mainActivity,_that.sector);case _:
  return null;

}
}

}

/// @nodoc


class _NewCompanyApplication extends NewCompanyApplication {
  const _NewCompanyApplication({required this.rif, this.legalName = '', this.tradeName = '', this.email = '', this.societyType, this.companyClass, this.registryOffice, this.registryNumber = '', this.registryVolume = '', this.registryFolio = '', this.registryProtocol = '', this.incorporationDate, this.address = const FiscalAddress(), this.activity, this.activityIdentification = '', this.mainActivity = '', this.sector}): super._();
  

/// RIF crudo (`J456789004`), el que se escribio en el camino B.
@override final  String rif;
@override@JsonKey() final  String legalName;
/// Opcional: sin el, el backend usa la razon social.
@override@JsonKey() final  String tradeName;
/// Correo **de la empresa**. No puede ser el de otro contribuyente.
@override@JsonKey() final  String email;
@override final  CatalogOption? societyType;
@override final  CatalogOption? companyClass;
/// Oficina del catalogo del padron, no la de SAREN: sus codigos no
/// coinciden.
@override final  CatalogOption? registryOffice;
@override@JsonKey() final  String registryNumber;
@override@JsonKey() final  String registryVolume;
@override@JsonKey() final  String registryFolio;
@override@JsonKey() final  String registryProtocol;
@override final  DateTime? incorporationDate;
@override@JsonKey() final  FiscalAddress address;
/// Nodo terminal del arbol de actividades: su codigo es el CIIU.
@override final  CatalogOption? activity;
@override@JsonKey() final  String activityIdentification;
@override@JsonKey() final  String mainActivity;
@override final  CompanySector? sector;

/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NewCompanyApplicationCopyWith<_NewCompanyApplication> get copyWith => __$NewCompanyApplicationCopyWithImpl<_NewCompanyApplication>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NewCompanyApplication&&(identical(other.rif, rif) || other.rif == rif)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.email, email) || other.email == email)&&(identical(other.societyType, societyType) || other.societyType == societyType)&&(identical(other.companyClass, companyClass) || other.companyClass == companyClass)&&(identical(other.registryOffice, registryOffice) || other.registryOffice == registryOffice)&&(identical(other.registryNumber, registryNumber) || other.registryNumber == registryNumber)&&(identical(other.registryVolume, registryVolume) || other.registryVolume == registryVolume)&&(identical(other.registryFolio, registryFolio) || other.registryFolio == registryFolio)&&(identical(other.registryProtocol, registryProtocol) || other.registryProtocol == registryProtocol)&&(identical(other.incorporationDate, incorporationDate) || other.incorporationDate == incorporationDate)&&(identical(other.address, address) || other.address == address)&&(identical(other.activity, activity) || other.activity == activity)&&(identical(other.activityIdentification, activityIdentification) || other.activityIdentification == activityIdentification)&&(identical(other.mainActivity, mainActivity) || other.mainActivity == mainActivity)&&(identical(other.sector, sector) || other.sector == sector));
}


@override
int get hashCode => Object.hash(runtimeType,rif,legalName,tradeName,email,societyType,companyClass,registryOffice,registryNumber,registryVolume,registryFolio,registryProtocol,incorporationDate,address,activity,activityIdentification,mainActivity,sector);

@override
String toString() {
  return 'NewCompanyApplication(rif: $rif, legalName: $legalName, tradeName: $tradeName, email: $email, societyType: $societyType, companyClass: $companyClass, registryOffice: $registryOffice, registryNumber: $registryNumber, registryVolume: $registryVolume, registryFolio: $registryFolio, registryProtocol: $registryProtocol, incorporationDate: $incorporationDate, address: $address, activity: $activity, activityIdentification: $activityIdentification, mainActivity: $mainActivity, sector: $sector)';
}


}

/// @nodoc
abstract mixin class _$NewCompanyApplicationCopyWith<$Res> implements $NewCompanyApplicationCopyWith<$Res> {
  factory _$NewCompanyApplicationCopyWith(_NewCompanyApplication value, $Res Function(_NewCompanyApplication) _then) = __$NewCompanyApplicationCopyWithImpl;
@override @useResult
$Res call({
 String rif, String legalName, String tradeName, String email, CatalogOption? societyType, CatalogOption? companyClass, CatalogOption? registryOffice, String registryNumber, String registryVolume, String registryFolio, String registryProtocol, DateTime? incorporationDate, FiscalAddress address, CatalogOption? activity, String activityIdentification, String mainActivity, CompanySector? sector
});


@override $CatalogOptionCopyWith<$Res>? get societyType;@override $CatalogOptionCopyWith<$Res>? get companyClass;@override $CatalogOptionCopyWith<$Res>? get registryOffice;@override $FiscalAddressCopyWith<$Res> get address;@override $CatalogOptionCopyWith<$Res>? get activity;

}
/// @nodoc
class __$NewCompanyApplicationCopyWithImpl<$Res>
    implements _$NewCompanyApplicationCopyWith<$Res> {
  __$NewCompanyApplicationCopyWithImpl(this._self, this._then);

  final _NewCompanyApplication _self;
  final $Res Function(_NewCompanyApplication) _then;

/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rif = null,Object? legalName = null,Object? tradeName = null,Object? email = null,Object? societyType = freezed,Object? companyClass = freezed,Object? registryOffice = freezed,Object? registryNumber = null,Object? registryVolume = null,Object? registryFolio = null,Object? registryProtocol = null,Object? incorporationDate = freezed,Object? address = null,Object? activity = freezed,Object? activityIdentification = null,Object? mainActivity = null,Object? sector = freezed,}) {
  return _then(_NewCompanyApplication(
rif: null == rif ? _self.rif : rif // ignore: cast_nullable_to_non_nullable
as String,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,societyType: freezed == societyType ? _self.societyType : societyType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,companyClass: freezed == companyClass ? _self.companyClass : companyClass // ignore: cast_nullable_to_non_nullable
as CatalogOption?,registryOffice: freezed == registryOffice ? _self.registryOffice : registryOffice // ignore: cast_nullable_to_non_nullable
as CatalogOption?,registryNumber: null == registryNumber ? _self.registryNumber : registryNumber // ignore: cast_nullable_to_non_nullable
as String,registryVolume: null == registryVolume ? _self.registryVolume : registryVolume // ignore: cast_nullable_to_non_nullable
as String,registryFolio: null == registryFolio ? _self.registryFolio : registryFolio // ignore: cast_nullable_to_non_nullable
as String,registryProtocol: null == registryProtocol ? _self.registryProtocol : registryProtocol // ignore: cast_nullable_to_non_nullable
as String,incorporationDate: freezed == incorporationDate ? _self.incorporationDate : incorporationDate // ignore: cast_nullable_to_non_nullable
as DateTime?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as FiscalAddress,activity: freezed == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as CatalogOption?,activityIdentification: null == activityIdentification ? _self.activityIdentification : activityIdentification // ignore: cast_nullable_to_non_nullable
as String,mainActivity: null == mainActivity ? _self.mainActivity : mainActivity // ignore: cast_nullable_to_non_nullable
as String,sector: freezed == sector ? _self.sector : sector // ignore: cast_nullable_to_non_nullable
as CompanySector?,
  ));
}

/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get societyType {
    if (_self.societyType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.societyType!, (value) {
    return _then(_self.copyWith(societyType: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get companyClass {
    if (_self.companyClass == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.companyClass!, (value) {
    return _then(_self.copyWith(companyClass: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get registryOffice {
    if (_self.registryOffice == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.registryOffice!, (value) {
    return _then(_self.copyWith(registryOffice: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<$Res> get address {
  
  return $FiscalAddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of NewCompanyApplication
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get activity {
    if (_self.activity == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.activity!, (value) {
    return _then(_self.copyWith(activity: value));
  });
}
}

// dart format on
