import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/invoicing/data/declarations_api.dart';
import 'package:seniat/features/invoicing/data/dtos/vat_declaration_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/dpp_declaration_screen.dart';

import '../../support/fake_signing_key_service.dart';
import 'declarations_test_support.dart';

class _MockDio extends Mock implements Dio {}

final _declaration = VatDeclaration(
  id: 'g-1',
  period: '202611',
  status: VatDeclarationStatus.pendingPayment,
  amountCents: 219059,
  submittedAt: DateTime(2026, 12, 19),
  formNumber: '99019-202611-000001',
);

const _calculation = DppCalculation(
  currency: 'USD',
  minimumWageForeign: 130,
  exchangeRate: 62.41,
  employees: 3,
  minimumBaseCents: 2433990,
  taxableBaseCents: 2433990,
  ratePercent: 9,
  taxCents: 219059,
);

const _ready = DppDeclarationState(period: '202611', canPresent: true);

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA SALAS');

final _now = DateTime(2026, 12, 19);

void main() {
  group('los meses que se ofrecen', () {
    test('son los anteriores al actual, del mas reciente al mas antiguo', () {
      expect(dppPeriods(DateTime(2026, 12, 19), count: 3), [
        '202611',
        '202610',
        '202609',
      ]);
    });

    test('cruzan el cambio de año', () {
      expect(dppPeriods(DateTime(2027, 2), count: 3), [
        '202701',
        '202612',
        '202611',
      ]);
    });
  });

  group('la intencion que se firma', () {
    String intent({int? salaries, int cents = 219059}) =>
        dppDeclarationSigningIntent(
          period: '202611',
          employees: 3,
          declaredSalariesCents: salaries,
          taxCents: cents,
          idempotencyKey: 'k-1',
        );

    test('lleva mes, empleados, sueldos (o vacio), impuesto y llave', () {
      expect(
        intent(),
        'DECLARACION_DPP\nforma=99019\nperiodo=202611\nempleados=3\n'
        'sueldos=\nimpuesto=219059\nllave=k-1',
      );
      expect(intent(salaries: 5000000), contains('sueldos=5000000'));
    });

    test('otro impuesto es otro texto', () {
      expect(intent(cents: 1), isNot(intent()));
    });
  });

  group('los fallos al presentar el aporte DPP', () {
    String message(String code) => dppDeclarationFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los del DPP se explican', () {
      expect(message('MES_NO_TERMINADO'), contains('todavía no termina'));
      expect(message('IMPUESTO_MENOR_AL_MINIMO'), contains('Bs. 1'));
      expect(message('MONTO_DESACTUALIZADO'), contains('calcular'));
      expect(message('DECLARACION_YA_PRESENTADA'), contains('ya tiene'));
    });

    test('los de la firma caen en los del IVA y el resto sale tal cual', () {
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
      expect(message('OTRO'), 'del core');
    });
  });

  group('VatDeclarationDto DPP', () {
    test('lee el estado del mes', () {
      final state = VatDeclarationDto.dpp({
        'periodo': '202611',
        'puedePresentar': true,
        'extemporanea': true,
      }, '202611');

      expect(state.canPresent, isTrue);
      expect(state.late, isTrue);
      expect(state.declaration, isNull);
    });

    test('lee el calculo con sueldos y motivo', () {
      final calculation = VatDeclarationDto.dppCalculation({
        'moneda': 'USD',
        'salarioMinimoDivisa': 130,
        'tasaCambio': 62.41,
        'numeroEmpleados': 3,
        'baseMinima': 24339.9,
        'sueldosDeclarados': 50000,
        'baseImponible': 50000,
        'alicuota': 9,
        'impuesto': 4500,
        'motivo': 'x',
      });

      expect(calculation.minimumBaseCents, 2433990);
      expect(calculation.declaredSalariesCents, 5000000);
      expect(calculation.taxCents, 450000);
      expect(calculation.reason, 'x');
    });
  });

  group('DeclarationsApi DPP', () {
    late _MockDio dio;
    late DeclarationsApi api;

    setUp(() {
      dio = _MockDio();
      api = DeclarationsApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: DeclarationPaths.dpp),
    );

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: DeclarationPaths.dpp);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.dpp,
          queryParameters: {'periodo': '202611'},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.dpp('202611');

      expect((result as Success<DppDeclarationState?>).value, isNull);
    });

    test('un mes con formato raro no sale a la red', () async {
      final result = await api.dpp('2026-11');

      expect(result, isA<Error<DppDeclarationState?>>());
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });

    test('calcula con empleados y, si se dan, sueldos en bolivares', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.dppCalculation,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => ok({
          'moneda': 'USD',
          'salarioMinimoDivisa': 130,
          'tasaCambio': 62.41,
          'numeroEmpleados': 3,
          'baseMinima': 24339.9,
          'baseImponible': 24339.9,
          'alicuota': 9,
          'impuesto': 2190.59,
        }),
      );

      final result = await api.calculateDpp(
        period: '202611',
        employees: 3,
        declaredSalariesCents: 5000000,
      );

      expect((result as Success<DppCalculation>).value.taxCents, 219059);
      final data = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.dppCalculation,
          data: captureAny(named: 'data'),
        ),
      ).captured.single;
      expect(data, {
        'periodo': '202611',
        'numeroEmpleados': 3,
        'sueldosDeclarados': 50000.0,
      });
    });

    test('presenta con cifras, clave y llave de idempotencia', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.dpp,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => ok({
          'id': 'g-1',
          'periodo': '202611',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 2190.59,
          'fechaPresentacion': '2026-12-19T10:00:00-04:00',
        }),
      );

      final result = await api.presentDpp(
        period: '202611',
        employees: 3,
        declaredSalariesCents: null,
        taxCents: 219059,
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: 'k-1',
      );

      expect((result as Success<VatDeclaration>).value.id, 'g-1');
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.dpp,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      expect(captured[0], {
        'periodo': '202611',
        'numeroEmpleados': 3,
        'impuesto': 2190.59,
        'pin': 'Clave-123',
      });
      expect(
        (captured[1] as Options).headers,
        containsPair('Idempotency-Key', 'k-1'),
      );
    });
  });

  group('DppDeclarationNotifier', () {
    late FakeDeclarations repository;
    late ProviderContainer container;

    setUp(() {
      repository = FakeDeclarations()..currentDpp = _ready;
      container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => false),
          signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          declarationsRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
        ],
      );
      addTearDown(container.dispose);
      container.listen(dppDeclarationProvider('202611'), (_, _) {});
    });

    Future<SignResult> present({int cents = 219059}) => container
        .read(dppDeclarationProvider('202611').notifier)
        .present(
          employees: 3,
          declaredSalariesCents: null,
          taxCents: cents,
          key: 'Clave',
        );

    test('presentar deja la declaracion en el estado', () async {
      await container.read(dppDeclarationProvider('202611').future);
      repository.answers.add(Success(_declaration));

      final result = await present();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.single['taxCents'], 219059);
      final state = container.read(dppDeclarationProvider('202611')).value!;
      expect(state.declaration!.formNumber, '99019-202611-000001');
      expect(state.justPresented, isTrue);
    });

    test('un reintento reusa la llave; otro impuesto estrena otra', () async {
      await container.read(dppDeclarationProvider('202611').future);
      const wrong = ValidationFailure(message: 'x', code: 'PIN_INVALIDO');
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      await present();
      await present();
      await present(cents: 100);

      final used = [for (final c in repository.calls) c['idempotencyKey']];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test(
      'MONTO_DESACTUALIZADO se explica en palabras del contribuyente',
      () async {
        await container.read(dppDeclarationProvider('202611').future);
        repository.answers.add(
          const Error(
            ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
          ),
        );

        final result = await present();

        expect((result as SignFailed).message, contains('calcular'));
      },
    );

    test('dppAvailable es true solo si el core responde', () async {
      expect(await container.read(dppAvailableProvider.future), isTrue);
    });
  });

  group('DppDeclarationScreen', () {
    late FakeDeclarations repository;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => false),
          signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          declarationsRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: DppDeclarationScreen(now: () => _now),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    setUp(() => repository = FakeDeclarations());

    testWidgets('sin servicio en el core lo dice', (tester) async {
      await pump(tester);

      expect(find.byKey(const Key('dpp_unavailable')), findsOneWidget);
      expect(find.text('Retención de IVA'), findsNothing);
    });

    testWidgets('empleados, calculo del core y firma', (tester) async {
      repository
        ..currentDpp = _ready
        ..dppResult = _calculation
        ..answers.add(Success(_declaration));
      await pump(tester);
      expect(find.byKey(const Key('dpp_calculate')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('dpp_employees')), '3');
      await tester.pumpAndSettle();
      await tap(tester, 'dpp_calculate');

      expect(find.byKey(const Key('dpp_calculation')), findsOneWidget);
      expect(find.text('Bs. 2.190,59'), findsOneWidget);
      expect(find.text('9 %'), findsOneWidget);
      expect(
        repository.calls.where((c) => c['calc'] == true).single['employees'],
        3,
      );

      await tap(tester, 'dpp_present');
      expect(
        find.text('Firmar la declaración del aporte DPP'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dpp_presented')), findsOneWidget);
      expect(find.text('Pendiente de pago'), findsOneWidget);
      expect(
        repository.calls.where((c) => c['calc'] != true).single['taxCents'],
        219059,
      );
    });

    testWidgets('editar los empleados oculta el calculo viejo', (tester) async {
      repository
        ..currentDpp = _ready
        ..dppResult = _calculation;
      await pump(tester);
      await tester.enterText(find.byKey(const Key('dpp_employees')), '3');
      await tester.pumpAndSettle();
      await tap(tester, 'dpp_calculate');
      expect(find.byKey(const Key('dpp_calculation')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('dpp_employees')), '4');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dpp_calculation')), findsNothing);
    });

    testWidgets('sin empleados no se puede calcular', (tester) async {
      repository.currentDpp = _ready;
      await pump(tester);

      final button = tester.widget<AppButton>(
        find.byKey(const Key('dpp_calculate')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('si el core dice que no, lo explica y no pide nada', (
      tester,
    ) async {
      repository.currentDpp = const DppDeclarationState(
        period: '202611',
        reason: 'El mes todavía no termina.',
      );
      await pump(tester);

      expect(find.text('El mes todavía no termina.'), findsOneWidget);
      expect(find.byKey(const Key('dpp_employees')), findsNothing);
    });

    testWidgets('un calculo con motivo no deja firmar', (tester) async {
      repository
        ..currentDpp = _ready
        ..dppResult = const DppCalculation(
          currency: 'USD',
          minimumWageForeign: 130,
          exchangeRate: 62.41,
          employees: 1,
          minimumBaseCents: 1,
          taxableBaseCents: 1,
          ratePercent: 9,
          taxCents: 0,
          reason: 'El monto a pagar debe ser al menos Bs. 1.',
        );
      await pump(tester);
      await tester.enterText(find.byKey(const Key('dpp_employees')), '1');
      await tester.pumpAndSettle();
      await tap(tester, 'dpp_calculate');

      expect(find.byKey(const Key('dpp_calculation_reason')), findsOneWidget);
      expect(find.byKey(const Key('dpp_present')), findsNothing);
    });

    testWidgets('un mes extemporaneo lo avisa', (tester) async {
      repository.currentDpp = const DppDeclarationState(
        period: '202611',
        canPresent: true,
        late: true,
      );
      await pump(tester);

      expect(find.byKey(const Key('dpp_late')), findsOneWidget);
    });

    testWidgets('un mes ya presentado muestra la planilla', (tester) async {
      repository.currentDpp = DppDeclarationState(
        period: '202611',
        declaration: _declaration,
      );
      await pump(tester);

      expect(find.byKey(const Key('dpp_facts')), findsOneWidget);
      expect(find.text('99019-202611-000001'), findsOneWidget);
      expect(find.byKey(const Key('dpp_employees')), findsNothing);
    });
  });
}
