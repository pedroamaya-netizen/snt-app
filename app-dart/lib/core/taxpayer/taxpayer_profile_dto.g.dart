// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'taxpayer_profile_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TaxpayerProfileDto _$TaxpayerProfileDtoFromJson(
  Map<String, dynamic> json,
) => _TaxpayerProfileDto(
  rif: json['rif'] as String?,
  nationalId: json['nationalId'] as String?,
  firstName: json['firstName'] as String?,
  lastName: json['lastName'] as String?,
  personhood: json['personhood'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['personhood'] as Map<String, dynamic>),
  birthDate: json['birthDate'] as String?,
  nationality: json['nationality'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['nationality'] as Map<String, dynamic>,
        ),
  maritalStatus: json['maritalStatus'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['maritalStatus'] as Map<String, dynamic>,
        ),
  companyType: json['companyType'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['companyType'] as Map<String, dynamic>,
        ),
  email: json['email'] as String?,
  fiscalYearEnd: json['fiscalYearEnd'] as String?,
  certificateIssuedOn: json['certificateIssuedOn'] as String?,
  certificateExpiry: json['certificateExpiry'] as String?,
  certificateNumber: json['certificateNumber'] as String?,
  authorizedSignature: json['authorizedSignature'] as String?,
  registrationDate: json['registrationDate'] as String?,
  lastUpdatedOn: json['lastUpdatedOn'] as String?,
  vatClass: json['vatClass'] == null
      ? null
      : VatClassDto.fromJson(json['vatClass'] as Map<String, dynamic>),
  taxpayerType: json['taxpayerType'] == null
      ? null
      : VatClassDto.fromJson(json['taxpayerType'] as Map<String, dynamic>),
  adscriptionOffice: json['adscriptionOffice'] as String?,
  situation: json['situation'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['situation'] as Map<String, dynamic>),
  rifActive: json['rifActive'] as bool?,
  adscriptionHeadquarters: json['adscriptionHeadquarters'] as String?,
  vatWithholdingObligation: json['taxObligations'] == null
      ? false
      : vatWithholdingObligationFromJson(json['taxObligations']),
  exporterRegistrationNumber: exporterRegistrationNumberFromJson(
    json['exporterRegistration'],
  ),
  fiscalAddress: json['fiscalAddress'] == null
      ? null
      : FiscalAddressDto.fromJson(
          json['fiscalAddress'] as Map<String, dynamic>,
        ),
  commercialRegistry: json['commercialRegistry'] == null
      ? null
      : CommercialRegistryDto.fromJson(
          json['commercialRegistry'] as Map<String, dynamic>,
        ),
  firstPersonalSignature: firstRegistryOrNull(json['personalSignatures']),
  personalSignatureNames: signatureNamesFromJson(
    _readPersonalSignatures(json, 'personalSignatureNames'),
  ),
  legalRepresentative: json['legalRepresentative'] == null
      ? null
      : TaxpayerRelationDto.fromJson(
          json['legalRepresentative'] as Map<String, dynamic>,
        ),
  shareholders: relationsFromJson(json['shareholders']),
);

Map<String, dynamic> _$TaxpayerProfileDtoToJson(_TaxpayerProfileDto instance) =>
    <String, dynamic>{
      'rif': instance.rif,
      'nationalId': instance.nationalId,
      'firstName': instance.firstName,
      'lastName': instance.lastName,
      'personhood': instance.personhood,
      'birthDate': instance.birthDate,
      'nationality': instance.nationality,
      'maritalStatus': instance.maritalStatus,
      'companyType': instance.companyType,
      'email': instance.email,
      'fiscalYearEnd': instance.fiscalYearEnd,
      'certificateIssuedOn': instance.certificateIssuedOn,
      'certificateExpiry': instance.certificateExpiry,
      'certificateNumber': instance.certificateNumber,
      'authorizedSignature': instance.authorizedSignature,
      'registrationDate': instance.registrationDate,
      'lastUpdatedOn': instance.lastUpdatedOn,
      'vatClass': instance.vatClass,
      'taxpayerType': instance.taxpayerType,
      'adscriptionOffice': instance.adscriptionOffice,
      'situation': instance.situation,
      'rifActive': instance.rifActive,
      'adscriptionHeadquarters': instance.adscriptionHeadquarters,
      'fiscalAddress': instance.fiscalAddress,
      'commercialRegistry': instance.commercialRegistry,
      'legalRepresentative': instance.legalRepresentative,
    };

