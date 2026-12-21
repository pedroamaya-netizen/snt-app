import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/proforma_new_screen.dart';

import '../../../support/fake_signing_key_service.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _identity = TaxpayerIdentity(
  rif: 'V-12345678-3',
  displayName: 'MARIANA SALAS',
  personhood: Personhood.natural,
);

const _issuer = FiscalParty(taxId: 'V123456783', name: 'MARIANA SALAS');

void main() {
  late _MockRepository repository;
  late InMemorySecureStorage storage;
  late FakeSigningKeyService keys;

  setUp(() {
    repository = _MockRepository();
    storage = InMemorySecureStorage();
    keys = FakeSigningKeyService(present: {});
    when(() => repository.module()).thenAnswer(
      (_) async => Success(
        invoicingModule(
          server: CertificateStatus.active,
          device: CertificateStatus.active,
        ),
      ),
    );
    when(
      () => repository.taxpayer(any()),
    ).thenAnswer((_) async => const Success(_issuer));
    when(() => repository.exchangeRates()).thenAnswer(
      (_) async => const Success(<ExchangeRate>[]),
    );
    when(() => repository.exchangeRate()).thenAnswer(
      (_) async => Success(
        ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 27)),
      ),
    );
  });

  Widget wrap(Widget child) => ProviderScope(
    overrides: [
      fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
      deviceCertificateStoreProvider.overrideWithValue(
        DeviceCertificateStore(storage),
      ),
      sessionTaxpayerProvider.overrideWithValue(_identity),
      sessionUsernameProvider.overrideWithValue('msalas1985'),
      signingKeyServiceProvider.overrideWithValue(keys),
    ],
    child: child,
  );

  testWidgets(
    'Nueva factura frena desde el paso 1 si falta la llave local y ofrece Ver '
    'certificado',
    (tester) async {
      var openedCert = 0;
      await tester.pumpWidget(
        wrap(
          MaterialApp(
            theme: AppTheme.light,
            home: InvoiceNewScreen(
              onBack: () {},
              onCertificate: () => openedCert++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Falta la llave en este teléfono'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('draft_missing_device_key_certificate')),
      );
      expect(openedCert, 1);
    },
  );

  testWidgets('Nueva factura abre normalmente cuando la llave local existe', (
    tester,
  ) async {
    keys.present!.add(deviceKeyScope('V123456783'));
    await tester.pumpWidget(
      wrap(
        MaterialApp(
          theme: AppTheme.light,
          home: InvoiceNewScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Falta la llave en este teléfono'), findsNothing);
    expect(find.text('Nueva factura'), findsWidgets);
  });

  testWidgets('Nueva proforma no se bloquea por falta de llave local', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        MaterialApp(
          theme: AppTheme.light,
          home: ProformaNewScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Falta la llave en este teléfono'), findsNothing);
    expect(find.text('Nueva proforma'), findsWidgets);
  });

  testWidgets(
    'al abrir /facturas/nueva sola en la pila (desde Facturar del login), '
    'volver lleva al Inicio tanto con la flecha como con atras del sistema',
    (tester) async {
      Future<GoRouter> pumpDirect() async {
        final router = GoRouter(
          initialLocation: InvoicingRoutes.newInvoice,
          routes: [
            GoRoute(
              path: Routes.home,
              builder: (_, _) => const Scaffold(body: Text('HOME_SENTINEL')),
            ),
            ...InvoicingRoutes.build(),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          wrap(
            MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        return router;
      }

      // 1) Flecha de la app.
      await pumpDirect();
      expect(find.text('Falta la llave en este teléfono'), findsOneWidget);
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();
      expect(find.text('HOME_SENTINEL'), findsOneWidget);

      // 2) Boton atras del telefono (sistema).
      await pumpDirect();
      expect(find.text('Falta la llave en este teléfono'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('HOME_SENTINEL'), findsOneWidget);
    },
  );
}
