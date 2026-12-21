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
import 'package:seniat/features/invoicing/data/declarations_api.dart';
import 'package:seniat/features/invoicing/data/dtos/vat_declaration_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/form35_declaration_card.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

import '../../support/fake_signing_key_service.dart';
import 'declarations_test_support.dart';

class _MockDio extends Mock implements Dio {}

final _declaration = VatDeclaration(
  id: 'f-1',
  period: '202610',
  status: VatDeclarationStatus.pendingPayment,
  amountCents: 2160000,
  submittedAt: DateTime(2026, 11, 3),
  formNumber: '35-202610-1-000001',
);

const _account = InvoicingAccount(
  taxId: 'J401234567',
  name: 'MANUFACTURAS ARAGUA C.A.',
);

const _ready = WithholdingDeclarationState(
  period: '202610',
  fortnight: Fortnight.first,
  voucherCount: 3,
  withheldCents: 2160000,
  canPresent: true,
);

void main() {
  group('la intencion que se firma', () {
    test('lleva forma, mes, quincena, comprobantes, monto, tipo y llave', () {
      expect(
        withholdingDeclarationSigningIntent(
          period: '202610',
          fortnight: Fortnight.second,
          voucherCount: 3,
          withheldCents: 2160000,
          substitute: false,
          idempotencyKey: 'k-1',
        ),
        'DECLARACION_RETENCIONES\nforma=35\nperiodo=202610\nquincena=2\n'
        'comprobantes=3\nmonto=2160000\nsustitutiva=false\nllave=k-1',
      );
    });

    test('otra quincena firma otro texto', () {
      String intent(Fortnight f) => withholdingDeclarationSigningIntent(
        period: '202610',
        fortnight: f,
        voucherCount: 1,
        withheldCents: 1,
        substitute: false,
        idempotencyKey: 'k',
      );

      expect(intent(Fortnight.first), isNot(intent(Fortnight.second)));
    });
  });

  group('los fallos al presentar la forma 35', () {
    String message(String code) => withholdingDeclarationFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los de la quincena se explican', () {
      expect(message('QUINCENA_NO_TERMINADA'), contains('quincena'));
      expect(message('SIN_COMPROBANTES'), contains('No hay comprobantes'));
      expect(message('MONTO_DESACTUALIZADO'), contains('comprobantes'));
      expect(message('DECLARACION_YA_PRESENTADA'), contains('forma 35'));
    });

    test('los de la firma caen en los del IVA y el resto sale tal cual', () {
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
      expect(message('OTRO'), 'del core');
    });
  });

  test('VatDeclarationDto.withholdings lee el resumen y la declaracion', () {
    final state = VatDeclarationDto.withholdings(
      {
        'periodo': '202610',
        'quincena': 1,
        'comprobantes': 3,
        'totalRetenido': 21600,
        'declaracion': {
          'id': 'f-1',
          'periodo': '202610',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 21600,
          'fechaPresentacion': '2026-11-03T10:00:00-04:00',
        },
        'puedePresentar': false,
        'puedeSustituir': true,
      },
      '202610',
      Fortnight.first,
    );

    expect(state.voucherCount, 3);
    expect(state.withheldCents, 2160000);
    expect(state.declaration!.status, VatDeclarationStatus.pendingPayment);
    expect(state.canSubstitute, isTrue);
  });

  group('DeclarationsApi forma 35', () {
    late _MockDio dio;
    late DeclarationsApi api;

    setUp(() {
      dio = _MockDio();
      api = DeclarationsApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: DeclarationPaths.withholdings),
    );

    test('consulta la quincena del mes', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.withholdings,
          queryParameters: {'periodo': '202610', 'quincena': 2},
        ),
      ).thenAnswer(
        (_) async => ok({'comprobantes': 2, 'puedePresentar': true}),
      );

      final result = await api.withholdings('202610', Fortnight.second);

      final state = (result as Success<WithholdingDeclarationState?>).value!;
      expect(state.voucherCount, 2);
      expect(state.fortnight, Fortnight.second);
    });

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: DeclarationPaths.withholdings);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.withholdings,
          queryParameters: {'periodo': '202610', 'quincena': 1},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.withholdings('202610', Fortnight.first);

      expect((result as Success<WithholdingDeclarationState?>).value, isNull);
    });

    test('presenta con cifras, clave y llave de idempotencia', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.withholdings,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => ok({
          'id': 'f-1',
          'periodo': '202610',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 21600,
          'fechaPresentacion': '2026-11-03T10:00:00-04:00',
        }),
      );

      final result = await api.presentWithholdings(
        period: '202610',
        fortnight: Fortnight.first,
        voucherCount: 3,
        withheldCents: 2160000,
        substitute: false,
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: 'k-1',
      );

      expect((result as Success<VatDeclaration>).value.id, 'f-1');
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.withholdings,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      expect(captured[0], {
        'periodo': '202610',
        'quincena': 1,
        'comprobantes': 3,
        'montoRetenido': 21600.0,
        'sustitutiva': false,
        'pin': 'Clave-123',
      });
      expect(
        (captured[1] as Options).headers,
        containsPair('Idempotency-Key', 'k-1'),
      );
    });
  });

  group('WithholdingDeclarationNotifier', () {
    late FakeDeclarations repository;
    late ProviderContainer container;

    setUp(() {
      repository = FakeDeclarations()..currentWithholdings = _ready;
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
      container.listen(
        withholdingDeclarationProvider('202610', Fortnight.first),
        (_, _) {},
      );
    });

    Future<SignResult> present({int count = 3, int cents = 2160000}) =>
        container
            .read(
              withholdingDeclarationProvider(
                '202610',
                Fortnight.first,
              ).notifier,
            )
            .present(voucherCount: count, withheldCents: cents, key: 'Clave');

    test('presentar deja la declaracion y conserva las cifras', () async {
      await container.read(
        withholdingDeclarationProvider('202610', Fortnight.first).future,
      );
      repository.answers.add(Success(_declaration));

      final result = await present();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.single['voucherCount'], 3);
      expect(repository.calls.single['withheldCents'], 2160000);
      expect(repository.calls.single['fortnight'], Fortnight.first);
      final state = container
          .read(withholdingDeclarationProvider('202610', Fortnight.first))
          .value!;
      expect(state.declaration!.formNumber, '35-202610-1-000001');
      expect(state.voucherCount, 3);
      expect(state.justPresented, isTrue);
    });

    test('un reintento reusa la llave; otras cifras estrenan otra', () async {
      await container.read(
        withholdingDeclarationProvider('202610', Fortnight.first).future,
      );
      const wrong = ValidationFailure(message: 'x', code: 'PIN_INVALIDO');
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      await present();
      await present();
      await present(count: 4);

      final used = [for (final c in repository.calls) c['idempotencyKey']];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test('MONTO_DESACTUALIZADO se explica en palabras del agente', () async {
      await container.read(
        withholdingDeclarationProvider('202610', Fortnight.first).future,
      );
      repository.answers.add(
        const Error(
          ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
        ),
      );

      final result = await present();

      expect((result as SignFailed).message, contains('comprobantes'));
    });
  });

  group('Form35DeclarationCard', () {
    late FakeDeclarations repository;

    Future<void> pump(WidgetTester tester, {bool agent = true}) async {
      tester.view.physicalSize = const Size(400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => false),
          signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          declarationsRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
          isWithholdingAgentProvider.overrideWith((ref) async => agent),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Form35DeclarationCard(period: '202610'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() => repository = FakeDeclarations());

    testWidgets('quien no es agente no la ve', (tester) async {
      repository.currentWithholdings = _ready;
      await pump(tester, agent: false);

      expect(find.byKey(const Key('form35_declaration_card')), findsNothing);
    });

    testWidgets('muestra comprobantes y total, y firma con esas cifras', (
      tester,
    ) async {
      repository
        ..currentWithholdings = _ready
        ..answers.add(Success(_declaration));
      await pump(tester);

      expect(find.byKey(const Key('form35_declaration_facts')), findsOne);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Bs. 21.600,00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('form35_declaration_present')));
      await tester.pumpAndSettle();
      expect(find.text('Firmar la forma 35'), findsOneWidget);
      expect(find.text('Retenciones de IVA · forma 35'), findsOneWidget);
      expect(find.text('1 al 15'), findsWidgets);

      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('form35_declaration_presented')), findsOne);
      expect(find.text('Pendiente de pago'), findsOneWidget);
      expect(find.byKey(const Key('form35_declaration_present')), findsNothing);
      expect(repository.calls.single['withheldCents'], 2160000);
    });

    testWidgets('si no se puede, dice por que y no ofrece firmar', (
      tester,
    ) async {
      repository.currentWithholdings = const WithholdingDeclarationState(
        period: '202610',
        fortnight: Fortnight.first,
        reason: 'La quincena todavía no termina.',
      );
      await pump(tester);

      expect(find.text('La quincena todavía no termina.'), findsOneWidget);
      expect(find.byKey(const Key('form35_declaration_present')), findsNothing);
    });

    testWidgets('cambiar de quincena pide la otra', (tester) async {
      repository.currentWithholdings = _ready;
      await pump(tester);

      await tester.tap(find.byKey(const Key('form35_declaration_choice_2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('form35_declaration_card')), findsOneWidget);
      expect(find.byKey(const Key('form35_declaration_facts')), findsOneWidget);
    });

    testWidgets('presentada ofrece sustituir solo si el core deja', (
      tester,
    ) async {
      repository.currentWithholdings = WithholdingDeclarationState(
        period: '202610',
        fortnight: Fortnight.first,
        voucherCount: 3,
        withheldCents: 2160000,
        declaration: _declaration,
        canSubstitute: true,
      );
      await pump(tester);

      expect(find.byKey(const Key('form35_declaration_present')), findsNothing);
      expect(
        find.byKey(const Key('form35_declaration_substitute')),
        findsOneWidget,
      );
    });
  });
}