_CodeDescriptionDto _$CodeDescriptionDtoFromJson(Map<String, dynamic> json) =>
    _CodeDescriptionDto(
      code: json['code'] as String?,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$CodeDescriptionDtoToJson(_CodeDescriptionDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'description': instance.description,
    };

_FiscalAddressDto _$FiscalAddressDtoFromJson(
  Map<String, dynamic> json,
) => _FiscalAddressDto(
  roadType: json['roadType'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['roadType'] as Map<String, dynamic>),
  buildingType: json['buildingType'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['buildingType'] as Map<String, dynamic>,
        ),
  premisesType: json['premisesType'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['premisesType'] as Map<String, dynamic>,
        ),
  sectorType: json['sectorType'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['sectorType'] as Map<String, dynamic>),
  city: json['city'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['city'] as Map<String, dynamic>),
  municipality: json['municipality'] == null
      ? null
      : CodeDescriptionDto.fromJson(
          json['municipality'] as Map<String, dynamic>,
        ),
  parish: json['parish'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['parish'] as Map<String, dynamic>),
  state: json['state'] == null
      ? null
      : CodeDescriptionDto.fromJson(json['state'] as Map<String, dynamic>),
  postalCode: json['postalCode'] as String?,
  primaryPhone: json['primaryPhone'] as String?,
);

Map<String, dynamic> _$FiscalAddressDtoToJson(_FiscalAddressDto instance) =>
    <String, dynamic>{
      'roadType': instance.roadType,
      'buildingType': instance.buildingType,
      'premisesType': instance.premisesType,
      'sectorType': instance.sectorType,
      'city': instance.city,
      'municipality': instance.municipality,
      'parish': instance.parish,
      'state': instance.state,
      'postalCode': instance.postalCode,
      'primaryPhone': instance.primaryPhone,
    };

_VatClassDto _$VatClassDtoFromJson(Map<String, dynamic> json) => _VatClassDto(
  id: json['id'] as String?,
  description: json['description'] as String?,
);

Map<String, dynamic> _$VatClassDtoToJson(_VatClassDto instance) =>
    <String, dynamic>{'id': instance.id, 'description': instance.description};

_CommercialRegistryDto _$CommercialRegistryDtoFromJson(
  Map<String, dynamic> json,
) => _CommercialRegistryDto(
  registryOffice: json['registryOffice'] as String?,
  documentNumber: json['documentNumber'] as String?,
  economicActivityCode: json['economicActivityCode'] as String?,
  economicActivityDescription: json['economicActivityDescription'] as String?,
  registrationDate: json['registrationDate'] as String?,
);

Map<String, dynamic> _$CommercialRegistryDtoToJson(
  _CommercialRegistryDto instance,
) => <String, dynamic>{
  'registryOffice': instance.registryOffice,
  'documentNumber': instance.documentNumber,
  'economicActivityCode': instance.economicActivityCode,
  'economicActivityDescription': instance.economicActivityDescription,
  'registrationDate': instance.registrationDate,
};

_TaxpayerRelationDto _$TaxpayerRelationDtoFromJson(Map<String, dynamic> json) =>
    _TaxpayerRelationDto(
      rif: json['rif'] as String?,
      nationalId: json['nationalId'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      relationDescription: json['relationDescription'] as String?,
    );

Map<String, dynamic> _$TaxpayerRelationDtoToJson(
  _TaxpayerRelationDto instance,
) => <String, dynamic>{
  'rif': instance.rif,
  'nationalId': instance.nationalId,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'relationDescription': instance.relationDescription,
};
