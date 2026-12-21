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
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/igtf_declaration_card.dart';

import '../../support/fake_signing_key_service.dart';
import 'declarations_test_support.dart';

class _MockDio extends Mock implements Dio {}

final _declaration = VatDeclaration(
  id: 'g-1',
  period: '202610',
  status: VatDeclarationStatus.pendingPayment,
  amountCents: 1155000,
  submittedAt: DateTime(2026, 11, 2),
  formNumber: '99021-202610-1-000001',
);

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA SALAS');

const _ready = IgtfDeclarationState(
  period: '202610',
  fortnight: Fortnight.first,
  items: [
    IgtfItem(
      description: 'Pagos en divisas',
      rate: 3,
      operations: 2,
      baseCents: 38500000,
    ),
  ],
  taxCents: 1155000,
  canPresent: true,
);

void main() {
  group('la intencion que se firma', () {
    test('lleva forma, mes, quincena, operaciones, impuesto, tipo y llave', () {
      expect(
        igtfDeclarationSigningIntent(
          period: '202610',
          fortnight: Fortnight.second,
          operations: 2,
          taxCents: 1155000,
          supplement: false,
          idempotencyKey: 'k-1',
        ),
        'DECLARACION_IGTF\nforma=99021\nperiodo=202610\nquincena=2\n'
        'operaciones=2\nimpuesto=1155000\ncomplementaria=false\nllave=k-1',
      );
    });

    test('una complementaria firma otro texto', () {
      String intent({required bool supplement}) => igtfDeclarationSigningIntent(
        period: '202610',
        fortnight: Fortnight.first,
        operations: 1,
        taxCents: 1,
        supplement: supplement,
        idempotencyKey: 'k',
      );

      expect(intent(supplement: true), isNot(intent(supplement: false)));
    });
  });

  group('los fallos al presentar el IGTF', () {
    String message(String code) => igtfDeclarationFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los del IGTF se explican', () {
      expect(message('QUINCENA_NO_TERMINADA'), contains('IGTF'));
      expect(message('SIN_OPERACIONES'), contains('No hay operaciones'));
      expect(message('MONTO_DESACTUALIZADO'), contains('facturas'));
      expect(message('DECLARACION_YA_PRESENTADA'), contains('IGTF'));
    });

    test('los de la firma caen en los del IVA y el resto sale tal cual', () {
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
      expect(message('OTRO'), 'del core');
    });
  });

  test('VatDeclarationDto.igtf lee los renglones y el impuesto', () {
    final state = VatDeclarationDto.igtf(
      {
        'periodo': '202610',
        'quincena': 1,
        'items': [
          {
            'descripcion': 'Pagos en divisas',
            'alicuota': 3,
            'cantidadOperaciones': 2,
            'baseImponible': 385000,
          },
        ],
        'impuesto': 11550,
        'puedePresentar': true,
        'puedeComplementar': false,
      },
      '202610',
      Fortnight.first,
    );

    expect(state.items.single.description, 'Pagos en divisas');
    expect(state.items.single.baseCents, 38500000);
    expect(state.operations, 2);
    expect(state.taxCents, 1155000);
    expect(state.canPresent, isTrue);
  });

  group('DeclarationsApi IGTF', () {
    late _MockDio dio;
    late DeclarationsApi api;

    setUp(() {
      dio = _MockDio();
      api = DeclarationsApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: DeclarationPaths.igtf),
    );

    test('consulta la quincena del mes', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.igtf,
          queryParameters: {'periodo': '202610', 'quincena': 2},
        ),
      ).thenAnswer((_) async => ok({'impuesto': 100, 'puedePresentar': true}));

      final result = await api.igtf('202610', Fortnight.second);

      final state = (result as Success<IgtfDeclarationState?>).value!;
      expect(state.taxCents, 10000);
      expect(state.fortnight, Fortnight.second);
    });

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: DeclarationPaths.igtf);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.igtf,
          queryParameters: {'periodo': '202610', 'quincena': 1},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.igtf('202610', Fortnight.first);

      expect((result as Success<IgtfDeclarationState?>).value, isNull);
    });

    test('presenta con cifras, clave y llave de idempotencia', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.igtf,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => ok({
          'id': 'g-1',
          'periodo': '202610',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 11550,
          'fechaPresentacion': '2026-11-02T10:00:00-04:00',
        }),
      );

      final result = await api.presentIgtf(
        period: '202610',
        fortnight: Fortnight.first,
        operations: 2,
        taxCents: 1155000,
        supplement: false,
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: 'k-1',
      );

      expect((result as Success<VatDeclaration>).value.id, 'g-1');
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.igtf,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      expect(captured[0], {
        'periodo': '202610',
        'quincena': 1,
        'cantidadOperaciones': 2,
        'impuesto': 11550.0,
        'complementaria': false,
        'pin': 'Clave-123',
      });
      expect(
        (captured[1] as Options).headers,
        containsPair('Idempotency-Key', 'k-1'),
      );
    });
  });

  group('IgtfDeclarationNotifier', () {
    late FakeDeclarations repository;
    late ProviderContainer container;

    setUp(() {
      repository = FakeDeclarations()..currentIgtf = _ready;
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
        igtfDeclarationProvider('202610', Fortnight.first),
        (_, _) {},
      );
    });

    Future<SignResult> present({int operations = 2, int cents = 1155000}) =>
        container
            .read(igtfDeclarationProvider('202610', Fortnight.first).notifier)
            .present(operations: operations, taxCents: cents, key: 'Clave');

    test('presentar deja la declaracion y conserva los renglones', () async {
      await container.read(
        igtfDeclarationProvider('202610', Fortnight.first).future,
      );
      repository.answers.add(Success(_declaration));

      final result = await present();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.single['operations'], 2);
      expect(repository.calls.single['taxCents'], 1155000);
      expect(repository.calls.single['supplement'], isFalse);
      final state = container
          .read(igtfDeclarationProvider('202610', Fortnight.first))
          .value!;
      expect(state.declaration!.formNumber, '99021-202610-1-000001');
      expect(state.items, hasLength(1));
      expect(state.justPresented, isTrue);
    });

    test('un reintento reusa la llave; otras cifras estrenan otra', () async {
      await container.read(
        igtfDeclarationProvider('202610', Fortnight.first).future,
      );
      const wrong = ValidationFailure(message: 'x', code: 'PIN_INVALIDO');
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      await present();
      await present();
      await present(operations: 3);

      final used = [for (final c in repository.calls) c['idempotencyKey']];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test(
      'MONTO_DESACTUALIZADO se explica en palabras del contribuyente',
      () async {
        await container.read(
          igtfDeclarationProvider('202610', Fortnight.first).future,
        );
        repository.answers.add(
          const Error(
            ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
          ),
        );

        final result = await present();

        expect((result as SignFailed).message, contains('facturas'));
      },
    );
  });

  group('IgtfDeclarationCard', () {
    late FakeDeclarations repository;

    Future<void> pump(WidgetTester tester) async {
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
                child: IgtfDeclarationCard(period: '202610'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() => repository = FakeDeclarations());

    testWidgets('sin servicio en el core no se dibuja', (tester) async {
      await pump(tester);

      expect(find.byKey(const Key('igtf_card')), findsNothing);
    });

    testWidgets('muestra los renglones y firma con esas cifras', (
      tester,
    ) async {
      repository
        ..currentIgtf = _ready
        ..answers.add(Success(_declaration));
      await pump(tester);

      expect(find.byKey(const Key('igtf_items')), findsOneWidget);
      expect(find.text('Pagos en divisas · 3 %'), findsOneWidget);
      expect(find.textContaining('2 op.'), findsOneWidget);
      expect(find.text('Bs. 11.550,00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('igtf_present')));
      await tester.pumpAndSettle();
      expect(find.text('Firmar la declaración del IGTF'), findsOneWidget);
      expect(find.text('IGTF · forma 99021'), findsWidgets);
      expect(find.text('Originaria'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('igtf_presented')), findsOneWidget);
      expect(find.text('Pendiente de pago'), findsOneWidget);
      expect(find.byKey(const Key('igtf_present')), findsNothing);
      expect(repository.calls.single['taxCents'], 1155000);
    });

    testWidgets('si no se puede, dice por que y no ofrece firmar', (
      tester,
    ) async {
      repository.currentIgtf = const IgtfDeclarationState(
        period: '202610',
        fortnight: Fortnight.first,
        reason: 'La quincena todavía no termina.',
      );
      await pump(tester);

      expect(find.text('La quincena todavía no termina.'), findsOneWidget);
      expect(find.byKey(const Key('igtf_present')), findsNothing);
    });

    testWidgets('presentada ofrece complementar solo si el core deja', (
      tester,
    ) async {
      repository.currentIgtf = IgtfDeclarationState(
        period: '202610',
        fortnight: Fortnight.first,
        taxCents: 1155000,
        declaration: _declaration,
        canSupplement: true,
      );
      await pump(tester);

      expect(find.byKey(const Key('igtf_present')), findsNothing);
      expect(find.byKey(const Key('igtf_supplement')), findsOneWidget);
    });

    testWidgets('cambiar de quincena pide la otra', (tester) async {
      repository.currentIgtf = _ready;
      await pump(tester);

      await tester.tap(find.byKey(const Key('igtf_choice_2')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('igtf_card')), findsOneWidget);
      expect(find.byKey(const Key('igtf_facts')), findsOneWidget);
    });
  });
}
