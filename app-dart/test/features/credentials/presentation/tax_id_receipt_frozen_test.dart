import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/tax_id_receipt_pdf.dart';

/// El PDF del comprobante de RIF esta **congelado**: sigue al que descarga la
/// web y no cambia con el diseno de la app. La pantalla si sigue el diseno
/// v3, asi que este test cuida solo el PDF. La referencia es la del formato
/// de la web del 2026-11-11 (comprobante de V-26799188-6).
///
/// No es un golden: se compara la huella de los bytes sin la fecha de
/// creacion ni el `/ID`, que cambian en cada corrida.
///
/// Si un cambio al comprobante es **a proposito**, se regenera la referencia:
///
///     fvm flutter test test/features/credentials/presentation/tax_id_receipt_frozen_test.dart \
///       --dart-define=UPDATE_RIF_SNAPSHOT=true
const _update = bool.fromEnvironment('UPDATE_RIF_SNAPSHOT');

const _snapshotPath =
    'test/features/credentials/presentation/tax_id_receipt_frozen.snapshot';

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

void main() {
  testWidgets('el PDF del comprobante de RIF no cambia', (tester) async {
    final actual = 'pdf ${await tester.runAsync(_pdfFingerprint)}\n';

    final file = File(_snapshotPath);
    if (_update) {
      file.writeAsStringSync(actual);
      return;
    }
    expect(
      actual,
      file.readAsStringSync(),
      reason:
          'El comprobante de RIF cambio. Si fue a proposito, regenerar la '
          'referencia (ver el comentario de este archivo).',
    );
  });
}

/// Huella del PDF sin lo que cambia en cada corrida.
Future<String> _pdfFingerprint() async {
  final bytes = await buildTaxIdReceiptPdf(_receipt);
  final text = latin1
      .decode(bytes)
      .replaceAll(RegExp(r'/CreationDate\(D:\d+Z\)'), '/CreationDate()')
      .replaceAll(RegExp(r'/ID\[<[0-9a-f]+><[0-9a-f]+>\]'), '/ID[]');
  return sha256.convert(latin1.encode(text)).toString();
}
