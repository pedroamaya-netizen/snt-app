import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/quick_charge_screen.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fake_signing_key_service.dart';
import '../../../support/invoice_pdf_fake.dart';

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
var _home = false;
var _certificate = false;
var _scans = 0;

Future<void> _pump(
  WidgetTester tester, {
  String? rif = 'J403456789',
  CertificateStatus certificate = CertificateStatus.active,
  FiscalParty issuer = _issuer,
  Size size = const Size(400, 6000),
  double textScale = 1,
  bool hasDevice = false,
  FakeSigningKeyService? keys,
  bool failFirstLoad = false,
  bool noRate = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  var loads = 0;
  when(() => _repository.exchangeRates()).thenAnswer(
    (_) async => const Success(<ExchangeRate>[]),
  );
  when(() => _repository.exchangeRate()).thenAnswer(
    (_) async => Success(
      noRate
          ? null
          : ExchangeRate(rate: 650, valueDate: DateTime(2026, 11, 20)),
    ),
  );
  when(() => _repository.module()).thenAnswer((_) async {
    if (failFirstLoad && loads++ == 0) {
      return const Error(NetworkFailure());
    }
    return Success(
      InvoicingModule(
        taxId: _account.taxId,
        certificateStatus: certificate,
        actions: const {},
      ),
    );
  });
  when(
    () => _repository.taxpayer(_account.taxId),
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
      fiscalDocumentsRepositoryProvider.overrideWithValue(_repository),
      invoicingAccountProvider.overrideWithValue(_account),
      biometricServiceProvider.overrideWithValue(biometrics),
      hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
      deviceSigningKeyProvider.overrideWith(
        (ref) async => hasDevice ? 'seniat_invoicing_test_k' : null,
      ),
      signingKeyServiceProvider.overrideWithValue(
        keys ?? FakeSigningKeyService(),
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
        home: QuickChargeScreen(
          rif: rif,
          onBack: () {},
          onScan: () => _scans++,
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

AppButton _button(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(Key(key)));

void _stubIssue() {
  when(
    () => _repository.createProforma(
      any(),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer(
    (_) async =>
        Success(fullDoc(id: 'prof-1', type: FiscalDocumentType.proforma)),
  );
  when(
    () => _repository.convertProforma(
      any(),
      authorization: any(named: 'authorization'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer((_) async => Success(fullDoc(id: 'inv-9')));
}

/// Del cobro a la hoja de firma ya con la clave escrita.
Future<void> _sign(WidgetTester tester) async {
  await _enter(tester, 'contingency_item_price_0', '5000');
  await _tap(tester, 'qc_review');
  await _tap(tester, 'qc_sign');
  await _tap(tester, 'sign_sheet_start');
  await _enter(tester, 'sign_sheet_key', 'Clave-123');
  await _tap(tester, 'sign_sheet_confirm');
}

ProformaRequest _created() =>
    verify(
          () => _repository.createProforma(
            captureAny(),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        ).captured.single
        as ProformaRequest;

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
    _scans = 0;
  });

  group('cliente', () {
    testWidgets('looks the RIF up and shows the card and the form', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);
      expect(find.text('EDITORIAL CARABOBO C.A'), findsOneWidget);
      expect(find.text('RIF J403456789'), findsOneWidget);
      expect(
        find.text('Contribuyente especial, retiene el IVA'),
        findsOneWidget,
      );
      expect(find.text('¿Qué le facturas?'), findsOneWidget);
      expect(find.text('Monto sin IVA'), findsOneWidget);
      expect(find.text('Forma de pago'), findsOneWidget);
      expect(find.text('Venta de mercancía'), findsOneWidget);
      expect(_button(tester, 'qc_review').onPressed, isNull);
    });

    testWidgets('the own code is refused with the prototype text', (
      tester,
    ) async {
      await _pump(tester, rif: 'J000000011');

      expect(
        find.text('Es tu propio código. No puedes facturarte a ti mismo.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('qc_client_card')), findsNothing);
      await _tap(tester, 'qc_scan_again');
      expect(_scans, 1);
    });

    testWidgets('a scanned RIF is resolved after retrying a failed first '
        'load', (tester) async {
      await _pump(tester, failFirstLoad: true);

      expect(find.byKey(const Key('qc_retry')), findsOneWidget);
      expect(find.byKey(const Key('qc_client_card')), findsNothing);

      await _tap(tester, 'qc_retry');

      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);
      expect(find.text('RIF J403456789'), findsOneWidget);
    });

    testWidgets('a RIF the directory does not know asks for the name', (
      tester,
    ) async {
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(message: 'El RIF no está inscrito.'),
        ),
      );
      await _pump(tester, rif: 'J123456789');

      expect(find.byKey(const Key('qc_manual')), findsOneWidget);
      expect(_button(tester, 'qc_manual_use').onPressed, isNull);

      await _enter(tester, 'qc_manual_name', 'Comercial Andes');
      await _tap(tester, 'qc_manual_use');

      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);
      expect(find.text('Comercial Andes'), findsOneWidget);
      expect(find.text('RIF J123456789'), findsOneWidget);
    });

    testWidgets('a legal entity client gets its address prefilled and it '
        'travels to the core', (tester) async {
      _stubIssue();
      await _pump(tester);

      expect(find.byKey(const Key('qc_client_address')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('qc_client_address')),
          matching: find.text('CALLE 5, VALENCIA'),
        ),
        findsOneWidget,
      );

      await _sign(tester);

      expect(
        (_created().toJson()['receptor'] as Map)['domicilio'],
        'CALLE 5, VALENCIA',
      );
    });

    testWidgets('a legal entity client without address does not reach the '
        'review', (tester) async {
      when(() => _repository.taxpayer('J123456789')).thenAnswer(
        (_) async => const Error(
          NotFoundFailure(message: 'El RIF no está inscrito.'),
        ),
      );
      await _pump(tester, rif: 'J123456789');
      await _enter(tester, 'qc_manual_name', 'Comercial Andes');
      await _tap(tester, 'qc_manual_use');
      await _enter(tester, 'contingency_item_price_0', '5000');

      await _tap(tester, 'qc_review');

      expect(find.byKey(const Key('qc_sign')), findsNothing);
      expect(
        find.textContaining('Escribe el domicilio fiscal del cliente'),
        findsOneWidget,
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('qc_client_address')),
          matching: find.byType(EditableText),
        ),
        'AV. BOLIVAR, MARACAY',
      );
      await tester.pump();
      await _tap(tester, 'qc_review');
      expect(find.byKey(const Key('qc_sign')), findsOneWidget);
    });

    testWidgets('a person client is not asked for an address', (
      tester,
    ) async {
      when(() => _repository.taxpayer('V123456789')).thenAnswer(
        (_) async => const Success(
          FiscalParty(
            taxId: 'V123456789',
            name: 'MARIA PEREZ',
            address: 'CARACAS',
          ),
        ),
      );
      await _pump(tester, rif: 'V123456789');

      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);
      expect(find.byKey(const Key('qc_client_address')), findsNothing);
    });

    testWidgets('a lookup failure offers to retry', (tester) async {
      when(
        () => _repository.taxpayer('J123456789'),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      await _pump(tester, rif: 'J123456789');

      expect(find.byKey(const Key('qc_error')), findsOneWidget);
      expect(find.byKey(const Key('qc_retry_lookup')), findsOneWidget);
    });

    testWidgets('without a RIF it asks to type it and then finds it', (
      tester,
    ) async {
      await _pump(tester, rif: null);
      expect(
        find.text('Escribe el RIF o la cédula del cliente'),
        findsOneWidget,
      );

      await _tap(tester, 'qc_rif_type');
      await tester.tap(find.text(documentTypeNames['J']!).last);
      await tester.pumpAndSettle();
      await _enter(tester, 'qc_rif', '403456789');
      await _tap(tester, 'qc_search');

      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);

      await _tap(tester, 'qc_client_scan');
      expect(_scans, 1);
    });

    testWidgets('a double tap on Buscar looks the RIF up once', (
      tester,
    ) async {
      await _pump(tester, rif: null);

      await _tap(tester, 'qc_rif_type');
      await tester.tap(find.text(documentTypeNames['J']!).last);
      await tester.pumpAndSettle();
      await _enter(tester, 'qc_rif', '403456789');
      await tester.ensureVisible(find.byKey(const Key('qc_search')));
      // Los dos toques caen en el mismo cuadro, antes de redibujar.
      await tester.tap(find.byKey(const Key('qc_search')));
      await tester.tap(find.byKey(const Key('qc_search')));
      await tester.pumpAndSettle();

      verify(() => _repository.taxpayer('J403456789')).called(1);
      expect(find.byKey(const Key('qc_client_card')), findsOneWidget);
    });

    testWidgets('typing the own RIF is refused and scanning is offered', (
      tester,
    ) async {
      await _pump(tester, rif: null);

      await _tap(tester, 'qc_rif_type');
      await tester.tap(find.text(documentTypeNames['J']!).last);
      await tester.pumpAndSettle();
      await _enter(tester, 'qc_rif', '000000011');
      await _tap(tester, 'qc_search');

      expect(
        find.text('Es tu propio RIF. No puedes facturarte a ti mismo.'),
        findsOneWidget,
      );
      await _tap(tester, 'qc_prefer_scan');
      expect(_scans, 1);
    });

    testWidgets('without an active certificate it blocks', (tester) async {
      await _pump(tester, certificate: CertificateStatus.inProcess);

      expect(find.text('Tu certificado está en revisión'), findsOneWidget);
      expect(
        find.text('Cuando lo aprueben podrás firmar facturas.'),
        findsOneWidget,
      );
      await _tap(tester, 'qc_certificate');
      expect(_certificate, isTrue);
      expect(find.byKey(const Key('qc_review')), findsNothing);
    });
  });

  group('cobrar y firmar', () {
    testWidgets('Bolívares | Divisas and Contado | Crédito, without method '
        'or bank; IVA goes 31, 16, 8, Exento', (tester) async {
      await _pump(tester);
      await _enter(tester, 'contingency_item_price_0', '5000');

      expect(find.text('Forma de pago'), findsOneWidget);
      expect(find.text('Condición de pago'), findsOneWidget);
      expect(find.byKey(const Key('qc_payment')), findsNothing);
      expect(find.byKey(const Key('qc_bank')), findsNothing);
      expect(_button(tester, 'qc_review').onPressed, isNotNull);
      final rates = [
        for (final code in ['A', 'G', 'R', 'E'])
          tester
              .getTopLeft(
                find.byKey(Key('contingency_item_0_vat_$code')),
              )
              .dx,
      ];
      expect(rates, orderedEquals([...rates]..sort()));

      expect(find.byKey(const Key('qc_days')), findsNothing);
      await _tap(tester, 'qc_condition_credit');
      expect(find.text('Plazo del crédito'), findsOneWidget);
    });

    testWidgets('credit travels with its days', (tester) async {
      _stubIssue();
      await _pump(tester);
      await _tap(tester, 'qc_condition_credit');

      await _sign(tester);

      final request = _created();
      expect(request.condition, PaymentCondition.credit);
      expect(request.creditDays, 30);
    });

    testWidgets('Divisas maps to the foreign form and adds the IGTF', (
      tester,
    ) async {
      _stubIssue();
      await _pump(tester);
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'qc_form_foreign');
      expect(find.text('IGTF 3 %'), findsWidgets);
      expect(find.byKey(const Key('qc_igtf')), findsOneWidget);
      await _tap(tester, 'qc_review');
      await _tap(tester, 'qc_sign');
      await _tap(tester, 'sign_sheet_start');
      await _enter(tester, 'sign_sheet_key', 'Clave-123');
      await _tap(tester, 'sign_sheet_confirm');

      final request = _created();
      expect(request.form, PaymentForm.foreign);
      expect(request.toJson().containsKey('medioPago'), isFalse);
      expect(request.toJson().containsKey('banco'), isFalse);
    });

    testWidgets('without a BCV rate today Divisas does not go on', (
      tester,
    ) async {
      await _pump(tester, noRate: true);
      await _enter(tester, 'contingency_item_price_0', '5000');
      expect(find.byKey(const Key('qc_no_rate')), findsOneWidget);

      await _tap(tester, 'qc_form_foreign');

      expect(
        find.text(
          'Hoy no hay tasa BCV publicada: elige bolívares para seguir.',
        ),
        findsOneWidget,
      );
      expect(_button(tester, 'qc_review').onPressed, isNull);
    });

    testWidgets('the review shows the preview and goes back to the items', (
      tester,
    ) async {
      await _pump(tester);
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'qc_review');

      expect(find.byKey(const Key('qc_preview')), findsOneWidget);
      expect(find.text('Revisa la factura'), findsOneWidget);

      await _tap(tester, 'qc_edit_items');
      expect(find.byKey(const Key('qc_review')), findsOneWidget);
      expect(find.byKey(const Key('qc_preview')), findsNothing);
    });

    testWidgets('signing creates once, converts and shows the result', (
      tester,
    ) async {
      _stubIssue();
      await _pump(tester);

      await _sign(tester);

      final request = _created();
      expect(request.receiver.taxId, 'J-40345678-9');
      expect(request.condition, PaymentCondition.cash);
      expect(request.form, PaymentForm.bolivares);
      expect(request.items, hasLength(1));
      expect(request.items.single.priceCents, 5000);
      expect(request.items.single.description, 'Venta de mercancía');
      verify(
        () => _repository.convertProforma(
          'prof-1',
          authorization: const ConversionAuthorization.key('Clave-123'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      expect(find.text('Factura emitida'), findsOneWidget);
      expect(find.textContaining('Le llegó a'), findsOneWidget);
    });

    testWidgets('with a device certificate signs without a key field', (
      tester,
    ) async {
      _stubIssue();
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
            fingerprint: 'HUELLA-1',
          ),
        ),
      );
      final keys = FakeSigningKeyService();
      await _pump(tester, hasDevice: true, keys: keys);
      await _enter(tester, 'contingency_item_price_0', '5000');
      await _tap(tester, 'qc_review');
      await _tap(tester, 'qc_sign');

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

    testWidgets('the result opens the invoice, restarts and goes home', (
      tester,
    ) async {
      _stubIssue();
      await _pump(tester);
      await _sign(tester);

      await _tap(tester, 'qc_view');
      expect(_opened, 'inv-9');
      await _tap(tester, 'qc_home');
      expect(_home, isTrue);
      await _tap(tester, 'qc_another');
      expect(_scans, 1);
    });
  });

  group('responsive', () {
    testWidgets('the form fits 320px at 160% text', (tester) async {
      await _pump(tester, size: const Size(320, 9000), textScale: 1.6);
      await _enter(tester, 'contingency_item_price_0', '1000000');
      await _tap(tester, 'contingency_item_add');

      expect(find.byKey(const Key('qc_review')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the review fits 320px at 160% text', (tester) async {
      await _pump(tester, size: const Size(320, 9000), textScale: 1.6);
      await _enter(tester, 'contingency_item_price_0', '1000000');
      await _tap(tester, 'qc_review');

      expect(find.byKey(const Key('qc_preview')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('typing the RIF and the result fit 320px at 160% text', (
      tester,
    ) async {
      await _pump(
        tester,
        rif: null,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      expect(find.byKey(const Key('qc_search')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the result fits 320px at 160% text', (tester) async {
      _stubIssue();
      await _pump(tester, size: const Size(320, 9000), textScale: 1.6);
      await _sign(tester);

      expect(find.byKey(const Key('qc_another')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
