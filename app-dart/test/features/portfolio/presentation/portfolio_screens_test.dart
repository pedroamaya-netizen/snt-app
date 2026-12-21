import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/document_actions.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/portfolio/data/portfolio_demo_source.dart';
import 'package:seniat/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/domain/portfolio_repository.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_providers.dart';
import 'package:seniat/features/portfolio/presentation/screens/compliance_certificate_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/obligation_detail_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/portfolio_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/requirement_detail_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/tax_portfolio_screen.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

const String _companyRif = DemoPortfolioRepository.knownCompanyRif;

/// Repositorio con la cartelera del ejemplo de la guia de backend en el
/// perfil personal, que es lo que la app muestra de verdad.
const PortfolioRepository _withBillboard = PortfolioRepositoryImpl(
  identity: null,
  taxAccount: FakeTaxAccountSource(latency: Duration.zero),
  demo: DemoPortfolioRepository(latency: Duration.zero),
);

/// Id del ISLR estimado vencido del ejemplo de la guia.
const String _overdueId = 'OBLIGACION-29-202610-1';

/// Id del IVA proximo del ejemplo de la guia.
const String _upcomingId = 'OBLIGACION-30-202610';

/// El "hoy" del ejemplo de la guia.
const CalendarDay _guideToday = CalendarDay(2026, 11, 3);

/// Cartelera a pedido; Mi cartelera de la demo.
class _ScriptedRepository implements PortfolioRepository {
  _ScriptedRepository({
    required Result<TaxBillboard> billboard,
    this.portfolioResult,
  }) : billboardResult = billboard;

  Result<TaxBillboard> billboardResult;
  Result<TaxPortfolio>? portfolioResult;
  int billboardCalls = 0;

  static const _demo = DemoPortfolioRepository(latency: Duration.zero);

  @override
  Future<Result<TaxBillboard>> billboard(ActiveProfile profile) async {
    billboardCalls++;
    return billboardResult;
  }

  @override
  Future<Result<ObligationSchedule>> schedule(ActiveProfile profile) =>
      _demo.schedule(profile);

  @override
  Future<Result<TaxPortfolio>> portfolio(ActiveProfile profile) async =>
      portfolioResult ?? await _demo.portfolio(profile);
}

/// Cartelera con todo al dia.
final _fullPortfolio = TaxPortfolio(
  ownerName: 'Mariana Salas',
  ownerTaxId: 'V000000010',
  requirements: [
    for (final requirement
        in PortfolioDemoSource.personalPortfolio.requirements)
      if (requirement.status != RequirementStatus.notApplicable)
        PortfolioRequirement(
          id: requirement.id,
          group: requirement.group,
          title: requirement.title,
          subtitle: requirement.subtitle,
          status: RequirementStatus.valid,
          available: true,
          current: true,
        ),
  ],
);

/// Hoja de compartir que registra los textos.
class _Share implements FileShareService {
  final texts = <String>[];

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async {}

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async => texts.add(text);
}

