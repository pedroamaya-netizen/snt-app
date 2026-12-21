import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/tax_id_receipt_pdf.dart';

/// El comprobante de la web de V-26799188-6 (2026-11-11), con lo que manda
/// `profile/me`.
const _receipt = TaxIdReceipt(
  kind: TaxIdReceiptKind.natural,
  holderName: 'ORIANA JIMÉNEZ',
  taxId: 'V-26799188-6',
  canUpdate: true,
  issuedAt: '11/11/2026',
  receiptNumber: '202603N0000067654575',
  authorizedSignature: '1267991886-ODQ',
  registeredAt: '11/11/2026',
  lastUpdatedAt: '11/11/2026',
  regionalOffice:
      'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CENTRO OCCIDENTAL',
  contributorType: 'CONTRIBUYENTE NO ESPECIAL',
  printedAddress:
      'URBANIZACION TRIGAL, AVENIDA AV EL PLACER CASA TRIGALPA, CABUDARE, '
      'PALAVECINO, CABUDARE, LARA',
);

/// Solo lo que siempre hay: nombre y RIF.
const _bare = TaxIdReceipt(
  kind: TaxIdReceiptKind.legal,
  holderName: 'EMPRESA',
  taxId: 'J-00000002-2',
  canUpdate: false,
);

void main() {
  group('taxIdReceiptPdfFileName', () {
    test('se llama como el de la web: el RIF sin guiones', () {
      expect(
        taxIdReceiptPdfFileName(_receipt),
        'comprobante-rif-V267991886.pdf',
      );
    });

    test('deja afuera lo que no es letra o numero', () {
      expect(
        taxIdReceiptPdfFileName(_receipt.copyWith(taxId: 'V-00.000.001 ')),
        'comprobante-rif-V00000001.pdf',
      );
    });
  });

  test('el RIF se imprime sin guiones, como en la web', () {
    expect(taxIdReceiptPrintedTaxId(_receipt), 'V267991886');
    expect(taxIdReceiptPrintedTaxId(_bare), 'J000000022');
  });

  group('taxIdReceiptVerificationUrl', () {
    test('lleva el numero de comprobante y la firma, como el QR de la web', () {
      // Leido del QR del comprobante de la web de la misma persona.
      expect(
        taxIdReceiptVerificationUrl(_receipt),
        'https://dgpatrimonios.seniat.gob.ve/comprobanterif'
        '?certRif=202603N0000067654575&firma=1267991886-ODQ',
      );
    });

    test('sin alguno de los dos no hay QR', () {
      // Un QR que no se puede verificar es peor que ninguno.
      expect(
        taxIdReceiptVerificationUrl(_receipt.copyWith(receiptNumber: null)),
        isNull,
      );
      expect(
        taxIdReceiptVerificationUrl(
          _receipt.copyWith(authorizedSignature: null),
        ),
        isNull,
      );
    });
  });

  group('taxIdReceiptPdfFields', () {
    test('en el orden de la web', () {
      expect(taxIdReceiptPdfFields(_receipt), [
        (label: 'Fecha de inscripción', value: '11/11/2026'),
        (label: 'Última actualización', value: '11/11/2026'),
        (
          label: 'Unidad de adscripción',
          value:
              'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CENTRO OCCIDENTAL',
        ),
        (label: 'Tipo de Contribuyente', value: 'CONTRIBUYENTE NO ESPECIAL'),
      ]);
    });

    test('la unidad lleva su sede tras una barra, como la web', () {
      // El comprobante de la web de EXICOL C.A (2026-11-17).
      final fields = taxIdReceiptPdfFields(
        _receipt.copyWith(
          regionalHeadquarters:
              'SEDE REGIONAL DE TRIBUTOS INTERNOS REGION CENTRO OCCIDENTAL',
        ),
      );
      expect(
        fields[2],
        (
          label: 'Unidad de adscripción',
          value:
              'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CENTRO OCCIDENTAL'
              ' / SEDE REGIONAL DE TRIBUTOS INTERNOS REGION CENTRO OCCIDENTAL',
        ),
      );
    });

    test('el numero de exportador va despues del tipo', () {
      expect(
        taxIdReceiptPdfFields(
          _receipt.copyWith(exporterRegistrationNumber: 'EXP-001'),
        ).last,
        (label: 'Número registro nacional de exportadores', value: 'EXP-001'),
      );
    });

    test('el dato que no llega no aparece, ni su etiqueta', () {
      expect(
        taxIdReceiptPdfFields(
          _receipt.copyWith(
            registeredAt: null,
            regionalOffice: null,
            contributorType: null,
          ),
        ),
        [(label: 'Última actualización', value: '11/11/2026')],
      );
      expect(taxIdReceiptPdfFields(_bare), isEmpty);
    });
  });

  group('taxIdReceiptRetention', () {
    test('75 % con la obligacion 35 y 100 % sin ella, como la web', () {
      expect(
        taxIdReceiptRetention(
          _receipt.copyWith(vatWithholdingObligation: true),
        ),
        'La condición de este contribuyente requiere la retención del '
        '75\u00a0% del impuesto causado.',
      );
      expect(
        taxIdReceiptRetention(_receipt),
        'La condición de este contribuyente requiere la retención del '
        '100\u00a0% del impuesto causado.',
      );
    });
  });

  test('el nombre se imprime en mayusculas', () {
    expect(
      taxIdReceiptPrintedName(_bare.copyWith(holderName: 'Exicol c.a')),
      'EXICOL C.A',
    );
    expect(
      taxIdReceiptPrintedName(
        _bare.copyWith(printedHolderName: 'SUCESIÓN PEDRO'),
      ),
      'SUCESIÓN PEDRO',
    );
  });

  group('taxIdReceiptCondition', () {
    test('la condicion IVA, o el tipo de contribuyente sin ella', () {
      // Las dos de la web: la empresa J-29579194-1 y la persona.
      expect(
        taxIdReceiptCondition(
          _receipt.copyWith(vatClass: 'Contribuyente Formal del IVA'),
        ),
        'Contribuyente Formal del IVA',
      );
      expect(taxIdReceiptCondition(_receipt), 'CONTRIBUYENTE NO ESPECIAL');
      expect(taxIdReceiptCondition(_bare), isNull);
    });
  });

  group('buildTaxIdReceiptPdf', () {
    Future<String> build(WidgetTester tester, TaxIdReceipt receipt) async {
      final bytes = await tester.runAsync(() => buildTaxIdReceiptPdf(receipt));
      return latin1.decode(bytes!);
    }

    testWidgets('una sola hoja carta con texto, no una foto', (tester) async {
      final pdf = await build(tester, _receipt);

      expect(pdf, startsWith('%PDF-'));
      expect(RegExp(r'/Type\s*/Page\b(?!s)').allMatches(pdf), hasLength(1));
      expect(pdf, matches(RegExp(r'/MediaBox\s*\[0 0 612 792\]')));
      // La tipografia va embebida: el texto se puede seleccionar.
      expect(pdf, contains('/FontFile2'));
      // Las unicas imagenes son los dos logos, cada uno con su mascara de
      // transparencia; el QR va en vectores.
      final images = RegExp(r'/Subtype\s*/Image').allMatches(pdf).length;
      final masks = RegExp('/SMask').allMatches(pdf).length;
      expect(images - masks, 2);
    });

    testWidgets('sale aunque solo haya nombre y RIF', (tester) async {
      final pdf = await build(tester, _bare);

      expect(RegExp(r'/Type\s*/Page\b(?!s)').allMatches(pdf), hasLength(1));
    });
  });
}
