import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/external_link_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/account_statement/domain/account_statement_repository.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_entry_detail_screen.dart';
import 'package:seniat/features/account_statement/presentation/widgets/pay_online_sheet.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements AccountStatementRepository {}

class _MockLinks extends Mock implements ExternalLinkService {}

const _person = TaxpayerIdentity(
  rif: 'V123456783',
  displayName: 'Mariana Salas',
  personhood: Personhood.natural,
);

const _payment = CommitmentPayment(
  commitmentId: 339757845,
  concept: 'ISLR de 2026',
  amount: 2600,
);

final _slip = PaymentSlip(
  slipNumber: '2600001165',
  amount: 10000,
  banks: [
    CollectingBank(
      name: 'Bancamiga',
      site: Uri.parse('https://www.bancamiga.com/'),
    ),
    CollectingBank(
      name: 'Banplus',
      site: Uri.parse('https://www.banplus.com/'),
    ),
  ],
);

AccountEntryDetail _detail({CommitmentPayment? payment = _payment}) =>
    AccountEntryDetail(
      title: 'ISLR de 2026',
      tag: 'Por pagar',
      rows: const [('Monto', 'Bs. 2.600,00')],
      note: 'Toca «Pagar por internet».',
      payment: payment,
    );

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  late _MockRepository repository;
  late _MockLinks links;
  late List<String> copied;

  setUp(() {
    repository = _MockRepository();
    links = _MockLinks();
    copied = [];
    when(() => links.open(any())).thenAnswer((_) async => true);
    when(
      () => repository.paymentSlip(any()),
    ).thenAnswer((_) async => Success(_slip));
  });

  Future<void> pump(WidgetTester tester, AccountEntryDetail detail) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    tester.view
      ..physicalSize = const Size(390, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          sessionTaxpayerProvider.overrideWithValue(_person),
          accountStatementRepositoryProvider.overrideWithValue(repository),
          externalLinkServiceProvider.overrideWithValue(links),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: AccountEntryDetailScreen(detail: detail),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('pay_online')));
    await tester.pumpAndSettle();
  }

  testWidgets('sin pago no hay botón', (tester) async {
    await pump(tester, _detail(payment: null));

    expect(find.text('Pagar por internet'), findsNothing);
  });

  testWidgets('la hoja pide la planilla del compromiso y lista los bancos', (
    tester,
  ) async {
    await pump(tester, _detail());
    await openSheet(tester);

    verify(() => repository.paymentSlip(339757845)).called(1);
    expect(find.text('Pagar por internet'), findsWidgets);
    expect(find.text('2600001165'), findsOneWidget);
    // El monto de la planilla manda sobre el de la lista.
    expect(find.text('Bs. 10.000,00'), findsOneWidget);
    expect(find.text('Bancamiga'), findsOneWidget);
    expect(find.text('Banplus'), findsOneWidget);
  });

  testWidgets('elegir un banco copia la planilla y abre su página', (
    tester,
  ) async {
    await pump(tester, _detail());
    await openSheet(tester);

    await tester.tap(find.text('Banplus'));
    await tester.pumpAndSettle();

    expect(copied, ['2600001165']);
    verify(() => links.open(Uri.parse('https://www.banplus.com/'))).called(1);
    expect(find.text('Te llevamos a Banplus'), findsOneWidget);
    expect(find.text('Bancamiga'), findsNothing, reason: 'cerró la hoja');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('si no se abre la página lo dice', (tester) async {
    when(() => links.open(any())).thenAnswer((_) async => false);
    await pump(tester, _detail());
    await openSheet(tester);

    await tester.tap(find.text('Bancamiga'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos abrir la página de Bancamiga'),
      findsOneWidget,
    );
    expect(copied, ['2600001165']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('un fallo al cargar deja reintentar', (tester) async {
    var calls = 0;
    when(() => repository.paymentSlip(any())).thenAnswer((_) async {
      calls++;
      return calls == 1
          ? const Error(
              NotFoundFailure(message: 'No existe el compromiso de pago.'),
            )
          : Success(_slip);
    });
    await pump(tester, _detail());
    await openSheet(tester);

    expect(find.text('No pudimos cargar los bancos'), findsOneWidget);
    expect(find.text('No existe el compromiso de pago.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pay_online_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Bancamiga'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('sin bancos lo dice', (tester) async {
    when(() => repository.paymentSlip(any())).thenAnswer(
      (_) async => const Success(PaymentSlip(slipNumber: '1', banks: [])),
    );
    await pump(tester, _detail());
    await openSheet(tester);

    expect(find.byKey(const Key('pay_online_no_banks')), findsOneWidget);
  });
}