/// Monta [screen] con el repositorio de demo y latencia cero.
Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  ActiveProfile profile = const PersonalProfile(),
  double textScale = 1,
  Size? surfaceSize,
  PortfolioRepository repository = const DemoPortfolioRepository(
    latency: Duration.zero,
  ),
  List<DocumentPdf>? builtDocs,
  FileShareService? share,
  SessionTaxpayerStatus status = SessionTaxpayerStatus.signedOut,
  VoidCallback? onIdentityRetry,
  TaxpayerIdentity? identity,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      portfolioRepositoryProvider.overrideWithValue(repository),
      fileShareServiceProvider.overrideWithValue(share ?? _Share()),
      sessionTaxpayerStatusProvider.overrideWithValue(status),
      sessionTaxpayerProvider.overrideWithValue(identity),
      sessionTaxpayerRetryProvider.overrideWithValue(
        onIdentityRetry ?? () {},
      ),
      documentPdfBuilderProvider.overrideWithValue((doc) async {
        builtDocs?.add(doc);
        return Uint8List(0);
      }),
    ],
  );
  addTearDown(container.dispose);

  if (profile is CompanyProfileSelection) {
    container.read(activeProfileProvider.notifier).debugProfile =
        CompanyProfileSelection(profile.rif);
  }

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
        // Una pestaña vive dentro del Scaffold del shell.
        home: screen is PortfolioScreen ? Scaffold(body: screen) : screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  group('PortfolioScreen', () {
    Future<void> pumpGuide(
      WidgetTester tester, {
      ValueChanged<String>? onObligation,
      VoidCallback? onAccountStatement,
      VoidCallback? onCalendar,
    }) => pumpScreen(
      tester,
      PortfolioScreen(
        actions: const [],
        today: _guideToday,
        onObligation: onObligation,
        onAccountStatement: onAccountStatement,
        onCalendar: onCalendar,
      ),
      repository: _withBillboard,
    );

    testWidgets('el encabezado dice Cartelera fiscal y su ventana', (
      tester,
    ) async {
      await pumpGuide(tester);

      expect(find.text('Cartelera fiscal'), findsOneWidget);
      expect(
        find.text(
          'Lo que tienes por pagar en los próximos 30 días y lo que '
          'pagaste en los últimos 30.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Por pagar lista la vencida primero, con su estado y monto', (
      tester,
    ) async {
      await pumpGuide(tester);

      expect(find.text('Por pagar'), findsOneWidget);
      final overdue = find.byKey(const Key('portfolio_due_$_overdueId'));
      Finder inRow(Finder row, String text) =>
          find.descendant(of: row, matching: find.text(text));
      expect(inRow(overdue, 'ISLR estimada — Período octubre 2026'), findsOne);
      expect(
        inRow(
          overdue,
          'Venció el 15/10/2026, hace 19 días\nBs. 1.250,00 por pagar',
        ),
        findsOne,
      );
      expect(inRow(overdue, 'Vencida'), findsOne);

      final upcoming = find.byKey(const Key('portfolio_due_$_upcomingId'));
      expect(inRow(upcoming, 'IVA — Período octubre 2026'), findsOne);
      expect(inRow(upcoming, 'Vence el 10/11/2026, en 7 días'), findsOne);
      expect(inRow(upcoming, 'Próxima'), findsOne);
      expect(
        tester.getTopLeft(overdue).dy,
        lessThan(tester.getTopLeft(upcoming).dy),
      );
    });

    testWidgets('Pagadas muestra el monto del pago y no el de la declaracion', (
      tester,
    ) async {
      await pumpGuide(tester);

      await tester.scrollUntilVisible(
        find.byKey(const Key('portfolio_paid_2')),
        200,
      );
      expect(find.text('Pagadas'), findsOneWidget);
      expect(find.text('Pagado el 30/10/2026, Bs. 840,75'), findsOneWidget);
      expect(find.text('Pagado el 15/10/2026, Bs. 53.420,00'), findsOneWidget);
      expect(
        find.text('Retenciones de IVA — Período septiembre 2026'),
        findsOneWidget,
      );
      expect(find.text('Declarada y pagada el 14/10/2026'), findsOneWidget);
      expect(find.text('Declarada'), findsOneWidget);
    });

    testWidgets('las secciones vacias lo dicen', (tester) async {
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        repository: _ScriptedRepository(
          billboard: const Success(
            TaxBillboard(
              due: [],
              paid: [],
              coveredUntil: CalendarDay(2027, 1, 15),
            ),
          ),
        ),
      );

      expect(
        find.text('No tienes nada por pagar en los próximos 30 días.'),
        findsOneWidget,
      );
      expect(
        find.text('No hay pagos en los últimos 30 días.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('portfolio_coverage_notice')),
        findsNothing,
      );
    });

    testWidgets('sin calendario oficial avisa que puede faltar algo', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        repository: _ScriptedRepository(
          billboard: const Success(TaxBillboard(due: [], paid: [])),
        ),
      );

      expect(
        find.text(
          'El calendario oficial todavía no tiene fechas cargadas. '
          'Puede haber obligaciones que no aparezcan aquí.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('un calendario que no llega a 30 dias dice hasta cuando', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        repository: _ScriptedRepository(
          billboard: const Success(
            TaxBillboard(
              due: [],
              paid: [],
              coveredUntil: CalendarDay(2026, 11, 20),
              coveredUntilLabel: '20/11/2026',
            ),
          ),
        ),
      );

      expect(
        find.text(
          'El calendario oficial tiene fechas hasta el 20/11/2026. Lo que '
          'venza después todavía no aparece aquí.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('la empresa de la sesion suma su nombre y su RIF', (
      tester,
    ) async {
      const company = TaxpayerIdentity(
        rif: 'J000000035',
        displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
        personhood: Personhood.legal,
      );
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        profile: const CompanyProfileSelection('J000000035'),
        identity: company,
        repository: const PortfolioRepositoryImpl(
          identity: company,
          taxAccount: FakeTaxAccountSource(latency: Duration.zero),
        ),
      );

      expect(
        find.text('EMPRESA ESPECIAL DE PRUEBA C.A, J000000035'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Lo que tu empresa tiene por pagar en los próximos 30 días '
          'y lo que pagó en los últimos 30.',
        ),
        findsOneWidget,
      );
      expect(find.text('IVA — Período octubre 2026'), findsOneWidget);
    });

    testWidgets('la empresa vinculada sigue en su demo, sin pagos', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        profile: const CompanyProfileSelection(_companyRif),
        repository: _withBillboard,
      );

      expect(find.text(_companyRif), findsOneWidget);
      expect(find.text('IVA — Período julio 2026'), findsOneWidget);
      expect(find.text('No hay pagos en los últimos 30 días.'), findsOne);
    });

    testWidgets('la persona no ve nada de la empresa', (tester) async {
      await pumpGuide(tester);

      expect(find.text('IVA — Período julio 2026'), findsNothing);
      expect(find.textContaining('Inversiones Orinoco'), findsNothing);
    });

    testWidgets('un fallo de red muestra Reintentar y vuelve a pedir', (
      tester,
    ) async {
      final repository = _ScriptedRepository(
        billboard: const Error(NetworkFailure()),
      );
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [], today: _guideToday),
        repository: repository,
      );

      expect(find.text('No pudimos cargar tu Cartelera'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      repository.billboardResult = const Success(
        TaxBillboard(due: [], paid: []),
      );
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Por pagar'), findsOneWidget);
      expect(repository.billboardCalls, 2);
    });

    for (final failure in const <Failure>[
      UnauthorizedFailure(
        message:
            'Su tipo de cuenta no puede consultar la cartelera de '
            'obligaciones.',
      ),
      NotFoundFailure(
        message: 'No encontramos al contribuyente en el padrón.',
      ),
      ValidationFailure(
        message:
            'No es posible armar su cartelera de obligaciones: en el padrón '
            'faltan los siguientes datos: región.',
      ),
    ]) {
      testWidgets('$failure no ofrece Reintentar', (tester) async {
        await pumpScreen(
          tester,
          const PortfolioScreen(actions: [], today: _guideToday),
          repository: _ScriptedRepository(billboard: Error(failure)),
        );

        expect(find.text(failure.message), findsOneWidget);
        expect(find.text('Reintentar'), findsNothing);
        // El acceso al Calendario sigue, aunque la cartelera no cargue.
        expect(find.byKey(const Key('portfolio_calendar_row')), findsOne);
      });
    }

    testWidgets('tocar una obligacion avisa con su id', (tester) async {
      String? opened;
      await pumpGuide(tester, onObligation: (id) => opened = id);

      await tester.tap(find.byKey(const Key('portfolio_due_$_overdueId')));
      await tester.pumpAndSettle();

      expect(opened, _overdueId);
    });

    testWidgets('un pago abre el Estado de cuenta y el calendario su pestaña', (
      tester,
    ) async {
      var payments = 0;
      var calendar = 0;
      await pumpGuide(
        tester,
        onAccountStatement: () => payments++,
        onCalendar: () => calendar++,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('portfolio_calendar_row')),
        200,
      );
      await tester.tap(find.byKey(const Key('portfolio_paid_0')));
      await tester.tap(find.byKey(const Key('portfolio_calendar_row')));
      await tester.pump();

      expect(payments, 1);
      expect(calendar, 1);
      expect(find.text('¿Qué debo declarar y cuándo?'), findsOneWidget);
    });

    testWidgets('lleva los botones de la cuenta en el encabezado', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const PortfolioScreen(actions: [Text('campana')]),
      );

      expect(find.text('campana'), findsOneWidget);
    });
  });

  group('TaxPortfolioScreen', () {
    testWidgets('con la identidad caida, Reintentar la pide de nuevo', (
      tester,
    ) async {
      var retries = 0;
      await pumpScreen(
        tester,
        const TaxPortfolioScreen(),
        repository: _ScriptedRepository(
          billboard: const Success(TaxBillboard(due: [], paid: [])),
          portfolioResult: const Error(
            UnknownFailure(message: sessionTaxpayerUnavailableMessage),
          ),
        ),
        status: SessionTaxpayerStatus.failed,
        onIdentityRetry: () => retries++,
      );

      await tester.tap(find.byKey(const Key('tax_portfolio_retry_button')));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('muestra el porcentaje con cumplidos, pendientes y no aplica', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const TaxPortfolioScreen(),
        profile: const CompanyProfileSelection(_companyRif),
      );

      expect(find.text('Mi cartelera fiscal'), findsOneWidget);
      expect(
        find.text('Inversiones Orinoco Digital, C.A., J000000022'),
        findsOneWidget,
      );
      expect(find.text('Estado de cumplimiento'), findsOneWidget);
      expect(find.text('50 %'), findsOneWidget);
      expect(find.text('2 cumplidos'), findsOneWidget);
      expect(find.text('2 pendientes'), findsOneWidget);
      expect(find.text('2 no aplica'), findsOneWidget);
      expect(find.text('Cuatro requerimientos obligatorios'), findsOneWidget);
    });

    testWidgets('la leyenda va en singular con uno', (tester) async {
      await pumpScreen(
        tester,
        const TaxPortfolioScreen(),
        repository: _ScriptedRepository(
          billboard: const Success(TaxBillboard(due: [], paid: [])),
          portfolioResult: Success(
            TaxPortfolio(
              ownerName: 'Mariana Salas',
              ownerTaxId: 'V000000010',
              requirements: [
                _fullPortfolio.requirements.first,
                const PortfolioRequirement(
                  id: 'p9',
                  group: 2,
                  title: 'Pendiente',
                  subtitle: 'Falta',
                  status: RequirementStatus.pending,
                  available: false,
                  current: false,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('1 cumplido'), findsOneWidget);
      expect(find.text('1 pendiente'), findsOneWidget);
    });

    testWidgets('el requerimiento del RIF dice Disponible y nunca Vigente', (
      tester,
    ) async {
      await pumpScreen(tester, const TaxPortfolioScreen());

      final rif = find.byKey(const Key('requirement_card_p1-rif'));
      expect(
        find.descendant(of: rif, matching: find.text('Disponible')),
        findsWidgets,
      );
      expect(
        find.descendant(of: rif, matching: find.text('Vigente')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('requirement_card_p2-islr')),
          matching: find.text('Vigente'),
        ),
        findsWidgets,
      );
    });

    testWidgets('un requerimiento con aviso muestra el aviso ámbar', (
      tester,
    ) async {
      await pumpScreen(tester, const TaxPortfolioScreen());

      expect(
        find.descendant(
          of: find.byKey(const Key('requirement_card_p3-identidad')),
          matching: find.text('La validación de tu cédula vence el 30/08/2026'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('bajo el 100 % el certificado dice Cumplimiento incompleto', (
      tester,
    ) async {
      var opened = false;
      await pumpScreen(
        tester,
        TaxPortfolioScreen(onCertificate: () => opened = true),
      );

      final button = find.byKey(const Key('portfolio_certificate_button'));
      await tester.scrollUntilVisible(button, 200);
      expect(find.text('Cumplimiento incompleto'), findsOneWidget);
      await tester.tap(button);
      expect(opened, isFalse);
    });

    testWidgets('al 100 % Generar certificado QR avisa', (tester) async {
      var opened = false;
      await pumpScreen(
        tester,
        TaxPortfolioScreen(onCertificate: () => opened = true),
        repository: _ScriptedRepository(
          billboard: const Success(TaxBillboard(due: [], paid: [])),
          portfolioResult: Success(_fullPortfolio),
        ),
      );

      expect(find.text('100 %'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generar certificado QR'),
        200,
      );
      await tester.tap(find.text('Generar certificado QR'));
      expect(opened, isTrue);
    });

    testWidgets('Exportar arma el pdf con el porcentaje y cada requerimiento', (
      tester,
    ) async {
      final built = <DocumentPdf>[];
      await pumpScreen(tester, const TaxPortfolioScreen(), builtDocs: built);

      await tester.tap(find.text('Exportar'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));

      final doc = built.single;
      expect(doc.title, 'Mi cartelera fiscal');
      expect(doc.fileName, 'mi-cartelera-fiscal');
      expect(doc.rows.first, (
        'Estado de cumplimiento',
        '67 %, 2 de 3 cumplidos',
      ));
      expect(doc.rows, hasLength(1 + 5));
      expect(
        doc.rows,
        contains(('Grupo 1: Certificado de RIF actualizado', 'Disponible')),
      );
    });

    testWidgets('Compartir manda el resumen', (tester) async {
      final share = _Share();
      await pumpScreen(tester, const TaxPortfolioScreen(), share: share);

      await tester.tap(find.text('Compartir'));
      await tester.pump();

      expect(
        share.texts.single,
        'Mariana Salas (V000000010): 67 % de cumplimiento, 2 de 3 '
        'requerimientos obligatorios.',
      );
    });

    testWidgets('tocar un requerimiento avisa con su id', (tester) async {
      String? opened;
      await pumpScreen(
        tester,
        TaxPortfolioScreen(onRequirement: (id) => opened = id),
      );

      await tester.tap(find.byKey(const Key('requirement_card_p1-rif')));
      await tester.pumpAndSettle();

      expect(opened, 'p1-rif');
    });
  });

  group('RequirementDetailScreen', () {
    testWidgets('muestra detalles, documentos, Descargar y Compartir', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const RequirementDetailScreen(requirementId: 'p3-identidad'),
      );

      expect(find.text('Grupo 3'), findsOneWidget);
      expect(find.text('Documento de identidad vigente'), findsOneWidget);
      expect(find.text('Vence pronto'), findsWidgets);
      expect(
        find.text('La validación de tu cédula vence el 30/08/2026'),
        findsOneWidget,
      );
      expect(find.text('Detalles del cumplimiento'), findsOneWidget);
      expect(find.text('Documentos (2)'), findsOneWidget);
      expect(find.text('Cédula validada con el SAIME'), findsOneWidget);
      expect(find.text('Descargar'), findsOneWidget);
      expect(find.text('Compartir'), findsOneWidget);
    });

    testWidgets('Descargar arma el pdf del requerimiento', (tester) async {
      final built = <DocumentPdf>[];
      await pumpScreen(
        tester,
        const RequirementDetailScreen(requirementId: 'p3-identidad'),
        builtDocs: built,
      );

      await tester.scrollUntilVisible(find.text('Descargar'), 200);
      await tester.tap(find.text('Descargar'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));

      expect(built.single.fileName, 'requerimiento-p3-identidad');
      expect(built.single.rows.first, ('Estado', 'Vence pronto'));
    });

    testWidgets('un requerimiento que no aplica explica por qué', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const RequirementDetailScreen(requirementId: 'p5-facturacion'),
      );

      expect(
        find.text('Tu RIF personal no tiene actividad económica registrada'),
        findsOneWidget,
      );
      expect(
        find.text('Este requerimiento no aplica a tu perfil fiscal actual.'),
        findsOneWidget,
      );
      expect(find.text('Descargar'), findsNothing);
      expect(find.textContaining('Documentos ('), findsNothing);
    });

    testWidgets('un id inexistente no deja la pantalla en blanco', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const RequirementDetailScreen(requirementId: 'no-existe'),
      );

      expect(find.text('No encontramos este requerimiento'), findsOneWidget);
    });
  });

  group('ObligationDetailScreen', () {
    testWidgets('muestra tipo, titulo, descripcion y las cuatro filas', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'islr-estimada-2025'),
      );

      expect(find.text('Declaración'), findsOneWidget);
      expect(find.text('ISLR — Estimada 2025'), findsOneWidget);
      expect(find.textContaining('Declaración estimada de Impuesto'), findsOne);
      expect(find.text('Detalles'), findsOneWidget);
      for (final (label, value) in [
        ('Fecha límite', '30/09/2025'),
        ('Prioridad', 'Media'),
        ('Estado', 'Pendiente'),
        ('Monto estimado', 'Bs. 12.800,00'),
      ]) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(value), findsOneWidget);
      }
    });

    testWidgets('el beneficio va en una alerta verde', (tester) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'islr-estimada-2025'),
      );

      expect(find.text('Beneficio por cumplimiento temprano'), findsOneWidget);
      expect(find.text('Sin recargo si paga antes del 15/09'), findsOneWidget);
    });

    testWidgets('sin beneficio no hay alerta', (tester) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'acta-asamblea'),
      );

      expect(find.text('Beneficio por cumplimiento temprano'), findsNothing);
    });

    testWidgets('no ofrece Resolver ahora: el wallet fiscal no existe', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(
          obligationId: 'retencion-iva-julio-2025',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resolver ahora'), findsNothing);
    });

    testWidgets('no ofrece un recordatorio que no avisaría', (tester) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'islr-estimada-2025'),
      );

      expect(find.text('Configurar recordatorio'), findsNothing);
      expect(find.textContaining('Te avisaremos'), findsNothing);
    });

    testWidgets('un id inexistente no deja la pantalla en blanco', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const RequirementDetailScreen(requirementId: 'no-existe'),
      );

      expect(find.text('No encontramos este requerimiento'), findsOneWidget);
    });
  });

  group('ObligationDetailScreen', () {
    testWidgets('muestra tipo, titulo, descripcion y las cuatro filas', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'islr-estimada-2025'),
      );

      expect(find.text('Declaración'), findsOneWidget);
      expect(find.text('ISLR — Estimada 2025'), findsOneWidget);
      expect(find.textContaining('Declaración estimada de Impuesto'), findsOne);
      expect(find.text('Detalles'), findsOneWidget);
      for (final (label, value) in [
        ('Fecha límite', '30/09/2025'),
        ('Prioridad', 'Media'),
        ('Estado', 'Pendiente'),
        ('Monto estimado', 'Bs. 12.800,00'),
      ]) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(value), findsOneWidget);
      }
    });

    testWidgets('el beneficio va en una alerta verde', (tester) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'islr-estimada-2025'),
      );

      expect(find.text('Beneficio por cumplimiento temprano'), findsOneWidget);
      expect(find.text('Sin recargo si paga antes del 15/09'), findsOneWidget);
    });

    testWidgets('sin beneficio no hay alerta', (tester) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'acta-asamblea'),
      );

      expect(find.text('Beneficio por cumplimiento temprano'), findsNothing);
    });

    testWidgets('no ofrece Resolver ahora: el wallet fiscal no existe', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(
          obligationId: 'retencion-iva-julio-2025',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resolver ahora'), findsNothing);
    });

    testWidgets('un id inexistente no deja la pantalla en blanco', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: 'no-existe'),
      );

      expect(find.text('No encontramos esta obligación'), findsOneWidget);
    });
  });

  group('detalle de la cartelera real', () {
    testWidgets('una vencida dice Vencida, sin prioridad ni recordatorio', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: _overdueId),
        repository: _withBillboard,
      );

      expect(find.text('ISLR'), findsOneWidget);
      expect(find.text('ISLR estimada — Período octubre 2026'), findsOne);
      expect(
        find.text('Pago del ISLR estimada de octubre 2026, ya declarado.'),
        findsOneWidget,
      );
      expect(find.text('Fecha límite'), findsOneWidget);
      expect(find.text('15/10/2026'), findsOneWidget);
      expect(find.text('Estado'), findsOneWidget);
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.text('Prioridad'), findsNothing);
      expect(find.text('Monto'), findsOneWidget);
      expect(find.text('Monto estimado'), findsNothing);
      expect(find.text('Bs. 1.250,00'), findsOneWidget);
      expect(find.text('Configurar recordatorio'), findsNothing);
    });

    testWidgets('una proxima sin declarar lleva prioridad', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ObligationDetailScreen(obligationId: _upcomingId),
        repository: _withBillboard,
      );

      expect(
        find.text('Declaración y pago del IVA de octubre 2026.'),
        findsOneWidget,
      );
      expect(find.text('Prioridad'), findsOneWidget);
      expect(find.text('Alta'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Monto'), findsNothing);
      expect(find.text('Configurar recordatorio'), findsNothing);
    });
  });

  group('responsive', () {
    const cases = <String, Widget>{
      'PortfolioScreen': PortfolioScreen(actions: []),
      'TaxPortfolioScreen': TaxPortfolioScreen(),
      'RequirementDetailScreen': RequirementDetailScreen(
        requirementId: 'p3-identidad',
      ),
      'ObligationDetailScreen': ObligationDetailScreen(
        obligationId: 'islr-estimada-2025',
      ),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }

    // PortfolioScreen es pestaña del shell: la barra inferior consume el inset.
    for (final entry in cases.entries.where(
      (e) => e.key != 'PortfolioScreen',
    )) {
      testWidgets('${entry.key} no queda bajo la barra de navegación', (
        tester,
      ) async {
        simulateNavigationBar(tester);
        await pumpScreen(
          tester,
          entry.value,
          surfaceSize: const Size(360, 640),
        );

        expectListsClearNavigationBar(tester);
      });
    }

    const billboardCases = <String, Widget>{
      'PortfolioScreen': PortfolioScreen(actions: [], today: _guideToday),
      'ObligationDetailScreen': ObligationDetailScreen(
        obligationId: _overdueId,
      ),
    };

    for (final entry in billboardCases.entries) {
      testWidgets(
        '${entry.key} con la cartelera real entra en 320px con tipografía al '
        '160%',
        (tester) async {
          await pumpScreen(
            tester,
            entry.value,
            textScale: 1.6,
            surfaceSize: const Size(320, 900),
            repository: _withBillboard,
          );

          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('ComplianceCertificateScreen', () {
    _ScriptedRepository complete() => _ScriptedRepository(
      billboard: const Success(TaxBillboard(due: [], paid: [])),
      portfolioResult: Success(_fullPortfolio),
    );

    testWidgets('con el 100 % muestra el QR, las fechas y descargar', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        ComplianceCertificateScreen(today: DateTime(2026, 11, 4)),
        repository: complete(),
      );
      await tester.pumpAndSettle();

      expect(find.byType(VerificationQr), findsOneWidget);
      expect(find.text('Vigente hasta el 04/02/2027'), findsOneWidget);
      expect(find.text('CC-2026-007731'), findsOneWidget);
      expect(find.text('04/11/2026'), findsOneWidget);
      expect(find.byType(DownloadButton), findsOneWidget);
      expect(find.byType(ShareButton), findsOneWidget);
    });

    testWidgets('sin el 100 %, un enlace directo no lo muestra', (
      tester,
    ) async {
      await pumpScreen(tester, const ComplianceCertificateScreen());
      await tester.pumpAndSettle();

      expect(find.byType(VerificationQr), findsNothing);
      expect(find.byType(DownloadButton), findsNothing);
      expect(find.text('Tu cartelera aún no está completa'), findsOneWidget);
    });

    testWidgets('el PDF lleva el QR', (tester) async {
      final docs = <DocumentPdf>[];
      await pumpScreen(
        tester,
        const ComplianceCertificateScreen(),
        repository: complete(),
        builtDocs: docs,
      );
      await tester.pumpAndSettle();

      final button = tester.widget<DownloadButton>(find.byType(DownloadButton));
      expect(button.doc.qrData, contains('CC-2026-007731'));
    });

    testWidgets('entra en 320px con tipografía al 160%', (tester) async {
      await pumpScreen(
        tester,
        const ComplianceCertificateScreen(),
        repository: complete(),
        textScale: 1.6,
        surfaceSize: const Size(320, 640),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
