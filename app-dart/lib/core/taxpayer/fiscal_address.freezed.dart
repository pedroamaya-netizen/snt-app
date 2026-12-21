// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fiscal_address.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FiscalAddress {

 CatalogOption? get state; CatalogOption? get municipality; CatalogOption? get parish; CatalogOption? get city; CatalogOption? get postalZone; CatalogOption? get sectorType; String get sectorName; CatalogOption? get roadType; String get roadName; CatalogOption? get buildingType; String get buildingName; CatalogOption? get premisesType; String get premisesName; String get reference;
/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FiscalAddressCopyWith<FiscalAddress> get copyWith => _$FiscalAddressCopyWithImpl<FiscalAddress>(this as FiscalAddress, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FiscalAddress&&(identical(other.state, state) || other.state == state)&&(identical(other.municipality, municipality) || other.municipality == municipality)&&(identical(other.parish, parish) || other.parish == parish)&&(identical(other.city, city) || other.city == city)&&(identical(other.postalZone, postalZone) || other.postalZone == postalZone)&&(identical(other.sectorType, sectorType) || other.sectorType == sectorType)&&(identical(other.sectorName, sectorName) || other.sectorName == sectorName)&&(identical(other.roadType, roadType) || other.roadType == roadType)&&(identical(other.roadName, roadName) || other.roadName == roadName)&&(identical(other.buildingType, buildingType) || other.buildingType == buildingType)&&(identical(other.buildingName, buildingName) || other.buildingName == buildingName)&&(identical(other.premisesType, premisesType) || other.premisesType == premisesType)&&(identical(other.premisesName, premisesName) || other.premisesName == premisesName)&&(identical(other.reference, reference) || other.reference == reference));
}


@override
int get hashCode => Object.hash(runtimeType,state,municipality,parish,city,postalZone,sectorType,sectorName,roadType,roadName,buildingType,buildingName,premisesType,premisesName,reference);

@override
String toString() {
  return 'FiscalAddress(state: $state, municipality: $municipality, parish: $parish, city: $city, postalZone: $postalZone, sectorType: $sectorType, sectorName: $sectorName, roadType: $roadType, roadName: $roadName, buildingType: $buildingType, buildingName: $buildingName, premisesType: $premisesType, premisesName: $premisesName, reference: $reference)';
}


}

