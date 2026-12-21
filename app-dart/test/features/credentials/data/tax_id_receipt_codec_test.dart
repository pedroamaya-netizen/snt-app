import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/credentials/data/tax_id_receipt_codec.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

void main() {
  const fullNatural = TaxIdReceipt(
    kind: TaxIdReceiptKind.natural,
    holderName: 'MARIANA SALAS',
    taxId: 'V-12345678-3',
    canUpdate: true,
    issuedAt: '26/11/2026',
    receiptNumber: '000123',
    authorizedSignature: '1268486930-NVF',
    registeredAt: '01/02/2010',
    lastUpdatedAt: '15/06/2025',
    printedAddress: 'AV. PRINCIPAL CARACAS',
    economicActivity: '4719 - COMERCIO',
    fiscalYearEnd: '31/Diciembre',
    contributorType: 'CONTRIBUYENTE NO ESPECIAL',
    vatClass: 'Contribuyente No Especial del IVA',
    vatWithholdingObligation: true,
    regionalOffice: 'GERENCIA REGIONAL CAPITAL',
    regionalHeadquarters: 'SEDE CENTRAL',
    printedHolderName: 'MARIANA SALAS',
    exporterRegistrationNumber: 'EXP-01',
    personalSignatures: TaxIdReceiptSignatures(['A', 'B']),
    nationalId: 'V-12345678',
    maritalStatus: 'SOLTERO',
    birthDate: '10/05/1985',
    nationality: 'VENEZUELA',
  );

  const fullLegal = TaxIdReceipt(
    kind: TaxIdReceiptKind.legal,
    holderName: 'HORIZONTE C.A.',
    taxId: 'J-40123456-7',
    canUpdate: false,
    companyType: 'COMPANIA ANONIMA',
    commercialRegistry: 'REGISTRO PRIMERO · 123',
    registryDate: '04/03/2015',
  );

  test('ida y vuelta conserva todos los campos (natural y juridica)', () {
    expect(
      TaxIdReceiptCodec.fromJson(TaxIdReceiptCodec.toJson(fullNatural)),
      fullNatural,
    );
    expect(
      TaxIdReceiptCodec.fromJson(TaxIdReceiptCodec.toJson(fullLegal)),
      fullLegal,
    );
  });

  test('JSON roto o de tipo invalido devuelve null', () {
    expect(TaxIdReceiptCodec.fromJson({'kind': 'otro'}), isNull);
    expect(TaxIdReceiptCodec.fromJson({'kind': 'natural'}), isNull);
    expect(TaxIdReceiptCodec.fromJson('texto'), isNull);
    expect(TaxIdReceiptCodec.fromJson(null), isNull);
  });
}
