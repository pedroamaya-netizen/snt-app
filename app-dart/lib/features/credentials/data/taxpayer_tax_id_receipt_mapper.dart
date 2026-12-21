import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/address_type_names.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Tipo de contribuyente segun el `tipoContribuyente` de la sesion.
///
/// Solo los dos codigos que el catalogo nombra sin ambiguedad. El `12`
/// ("especiales/ordinarios") queda ausente: nadie tiene que figurar como
/// especial, ni como ordinario, sin serlo.
String? contributorTypeFor(String? regimeCode) => switch (regimeCode?.trim()) {
  '00' => 'CONTRIBUYENTE ORDINARIO',
  '10' => 'CONTRIBUYENTE ESPECIAL',
  _ => null,
};

// Codigos con los que la web reconoce una sucesion y una comuna.
const _successionCode = '6';
const _communeCode = '10';
const _communeCompanyTypeCode = '21';

/// Sin acentos, para comparar como la web ("SUCESION" con "SUCESIÓN").
String _bare(String text) => text
    .replaceAll(RegExp('[ÁÀÄÂ]'), 'A')
    .replaceAll(RegExp('[ÉÈËÊ]'), 'E')
    .replaceAll(RegExp('[ÍÌÏÎ]'), 'I')
    .replaceAll(RegExp('[ÓÒÖÔ]'), 'O')
    .replaceAll(RegExp('[ÚÙÜÛ]'), 'U');

/// Mapeo del perfil del padron al comprobante de RIF.
extension TaxpayerTaxIdReceiptMapper on TaxpayerProfileDto {
  /// Devuelve el [TaxIdReceipt] de este contribuyente.
  ///
  /// [regimeCode] es el `tipoContribuyente` de la sesion: el perfil del
  /// padron no lo trae. Todo lo demas sale del padron y lo que falta queda
  /// `null`, tambien en `dev`: un dato inventado terminaria en el PDF, y un
  /// numero inventado en su QR de verificacion.
  ///
  /// [addressTypes] pone el tipo delante de cada parte del domicilio
  /// ("AVENIDA", "CASA"), como la web.
  TaxIdReceipt toTaxIdReceipt({
    required String? regimeCode,
    required bool canUpdate,
    AddressTypeNames addressTypes = AddressTypeNames.none,
  }) {
    final legal =
        personhoodFromCode(TaxpayerFormat.clean(personhood?.code)) ==
        Personhood.legal;
    final registry = legal ? commercialRegistry : firstPersonalSignature;

    return TaxIdReceipt(
      kind: legal ? TaxIdReceiptKind.legal : TaxIdReceiptKind.natural,
      holderName: TaxpayerFormat.name(this),
      taxId: TaxpayerFormat.rif(rif),
      canUpdate: canUpdate,
      issuedAt: TaxpayerFormat.date(certificateIssuedOn),
      receiptNumber: TaxpayerFormat.clean(certificateNumber),
      authorizedSignature: TaxpayerFormat.clean(authorizedSignature),
      registeredAt: TaxpayerFormat.date(registrationDate),
      lastUpdatedAt: TaxpayerFormat.date(lastUpdatedOn),
      printedAddress: TaxpayerFormat.printedAddress(
        fiscalAddress,
        types: addressTypes,
      ),
      economicActivity: TaxpayerFormat.economicActivity(
        registry?.economicActivityCode,
        registry?.economicActivityDescription,
      ),
      fiscalYearEnd: TaxpayerFormat.fiscalYearEnd(fiscalYearEnd),
      contributorType: TaxpayerFormat.nonSpecial(
        TaxpayerFormat.clean(taxpayerType?.description) ??
            contributorTypeFor(regimeCode),
      ),
      vatClass: TaxpayerFormat.nonSpecial(
        TaxpayerFormat.clean(vatClass?.description),
      ),
      vatWithholdingObligation: vatWithholdingObligation,
      regionalOffice: TaxpayerFormat.clean(adscriptionOffice),
      regionalHeadquarters: TaxpayerFormat.clean(adscriptionHeadquarters),
      printedHolderName: _printedName(),
      exporterRegistrationNumber: TaxpayerFormat.clean(
        exporterRegistrationNumber,
      ),
      personalSignatures: switch (personalSignatureNames?.names) {
        final names? when names.isNotEmpty => TaxIdReceiptSignatures(names),
        _ => null,
      },
      nationalId: legal
          ? null
          : TaxpayerFormat.compactNationalId(nationalId, rif: rif),
      maritalStatus: legal
          ? null
          : TaxpayerFormat.clean(maritalStatus?.description),
      birthDate: legal ? null : TaxpayerFormat.date(birthDate),
      nationality: legal
          ? null
          : TaxpayerFormat.clean(nationality?.description),
      companyType: legal
          ? TaxpayerFormat.clean(companyType?.description)
          : null,
      commercialRegistry: legal ? _registry() : null,
      registryDate: legal
          ? TaxpayerFormat.date(commercialRegistry?.registrationDate)
          : null,
    );
  }

  /// El nombre como lo imprime el comprobante de la web: en mayusculas y,
  /// en una sucesion o una comuna, con esa palabra delante si el nombre no
  /// la trae ya (sin mirar acentos).
  String _printedName() {
    final name = TaxpayerFormat.name(this).toUpperCase();
    final code = TaxpayerFormat.clean(personhood?.code);
    final prefix = switch (code) {
      _successionCode => 'SUCESIÓN',
      _ when _isCommune(code) => 'COMUNA',
      _ => null,
    };
    if (prefix == null || _bare(name).startsWith(_bare(prefix))) return name;
    return '$prefix $name';
  }

  bool _isCommune(String? personhoodCode) =>
      personhoodCode == _communeCode ||
      TaxpayerFormat.clean(companyType?.code) == _communeCompanyTypeCode ||
      (rif?.trim().toUpperCase().startsWith('C') ?? false);

  String? _registry() {
    final parts = [
      TaxpayerFormat.clean(commercialRegistry?.registryOffice),
      TaxpayerFormat.clean(commercialRegistry?.documentNumber),
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
