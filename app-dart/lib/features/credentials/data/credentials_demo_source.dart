import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Datos de demostracion de las credenciales.
///
/// **Es el unico archivo de la feature con datos inventados.** Los valores
/// coinciden con los que ya usan `HomeDemoSource` y `ProfileDemoSource`: el RIF
/// personal esta activo y el certificado vence el 10/01/2027.
///
/// Nada de lo que hay aca es un dato real.
abstract final class CredentialsDemoSource {
  /// Comprobante de RIF de la persona natural.
  static const personalReceipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.natural,
    holderName: 'Mariana Salas',
    taxId: 'V123456789',
    canUpdate: true,
    issuedAt: '12/03/2024',
    receiptNumber: 'RIF-PN-2026-001234',
    nationalId: 'V00000001',
    contributorType: 'CONTRIBUYENTE ORDINARIO',
    vatClass: 'Contribuyente Ordinario del IVA',
    maritalStatus: 'Soltera',
    birthDate: '18/03/1989',
    nationality: 'Venezolana',
    fiscalYearEnd: '31/Diciembre',
    regionalOffice: 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CAPITAL',
    printedAddress: 'CARACAS, MUNICIPIO LIBERTADOR',
    economicActivity:
        '4719 — Comercio al por menor en establecimientos no especializados',
  );

  /// Comprobante de RIF de la empresa vinculada de la demo.
  ///
  /// `canUpdate` es falso: la persona opera en nombre de la empresa, y los
  /// endpoints de actualizacion solo escriben el expediente propio. Sin clase
  /// IVA a proposito: asi la demo muestra el comprobante sin condicion.
  static const companyReceipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.legal,
    holderName: 'Inversiones Orinoco Digital, C.A.',
    taxId: 'J000000022',
    canUpdate: false,
    issuedAt: '10/03/2024',
    receiptNumber: 'RIF-PJ-2026-000842',
    companyType: 'Compañía Anónima (C.A.)',
    commercialRegistry: 'Tomo 45-A · Folio 122',
    registryDate: '12/11/2019',
    contributorType: 'CONTRIBUYENTE ORDINARIO',
    fiscalYearEnd: '31/Diciembre',
    regionalOffice: 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CAPITAL',
    printedAddress: 'AV. LIBERTADOR, TORRE PLAZA, PISO 8, CARACAS',
    economicActivity:
        '4651 — Comercio al por mayor de equipos tecnológicos y servicios '
        'digitales',
  );
}
