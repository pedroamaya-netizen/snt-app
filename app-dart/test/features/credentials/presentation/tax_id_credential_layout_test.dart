import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/credentials_providers.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/load_app_fonts.dart';

const _rif = 'J-31337166-1';

/// Como lo pinta la credencial desde `8d6a023`: sin separadores.
const _printedRif = 'J313371661';

/// Comprobante firmado, con QR: es el que deja menos ancho al RIF.
class _Repository implements CredentialsRepository {
  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async =>
      Success(
        CredentialsDemoSource.personalReceipt.copyWith(
          taxId: _rif,
          authorizedSignature: '1268486930-NVF',
        ),
      );
}

void main() {
  setUpAll(loadAppFonts);

  for (final (width, scale) in [
    (390.0, 1.0),
    (360.0, 1.0),
    (320.0, 1.0),
    (320.0, 1.6),
  ]) {
    testWidgets('a $width px y $scale el RIF de la credencial no se parte', (
      tester,
    ) async {
      tester.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          credentialsRepositoryProvider.overrideWithValue(_Repository()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: scale,
              maxScaleFactor: scale,
              child: child!,
            ),
            home: const TaxIdReceiptScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final rif = find.descendant(
        of: find.byKey(const Key('tax_id_credential')),
        matching: find.text(_printedRif),
      );
      expect(
        tester.getSize(rif).height,
        lessThan(28 * 1.1 * scale + 1),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
