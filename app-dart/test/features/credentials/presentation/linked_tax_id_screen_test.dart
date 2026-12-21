import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/credentials/data/tax_id_receipt_codec.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/screens/linked_tax_id_screen.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';

import '../../../support/in_memory_secure_storage.dart';

void main() {
  const receipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.natural,
    holderName: 'MARIANA SALAS',
    taxId: 'V-12345678-3',
    canUpdate: true,
    receiptNumber: '000123',
    authorizedSignature: '1268486930-NVF',
    printedAddress: 'CARACAS',
  );

  Future<void> pump(
    WidgetTester tester, {
    bool saved = true,
    void Function(SavedTaxIdReceipt)? onOpenReceipt,
  }) async {
    final storage = InMemorySecureStorage();
    final store = PhoneLinkStore(storage);
    await BiometricCredentialStore(storage).save(
      const BiometricDeviceRecord(credentialId: 'c', username: 'msalas1985'),
    );
    if (saved) {
      await store.saveReceipt(
        'msalas1985',
        TaxIdReceiptCodec.toJson(receipt),
        now: DateTime(2026, 11, 26),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          phoneLinkStoreProvider.overrideWithValue(store),
          biometricCredentialStoreProvider.overrideWithValue(
            BiometricCredentialStore(storage),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: LinkedTaxIdScreen(
            onOpenReceipt: onOpenReceipt ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el RIF guardado, su fecha, QR y abre comprobante', (
    tester,
  ) async {
    SavedTaxIdReceipt? opened;
    await pump(tester, onOpenReceipt: (value) => opened = value);

    expect(find.text('V123456783'), findsOneWidget);
    expect(find.text('MARIANA SALAS'), findsOneWidget);
    expect(find.byType(VerificationQr), findsOneWidget);
    expect(
      find.text('Guardado en este teléfono el 26/11/2026'),
      findsOneWidget,
    );

    final openButton = find.byKey(const Key('linked_rif_open_receipt'));
    await tester.ensureVisible(openButton);
    await tester.pumpAndSettle();
    await tester.tap(openButton);
    await tester.pumpAndSettle();
    expect(opened?.receipt, receipt);
  });

  testWidgets('sin RIF guardado explica como activarlo', (tester) async {
    await pump(tester, saved: false);
    expect(find.textContaining('Aún no hay un RIF guardado'), findsOneWidget);
    expect(find.byKey(const Key('linked_rif_open_receipt')), findsNothing);
  });

  testWidgets('TaxIdReceiptScreen en modo offline oculta Actualizar RIF', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: TaxIdReceiptScreen(
            offlineReceipt: receipt,
            savedAt: DateTime(2026, 11, 26),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Datos personales y RIF'), findsOneWidget);
    expect(
      find.text('Guardado en este teléfono el 26/11/2026'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tax_id_update_button')), findsNothing);
    expect(find.byKey(const Key('tax_id_download_button')), findsOneWidget);
    expect(find.text('CARACAS'), findsOneWidget);
  });
}
