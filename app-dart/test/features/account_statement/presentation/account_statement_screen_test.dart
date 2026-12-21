import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/account_statement/domain/account_statement_repository.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_entry_detail_screen.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_statement_screen.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

class _MockRepository extends Mock implements AccountStatementRepository {}

/// Hoy de los tests: 2 de noviembre de 2026, como la persona del diseño.
DateTime _today() => DateTime(2026, 11, 2);

const _person = TaxpayerIdentity(
  rif: 'V123456783',
  displayName: 'Mariana Salas',
  personhood: Personhood.natural,
);

const _company = TaxpayerIdentity(
  rif: 'J000000011',
  displayName: 'Comercializadora Horizonte, C.A.',
  personhood: Personhood.legal,
);

final _transactions = [
  AccountTransaction(
    id: 't1',
    title: 'IVA de septiembre 2026',
    group: TaxGroup.vat,
    taxCode: '30',
    taxLabel: 'IVA',
    documentType: 'Declaración',
    documentNumber: '2026046046',
    concept: 'Total A Pagar Iva',
    period: '09/2026',
    date: DateTime(2026, 10, 15),
    amount: 18320,
    origin: 'Internet',
  ),
  AccountTransaction(
    id: 't2',
    title: 'Retenciones de IVA de septiembre 2026',
    group: TaxGroup.withholding,
    taxCode: '35',
    taxLabel: 'Retenciones de IVA',
    documentType: 'Retención',
    documentNumber: '2026070888',
    date: DateTime(2026, 9, 28),
    amount: 2775,
  ),
  AccountTransaction(
    id: 't3',
    title: 'ISLR de diciembre 2025',
    group: TaxGroup.incomeTax,
    taxCode: '26',
    taxLabel: 'ISLR',
    documentType: 'Declaración',
    date: DateTime(2026, 9, 15),
    amount: -5400,
  ),
];

final _commitments = [
  PaymentCommitment(
    id: 'c1',
    commitmentId: 339757845,
    title: 'ISLR de 2026',
    group: TaxGroup.incomeTax,
    taxCode: '44',
    taxLabel: 'ISLR',
    documentType: 'Anticipo',
    originDocument: 'CP-2026-000741',
    period: '12/2026',
    dueDate: DateTime(2026, 10, 31),
    amount: 2600,
  ),
  PaymentCommitment(
    id: 'c2',
    title: 'IVA de octubre 2026',
    group: TaxGroup.vat,
    taxCode: '30',
    taxLabel: 'IVA',
    dueDate: DateTime(2026, 11, 5),
    amount: 9200,
  ),
  PaymentCommitment(
    id: 'c3',
    title: 'IVA de noviembre 2026',
    group: TaxGroup.vat,
    taxCode: '30',
    taxLabel: 'IVA',
    dueDate: DateTime(2026, 12, 15),
    amount: 9200,
  ),
];

final _unreconciled = [
  UnreconciledPayment(
    id: 'n1',
    title: 'Retenciones de IVA de junio 2026',
    group: TaxGroup.withholding,
    taxCode: '35',
    taxLabel: 'Retenciones de IVA',
    period: '06/2026',
    paymentDate: DateTime(2026, 7, 15),
    documentNumber: 'PAG-2026-07-0412',
    bank: 'Banco Nacional de Credito C.A. (Tequendama, S.A)',
    amount: 8100,
  ),
];

