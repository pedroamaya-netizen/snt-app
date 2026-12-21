import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/proforma_new_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/charge_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/promotions_editor.dart';

import '../../../support/catalog_select.dart';
import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/invoice_pdf_fake.dart';
import '../dispatch_test_support.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

class _MockBiometrics extends Mock implements BiometricService {}

const _account = InvoicingAccount(
  taxId: 'J000000011',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
);

const _issuer = FiscalParty(
  taxId: 'J-00000001-1',
  name: 'COMERCIALIZADORA HORIZONTE, C.A.',
  address: 'AV. URDANETA, CARACAS',
);

const _client = FiscalParty(
  taxId: 'J-40345678-9',
  name: 'EDITORIAL CARABOBO C.A.',
  address: 'CALLE 5, VALENCIA',
  special: true,
);

late _MockRepository _repository;
String? _opened;
bool _home = false;
bool _certificate = false;

Future<void> _pump(
  WidgetTester tester, {
  bool proforma = false,
  FiscalParty issuer = _issuer,
  CertificateStatus certificate = CertificateStatus.active,
  InvoicingAccount account = _account,
  Size size = const Size(400, 6000),
  double textScale = 1,
  Future<String?> Function()? onScanClient,
  bool hasDevice = false,
  FakeSigningKeyService? keys,
  bool noRate = false,
  List<ExchangeRate> referenceRates = const [],
  Future<void>? deviceModeKnown,
  List<Dispatch>? pendingGuides,
  Dispatch? fromGuide,
  MockDispatchRepository? dispatches,
  InMemorySecureStorage? storage,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(
    () => _repository.exchangeRates(),
  ).thenAnswer((_) async => Success(referenceRates));
  when(() => _repository.exchangeRate()).thenAnswer(
    (_) async => Success(
      noRate
          ? null
          : ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 20)),
    ),
  );
  when(() => _repository.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: account.taxId,
        certificateStatus: certificate,
        actions: const {},
      ),
    ),
  );
  when(
    () => _repository.taxpayer(account.taxId),
  ).thenAnswer((_) async => Success(issuer));
  when(
    () => _repository.taxpayer('J403456789'),
  ).thenAnswer((_) async => const Success(_client));
  final biometrics = _MockBiometrics();
  when(
    biometrics.availability,
  ).thenAnswer((_) async => BiometricAvailability.available);
  when(
    () => biometrics.authenticate(reason: any(named: 'reason')),
  ).thenAnswer((_) async => const BiometricConfirmed());
  final container = ProviderContainer(
    overrides: [
      fakeInvoicePdfRenderer(),
      secureStorageProvider.overrideWithValue(
        storage ?? InMemorySecureStorage(),
      ),
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      invoicingAccountProvider.overrideWithValue(account),
      biometricServiceProvider.overrideWithValue(biometrics),
      hasDeviceCertificateProvider.overrideWith((ref) async {
        await deviceModeKnown;
        return hasDevice;
      }),
      deviceSigningKeyProvider.overrideWith(
        (ref) async => hasDevice ? 'seniat_invoicing_test_k' : null,
      ),
      signingKeyServiceProvider.overrideWithValue(
        keys ?? FakeSigningKeyService(),
      ),
      if (dispatches != null)
        dispatchRepositoryProvider.overrideWithValue(dispatches)
      else if (pendingGuides != null)
        dispatchRepositoryProvider.overrideWithValue(
          _guidesRepository(pendingGuides),
        ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: proforma
            ? ProformaNewScreen(
                onScanClient: onScanClient,
                onBack: () {},
                onDocument: (id) => _opened = id,
                onCertificate: () => _certificate = true,
                onHome: () => _home = true,
              )
            : InvoiceNewScreen(
                fromGuide: fromGuide,
                onScanClient: onScanClient,
                onBack: () {},
                onDocument: (id) => _opened = id,
                onCertificate: () => _certificate = true,
                onHome: () => _home = true,
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

/// Elige la [letter] del RIF en la hoja y escribe los [digits].
Future<void> _enterRif(
  WidgetTester tester,
  String letter,
  String digits,
) async {
  await _tap(tester, 'draft_client_rif_type');
  await tester.tap(find.text(documentTypeNames[letter]!).last);
  await tester.pumpAndSettle();
  await _enter(tester, 'draft_client_rif', digits);
}

/// Un repositorio de despachos que solo responde las ordenes y guias
/// pendientes de facturar (flujo unico).
MockDispatchRepository _guidesRepository(List<Dispatch> guides) {
  final repository = MockDispatchRepository();
  when(
    () => repository.dispatches(billing: DispatchBilling.pending),
  ).thenAnswer((_) async => Success(guides));
  return repository;
}

Future<void> _findClient(WidgetTester tester) async {
  await _enterRif(tester, 'J', '403456789');
  await _tap(tester, 'draft_client_search');
}

/// Abre otro asistente con el mismo almacenamiento, como al volver a entrar
/// a la pantalla: el arbol anterior se desmonta antes.
Future<void> _reopen(
  WidgetTester tester,
  InMemorySecureStorage storage, {
  bool proforma = false,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await _pump(tester, storage: storage, proforma: proforma);
}

Future<void> _toStep2(WidgetTester tester) async {
  await _findClient(tester);
  await _tap(tester, 'draft_continue');
}

/// Paso 2 con un item.
Future<void> _toItems(WidgetTester tester) async {
  await _toStep2(tester);
  await _enter(tester, 'contingency_item_description_0', 'Consultoría');
  await _enter(tester, 'contingency_item_price_0', '5000');
}

/// «Cobrar» de la factura (07/12): la hoja con la forma de pago, el resumen
/// y la firma.
Future<void> _toCharge(WidgetTester tester) async {
  await _toItems(tester);
  // El campo enfocado anima el scroll para quedar a la vista; mientras dura,
  // el scroll ignora los toques.
  await tester.pumpAndSettle();
  await _tap(tester, 'draft_charge');
}

/// La revision de la proforma (paso 3), con la forma de pago.
Future<void> _toReview(WidgetTester tester) async {
  await _toItems(tester);
  await _tap(tester, 'draft_continue');
}

/// Firmar crea la proforma y la convierte en la factura `inv-9`.
void _stubSigning({String? fingerprint}) {
  when(
    () => _repository.createProforma(
      any(),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer(
    (_) async => Success(
      fullDoc(
        id: 'prof-1',
        type: FiscalDocumentType.proforma,
        fingerprint: fingerprint,
      ),
    ),
  );
  when(
    () => _repository.convertProforma(
      any(),
      authorization: any(named: 'authorization'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer((_) async => Success(fullDoc(id: 'inv-9')));
}

/// Firma con la clave del certificado desde la hoja de «Cobrar».
Future<void> _signWithKey(WidgetTester tester) async {
  await _tap(tester, 'sign_sheet_start');
  await _enter(tester, 'sign_sheet_key', 'Clave-123');
  await _tap(tester, 'sign_sheet_confirm');
}

/// El pedido que viajo al core al firmar o guardar.
ProformaRequest _sentRequest() =>
    verify(
          () => _repository.createProforma(
            captureAny(),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        ).captured.single
        as ProformaRequest;

AppButton _button(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(Key(key)));

void main() {
  setUpAll(() {
    registerFallbackValue(const ConversionAuthorization.key(''));
    registerFallbackValue(
      const ProformaRequest(
        issuer: _issuer,
        receiver: _client,
        place: 'Caracas',
        items: [],
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      ),
    );
  });

  setUp(() {
    _repository = _MockRepository();
    _opened = null;
    _home = false;
    _certificate = false;
  });

  group('paso 1, cliente', () {
    testWidgets('«Buscar» del teclado mientras busca no repite la '
        'consulta', (tester) async {
      await _pump(tester);
      final pending = Completer<Result<FiscalParty>>();
      when(
        () => _repository.taxpayer('J123456789'),
      ).thenAnswer((_) => pending.future);

      await _enterRif(tester, 'J', '123456789');
      await tester.showKeyboard(find.byKey(const Key('draft_client_rif')));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      // «Buscar» del teclado quita el foco: se vuelve al campo y se repite.
      await tester.showKeyboard(find.byKey(const Key('draft_client_rif')));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      verify(() => _repository.taxpayer('J123456789')).called(1);
      pending.complete(const Success(_client));
      await tester.pumpAndSettle();
    });

    testWidgets('mientras consulta el RIF se ve el aviso de carga, y si tarda '
        'lo dice', (tester) async {
      await _pump(tester);
      final pending = Completer<Result<FiscalParty>>();
      when(
        () => _repository.taxpayer('J123456789'),
      ).thenAnswer((_) => pending.future);

      await _enterRif(tester, 'J', '123456789');
      expect(find.byKey(const Key('draft_client_progress')), findsNothing);
      // Sin pumpAndSettle: el spinner anima mientras dura la consulta.
      final search = find.byKey(const Key('draft_client_search'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pump();

      expect(find.byKey(const Key('draft_client_progress')), findsOneWidget);
      expect(
        find.text('Consultando los datos de J123456789…'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('lookup_progress_slow')), findsNothing);

      await tester.pump(const Duration(seconds: 7));
      expect(find.byKey(const Key('lookup_progress_slow')), findsOneWidget);

      pending.complete(const Success(_client));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('draft_client_progress')), findsNothing);
    });

    testWidgets('a RIF the directory does not know is used with a typed name', (
      tester,
    ) async {
      await _pump(tester);
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(message: 'El RIF no está inscrito.'),
        ),
      );

      await _enterRif(tester, 'J', '123456789');
      await _tap(tester, 'draft_client_search');

      expect(find.byKey(const Key('draft_client_manual')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_error')), findsNothing);
      AppButton use() => tester.widget<AppButton>(
        find.byKey(const Key('draft_client_manual_use')),
      );
      expect(use().onPressed, isNull);

      await _enter(tester, 'draft_client_manual_name', 'Comercial Andes');
      await _tap(tester, 'draft_client_manual_use');

      expect(find.byKey(const Key('draft_client_manual')), findsNothing);
      expect(find.text('Comercial Andes'), findsOneWidget);
      expect(find.text('J123456789'), findsWidgets);
      expect(find.byKey(const Key('draft_continue')), findsOneWidget);
      // Sin datos del registro: no lleva la etiqueta verde.
      expect(find.text('Datos del registro del SENIAT'), findsNothing);
    });

    testWidgets('another lookup failure shows the error banner', (
      tester,
    ) async {
      await _pump(tester);
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      await _enterRif(tester, 'J', '123456789');
      await _tap(tester, 'draft_client_search');

      expect(find.byKey(const Key('draft_client_error')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_manual')), findsNothing);
    });

    testWidgets('continue is not offered without a client', (tester) async {
      await _pump(tester);

      expect(find.byKey(const Key('draft_continue')), findsNothing);
      expect(find.text('Escanear su código'), findsNothing);
    });

    testWidgets('the own RIF is refused', (tester) async {
      await _pump(tester);

      await _enterRif(tester, 'J', '000000011');
      await _tap(tester, 'draft_client_search');

      expect(
        find.text('Es tu propio RIF. No puedes facturarte a ti mismo.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_continue')), findsNothing);
    });

    testWidgets('a cedula is searched as the RIF with its check digit', (
      tester,
    ) async {
      await _pump(tester);
      when(() => _repository.taxpayer('V138546221')).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      await _enterRif(tester, 'V', '13854622');
      await _tap(tester, 'draft_client_search');

      verify(() => _repository.taxpayer('V138546221')).called(1);
      expect(
        find.text('Revisa el RIF (la letra y los nueve dígitos) o la cédula.'),
        findsNothing,
      );
    });

    testWidgets('an empty RIF asks for it', (tester) async {
      await _pump(tester);

      await _tap(tester, 'draft_client_search');

      expect(
        find.text('Escribe el RIF o la cédula del cliente.'),
        findsOneWidget,
      );
      verifyNever(() => _repository.taxpayer(any(that: startsWith('V'))));
    });

    testWidgets('the RIF is a letter selector plus the 9 digits', (
      tester,
    ) async {
      await _pump(tester);
      when(() => _repository.taxpayer('V123456789')).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      expect(find.text('RIF o cédula del cliente'), findsOneWidget);
      expect(
        find.text('El RIF con sus 9 dígitos, o la cédula (V o E).'),
        findsOneWidget,
      );
      await _tap(tester, 'draft_client_rif_type');
      for (final name in [
        'Venezolano',
        'Extranjero',
        'Jurídico',
        'Pasaporte',
        'Gobierno',
        'Comunal',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      await tester.tap(find.text('Venezolano'));
      await tester.pumpAndSettle();
      // Solo digitos y a lo mas nueve: la letra va aparte.
      await _enter(tester, 'draft_client_rif', 'x12-3456789012');
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('draft_client_rif')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        '123456789',
      );
      await _tap(tester, 'draft_client_search');

      verify(() => _repository.taxpayer('V123456789')).called(1);
    });

    testWidgets('a found client shows its card and the issuer', (
      tester,
    ) async {
      await _pump(tester);

      await _findClient(tester);

      expect(find.text('EDITORIAL CARABOBO C.A'), findsOneWidget);
      expect(find.text('J403456789'), findsOneWidget);
      expect(find.text('Emisor'), findsOneWidget);
      expect(find.text('Caracas'), findsOneWidget);
      await _tap(tester, 'draft_client_change');
      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
    });

    testWidgets('the client card follows the prototype', (tester) async {
      await _pump(tester);

      await _findClient(tester);

      AppIconBadge badge() => tester.widget<AppIconBadge>(
        find.byKey(const Key('draft_client_icon')),
      );
      expect(badge().icon, LucideIcons.building2);
      expect(find.text('Cambiar'), findsOneWidget);
      // Del cliente, el nombre y el RIF en la tarjeta (07/12); el domicilio
      // del cliente juridico va en su propio campo (08/12).
      expect(
        find.descendant(
          of: find.byKey(const Key('draft_client_card')),
          matching: find.text('CALLE 5, VALENCIA'),
        ),
        findsNothing,
      );
      expect(find.text('Datos del registro del SENIAT'), findsOneWidget);
      expect(
        find.text('Recibirá la factura en la app y por correo.'),
        findsOneWidget,
      );
      // El nombre y el RIF van pegados, sin un hueco grande.
      final gap =
          tester.getTopLeft(find.text('J403456789')).dy -
          tester.getBottomLeft(find.text('EDITORIAL CARABOBO C.A')).dy;
      expect(gap, lessThan(6));
    });

    testWidgets('a legal entity client gets its address prefilled', (
      tester,
    ) async {
      await _pump(tester);

      await _findClient(tester);

      expect(find.byKey(const Key('draft_client_address')), findsOneWidget);
      expect(
        find.textContaining('Domicilio fiscal', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('draft_client_address')),
          matching: find.text('CALLE 5, VALENCIA'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a legal entity client without address cannot continue', (
      tester,
    ) async {
      await _pump(tester);
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Success(
          FiscalParty(taxId: 'J123456789', name: 'SIN DOMICILIO C.A.'),
        ),
      );
      await _enterRif(tester, 'J', '123456789');
      await _tap(tester, 'draft_client_search');

      await _tap(tester, 'draft_continue');

      expect(
        find.textContaining('Escribe el domicilio fiscal del cliente'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_place')), findsOneWidget);
      expect(find.byKey(const Key('contingency_item_price_0')), findsNothing);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('draft_client_address')),
          matching: find.byType(EditableText),
        ),
        'AV. BOLIVAR, MARACAY',
      );
      await tester.pump();
      expect(
        find.textContaining('Escribe el domicilio fiscal del cliente'),
        findsNothing,
      );
      await _tap(tester, 'draft_continue');
      expect(find.byKey(const Key('contingency_item_price_0')), findsOneWidget);
    });

    testWidgets('a person client is not asked for an address', (tester) async {
      await _pump(tester);
      when(() => _repository.taxpayer('V123456789')).thenAnswer(
        (_) async => const Success(
          FiscalParty(
            taxId: 'V123456789',
            name: 'MARIA PEREZ',
            address: 'CARACAS',
          ),
        ),
      );
      await _enter(tester, 'draft_client_rif', '123456789');
      await _tap(tester, 'draft_client_search');

      expect(find.byKey(const Key('draft_client_address')), findsNothing);
      await _tap(tester, 'draft_continue');
      expect(find.byKey(const Key('contingency_item_price_0')), findsOneWidget);
    });

    testWidgets('the edited address of a legal entity travels to the core', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );
      await _findClient(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('draft_client_address')),
          matching: find.byType(EditableText),
        ),
        '  CALLE 9, VALENCIA ',
      );
      await tester.pump();
      await _tap(tester, 'draft_continue');
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'draft_continue');
      await _tap(tester, 'draft_confirm');

      await _tap(tester, 'draft_save');

      final request = _sentRequest();
      expect(request.receiver.address, 'CALLE 9, VALENCIA');
      expect(
        (request.toJson()['receptor'] as Map)['domicilio'],
        'CALLE 9, VALENCIA',
      );
    });

    testWidgets('a person client gets the user icon', (tester) async {
      await _pump(tester);
      when(() => _repository.taxpayer('V123456789')).thenAnswer(
        (_) async => const Success(
          FiscalParty(taxId: 'V-12345678-9', name: 'MARIA PEREZ'),
        ),
      );

      await _enter(tester, 'draft_client_rif', '123456789');
      await _tap(tester, 'draft_client_search');

      expect(
        tester
            .widget<AppIconBadge>(find.byKey(const Key('draft_client_icon')))
            .icon,
        LucideIcons.user,
      );
    });

    testWidgets('issuer and place appear only once a client is chosen', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Emisor'), findsNothing);
      expect(find.text('Emites tú'), findsNothing);
      expect(find.byKey(const Key('draft_place')), findsNothing);

      await _findClient(tester);

      // Una sola fila: el nombre con el RIF debajo, sin domicilio.
      expect(find.text('Emisor'), findsOneWidget);
      expect(find.text('J000000011'), findsOneWidget);
      expect(find.text('AV. URDANETA, CARACAS'), findsNothing);
      expect(find.text('Lugar de emisión'), findsOneWidget);
      expect(find.text('Ciudad donde se emite.'), findsOneWidget);
    });

    testWidgets('a natural person issues as «Emites tú»', (tester) async {
      await _pump(
        tester,
        account: const InvoicingAccount(taxId: 'V123456789', name: 'MARIA'),
        issuer: const FiscalParty(
          taxId: 'V-12345678-9',
          name: 'MARIA PEREZ',
          address: 'CALLE 1, CARACAS',
        ),
      );

      await _findClient(tester);

      expect(find.text('Emites tú'), findsOneWidget);
      expect(find.text('Emisor'), findsNothing);
    });

    testWidgets('an issuer without address blocks continuing', (
      tester,
    ) async {
      await _pump(
        tester,
        issuer: const FiscalParty(
          taxId: 'J-00000001-1',
          name: 'COMERCIALIZADORA HORIZONTE, C.A.',
        ),
      );

      await _findClient(tester);

      expect(find.byKey(const Key('draft_issuer_address')), findsOneWidget);
      expect(_button(tester, 'draft_continue').onPressed, isNull);
    });

    testWidgets('a proforma shows the info banner', (tester) async {
      await _pump(tester, proforma: true);

      expect(find.text('Una proforma no es una factura'), findsOneWidget);
      expect(find.text('Nueva proforma'), findsWidgets);
    });

    testWidgets('without an active certificate it asks for it', (
      tester,
    ) async {
      await _pump(tester, certificate: CertificateStatus.none);

      expect(find.text('Primero solicita tu certificado'), findsOneWidget);
      expect(
        find.text(
          'Es el de la empresa y sirve para firmar sus facturas, notas y '
          'comprobantes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Solicitar el certificado'), findsOneWidget);
      await _tap(tester, 'draft_certificate');
      expect(_certificate, isTrue);
      expect(find.byKey(const Key('draft_client_rif')), findsNothing);
    });

    testWidgets('a natural person is told the certificate is signed once', (
      tester,
    ) async {
      await _pump(
        tester,
        certificate: CertificateStatus.none,
        account: const InvoicingAccount(taxId: 'V123456789', name: 'MARIA'),
      );

      expect(
        find.text(
          'Con él firmas facturas, notas y comprobantes. Se pide una sola '
          'vez.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a certificate in review says so and offers its status', (
      tester,
    ) async {
      await _pump(tester, certificate: CertificateStatus.inProcess);

      expect(find.text('Tu certificado está en revisión'), findsOneWidget);
      expect(
        find.text('Cuando lo aprueben podrás firmar facturas.'),
        findsOneWidget,
      );
      // El core no deja crear proformas sin el certificado activo.
      expect(find.textContaining('Mientras tanto'), findsNothing);
      expect(find.text('Ver el estado'), findsOneWidget);
      await _tap(tester, 'draft_certificate');
      expect(_certificate, isTrue);
    });

    testWidgets('a proforma in review drops the «mientras tanto» line', (
      tester,
    ) async {
      await _pump(
        tester,
        proforma: true,
        certificate: CertificateStatus.inProcess,
      );

      expect(find.text('Tu certificado está en revisión'), findsOneWidget);
      expect(
        find.text('Cuando lo aprueben podrás hacer proformas y facturas.'),
        findsOneWidget,
      );
      expect(find.textContaining('Mientras tanto'), findsNothing);
      expect(find.byKey(const Key('draft_client_rif')), findsNothing);
    });
  });

  group('paso 1, escaneo del cliente', () {
    testWidgets('the RIF search is the default view, the scan link below', (
      tester,
    ) async {
      await _pump(tester, onScanClient: () async => null);

      // Sin la pantalla intermedia del escaner (pedido del 28/11).
      expect(find.text('Apunta la cámara al código'), findsNothing);
      expect(
        find.text(
          'Escribe la Cédula o el RIF de tu cliente, o escanea su código.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_search')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_scan')), findsOneWidget);
      expect(find.text('Prefiero escanear su código'), findsOneWidget);
    });

    testWidgets('without onScanClient only the manual search shows', (
      tester,
    ) async {
      await _pump(tester);

      expect(
        find.text('Escribe la Cédula o el RIF de tu cliente.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_client_scan')), findsNothing);
      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
    });

    testWidgets('a scanned code fills the client like a typed RIF', (
      tester,
    ) async {
      var scans = 0;
      await _pump(
        tester,
        onScanClient: () async {
          scans++;
          return 'J403456789';
        },
      );

      await _tap(tester, 'draft_client_scan');

      expect(scans, 1);
      verify(() => _repository.taxpayer('J403456789')).called(1);
      expect(find.byKey(const Key('draft_client_card')), findsOneWidget);
      expect(find.text('EDITORIAL CARABOBO C.A'), findsOneWidget);
      expect(find.byKey(const Key('draft_continue')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_scan')), findsNothing);
    });

    testWidgets('a reader closed without a code stays on the RIF search', (
      tester,
    ) async {
      await _pump(tester, onScanClient: () async => null);

      await _tap(tester, 'draft_client_scan');

      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_scan')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_card')), findsNothing);
    });

    testWidgets('a scanned RIF the directory does not know asks for a name', (
      tester,
    ) async {
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(message: 'El RIF no está inscrito.'),
        ),
      );
      await _pump(tester, onScanClient: () async => 'J123456789');

      await _tap(tester, 'draft_client_scan');

      expect(find.byKey(const Key('draft_client_manual')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_manual_name')), findsOneWidget);
    });

    testWidgets('Prefiero escanear opens the reader with a single tap', (
      tester,
    ) async {
      var scans = 0;
      await _pump(
        tester,
        onScanClient: () async {
          scans++;
          return null;
        },
      );

      await _tap(tester, 'draft_client_scan');

      expect(scans, 1);
    });

    testWidgets('a proforma also scans the client', (tester) async {
      await _pump(
        tester,
        proforma: true,
        onScanClient: () async => 'J403456789',
      );

      await _tap(tester, 'draft_client_scan');

      expect(find.byKey(const Key('draft_client_card')), findsOneWidget);
    });
  });

  group('paso 1, factura general o personalizada', () {
    testWidgets('personalized is the default and asks for the client', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Tipo de factura'), findsOneWidget);
      expect(find.byKey(const Key('draft_kind_general')), findsOneWidget);
      expect(find.byKey(const Key('draft_kind_personalized')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
      expect(find.byKey(const Key('draft_general_info')), findsNothing);
    });

    testWidgets('a general invoice goes to «Cliente» without asking', (
      tester,
    ) async {
      await _pump(tester);

      await _tap(tester, 'draft_kind_general');

      expect(
        find.text('Factura general: no necesitas los datos del cliente.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_general_info')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_rif')), findsNothing);
      expect(find.byKey(const Key('draft_continue')), findsOneWidget);
    });

    testWidgets('a general invoice is signed with RIF -1', (tester) async {
      await _pump(tester);
      _stubSigning();
      await _tap(tester, 'draft_kind_general');
      await _tap(tester, 'draft_continue');
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'draft_charge');

      await _signWithKey(tester);

      expect(find.text('Factura emitida'), findsOneWidget);
      final request = _sentRequest();
      expect(request.receiver.taxId, generalClientTaxId);
      expect(request.receiver.name, 'Cliente');
      final json = request.toJson();
      expect(json['clienteGeneral'], isTrue);
      expect(json.containsKey('receptor'), isFalse);
    });

    testWidgets('going back to personalized asks for the client again', (
      tester,
    ) async {
      await _pump(tester);
      await _tap(tester, 'draft_kind_general');

      await _tap(tester, 'draft_kind_personalized');

      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
      expect(find.byKey(const Key('draft_continue')), findsNothing);
    });
  });

  group('paso 2, ítems', () {
    testWidgets('an empty price stays on the step', (tester) async {
      await _pump(tester);
      await _toStep2(tester);

      await _tap(tester, 'draft_charge');

      expect(find.text('Indica el precio.'), findsOneWidget);
      expect(find.text('Cobrar y firmar'), findsNothing);
    });

    testWidgets('«Cobrar» carries the total with IVA', (tester) async {
      await _pump(tester);
      await _toStep2(tester);

      await _enter(tester, 'contingency_item_price_0', '10000');

      expect(
        find.text('Escribe los precios sin IVA. El IVA se suma al final.'),
        findsOneWidget,
      );
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 116,00');
      expect(find.text('Paso 2 de 2'), findsWidgets);
    });

    testWidgets('the quantity has minus and plus buttons', (tester) async {
      await _pump(tester);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_price_0', '10000');
      IconButton decrease() => tester.widget<IconButton>(
        find.byKey(const Key('contingency_item_decrease_0')),
      );
      expect(decrease().onPressed, isNull);

      await _tap(tester, 'contingency_item_increase_0');
      await _tap(tester, 'contingency_item_increase_0');

      expect(find.text('3'), findsWidgets);
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 348,00');
      await _tap(tester, 'contingency_item_decrease_0');
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 232,00');
      expect(find.byTooltip('Agregar uno'), findsOneWidget);
      expect(find.byTooltip('Quitar uno'), findsOneWidget);
    });

    testWidgets('the quantity sits level with the price', (tester) async {
      // La fuente de prueba es mas ancha que la real: a 400px parte en dos
      // la etiqueta del precio, cosa que en el telefono no pasa.
      await _pump(tester, size: const Size(600, 6000));
      await _toStep2(tester);

      expect(find.text('¿Cuántos?'), findsOneWidget);
      expect(find.text('Precio de cada uno'), findsOneWidget);
      expect(find.text('Sin IVA: se suma al cobrar.'), findsOneWidget);
      // Las dos cajas en la misma fila y a la misma altura; - y + adentro.
      Rect box(String key) => tester.getRect(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(TextField),
        ),
      );
      final quantity = box('contingency_item_quantity_0');
      final price = box('contingency_item_price_0');
      expect(quantity.top, price.top);
      expect(quantity.height, price.height);
      expect(quantity.right, lessThan(price.left));
      expect(
        find.descendant(
          of: find.byKey(const Key('contingency_item_quantity_0')),
          matching: find.byKey(const Key('contingency_item_increase_0')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('another product and my catalog sit side by side', (
      tester,
    ) async {
      await _pump(tester);
      await _toStep2(tester);

      expect(find.text('Otro producto'), findsOneWidget);
      // La pantalla de prueba no trae catalogo: solo el boton de agregar.
      await _tap(tester, 'contingency_item_add');
      expect(
        find.byKey(const Key('contingency_item_description_1')),
        findsOneWidget,
      );
    });

    testWidgets('IVA is a segmented 31, 16, 8 and Exento, not a list', (
      tester,
    ) async {
      await _pump(tester);
      await _toStep2(tester);

      final labels = [
        for (final code in ['A', 'G', 'R', 'E'])
          tester
              .getTopLeft(
                find.byKey(Key('contingency_item_0_vat_$code')),
              )
              .dx,
      ];
      expect(labels, orderedEquals([...labels]..sort()));
      expect(find.text('16 % + 15 %'), findsOneWidget);
      expect(find.text('Exento'), findsOneWidget);
      expect(find.text('Alícuota del IVA'), findsNothing);

      await _tap(tester, 'contingency_item_0_vat_A');
      await _enter(tester, 'contingency_item_price_0', '10000');
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 131,00');
    });
  });

  group('cobrar y firmar (la hoja)', () {
    testWidgets('a double tap on «Cobrar» opens one sheet only (QA 10/12)', (
      tester,
    ) async {
      // En el telefono saber si la cuenta firma con el telefono tarda (va al
      // core): un segundo toque en ese hueco abria otra hoja, y cada hoja
      // pedia la huella.
      final modeKnown = Completer<void>();
      await _pump(tester, deviceModeKnown: modeKnown.future);
      await _toItems(tester);
      await tester.ensureVisible(find.byKey(const Key('draft_charge')));

      await tester.tap(find.byKey(const Key('draft_charge')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('draft_charge')));
      await tester.pump(const Duration(milliseconds: 400));
      modeKnown.complete();
      await tester.pumpAndSettle();

      expect(
        find.text('Cobrar y firmar', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('it holds the payment, the summary and the signature', (
      tester,
    ) async {
      await _pump(tester);
      await _toCharge(tester);

      expect(find.text('Cobrar y firmar'), findsOneWidget);
      expect(find.text('Forma de pago'), findsOneWidget);
      expect(find.text('Condición de pago'), findsOneWidget);
      expect(find.byKey(const Key('charge_form_bolivares')), findsOneWidget);
      expect(find.byKey(const Key('charge_form_foreign')), findsOneWidget);
      expect(find.byKey(const Key('charge_form_mixed')), findsOneWidget);
      expect(find.byKey(const Key('charge_condition_cash')), findsOneWidget);
      expect(find.byKey(const Key('draft_method')), findsNothing);
      expect(find.byKey(const Key('draft_bank')), findsNothing);
      // El paso de items tambien tiene su resumen: se mira el de la hoja.
      Finder inSheet(Finder finder) =>
          find.descendant(of: find.byType(ChargeSheet), matching: finder);
      expect(inSheet(find.text('Resumen')), findsOneWidget);
      expect(inSheet(find.text('1 × Consultoría')), findsOneWidget);
      expect(inSheet(find.text('IVA 16 %')), findsOneWidget);
      expect(inSheet(find.byKey(const Key('summary_total'))), findsOneWidget);
      expect(
        find.text(
          'Firmada ya no se puede cambiar. Los errores se corrigen con una '
          'nota de crédito o de débito.',
        ),
        findsOneWidget,
      );
      final start = tester.widget<AppButton>(
        find.byKey(const Key('sign_sheet_start')),
      );
      expect(start.label, 'Firmar la factura');
      expect(start.onPressed, isNotNull);
    });

    testWidgets('credit shows the days', (tester) async {
      await _pump(tester);
      await _toCharge(tester);
      expect(find.byKey(const Key('charge_days')), findsNothing);

      await _tap(tester, 'charge_condition_credit');

      expect(find.byKey(const Key('charge_days')), findsOneWidget);
      expect(find.text('Plazo del crédito'), findsOneWidget);
      expect(find.text('30 días'), findsOneWidget);
    });

    testWidgets('foreign currency shows the IGTF', (tester) async {
      await _pump(tester);
      await _toCharge(tester);
      expect(find.byKey(const Key('charge_igtf')), findsNothing);

      await _tap(tester, 'charge_form_foreign');

      expect(find.byKey(const Key('charge_igtf')), findsOneWidget);
      expect(find.text('Bs. 59,74'), findsWidgets);
      expect(find.text('Total con IGTF'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('charge_igtf')),
          matching: find.text('Se suma el IGTF del 3 %'),
        ),
        findsOneWidget,
      );
      // 11/12: el IGTF no depende del tipo de emisor; nada de «no percibes».
      expect(
        find.descendant(
          of: find.byKey(const Key('charge_igtf')),
          matching: find.textContaining(
            'Todo pago en divisas, total o parcial, lleva el IGTF del 3 %.',
          ),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('percib'), findsNothing);
    });

    testWidgets('without a BCV rate only bolivares can be signed', (
      tester,
    ) async {
      await _pump(tester, noRate: true);
      await _toCharge(tester);

      await _tap(tester, 'charge_form_foreign');

      expect(find.byKey(const Key('charge_igtf')), findsNothing);
      expect(find.byKey(const Key('charge_no_rate')), findsOneWidget);
      expect(_button(tester, 'sign_sheet_start').onPressed, isNull);
      await _tap(tester, 'charge_form_bolivares');
      expect(_button(tester, 'sign_sheet_start').onPressed, isNotNull);
    });

    testWidgets('mixed charges the IGTF only on the foreign part', (
      tester,
    ) async {
      await _pump(tester);
      _stubSigning();
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await _enter(tester, 'contingency_item_price_0', '1000000');
      await _tap(tester, 'draft_charge');

      await _tap(tester, 'charge_form_mixed');
      // Sin el monto en divisas no se firma.
      expect(_button(tester, 'sign_sheet_start').onPressed, isNull);
      await _enter(tester, 'charge_foreign_paid', '10');

      // US$ 10 a 650 son Bs. 6.500,00: el IGTF es 195,00, no el 3 % del
      // total de Bs. 11.600,00.
      expect(find.byKey(const Key('charge_mixed_igtf')), findsOneWidget);
      expect(find.text('IGTF 3 % (parte en divisas)'), findsOneWidget);
      expect(find.text('Bs. 195,00'), findsWidgets);
      expect(find.text('Bs. 11.795,00'), findsWidgets);
      await _signWithKey(tester);

      expect(find.text('Factura emitida'), findsOneWidget);
      final request = _sentRequest();
      expect(request.form, PaymentForm.mixed);
      expect(request.foreignPaidCents, 1000);
      expect(request.toJson()['montoDivisas'], 10);
    });

    testWidgets('a mixed amount that covers the total asks for Divisas', (
      tester,
    ) async {
      await _pump(tester);
      await _toCharge(tester);
      await _tap(tester, 'charge_form_mixed');

      await _enter(tester, 'charge_foreign_paid', '100');

      expect(
        find.text('Eso cubre todo el total: elige Divisas.'),
        findsOneWidget,
      );
      expect(_button(tester, 'sign_sheet_start').onPressed, isNull);
    });

    testWidgets('a signed invoice shows the result and opens it', (
      tester,
    ) async {
      await _pump(tester);
      _stubSigning();
      await _toCharge(tester);

      await _signWithKey(tester);

      expect(find.text('Factura emitida'), findsOneWidget);
      final request = _sentRequest();
      expect(request.receiver.taxId, 'J-40345678-9');
      // Sin medio de pago ni banco: la factura no los lleva.
      expect(request.toJson().containsKey('medioPago'), isFalse);
      expect(request.toJson().containsKey('banco'), isFalse);
      expect(request.form, PaymentForm.bolivares);
      await _tap(tester, 'draft_view');
      expect(_opened, 'inv-9');
      await _tap(tester, 'draft_home');
      expect(_home, isTrue);
      await _tap(tester, 'draft_another');
      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
    });

    for (final (state, text) in [
      (
        DocumentTrackingState.sent,
        'Enviada al correo del receptor j***@dominio.com',
      ),
      (
        DocumentTrackingState.noEmail,
        'El receptor no tiene correo registrado: verá la factura en sus '
            'recibidas',
      ),
      (
        DocumentTrackingState.failed,
        'No se pudo avisar por correo; el receptor verá la factura en sus '
            'recibidas',
      ),
    ]) {
      testWidgets('the result tells the receiver notice: ${state.code}', (
        tester,
      ) async {
        await _pump(tester);
        _stubSigning();
        when(() => _repository.tracking('inv-9')).thenAnswer(
          (_) async => Success(
            DocumentTracking(
              documentId: 'inv-9',
              events: [
                DocumentTrackingEvent(
                  type: DocumentTrackingType.receiverNotice,
                  state: state,
                  destination: state == DocumentTrackingState.noEmail
                      ? null
                      : 'j***@dominio.com',
                ),
              ],
            ),
          ),
        );
        await _toCharge(tester);

        await _signWithKey(tester);

        expect(find.byKey(const Key('receiver_notice')), findsOneWidget);
        expect(find.text(text), findsOneWidget);
        await _tap(tester, 'draft_view');
        expect(_opened, 'inv-9');
      });
    }

    testWidgets('without tracking the result says nothing of the e-mail', (
      tester,
    ) async {
      await _pump(tester);
      _stubSigning();
      when(() => _repository.tracking('inv-9')).thenAnswer(
        (_) async => const Error(NotFoundFailure(code: 'NO_ENCONTRADO')),
      );
      await _toCharge(tester);

      await _signWithKey(tester);

      expect(find.text('Factura emitida'), findsOneWidget);
      expect(find.byKey(const Key('receiver_notice')), findsNothing);
      expect(find.textContaining('por correo'), findsNothing);
    });

    testWidgets('with a device certificate signs without a key field', (
      tester,
    ) async {
      final keys = FakeSigningKeyService();
      await _pump(tester, hasDevice: true, keys: keys);
      _stubSigning(fingerprint: 'HUELLA-1');
      await _toCharge(tester);
      expect(
        find.text('Confirmarás con tu rostro o tu huella.'),
        findsOneWidget,
      );

      await _tap(tester, 'sign_sheet_start');

      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
      expect(find.text('Factura emitida'), findsOneWidget);
      expect(keys.signed, hasLength(1));
      final authorization = verify(
        () => _repository.convertProforma(
          'prof-1',
          authorization: captureAny(named: 'authorization'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).captured.single;
      expect(authorization, isA<DeviceAuthorization>());
    });
  });

  group('moneda de referencia (11/12)', () {
    final usd = ExchangeRate(
      rate: 650,
      valueDate: DateTime(2026, 11, 20),
      name: 'Dólar estadounidense',
    );
    final eur = ExchangeRate(
      currency: 'EUR',
      name: 'Euro',
      rate: 700,
      valueDate: DateTime(2026, 11, 20),
    );

    Future<void> chooseEuro(WidgetTester tester) async {
      await _tap(tester, 'reference_currency');
      await tester.tap(find.text('EUR · Euro').last);
      await tester.pumpAndSettle();
    }

    Finder itemsSummary(Finder finder) => find.descendant(
      of: find.byKey(const Key('draft_items_summary')),
      matching: finder,
    );

    testWidgets('the items step shows the summary with the dollar equivalent', (
      tester,
    ) async {
      await _pump(tester, referenceRates: [usd, eur]);
      await _toItems(tester);
      await tester.pumpAndSettle();

      // 50,00 + IVA 8,00 = 58,00 / 650 = 0,09; sin ir a «Cobrar».
      expect(
        itemsSummary(find.text(r'Equivalente en USD: US$ 0,09')),
        findsOneWidget,
      );
      expect(
        itemsSummary(
          find.text('Tasa BCV USD: Bs. 650,0000 · fecha valor 20/11/2026'),
        ),
        findsOneWidget,
      );
      expect(
        itemsSummary(find.byKey(const Key('draft_reference_currency'))),
        findsOneWidget,
      );
      expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
    });

    testWidgets('with only the dollar the selector shows disabled', (
      tester,
    ) async {
      await _pump(tester, referenceRates: [usd]);
      await _toItems(tester);
      await tester.pumpAndSettle();

      expect(
        itemsSummary(find.byKey(const Key('draft_reference_currency'))),
        findsOneWidget,
      );
      expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
      await _tap(tester, 'reference_currency');
      // No abre la hoja de opciones: no hay nada que elegir.
      expect(find.text('Moneda de referencia'), findsOneWidget);
    });

    testWidgets('without any rate there is no selector', (tester) async {
      await _pump(tester, noRate: true);
      await _toItems(tester);

      expect(find.byKey(const Key('draft_items_summary')), findsOneWidget);
      expect(find.byKey(const Key('draft_reference_currency')), findsNothing);
      expect(find.byKey(const Key('summary_reference')), findsNothing);
    });

    testWidgets('the invoice shows and signs with the chosen currency', (
      tester,
    ) async {
      await _pump(tester, referenceRates: [usd, eur]);
      _stubSigning();
      await _toItems(tester);
      await tester.pumpAndSettle();

      expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
      await chooseEuro(tester);
      // Se recalcula al momento, en el resumen del paso de items, con una
      // sola mencion de la tasa: 58,00 / 700 = 0,08.
      expect(
        itemsSummary(find.text('Equivalente en EUR: € 0,08')),
        findsOneWidget,
      );
      expect(
        find.text('Tasa BCV EUR: Bs. 700,0000 · fecha valor 20/11/2026'),
        findsOneWidget,
      );
      expect(find.textContaining('Tasa BCV USD'), findsNothing);
      await _tap(tester, 'draft_charge');

      expect(
        find.descendant(
          of: find.byType(ChargeSheet),
          matching: find.text('Equivalente en EUR: € 0,08'),
        ),
        findsOneWidget,
      );
      await _signWithKey(tester);

      final request = _sentRequest();
      expect(request.reference, eur);
      expect(request.bcvRate, 650);
      expect(request.toJson()['monedaReferencia'], 'EUR');
    });

    testWidgets('la proforma cita el despacho elegido (orden o guia)', (
      tester,
    ) async {
      await _pump(tester, proforma: true, pendingGuides: [sampleDispatch()]);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );
      await _toReview(tester);
      await chooseCatalogOption(
        tester,
        'draft_dispatch_guide',
        'Guía de despacho Nº 000001 · MANUFACTURAS ARAGUA C.A.',
      );
      await _tap(tester, 'draft_confirm');
      await _tap(tester, 'draft_save');

      final sent = _sentRequest();
      final json = sent.toJson();
      expect(json['guiaReferida'], sampleDispatch().id);
      expect(json['despachoReferido'], sampleDispatch().id);
      expect(sent.dispatchGuide?.dispatchType, DispatchType.dispatchGuide);
    });

    testWidgets('la factura no ofrece guia de despacho', (tester) async {
      await _pump(tester, pendingGuides: [sampleDispatch()]);
      await _toItems(tester);

      expect(find.byKey(const Key('draft_dispatch_guide')), findsNothing);
    });

    testWidgets('«Facturar esta guía» copia las lineas 1:1 con sus precios, '
        'la cita y la registra al emitirla', (tester) async {
      final guide = sampleDispatch(
        lines: [
          {
            'linea': 1,
            'cantidad': 10,
            'unidad': 'UND',
            'descripcion': 'Silla plástica | blanca',
            'precioUnitario': 25.50,
            'subtotal': 255.00,
          },
          {
            'linea': 2,
            'cantidad': 3,
            'unidad': 'CAJA',
            'descripcion': 'Tornillos',
          },
        ],
      );
      final dispatches = MockDispatchRepository();
      when(
        () => dispatches.registerInvoice(guide.id, invoiceId: 'inv-9'),
      ).thenAnswer((_) async => Success(sampleDispatch(status: 'FACTURADA')));
      when(
        () => dispatches.dispatches(
          type: any(named: 'type'),
          status: any(named: 'status'),
          billing: any(named: 'billing'),
        ),
      ).thenAnswer((_) async => const Success([]));
      when(() => _repository.taxpayer('J412345678')).thenAnswer(
        (_) async => const Success(
          FiscalParty(
            taxId: 'J-41234567-8',
            name: 'MANUFACTURAS ARAGUA C.A.',
            address: 'ZONA INDUSTRIAL, MARACAY',
          ),
        ),
      );
      _stubSigning();
      await _pump(tester, fromGuide: guide, dispatches: dispatches);

      // El destinatario se busco solo y es el cliente.
      expect(find.byKey(const Key('draft_from_guide')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_card')), findsOneWidget);
      expect(find.text('J412345678'), findsOneWidget);
      await _tap(tester, 'draft_continue');

      // Un item por linea, fijo: descripcion y cantidad no se editan, no se
      // agregan ni se quitan items; el precio del documento se precarga.
      expect(find.byKey(const Key('draft_from_guide')), findsOneWidget);
      expect(find.text('Silla plástica | blanca'), findsOneWidget);
      expect(find.text('Tornillos'), findsOneWidget);
      expect(find.byKey(const Key('contingency_item_add')), findsNothing);
      expect(find.byKey(const Key('contingency_item_remove_0')), findsNothing);
      expect(find.byKey(const Key('catalog_browse')), findsNothing);
      final description = tester.widget<AppTextField>(
        find.byKey(const Key('contingency_item_description_0')),
      );
      expect(description.enabled, isFalse);
      expect(find.text('25,50'), findsOneWidget);
      await _enter(tester, 'contingency_item_price_1', '50000');
      await tester.pumpAndSettle();
      await _tap(tester, 'draft_charge');
      await _signWithKey(tester);

      final request = _sentRequest();
      expect(request.toJson()['guiaReferida'], guide.id);
      expect(request.toJson()['despachoReferido'], guide.id);
      expect(request.items.map((i) => i.quantity), [10, 3]);
      expect(request.items.map((i) => i.priceCents), [2550, 50000]);
      verify(
        () => dispatches.registerInvoice(guide.id, invoiceId: 'inv-9'),
      ).called(1);
    });

    testWidgets(
      'una cantidad con decimales del despacho se copia y se puede emitir (18/12)',
      (
        tester,
      ) async {
        final dispatches = MockDispatchRepository();
        when(() => _repository.taxpayer('J412345678')).thenAnswer(
          (_) async => const Success(
            FiscalParty(
              taxId: 'J-41234567-8',
              name: 'MANUFACTURAS ARAGUA C.A.',
              address: 'ZONA INDUSTRIAL, MARACAY',
            ),
          ),
        );
        await _pump(
          tester,
          fromGuide: sampleDispatch(),
          dispatches: dispatches,
        );
        await _tap(tester, 'draft_continue');

        expect(find.byKey(const Key('draft_from_guide_blocked')), findsNothing);
        final quantity = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const Key('contingency_item_quantity_1')),
            matching: find.byType(TextField),
          ),
        );
        expect(quantity.controller!.text, '2,5');
        final charge = tester.widget<AppButton>(
          find.byKey(const Key('draft_charge')),
        );
        expect(charge.onPressed, isNotNull);
      },
    );

    testWidgets('«Facturar esta orden» avisa que cita la orden', (
      tester,
    ) async {
      final order = sampleDispatch(
        type: 'ORDEN_ENTREGA',
        lines: [
          {'linea': 1, 'cantidad': 2, 'unidad': 'UND', 'descripcion': 'Mesa'},
        ],
      );
      when(() => _repository.taxpayer('J412345678')).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );
      await _pump(
        tester,
        fromGuide: order,
        dispatches: MockDispatchRepository(),
      );

      expect(
        find.textContaining('cita la Orden de entrega Nº 000001'),
        findsOneWidget,
      );
    });

    testWidgets('el destinatario que es el propio emisor no se carga', (
      tester,
    ) async {
      final guide = DispatchDto.dispatch(
        dispatchJson()
          ..['destinatario'] = {'rif': 'J000000011', 'nombre': 'YO'},
      );
      await _pump(
        tester,
        fromGuide: guide,
        dispatches: MockDispatchRepository(),
      );

      expect(find.byKey(const Key('draft_from_guide')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_card')), findsNothing);
      expect(find.byKey(const Key('draft_client_search')), findsOneWidget);
    });

    testWidgets('the proforma review has the selector and the equivalent', (
      tester,
    ) async {
      await _pump(tester, proforma: true, referenceRates: [usd, eur]);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );
      await _toReview(tester);
      await chooseEuro(tester);

      expect(find.text('Equivalente en EUR: € 0,08'), findsOneWidget);
      expect(
        find.text('Tasa BCV EUR: Bs. 700,0000 · fecha valor 20/11/2026'),
        findsOneWidget,
      );
      await _tap(tester, 'draft_confirm');
      await _tap(tester, 'draft_save');

      expect(_sentRequest().reference?.currency, 'EUR');
    });

    testWidgets('a currency left without rate falls back to USD with notice', (
      tester,
    ) async {
      await _pump(tester, proforma: true, referenceRates: [usd, eur]);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(
            message: 'Sin tasa de EUR.',
            code: 'TASA_REFERENCIA_NO_DISPONIBLE',
          ),
        ),
      );
      await _toReview(tester);
      await chooseEuro(tester);
      await _tap(tester, 'draft_confirm');
      // Al releer, el euro ya no esta.
      when(
        () => _repository.exchangeRates(),
      ).thenAnswer((_) async => Success([usd]));

      await _tap(tester, 'draft_save');

      expect(find.byKey(const Key('draft_error')), findsOneWidget);
      expect(
        find.text(
          'El euro (EUR) ya no tiene tasa BCV vigente: el equivalente vuelve '
          'a mostrarse en dólares (USD).',
        ),
        findsOneWidget,
      );
      expect(find.text(r'Equivalente en USD: US$ 0,09'), findsOneWidget);
      expect(find.text('Equivalente en EUR: € 0,08'), findsNothing);
    });
  });

  group('proforma y cambio de modo', () {
    testWidgets('the invoice offers a proforma with the same data', (
      tester,
    ) async {
      await _pump(tester);
      await _toItems(tester);

      expect(find.text('¿Aún no es momento de facturar?'), findsOneWidget);
      expect(
        find.text(
          'Haz una proforma con estos datos. No tiene valor fiscal y luego '
          'la conviertes en factura.',
        ),
        findsOneWidget,
      );
      expect(find.text('Hacer una proforma'), findsOneWidget);
    });

    testWidgets('switching to a proforma keeps the data and the step', (
      tester,
    ) async {
      await _pump(tester);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );
      await _toItems(tester);

      await _tap(tester, 'draft_switch_mode');

      expect(find.byKey(const Key('draft_charge')), findsNothing);
      expect(find.text('Paso 2 de 3'), findsWidgets);
      await _tap(tester, 'draft_continue');
      expect(find.byKey(const Key('draft_save')), findsOneWidget);
      expect(find.text('Sin valor fiscal'), findsOneWidget);
      expect(find.text('¿Ya se concretó la venta?'), findsOneWidget);
      expect(
        find.text('Emite la factura con estos mismos datos.'),
        findsOneWidget,
      );
      expect(find.text('Emitir como factura'), findsOneWidget);
      // La vista previa es el PDF del borrador, ahora como proforma.
      final draft = _previewDocument(tester);
      expect(draft.type, FiscalDocumentType.proforma);
      expect(draft.number, isEmpty);
      expect(draft.receiver.name, 'EDITORIAL CARABOBO C.A.');
      expect(draft.lines.single.description, 'Consultoría');
      await _tap(tester, 'draft_confirm');
      await _tap(tester, 'draft_save');
      final request = _sentRequest();
      expect(request.receiver.taxId, 'J-40345678-9');
      expect(request.items.single.description, 'Consultoría');
      expect(find.text('Proforma guardada'), findsOneWidget);
    });

    testWidgets('a proforma switches back to an invoice at its items', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      await _toReview(tester);
      expect(find.byKey(const Key('draft_save')), findsOneWidget);

      await _tap(tester, 'draft_switch_mode');

      expect(find.byKey(const Key('draft_save')), findsNothing);
      expect(find.byKey(const Key('draft_charge')), findsOneWidget);
      expect(find.text('Paso 2 de 2'), findsWidgets);
      expect(find.text('¿Aún no es momento de facturar?'), findsOneWidget);
    });

    testWidgets('the proforma review has the payment and its totals', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      await _toReview(tester);

      expect(find.byKey(const Key('draft_form_bolivares')), findsOneWidget);
      expect(find.byKey(const Key('draft_form_mixed')), findsOneWidget);
      expect(find.text('IGTF 3 %'), findsNothing);
      expect(find.byKey(const Key('draft_total_to_pay')), findsOneWidget);
      // La tasa sale una sola vez: en el resumen, con la moneda de
      // referencia (el dolar), y no aparte.
      expect(
        find.text('Tasa BCV USD: Bs. 650,0000 · fecha valor 20/11/2026'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_rate')), findsNothing);
      expect(find.byKey(const Key('draft_validity')), findsOneWidget);
      expect(find.text('Validez de la proforma'), findsOneWidget);
      expect(find.text('15 días'), findsOneWidget);
    });

    testWidgets('a proforma without a BCV rate is saved only in bolivares', (
      tester,
    ) async {
      await _pump(tester, proforma: true, noRate: true);
      await _toReview(tester);
      expect(
        find.text(
          'Hoy no hay tasa BCV publicada: por ahora solo puedes facturar '
          'en bolívares.',
        ),
        findsOneWidget,
      );
      await _tap(tester, 'draft_confirm');

      await _tap(tester, 'draft_form_foreign');

      expect(find.byKey(const Key('draft_no_rate')), findsOneWidget);
      expect(_button(tester, 'draft_save').onPressed, isNull);
    });

    testWidgets('a mixed proforma sends the foreign part', (tester) async {
      await _pump(tester, proforma: true);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async =>
            Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
      );
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await _enter(tester, 'contingency_item_price_0', '1000000');
      await _tap(tester, 'draft_continue');
      await _tap(tester, 'draft_form_mixed');
      await _enter(tester, 'draft_foreign_paid', '10');
      await _tap(tester, 'draft_confirm');

      await _tap(tester, 'draft_save');

      final request = _sentRequest();
      expect(request.form, PaymentForm.mixed);
      expect(request.foreignPaidCents, 1000);
    });

    testWidgets('a proforma is saved and shows its result', (tester) async {
      await _pump(tester, proforma: true);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => Success(
          fullDoc(
            id: 'prof-1',
            type: FiscalDocumentType.proforma,
            expiresAt: DateTime.utc(2026, 12, 3, 12),
          ),
        ),
      );
      await _toReview(tester);
      expect(find.byKey(const Key('draft_charge')), findsNothing);
      expect(_button(tester, 'draft_save').onPressed, isNull);
      await _tap(tester, 'draft_confirm');

      await _tap(tester, 'draft_save');

      expect(find.text('Proforma guardada'), findsOneWidget);
      expect(find.text('Válida hasta'), findsOneWidget);
      await _tap(tester, 'draft_view');
      expect(_opened, 'prof-1');
    });

    testWidgets('a core error is shown in the review', (tester) async {
      await _pump(tester, proforma: true);
      when(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'Forma de pago inválida.'),
        ),
      );
      await _toReview(tester);
      await _tap(tester, 'draft_confirm');

      await _tap(tester, 'draft_save');

      expect(find.byKey(const Key('draft_error')), findsOneWidget);
      expect(find.text('Forma de pago inválida.'), findsOneWidget);
    });
  });

  group('promociones y regalos como linea en negativo (18/12)', () {
    /// Paso 2 con Silla 2 x 100,00 y una promocion de [amount] (digitos del
    /// campo de centimos) con [text].
    Future<void> toPromotion(
      WidgetTester tester, {
      String amount = '5000',
      String text = 'Promoción 2x1',
      bool pickItem = true,
    }) async {
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Silla');
      await _enter(tester, 'contingency_item_quantity_0', '2');
      await _enter(tester, 'contingency_item_price_0', '10000');
      await tester.pumpAndSettle();
      await _tap(tester, 'promotion_add');
      if (pickItem) {
        await _tap(tester, 'promotion_0_item');
        await tester.tap(find.text('1. Silla').last);
        await tester.pumpAndSettle();
      }
      await _enter(tester, 'promotion_0_amount', amount);
      await _enter(tester, 'promotion_0_text', text);
      await tester.pumpAndSettle();
    }

    testWidgets('the block starts as a link and explains the negative line', (
      tester,
    ) async {
      await _pump(tester);
      await _toItems(tester);
      expect(find.byKey(const Key('promotions_card')), findsNothing);

      await _tap(tester, 'promotion_add');

      expect(find.text('Promociones y regalos'), findsOneWidget);
      expect(find.text(promotionsExplanation), findsOneWidget);
      expect(promotionsExplanation, contains('línea en negativo'));
      expect(promotionsExplanation, contains('sin cambiar la base'));
    });

    testWidgets('a proforma sends the promotion as a negative line', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      _stubSigning();
      await toPromotion(tester);
      await _tap(tester, 'draft_continue');

      // 2 x 100,00 = 200,00; IVA 32,00; la promocion rebaja 50,00 del total
      // sin tocar la base ni el IVA: 232,00 - 50,00 = 182,00.
      expect(find.text('Promociones y regalos'), findsWidgets);
      expect(find.text('Bs. -50,00'), findsOneWidget);
      expect(find.byKey(const Key('summary_promotion_0')), findsOneWidget);
      expect(find.text('Bs. 200,00'), findsWidgets);
      expect(find.text('Bs. 32,00'), findsWidgets);
      expect(
        tester
            .widget<BolivaresAmount>(
              find.byKey(const Key('draft_total_to_pay')),
            )
            .cents,
        18200,
      );
      final preview = _previewDocument(tester);
      expect(preview.totals.promotions, 5000);
      expect(preview.totals.generalBase, 20000);
      expect(preview.totals.generalVat, 3200);
      expect(preview.totals.total, 18200);
      expect(preview.promotions.single.giftLine, 1);
      expect(preview.lines.single.discountCents, isNull);

      await _tap(tester, 'draft_confirm');
      await _tap(tester, 'draft_save');

      final sent = _sentRequest();
      expect(sent.items.single.amountCents, 20000);
      expect(sent.promotions.single.amountCents, 5000);
      final json = sent.toJson();
      expect(
        (json['items'] as List<dynamic>).single,
        isNot(contains('descuento')),
      );
      expect(json['promociones'], [
        {
          'descripcion': 'Promoción 2x1',
          'monto': 50.0,
          'lineaRegalo': 1,
        },
      ]);
    });

    testWidgets('the invoice charges the total less the promotion', (
      tester,
    ) async {
      await _pump(tester);
      await toPromotion(tester);

      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 182,00');
      await _tap(tester, 'draft_charge');
      expect(
        find.descendant(
          of: find.byType(ChargeSheet),
          matching: find.text('Promociones y regalos'),
        ),
        findsOneWidget,
      );
      expect(find.text('Promoción 2x1'), findsWidgets);
    });

    testWidgets('the amount cannot pass the product price with its IVA', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      await toPromotion(tester, amount: '23201');

      expect(
        find.text('No puede pasar del precio del producto con su IVA.'),
        findsOneWidget,
      );
      await _tap(tester, 'draft_continue');
      expect(find.byKey(const Key('promotion_0_amount')), findsOneWidget);
      verifyNever(
        () => _repository.createProforma(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
    });

    testWidgets('a full gift is the whole product price with its IVA', (
      tester,
    ) async {
      await _pump(tester);
      await toPromotion(tester, amount: '23200', text: 'Obsequio');

      expect(
        find.text('No puede pasar del precio del producto con su IVA.'),
        findsNothing,
      );
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 0,00');
    });

    testWidgets('without product or text it does not continue', (
      tester,
    ) async {
      await _pump(tester, proforma: true);
      await toPromotion(tester, text: '', pickItem: false);
      await _tap(tester, 'draft_continue');

      expect(find.text('Elige el producto.'), findsOneWidget);
      expect(
        find.text('Escribe cómo sale la promoción en la factura.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('draft_save')), findsNothing);
    });

    testWidgets('removing the promotion leaves the item without it', (
      tester,
    ) async {
      await _pump(tester);
      await toPromotion(tester);
      await _tap(tester, 'promotion_0_remove');

      expect(find.byKey(const Key('promotions_card')), findsNothing);
      expect(_button(tester, 'draft_charge').label, 'Cobrar Bs. 232,00');
    });
  });

<<<<<<< HEAD
  group('alicuota sugerida (18/12)', () {
    testWidgets('a watch over 100 UT suggests 16 % + 15 % and it is used', (
      tester,
    ) async {
      await _pump(tester);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Reloj');
      await _enter(tester, 'contingency_item_price_0', '500000');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vat_suggestion_0')), findsOneWidget);
      expect(find.text('Alícuota sugerida: 16 % + 15 %.'), findsOneWidget);
      expect(
        find.textContaining('mayor a 100 UT (Bs. 4.300,00)'),
        findsOneWidget,
      );

      await _tap(tester, 'vat_suggestion_use_0');

      // Ya elegida: el aviso queda en verde, sin boton.
      expect(find.text('Alícuota sugerida: 16 % + 15 %.'), findsOneWidget);
      expect(find.byKey(const Key('vat_suggestion_use_0')), findsNothing);
      expect(find.textContaining('Ya la tienes seleccionada.'), findsOneWidget);
    });

    testWidgets('a cheap watch suggests the general rate', (tester) async {
      await _pump(tester);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Reloj');
      await _enter(tester, 'contingency_item_price_0', '5000');
      await tester.pumpAndSettle();

      // 16 % ya viene elegida por omision.
      expect(find.text('Alícuota sugerida: 16 %.'), findsOneWidget);
      expect(find.byKey(const Key('vat_suggestion_use_0')), findsNothing);
    });

    testWidgets('while typing, categories are offered and one is chosen', (
      tester,
    ) async {
      await _pump(tester);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'veh');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vat_categories_0')), findsOneWidget);
      await _tap(tester, 'vat_category_0_0');
=======
  group('borrador local (18/12)', () {
    testWidgets('saves what is written, and a new wizard offers to resume it', (
      tester,
    ) async {
      final storage = InMemorySecureStorage();
      await _pump(tester, storage: storage);
      await _toStep2(tester);
      expect(find.byKey(const Key('draft_save_local')), findsNothing);

      await _enter(tester, 'contingency_item_description_0', 'Reloj');
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'draft_save_local');

      expect(find.byKey(const Key('draft_saved_notice')), findsOneWidget);
      expect(storage.values.keys.single, contains('.factura'));
      expect(storage.values.values.single, contains('Reloj'));

      // Otra factura nueva con el mismo almacenamiento: ofrece el borrador.
      await _reopen(tester, storage);
      expect(find.byKey(const Key('draft_saved_banner')), findsOneWidget);
      expect(find.textContaining('1 ítem'), findsOneWidget);

      await _tap(tester, 'draft_resume');
      expect(find.byKey(const Key('draft_saved_banner')), findsNothing);
    });

    testWidgets('resuming a general invoice brings back the items', (
      tester,
    ) async {
      final storage = InMemorySecureStorage();
      await _pump(tester, storage: storage);
      await _tap(tester, 'draft_kind_general');
      await _tap(tester, 'draft_continue');
      await _enter(tester, 'contingency_item_description_0', 'Mesa');
      await _enter(tester, 'contingency_item_price_0', '12000');
      await _tap(tester, 'draft_save_local');

      await _reopen(tester, storage);
      await _tap(tester, 'draft_resume');
>>>>>>> dc584f3 (Borrador local de factura y proforma: guardar, retomar y descartar en el telefono)

      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('contingency_item_description_0')),
                matching: find.byType(TextField),
              ),
            )
            .controller!
            .text,
<<<<<<< HEAD
        'veh',
      );
    });

    testWidgets('an unknown good shows nothing', (tester) async {
      await _pump(tester);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vat_suggestion_0')), findsNothing);
      expect(find.byKey(const Key('vat_categories_0')), findsNothing);
=======
        'Mesa',
      );
    });

    testWidgets('discarding deletes it', (tester) async {
      final storage = InMemorySecureStorage();
      await _pump(tester, storage: storage);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Reloj');
      await _tap(tester, 'draft_save_local');
      expect(storage.values, isNotEmpty);

      await _reopen(tester, storage);
      await _tap(tester, 'draft_discard');

      expect(find.byKey(const Key('draft_saved_banner')), findsNothing);
      expect(storage.values, isEmpty);
    });

    testWidgets('an invoice draft is not offered in a proforma', (
      tester,
    ) async {
      final storage = InMemorySecureStorage();
      await _pump(tester, storage: storage);
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Reloj');
      await _tap(tester, 'draft_save_local');

      await _reopen(tester, storage, proforma: true);

      expect(find.byKey(const Key('draft_saved_banner')), findsNothing);
>>>>>>> dc584f3 (Borrador local de factura y proforma: guardar, retomar y descartar en el telefono)
    });
  });

  group('responsive', () {
    testWidgets('step 1 with the scan link fits 320px at 160% text', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
        onScanClient: () async => null,
      );

      expect(find.byKey(const Key('draft_client_rif')), findsOneWidget);
      expect(find.byKey(const Key('draft_client_scan')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('step 1 fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await _findClient(tester);

      expect(find.byKey(const Key('draft_continue')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a general invoice fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await _tap(tester, 'draft_kind_general');

      expect(find.byKey(const Key('draft_general_info')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('step 2 fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await _toStep2(tester);
      await _enter(tester, 'contingency_item_description_0', 'Consultoría');
      await _enter(tester, 'contingency_item_price_0', '1000000');
      await _enter(tester, 'contingency_item_quantity_0', '88888');

      expect(find.byKey(const Key('draft_charge')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a promotion fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await _toItems(tester);
      await tester.pumpAndSettle();
      await _tap(tester, 'promotion_add');
      await _enter(tester, 'promotion_0_amount', '99999999');
      await _tap(tester, 'draft_charge');

      expect(find.byKey(const Key('promotion_0_text')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the proforma review fits 320px at 160% text', (
      tester,
    ) async {
      await _pump(
        tester,
        proforma: true,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await _toReview(tester);
      await _tap(tester, 'draft_form_mixed');

      expect(find.byKey(const Key('draft_preview')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the charge sheet fits 320px at 160% text', (tester) async {
      await _pump(
        tester,
        size: const Size(320, 1400),
        textScale: 1.6,
      );
      await _toCharge(tester);
      await _tap(tester, 'charge_form_mixed');
      await _enter(tester, 'charge_foreign_paid', '0,01');
      await _tap(tester, 'charge_condition_credit');

      expect(find.byKey(const Key('charge_mixed_igtf')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// El borrador que muestra la vista previa (el PDF real desde el 03/12/2026).
FiscalDocument _previewDocument(WidgetTester tester) =>
    tester.widget<InvoicePdfView>(find.byKey(const Key('draft_pdf'))).document!;