/// @nodoc
abstract mixin class $FiscalAddressCopyWith<$Res>  {
  factory $FiscalAddressCopyWith(FiscalAddress value, $Res Function(FiscalAddress) _then) = _$FiscalAddressCopyWithImpl;
@useResult
$Res call({
 CatalogOption? state, CatalogOption? municipality, CatalogOption? parish, CatalogOption? city, CatalogOption? postalZone, CatalogOption? sectorType, String sectorName, CatalogOption? roadType, String roadName, CatalogOption? buildingType, String buildingName, CatalogOption? premisesType, String premisesName, String reference
});


$CatalogOptionCopyWith<$Res>? get state;$CatalogOptionCopyWith<$Res>? get municipality;$CatalogOptionCopyWith<$Res>? get parish;$CatalogOptionCopyWith<$Res>? get city;$CatalogOptionCopyWith<$Res>? get postalZone;$CatalogOptionCopyWith<$Res>? get sectorType;$CatalogOptionCopyWith<$Res>? get roadType;$CatalogOptionCopyWith<$Res>? get buildingType;$CatalogOptionCopyWith<$Res>? get premisesType;

}
/// @nodoc
class _$FiscalAddressCopyWithImpl<$Res>
    implements $FiscalAddressCopyWith<$Res> {
  _$FiscalAddressCopyWithImpl(this._self, this._then);

  final FiscalAddress _self;
  final $Res Function(FiscalAddress) _then;

/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = freezed,Object? municipality = freezed,Object? parish = freezed,Object? city = freezed,Object? postalZone = freezed,Object? sectorType = freezed,Object? sectorName = null,Object? roadType = freezed,Object? roadName = null,Object? buildingType = freezed,Object? buildingName = null,Object? premisesType = freezed,Object? premisesName = null,Object? reference = null,}) {
  return _then(_self.copyWith(
state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as CatalogOption?,municipality: freezed == municipality ? _self.municipality : municipality // ignore: cast_nullable_to_non_nullable
as CatalogOption?,parish: freezed == parish ? _self.parish : parish // ignore: cast_nullable_to_non_nullable
as CatalogOption?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as CatalogOption?,postalZone: freezed == postalZone ? _self.postalZone : postalZone // ignore: cast_nullable_to_non_nullable
as CatalogOption?,sectorType: freezed == sectorType ? _self.sectorType : sectorType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,sectorName: null == sectorName ? _self.sectorName : sectorName // ignore: cast_nullable_to_non_nullable
as String,roadType: freezed == roadType ? _self.roadType : roadType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,roadName: null == roadName ? _self.roadName : roadName // ignore: cast_nullable_to_non_nullable
as String,buildingType: freezed == buildingType ? _self.buildingType : buildingType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,buildingName: null == buildingName ? _self.buildingName : buildingName // ignore: cast_nullable_to_non_nullable
as String,premisesType: freezed == premisesType ? _self.premisesType : premisesType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,premisesName: null == premisesName ? _self.premisesName : premisesName // ignore: cast_nullable_to_non_nullable
as String,reference: null == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get state {
    if (_self.state == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.state!, (value) {
    return _then(_self.copyWith(state: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get municipality {
    if (_self.municipality == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.municipality!, (value) {
    return _then(_self.copyWith(municipality: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get parish {
    if (_self.parish == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.parish!, (value) {
    return _then(_self.copyWith(parish: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get postalZone {
    if (_self.postalZone == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.postalZone!, (value) {
    return _then(_self.copyWith(postalZone: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get sectorType {
    if (_self.sectorType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.sectorType!, (value) {
    return _then(_self.copyWith(sectorType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get roadType {
    if (_self.roadType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.roadType!, (value) {
    return _then(_self.copyWith(roadType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get buildingType {
    if (_self.buildingType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.buildingType!, (value) {
    return _then(_self.copyWith(buildingType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get premisesType {
    if (_self.premisesType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.premisesType!, (value) {
    return _then(_self.copyWith(premisesType: value));
  });
}
}


/// Adds pattern-matching-related methods to [FiscalAddress].
extension FiscalAddressPatterns on FiscalAddress {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FiscalAddress value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FiscalAddress() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FiscalAddress value)  $default,){
final _that = this;
switch (_that) {
case _FiscalAddress():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FiscalAddress value)?  $default,){
final _that = this;
switch (_that) {
case _FiscalAddress() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CatalogOption? state,  CatalogOption? municipality,  CatalogOption? parish,  CatalogOption? city,  CatalogOption? postalZone,  CatalogOption? sectorType,  String sectorName,  CatalogOption? roadType,  String roadName,  CatalogOption? buildingType,  String buildingName,  CatalogOption? premisesType,  String premisesName,  String reference)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FiscalAddress() when $default != null:
return $default(_that.state,_that.municipality,_that.parish,_that.city,_that.postalZone,_that.sectorType,_that.sectorName,_that.roadType,_that.roadName,_that.buildingType,_that.buildingName,_that.premisesType,_that.premisesName,_that.reference);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CatalogOption? state,  CatalogOption? municipality,  CatalogOption? parish,  CatalogOption? city,  CatalogOption? postalZone,  CatalogOption? sectorType,  String sectorName,  CatalogOption? roadType,  String roadName,  CatalogOption? buildingType,  String buildingName,  CatalogOption? premisesType,  String premisesName,  String reference)  $default,) {final _that = this;
switch (_that) {
case _FiscalAddress():
return $default(_that.state,_that.municipality,_that.parish,_that.city,_that.postalZone,_that.sectorType,_that.sectorName,_that.roadType,_that.roadName,_that.buildingType,_that.buildingName,_that.premisesType,_that.premisesName,_that.reference);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CatalogOption? state,  CatalogOption? municipality,  CatalogOption? parish,  CatalogOption? city,  CatalogOption? postalZone,  CatalogOption? sectorType,  String sectorName,  CatalogOption? roadType,  String roadName,  CatalogOption? buildingType,  String buildingName,  CatalogOption? premisesType,  String premisesName,  String reference)?  $default,) {final _that = this;
switch (_that) {
case _FiscalAddress() when $default != null:
return $default(_that.state,_that.municipality,_that.parish,_that.city,_that.postalZone,_that.sectorType,_that.sectorName,_that.roadType,_that.roadName,_that.buildingType,_that.buildingName,_that.premisesType,_that.premisesName,_that.reference);case _:
  return null;

}
}

}

/// @nodoc


class _FiscalAddress extends FiscalAddress {
  const _FiscalAddress({this.state, this.municipality, this.parish, this.city, this.postalZone, this.sectorType, this.sectorName = '', this.roadType, this.roadName = '', this.buildingType, this.buildingName = '', this.premisesType, this.premisesName = '', this.reference = ''}): super._();
  

@override final  CatalogOption? state;
@override final  CatalogOption? municipality;
@override final  CatalogOption? parish;
@override final  CatalogOption? city;
@override final  CatalogOption? postalZone;
@override final  CatalogOption? sectorType;
@override@JsonKey() final  String sectorName;
@override final  CatalogOption? roadType;
@override@JsonKey() final  String roadName;
@override final  CatalogOption? buildingType;
@override@JsonKey() final  String buildingName;
@override final  CatalogOption? premisesType;
@override@JsonKey() final  String premisesName;
@override@JsonKey() final  String reference;

/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FiscalAddressCopyWith<_FiscalAddress> get copyWith => __$FiscalAddressCopyWithImpl<_FiscalAddress>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FiscalAddress&&(identical(other.state, state) || other.state == state)&&(identical(other.municipality, municipality) || other.municipality == municipality)&&(identical(other.parish, parish) || other.parish == parish)&&(identical(other.city, city) || other.city == city)&&(identical(other.postalZone, postalZone) || other.postalZone == postalZone)&&(identical(other.sectorType, sectorType) || other.sectorType == sectorType)&&(identical(other.sectorName, sectorName) || other.sectorName == sectorName)&&(identical(other.roadType, roadType) || other.roadType == roadType)&&(identical(other.roadName, roadName) || other.roadName == roadName)&&(identical(other.buildingType, buildingType) || other.buildingType == buildingType)&&(identical(other.buildingName, buildingName) || other.buildingName == buildingName)&&(identical(other.premisesType, premisesType) || other.premisesType == premisesType)&&(identical(other.premisesName, premisesName) || other.premisesName == premisesName)&&(identical(other.reference, reference) || other.reference == reference));
}


@override
int get hashCode => Object.hash(runtimeType,state,municipality,parish,city,postalZone,sectorType,sectorName,roadType,roadName,buildingType,buildingName,premisesType,premisesName,reference);

@override
String toString() {
  return 'FiscalAddress(state: $state, municipality: $municipality, parish: $parish, city: $city, postalZone: $postalZone, sectorType: $sectorType, sectorName: $sectorName, roadType: $roadType, roadName: $roadName, buildingType: $buildingType, buildingName: $buildingName, premisesType: $premisesType, premisesName: $premisesName, reference: $reference)';
}


}

/// @nodoc
abstract mixin class _$FiscalAddressCopyWith<$Res> implements $FiscalAddressCopyWith<$Res> {
  factory _$FiscalAddressCopyWith(_FiscalAddress value, $Res Function(_FiscalAddress) _then) = __$FiscalAddressCopyWithImpl;
@override @useResult
$Res call({
 CatalogOption? state, CatalogOption? municipality, CatalogOption? parish, CatalogOption? city, CatalogOption? postalZone, CatalogOption? sectorType, String sectorName, CatalogOption? roadType, String roadName, CatalogOption? buildingType, String buildingName, CatalogOption? premisesType, String premisesName, String reference
});


@override $CatalogOptionCopyWith<$Res>? get state;@override $CatalogOptionCopyWith<$Res>? get municipality;@override $CatalogOptionCopyWith<$Res>? get parish;@override $CatalogOptionCopyWith<$Res>? get city;@override $CatalogOptionCopyWith<$Res>? get postalZone;@override $CatalogOptionCopyWith<$Res>? get sectorType;@override $CatalogOptionCopyWith<$Res>? get roadType;@override $CatalogOptionCopyWith<$Res>? get buildingType;@override $CatalogOptionCopyWith<$Res>? get premisesType;

}
/// @nodoc
class __$FiscalAddressCopyWithImpl<$Res>
    implements _$FiscalAddressCopyWith<$Res> {
  __$FiscalAddressCopyWithImpl(this._self, this._then);

  final _FiscalAddress _self;
  final $Res Function(_FiscalAddress) _then;

/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = freezed,Object? municipality = freezed,Object? parish = freezed,Object? city = freezed,Object? postalZone = freezed,Object? sectorType = freezed,Object? sectorName = null,Object? roadType = freezed,Object? roadName = null,Object? buildingType = freezed,Object? buildingName = null,Object? premisesType = freezed,Object? premisesName = null,Object? reference = null,}) {
  return _then(_FiscalAddress(
state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as CatalogOption?,municipality: freezed == municipality ? _self.municipality : municipality // ignore: cast_nullable_to_non_nullable
as CatalogOption?,parish: freezed == parish ? _self.parish : parish // ignore: cast_nullable_to_non_nullable
as CatalogOption?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as CatalogOption?,postalZone: freezed == postalZone ? _self.postalZone : postalZone // ignore: cast_nullable_to_non_nullable
as CatalogOption?,sectorType: freezed == sectorType ? _self.sectorType : sectorType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,sectorName: null == sectorName ? _self.sectorName : sectorName // ignore: cast_nullable_to_non_nullable
as String,roadType: freezed == roadType ? _self.roadType : roadType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,roadName: null == roadName ? _self.roadName : roadName // ignore: cast_nullable_to_non_nullable
as String,buildingType: freezed == buildingType ? _self.buildingType : buildingType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,buildingName: null == buildingName ? _self.buildingName : buildingName // ignore: cast_nullable_to_non_nullable
as String,premisesType: freezed == premisesType ? _self.premisesType : premisesType // ignore: cast_nullable_to_non_nullable
as CatalogOption?,premisesName: null == premisesName ? _self.premisesName : premisesName // ignore: cast_nullable_to_non_nullable
as String,reference: null == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get state {
    if (_self.state == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.state!, (value) {
    return _then(_self.copyWith(state: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get municipality {
    if (_self.municipality == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.municipality!, (value) {
    return _then(_self.copyWith(municipality: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get parish {
    if (_self.parish == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.parish!, (value) {
    return _then(_self.copyWith(parish: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get postalZone {
    if (_self.postalZone == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.postalZone!, (value) {
    return _then(_self.copyWith(postalZone: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get sectorType {
    if (_self.sectorType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.sectorType!, (value) {
    return _then(_self.copyWith(sectorType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get roadType {
    if (_self.roadType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.roadType!, (value) {
    return _then(_self.copyWith(roadType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get buildingType {
    if (_self.buildingType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.buildingType!, (value) {
    return _then(_self.copyWith(buildingType: value));
  });
}/// Create a copy of FiscalAddress
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CatalogOptionCopyWith<$Res>? get premisesType {
    if (_self.premisesType == null) {
    return null;
  }

  return $CatalogOptionCopyWith<$Res>(_self.premisesType!, (value) {
    return _then(_self.copyWith(premisesType: value));
  });
}
}

// dart format on