Future<(_MockRepository, List<AccountEntryDetail>)> _pump(
  WidgetTester tester, {
  TaxpayerIdentity identity = _person,
  Result<List<AccountTransaction>>? transactions,
  Result<List<PaymentCommitment>>? commitments,
  Result<List<UnreconciledPayment>>? unreconciled,
  StatementView initialView = StatementView.transactions,
  bool canPay = true,
  double textScale = 1,
  Size? size,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final repository = _MockRepository();
  when(
    () => repository.transactions(
      from: any(named: 'from'),
      to: any(named: 'to'),
    ),
  ).thenAnswer((_) async => transactions ?? Success(_transactions));
  when(
    repository.commitments,
  ).thenAnswer((_) async => commitments ?? Success(_commitments));
  when(
    () => repository.unreconciled(
      from: any(named: 'from'),
      to: any(named: 'to'),
    ),
  ).thenAnswer((_) async => unreconciled ?? Success(_unreconciled));
  when(repository.taxCatalog).thenAnswer(
    (_) async => const Success([
      TaxCatalogEntry(code: '30', label: '30-Impuesto al valor agregado'),
      TaxCatalogEntry(code: '35', label: '35-Régimen de retención de IVA'),
    ]),
  );

  final opened = <AccountEntryDetail>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionTaxpayerProvider.overrideWithValue(identity),
        accountStatementRepositoryProvider.overrideWithValue(repository),
        // El permiso sale de la sesion de la empresa; se prueba aparte.
        canPayOnlineProvider.overrideWithValue(canPay),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: AccountStatementScreen(
          now: _today,
          initialView: initialView,
          onOpenDetail: opened.add,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (repository, opened);
}

Future<void> _openFilters(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('statement_search_filters')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2026)));

  group('encabezado y vistas', () {
    testWidgets('dice Estado de cuenta con el titular', (tester) async {
      await _pump(tester);

      expect(find.text('Estado de cuenta'), findsOneWidget);
      expect(find.text('Mariana Salas, RIF V123456783'), findsOneWidget);
      expect(find.text('Mis pagos'), findsNothing);
    });

    testWidgets('la persona ve Transacciones y Compromisos', (tester) async {
      await _pump(tester);

      expect(find.text('Transacciones'), findsOneWidget);
      expect(find.text('Compromisos'), findsOneWidget);
      expect(find.text('No conciliados'), findsNothing);
    });

    testWidgets('la empresa suma No conciliados', (tester) async {
      await _pump(tester, identity: _company);

      expect(
        find.text('Comercializadora Horizonte, C.A., RIF J000000011'),
        findsOneWidget,
      );
      expect(find.text('No conciliados'), findsOneWidget);
    });

    testWidgets('a la persona, No conciliados de entrada cae en '
        'Transacciones', (tester) async {
      final (repository, _) = await _pump(
        tester,
        initialView: StatementView.unreconciled,
      );

      expect(find.text('Últimos 12 meses'), findsOneWidget);
      verifyNever(
        () => repository.unreconciled(
          from: any(named: 'from'),
          to: any(named: 'to'),
        ),
      );
    });
  });

  group('Transacciones', () {
    testWidgets('pide los ultimos 12 meses y muestra todas', (tester) async {
      final (repository, _) = await _pump(tester);

      verify(
        () => repository.transactions(
          from: DateTime(2025, 11, 2),
          to: DateTime(2026, 11, 2),
        ),
      ).called(1);
      expect(find.text('IVA de septiembre 2026'), findsOneWidget);
      expect(
        find.text('Retenciones de IVA de septiembre 2026'),
        findsOneWidget,
      );
      expect(find.text('ISLR de diciembre 2025'), findsOneWidget);
    });

    testWidgets('el resumen suma la vista y cuenta las filas', (tester) async {
      await _pump(tester);

      expect(find.text('Últimos 12 meses'), findsOneWidget);
      expect(find.text('3 transacciones'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Bs. 15.695,00'),
        findsOneWidget,
        reason: '18.320 + 2.775 - 5.400',
      );
    });

    testWidgets('agrupa por mes con su total', (tester) async {
      await _pump(tester);

      expect(find.text('Octubre 2026'), findsOneWidget);
      expect(find.text('Septiembre 2026'), findsOneWidget);
      // El total de octubre y su unica fila.
      expect(find.text('Bs. 18.320,00'), findsNWidgets(2));
      expect(find.text('Bs. -2.625,00'), findsOneWidget);
    });

    testWidgets('la fila dice el tipo y la fecha', (tester) async {
      await _pump(tester);

      expect(find.text('Declaración, 15/10/2026'), findsOneWidget);
      expect(find.text('Retención, 28/09/2026'), findsOneWidget);
    });

    testWidgets('una fila abre su detalle con las columnas del portal', (
      tester,
    ) async {
      final (_, opened) = await _pump(tester);

      await tester.tap(find.text('IVA de septiembre 2026'));

      final detail = opened.single;
      expect(detail.title, 'IVA de septiembre 2026');
      expect(detail.subtitle, 'Declaración, 15/10/2026');
      expect(detail.rows, [
        ('Contribuyente', 'Mariana Salas'),
        ('RIF', 'V123456783'),
        ('Impuesto', 'IVA'),
        ('Tipo de documento', 'Declaración'),
        ('Número de documento', '2026046046'),
        ('Concepto contable', 'Total A Pagar Iva'),
        ('Período', '09/2026'),
        ('Fecha de operación', '15/10/2026'),
        ('Monto', 'Bs. 18.320,00'),
        ('Origen', 'Internet'),
      ]);
    });

    testWidgets('sin transacciones lo dice en afirmativo', (tester) async {
      await _pump(tester, transactions: const Success([]));

      expect(find.text('Sin transacciones en este período'), findsOneWidget);
    });

    testWidgets('el error ofrece Reintentar y vuelve a pedir', (tester) async {
      final (repository, _) = await _pump(
        tester,
        transactions: const Error(
          ServerFailure(statusCode: 500, message: 'Falló el servicio.'),
        ),
      );

      expect(
        find.text('No pudimos cargar tu estado de cuenta'),
        findsOneWidget,
      );
      expect(find.text('Falló el servicio.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('statement_retry')));
      await tester.pumpAndSettle();

      verify(
        () => repository.transactions(
          from: any(named: 'from'),
          to: any(named: 'to'),
        ),
      ).called(2);
    });
  });

  group('filtros', () {
    testWidgets('los chips son IVA, ISLR, IGTF y Retenciones', (tester) async {
      await _pump(tester);

      for (final label in ['IVA', 'ISLR', 'IGTF', 'Retenciones']) {
        expect(
          find.descendant(
            of: find.byKey(Key('statement_tax_${_groupOf(label).name}')),
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('un chip filtra, se suman y la linea cuenta', (tester) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('statement_tax_vat')));
      await tester.pumpAndSettle();

      expect(find.text('IVA de septiembre 2026'), findsOneWidget);
      expect(find.text('ISLR de diciembre 2025'), findsNothing);
      expect(find.text('1 resultado'), findsOneWidget);

      await tester.tap(find.byKey(const Key('statement_tax_incomeTax')));
      await tester.pumpAndSettle();

      expect(find.text('ISLR de diciembre 2025'), findsOneWidget);
      expect(find.text('2 resultados'), findsOneWidget);
    });

    testWidgets('el buscador encuentra sin acentos y Limpiar filtros '
        'lo deja como al entrar', (tester) async {
      await _pump(tester);

      await tester.enterText(
        find.byKey(const Key('statement_search')),
        'retencion',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Retenciones de IVA de septiembre 2026'),
        findsOneWidget,
      );
      expect(find.text('IVA de septiembre 2026'), findsNothing);
      expect(find.text('1 resultado'), findsOneWidget);

      await tester.tap(find.byKey(const Key('results_clear')));
      await tester.pumpAndSettle();

      expect(find.text('IVA de septiembre 2026'), findsOneWidget);
      expect(find.text('1 resultado'), findsNothing);
    });

    testWidgets('sin resultados ofrece limpiar los filtros', (tester) async {
      await _pump(tester);

      await tester.tap(find.byKey(const Key('statement_tax_igtf')));
      await tester.pumpAndSettle();

      expect(find.text('Prueba con otros filtros'), findsOneWidget);
      await tester.tap(find.byKey(const Key('statement_no_results_clear')));
      await tester.pumpAndSettle();
      expect(find.text('IVA de septiembre 2026'), findsOneWidget);
    });

    testWidgets('la hoja cuenta los resultados en vivo y el boton de '
        'filtros los activos', (tester) async {
      await _pump(tester);
      await _openFilters(tester);

      expect(find.text('Filtrar estado de cuenta'), findsOneWidget);
      expect(find.text('Ver 3 resultados'), findsOneWidget);

      await tester.tap(find.byKey(const Key('statement_sheet_tax_vat')));
      await tester.pumpAndSettle();
      expect(find.text('Ver 1 resultado'), findsOneWidget);

      await tester.tap(find.byKey(const Key('statement_sheet_apply')));
      await tester.pumpAndSettle();

      expect(find.text('Filtrar estado de cuenta'), findsNothing);
      expect(find.text('1 resultado'), findsOneWidget);
      expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);
    });

    testWidgets('3 meses vuelve a pedir con su ventana', (tester) async {
      final (repository, _) = await _pump(tester);
      await _openFilters(tester);

      await tester.tap(find.byKey(const Key('statement_period_months3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('statement_sheet_apply')));
      await tester.pumpAndSettle();

      verify(
        () => repository.transactions(
          from: DateTime(2026, 8, 2),
          to: DateTime(2026, 11, 2),
        ),
      ).called(1);
      expect(find.text('Últimos 3 meses'), findsOneWidget);
    });

    testWidgets('Fechas dice que es hasta un año y avisa si falta una', (
      tester,
    ) async {
      await _pump(tester);
      await _openFilters(tester);

      expect(find.text('Hasta un año, como en el portal web.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('statement_period_custom')));
      await tester.pumpAndSettle();

      // De entrada, de hace tres meses a hoy.
      expect(find.text('02/08/2026'), findsOneWidget);
      expect(find.text('02/11/2026'), findsOneWidget);
      expect(find.text('Hasta un año, como en el portal web.'), findsOneWidget);
    });

    testWidgets('la empresa tiene la lista completa del portal', (
      tester,
    ) async {
      await _pump(tester, identity: _company);
      await _openFilters(tester);

      expect(
        find.text('Lista completa de impuestos (como en el portal)'),
        findsOneWidget,
      );
      expect(find.text('Todos los impuestos'), findsWidgets);
    });

    testWidgets('la persona no tiene la lista completa', (tester) async {
      await _pump(tester);
      await _openFilters(tester);

      expect(
        find.text('Lista completa de impuestos (como en el portal)'),
        findsNothing,
      );
    });
  });

  group('Compromisos', () {
    Future<List<AccountEntryDetail>> openCommitments(
      WidgetTester tester, {
      bool canPay = true,
    }) async {
      final (_, opened) = await _pump(tester, canPay: canPay);
      await tester.tap(find.byKey(const Key('statement_view_compromisos')));
      await tester.pumpAndSettle();
      return opened;
    }

    testWidgets('por vencimiento, con la urgencia y el resumen', (
      tester,
    ) async {
      await openCommitments(tester);

      expect(find.text('Por pagar'), findsOneWidget);
      expect(find.text('3 compromisos, 1 vencido'), findsOneWidget);
      expect(find.text('Venció hace 2 días'), findsOneWidget);
      expect(find.text('Vence en 3 días'), findsOneWidget);
      expect(find.text('Vence en 43 días'), findsOneWidget);
      expect(find.text('OCT'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('ISLR de 2026')).dy,
        lessThan(tester.getTopLeft(find.text('IVA de octubre 2026')).dy),
      );
    });

    testWidgets('quien paga lee que los pague por internet, sin taquilla', (
      tester,
    ) async {
      await openCommitments(tester);

      expect(
        find.text(
          'Págalos por internet: abre uno y toca «Pagar por internet». Al '
          'conciliarse, pasan a Transacciones.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('entidad financiera'), findsNothing);
    });

    testWidgets('quien no paga lee que lo paga el representante legal', (
      tester,
    ) async {
      await openCommitments(tester, canPay: false);

      expect(
        find.text(
          'Los paga por internet el representante legal. Al conciliarse, '
          'pasan a Transacciones.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('el detalle ofrece pagar por internet con su id', (
      tester,
    ) async {
      final opened = await openCommitments(tester);

      await tester.tap(find.text('ISLR de 2026'));

      final payment = opened.single.payment;
      expect(payment?.commitmentId, 339757845);
      expect(payment?.concept, 'ISLR de 2026');
      expect(payment?.amount, 2600);
      expect(opened.single.note, startsWith('Toca «Pagar por internet»'));
    });

    testWidgets('sin idCompromiso no se ofrece pagar', (tester) async {
      final opened = await openCommitments(tester);

      await tester.tap(find.text('IVA de octubre 2026'));

      expect(opened.single.payment, isNull);
    });

    testWidgets('sin permiso el detalle no ofrece pagar', (tester) async {
      final opened = await openCommitments(tester, canPay: false);

      await tester.tap(find.text('ISLR de 2026'));

      expect(opened.single.payment, isNull);
      expect(
        opened.single.note,
        startsWith('Lo paga por internet el representante legal'),
      );
    });

    testWidgets('el detalle dice Vencido y cuando vencio', (tester) async {
      final opened = await openCommitments(tester);

      await tester.tap(find.text('ISLR de 2026'));

      final detail = opened.single;
      expect(detail.tag, 'Vencido');
      expect(detail.subtitle, 'Vence el 31/10/2026');
      expect(detail.rows, contains(('Documento de origen', 'CP-2026-000741')));
      expect(detail.rows, contains(('Vence', '31/10/2026')));
    });

    testWidgets('sin compromisos esta al dia', (tester) async {
      await _pump(tester, commitments: const Success([]));
      await tester.tap(find.byKey(const Key('statement_view_compromisos')));
      await tester.pumpAndSettle();

      expect(find.text('Estás al día'), findsOneWidget);
    });
  });

  group('No conciliados', () {
    testWidgets('la empresa ve el pago por conciliar y su detalle', (
      tester,
    ) async {
      final (_, opened) = await _pump(
        tester,
        identity: _company,
        initialView: StatementView.unreconciled,
      );

      expect(find.text('Por conciliar'), findsOneWidget);
      expect(find.text('1 pago'), findsOneWidget);
      expect(
        find.text(
          'Pagado el 15/07/2026, Banco Nacional de Credito C.A. '
          '(Tequendama, S.A)',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Retenciones de IVA de junio 2026'));
      expect(opened.single.tag, 'Por conciliar');
      expect(
        opened.single.rows,
        containsAll([
          ('Banco', 'Banco Nacional de Credito C.A. (Tequendama, S.A)'),
          ('Referencia', 'PAG-2026-07-0412'),
        ]),
      );
      expect(opened.single.rows.first, (
        'Empresa',
        'Comercializadora Horizonte, C.A.',
      ));
    });

    testWidgets('sin pagos por conciliar lo dice', (tester) async {
      await _pump(
        tester,
        identity: _company,
        unreconciled: const Success([]),
        initialView: StatementView.unreconciled,
      );

      expect(find.text('Todos tus pagos están conciliados'), findsOneWidget);
    });
  });

  group('responsive', () {
    testWidgets('entra en 320 px con letra al 160 %', (tester) async {
      await _pump(
        tester,
        identity: _company,
        size: const Size(320, 640),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('statement_view_compromisos')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('no queda bajo la barra de navegación', (tester) async {
      simulateNavigationBar(tester);
      await _pump(tester, size: const Size(360, 640));

      expectListsClearNavigationBar(tester);
    });
  });
}

TaxGroup _groupOf(String label) =>
    TaxGroup.values.firstWhere((group) => group.label == label);
