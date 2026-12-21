import 'dart:convert';
import 'dart:typed_data';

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
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/vat_declaration_card.dart';

import '../../support/fake_signing_key_service.dart';
import 'declarations_test_support.dart';

class _MockDio extends Mock implements Dio {}

final _declaration = VatDeclaration(
  id: 'd-1',
  period: '202610',
  status: VatDeclarationStatus.pendingPayment,
  amountCents: 17457128,
  submittedAt: DateTime(2026, 11, 5),
  formNumber: '99030-202610-000001',
);

const _form = Forma99030(period: '202610', boxes: {90: 17457128});

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA SALAS');

const _deviceKey = 'seniat_invoicing_V123456789_0123456789abcdef_k1';

void main() {
  group('la intencion que se firma', () {
    test('lleva forma, mes, monto en centimos, tipo y llave', () {
      expect(
        vatDeclarationSigningIntent(
          period: '202610',
          amountCents: 17457128,
          substitute: false,
          idempotencyKey: 'k-1',
        ),
        'DECLARACION_IVA\nforma=99030\nperiodo=202610\nmonto=17457128\n'
        'sustitutiva=false\nllave=k-1',
      );
    });

    test('una sustitutiva firma otro texto', () {
      String intent({required bool substitute}) => vatDeclarationSigningIntent(
        period: '202610',
        amountCents: 100,
        substitute: substitute,
        idempotencyKey: 'k',
      );

      expect(intent(substitute: true), isNot(intent(substitute: false)));
    });
  });

  group('los fallos al presentar', () {
    String message(String code) => vatDeclarationFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los codigos conocidos se explican', () {
      expect(message('PERIODO_NO_TERMINADO'), contains('todavía no termina'));
      expect(message('MONTO_DESACTUALIZADO'), contains('libros cambiaron'));
      expect(message('DECLARACION_YA_PRESENTADA'), contains('ya tiene'));
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
    });

    test('uno desconocido sale con el texto del core', () {
      expect(message('OTRO'), 'del core');
    });
  });

  group('VatDeclarationDto', () {
    test('lee el estado con la declaracion vigente', () {
      final state = VatDeclarationDto.state({
        'periodo': '202610',
        'declaracion': {
          'id': 'd-1',
          'periodo': '202610',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 174571.28,
          'fechaPresentacion': '2026-11-05T10:00:00-04:00',
          'numeroPlanilla': '99030-202610-000001',
          'sustitutiva': true,
        },
        'puedePresentar': false,
        'puedeSustituir': true,
        'motivo': null,
      }, '202610');

      expect(state.canSubstitute, isTrue);
      expect(state.canPresent, isFalse);
      final declaration = state.declaration!;
      expect(declaration.amountCents, 17457128);
      expect(declaration.status, VatDeclarationStatus.pendingPayment);
      expect(declaration.formNumber, '99030-202610-000001');
      expect(declaration.isSubstitute, isTrue);
    });

    test('sin declaracion y con motivo', () {
      final state = VatDeclarationDto.state({
        'periodo': '202612',
        'declaracion': null,
        'puedePresentar': false,
        'motivo': 'El mes todavía no termina.',
      }, '202612');

      expect(state.declaration, isNull);
      expect(state.reason, 'El mes todavía no termina.');
    });

    test('un estado desconocido es un FormatException', () {
      expect(
        () => VatDeclarationDto.declarationOf({
          'id': 'd',
          'periodo': '202610',
          'estado': 'RARO',
          'montoAPagar': 1,
          'fechaPresentacion': '2026-11-05T10:00:00-04:00',
        }),
        throwsFormatException,
      );
    });
  });

  group('DeclarationsApi', () {
    late _MockDio dio;
    late DeclarationsApi api;

    setUp(() {
      dio = _MockDio();
      api = DeclarationsApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: DeclarationPaths.vat),
    );

    test('consulta el mes y lo devuelve', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.vat,
          queryParameters: {'periodo': '202610'},
        ),
      ).thenAnswer((_) async => ok({'puedePresentar': true}));

      final result = await api.vat('202610');

      expect((result as Success<VatDeclarationState?>).value!.canPresent, true);
    });

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: DeclarationPaths.vat);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          DeclarationPaths.vat,
          queryParameters: {'periodo': '202610'},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.vat('202610');

      expect((result as Success<VatDeclarationState?>).value, isNull);
    });

    test('un mes mal escrito no sale a la red', () async {
      final result = await api.vat('2026-10');

      expect((result as Error<VatDeclarationState?>).failure, isNotNull);
      verifyZeroInteractions(dio);
    });

    Map<String, dynamic> declarationJson() => {
      'id': 'd-1',
      'periodo': '202610',
      'estado': 'PENDIENTE_PAGO',
      'montoAPagar': 174571.28,
      'fechaPresentacion': '2026-11-05T10:00:00-04:00',
    };

    test('presenta con la clave y la llave de idempotencia', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.vat,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => ok(declarationJson()));

      final result = await api.presentVat(
        period: '202610',
        amountCents: 17457128,
        substitute: false,
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: 'k-1',
      );

      expect((result as Success<VatDeclaration>).value.id, 'd-1');
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.vat,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      expect(captured[0], {
        'periodo': '202610',
        'montoAPagar': 174571.28,
        'sustitutiva': false,
        'pin': 'Clave-123',
      });
      expect(
        (captured[1] as Options).headers,
        containsPair('Idempotency-Key', 'k-1'),
      );
    });

    test('con la firma del telefono manda firmaDispositivo', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.vat,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => ok(declarationJson()));

      await api.presentVat(
        period: '202610',
        amountCents: 100,
        substitute: true,
        authorization: const ConversionAuthorization.device('firma=='),
        idempotencyKey: 'k-2',
      );

      final body =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  DeclarationPaths.vat,
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(body['firmaDispositivo'], 'firma==');
      expect(body['sustitutiva'], isTrue);
      expect(body, isNot(contains('pin')));
    });
  });

  group('VatDeclarationNotifier', () {
    late FakeDeclarations repository;
    late FakeSigningKeyService keys;
    late ProviderContainer container;
    var hasDevice = false;

    setUp(() {
      repository = FakeDeclarations()
        ..current = const VatDeclarationState(
          period: '202610',
          canPresent: true,
        );
      keys = FakeSigningKeyService();
      hasDevice = false;
      container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => hasDevice),
          signingKeyServiceProvider.overrideWithValue(keys),
          deviceSigningKeyProvider.overrideWith((ref) async => _deviceKey),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          declarationsRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
        ],
      );
      addTearDown(container.dispose);
      container.listen(vatDeclarationProvider('202610'), (_, _) {});
    });

    Future<SignResult> present({
      int amountCents = 17457128,
      bool substitute = false,
      String key = 'Clave-123',
    }) => container
        .read(vatDeclarationProvider('202610').notifier)
        .present(amountCents: amountCents, key: key, substitute: substitute);

    test('build trae lo que dice el core', () async {
      final state = await container.read(
        vatDeclarationProvider('202610').future,
      );

      expect(state!.canPresent, isTrue);
      expect(state.declaration, isNull);
    });

    test('si el core no tiene el servicio, el estado es null', () async {
      repository.current = null;
      container.invalidate(vatDeclarationProvider('202610'));

      expect(
        await container.read(vatDeclarationProvider('202610').future),
        isNull,
      );
    });

    test('presentar con clave deja la declaracion en el estado', () async {
      await container.read(vatDeclarationProvider('202610').future);
      repository.answers.add(Success(_declaration));

      final result = await present();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.single['amountCents'], 17457128);
      expect(
        repository.calls.single['authorization'],
        const ConversionAuthorization.key('Clave-123'),
      );
      final state = container.read(vatDeclarationProvider('202610')).value!;
      expect(state.declaration!.formNumber, '99030-202610-000001');
      expect(state.justPresented, isTrue);
    });

    test('con el certificado del telefono firma la intencion', () async {
      hasDevice = true;
      await container.read(vatDeclarationProvider('202610').future);
      repository.answers.add(Success(_declaration));

      final result = await present(key: '');

      expect(result, isA<SignAccepted>());
      expect(
        repository.calls.single['authorization'],
        ConversionAuthorization.device(
          base64Encode(FakeSigningKeyService.fakeSignature),
        ),
      );
      final intent = vatDeclarationSigningIntent(
        period: '202610',
        amountCents: 17457128,
        substitute: false,
        idempotencyKey: repository.calls.single['idempotencyKey']! as String,
      );
      expect(keys.signed.single, Uint8List.fromList(utf8.encode(intent)));
      expect(keys.prompts.single.title, 'Firmar la declaración de IVA');
    });

    test('un reintento reusa la llave; otra cifra estrena otra', () async {
      await container.read(vatDeclarationProvider('202610').future);
      const wrong = ValidationFailure(
        message: 'PIN incorrecto.',
        code: 'PIN_INVALIDO',
        cause: SigningErrorDetail(attemptsLeft: 2),
      );
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      final first = await present();
      await present();
      await present(amountCents: 100);

      expect((first as SignWrongKey).attemptsLeft, 2);
      final used = [for (final c in repository.calls) c['idempotencyKey']];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test('MONTO_DESACTUALIZADO se explica y recarga', () async {
      await container.read(vatDeclarationProvider('202610').future);
      repository.answers.add(
        const Error(
          ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
        ),
      );

      final result = await present();

      expect((result as SignFailed).message, contains('libros cambiaron'));
    });
  });

  group('VatDeclarationCard', () {
    late FakeDeclarations repository;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1600);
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
                child: VatDeclarationCard(form: _form),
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

      expect(find.byKey(const Key('vat_declaration_card')), findsNothing);
    });

    testWidgets('si se puede, ofrece presentar y firma con el total', (
      tester,
    ) async {
      repository
        ..current = const VatDeclarationState(
          period: '202610',
          canPresent: true,
        )
        ..answers.add(Success(_declaration));
      await pump(tester);

      await tester.tap(find.byKey(const Key('vat_declaration_present')));
      await tester.pumpAndSettle();
      expect(find.text('Firmar la declaración'), findsOneWidget);
      expect(find.text('IVA · forma 99030'), findsOneWidget);
      expect(find.text('Octubre 2026'), findsOneWidget);
      expect(find.text('Original'), findsOneWidget);
      expect(find.textContaining('174.571,28'), findsWidgets);

      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vat_declaration_presented')), findsOne);
      expect(find.byKey(const Key('vat_declaration_facts')), findsOne);
      expect(find.text('Pendiente de pago'), findsOneWidget);
      expect(find.text('99030-202610-000001'), findsOneWidget);
      expect(find.byKey(const Key('vat_declaration_present')), findsNothing);
      expect(repository.calls.single['amountCents'], 17457128);
    });

    testWidgets('si el mes no termino, dice por que y no ofrece firmar', (
      tester,
    ) async {
      repository.current = const VatDeclarationState(
        period: '202610',
        reason: 'El mes todavía no termina.',
      );
      await pump(tester);

      expect(find.byKey(const Key('vat_declaration_reason')), findsOneWidget);
      expect(find.text('El mes todavía no termina.'), findsOneWidget);
      expect(find.byKey(const Key('vat_declaration_present')), findsNothing);
    });

    testWidgets(
      'presentada muestra su estado; sustituir solo si el core deja',
      (
        tester,
      ) async {
        repository.current = VatDeclarationState(
          period: '202610',
          declaration: _declaration,
          canSubstitute: true,
        );
        await pump(tester);

        expect(find.byKey(const Key('vat_declaration_facts')), findsOneWidget);
        expect(find.byKey(const Key('vat_declaration_present')), findsNothing);
        expect(
          find.byKey(const Key('vat_declaration_substitute')),
          findsOneWidget,
        );
      },
    );

    testWidgets('presentada sin cambios no ofrece sustituir', (tester) async {
      repository.current = VatDeclarationState(
        period: '202610',
        declaration: _declaration,
      );
      await pump(tester);

      expect(find.byKey(const Key('vat_declaration_substitute')), findsNothing);
    });
  });
}
