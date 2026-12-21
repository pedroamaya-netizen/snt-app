import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// `TaxIdReceipt` <-> JSON para guardarlo cifrado en el telefono (Mi RIF sin
/// sesion ni senal).
///
/// Escrito a mano porque la entidad es freezed sin `json_serializable` y
/// [TaxIdReceiptSignatures] es una clase escrita a mano (CLAUDE.md §7). Si se
/// agrega un campo a [TaxIdReceipt], agregarlo aqui: la prueba de ida y vuelta
/// lo detecta.
abstract final class TaxIdReceiptCodec {
  /// Serializa [r] a un mapa JSON.
  static Map<String, Object?> toJson(TaxIdReceipt r) => {
    'kind': r.kind.name,
    'holderName': r.holderName,
    'taxId': r.taxId,
    'canUpdate': r.canUpdate,
    'issuedAt': r.issuedAt,
    'receiptNumber': r.receiptNumber,
    'authorizedSignature': r.authorizedSignature,
    'registeredAt': r.registeredAt,
    'lastUpdatedAt': r.lastUpdatedAt,
    'printedAddress': r.printedAddress,
    'economicActivity': r.economicActivity,
    'fiscalYearEnd': r.fiscalYearEnd,
    'contributorType': r.contributorType,
    'vatClass': r.vatClass,
    'vatWithholdingObligation': r.vatWithholdingObligation,
    'regionalOffice': r.regionalOffice,
    'regionalHeadquarters': r.regionalHeadquarters,
    'printedHolderName': r.printedHolderName,
    'exporterRegistrationNumber': r.exporterRegistrationNumber,
    'personalSignatures': r.personalSignatures?.names,
    'nationalId': r.nationalId,
    'maritalStatus': r.maritalStatus,
    'birthDate': r.birthDate,
    'nationality': r.nationality,
    'companyType': r.companyType,
    'commercialRegistry': r.commercialRegistry,
    'registryDate': r.registryDate,
  };

  /// Reconstruye el comprobante desde lo que escribio [toJson], o `null` si
  /// el dato no es valido.
  static TaxIdReceipt? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    try {
      String? s(String k) => json[k] as String?;
      final signatures = json['personalSignatures'] as List<Object?>?;
      return TaxIdReceipt(
        kind: TaxIdReceiptKind.values.byName(json['kind']! as String),
        holderName: json['holderName']! as String,
        taxId: json['taxId']! as String,
        canUpdate: json['canUpdate']! as bool,
        issuedAt: s('issuedAt'),
        receiptNumber: s('receiptNumber'),
        authorizedSignature: s('authorizedSignature'),
        registeredAt: s('registeredAt'),
        lastUpdatedAt: s('lastUpdatedAt'),
        printedAddress: s('printedAddress'),
        economicActivity: s('economicActivity'),
        fiscalYearEnd: s('fiscalYearEnd'),
        contributorType: s('contributorType'),
        vatClass: s('vatClass'),
        vatWithholdingObligation:
            json['vatWithholdingObligation'] as bool? ?? false,
        regionalOffice: s('regionalOffice'),
        regionalHeadquarters: s('regionalHeadquarters'),
        printedHolderName: s('printedHolderName'),
        exporterRegistrationNumber: s('exporterRegistrationNumber'),
        personalSignatures: signatures == null
            ? null
            : TaxIdReceiptSignatures(signatures.cast<String>()),
        nationalId: s('nationalId'),
        maritalStatus: s('maritalStatus'),
        birthDate: s('birthDate'),
        nationality: s('nationality'),
        companyType: s('companyType'),
        commercialRegistry: s('commercialRegistry'),
        registryDate: s('registryDate'),
      );
    } on Object {
      return null;
    }
  }
}
