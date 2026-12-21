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
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/islr_return_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_return_form_screen.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_return_screen.dart';

import '../../support/fake_signing_key_service.dart';
import 'declarations_test_support.dart';

class _MockDio extends Mock implements Dio {}

final _declaration = VatDeclaration(
  id: 'g-1',
  period: '2025',
  status: VatDeclarationStatus.pendingPayment,
  amountCents: 4714500,
  submittedAt: DateTime(2026, 12, 19),
  formNumber: '99025-2025-000001',
);

IslrReturnDraft _draft({
  int income = 0,
  int payable = 0,
  bool canRegister = false,
  String? reason,
}) => IslrReturnDraft(
  id: 'b-1',
  year: 2025,
  form: IslrReturnForm.definitive,
  sections: [
    IslrReturnSection(
      id: 'A',
      title: 'A. Enriquecimiento',
      casillas: [
        IslrReturnCasilla(
          number: '101',
          label: 'Enriquecimiento neto territorial',
          valueCents: income,
          editable: true,
        ),
        IslrReturnCasilla(
          number: '104',
          label: 'Enriquecimiento gravable',
          valueCents: income,
        ),
      ],
    ),
  ],
  payableCents: payable,
  creditCents: 0,
  canRegister: canRegister,
  reason: reason,
);

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA SALAS');

void main() {
  group('la intencion que se firma', () {
    test('lleva forma, ejercicio, borrador, total y llave', () {
      expect(
        islrReturnSigningIntent(
          form: IslrReturnForm.estimated,
          year: 2026,
          draftId: 'b-1',
          totalCents: 4714500,
          idempotencyKey: 'k-1',
        ),
        'DECLARACION_ISLR\nforma=ESTIMADA\nejercicio=2026\ndeclaracion=b-1\n'
        'total=4714500\nllave=k-1',
      );
    });
  });

  group('los fallos de la renta', () {
    String message(String code) => islrReturnFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los de la renta se explican', () {
      expect(message('EJERCICIO_NO_DECLARABLE'), contains('todavía no'));
      expect(message('DECLARACION_INCOMPLETA'), contains('Faltan datos'));
      expect(message('MONTO_DESACTUALIZADO'), contains('Calcula de nuevo'));
      expect(message('DECLARACION_YA_PRESENTADA'), contains('ya tiene'));
    });

    test('el resto cae en los del IVA', () {
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
      expect(message('OTRO'), 'del core');
    });
  });

  group('VatDeclarationDto renta', () {
    test('lee las opciones y se salta las formas que no conoce', () {
      final options = VatDeclarationDto.islrReturnOptions({
        'opciones': [
          {'ejercicio': 2025, 'forma': 'DEFINITIVA', 'puedeIniciar': true},
          {'ejercicio': 2026, 'forma': 'NUEVA', 'puedeIniciar': true},
          {
            'ejercicio': 2026,
            'forma': 'ESTIMADA',
            'puedeIniciar': false,
            'motivo': 'aun no',
          },
        ],
      });

      expect(options, hasLength(2));
      expect(options.first.canStart, isTrue);
      expect(options.last.form, IslrReturnForm.estimated);
      expect(options.last.reason, 'aun no');
    });

    test('lee el borrador con sus casillas y totales', () {
      final draft = VatDeclarationDto.islrReturnDraft({
        'id': 'b-1',
        'ejercicio': 2025,
        'forma': 'DEFINITIVA',
        'secciones': [
          {
            'id': 'A',
            'titulo': 'A. Enriquecimiento',
            'casillas': [
              {
                'numero': '101',
                'etiqueta': 'Enriquecimiento',
                'valor': 3000.5,
                'editable': true,
                'ayuda': 'hola',
              },
              {'numero': 104, 'etiqueta': 'Gravable', 'valor': 10},
            ],
          },
        ],
        'totalAPagar': 471.45,
        'credito': 0,
        'puedeRegistrar': true,
      });

      expect(draft.editableCasillas.keys, ['101']);
      expect(draft.editableCasillas['101']!.valueCents, 300050);
      expect(draft.editableCasillas['101']!.help, 'hola');
      expect(draft.sections.single.casillas.last.number, '104');
      expect(draft.payableCents, 47145);
      expect(draft.canRegister, isTrue);
    });
  });

  group('DeclarationsApi renta', () {
    late _MockDio dio;
    late DeclarationsApi api;

    setUp(() {
      dio = _MockDio();
      api = DeclarationsApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: DeclarationPaths.islr),
    );

    Map<String, dynamic> draftJson() => {
      'id': 'b-1',
      'ejercicio': 2025,
      'forma': 'DEFINITIVA',
      'secciones': <Object>[],
      'totalAPagar': 0,
      'credito': 0,
    };

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: DeclarationPaths.islrOptions);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(DeclarationPaths.islrOptions),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.islrReturnOptions();

      expect((result as Success<List<IslrReturnOption>?>).value, isNull);
    });

    test('inicia con ejercicio y forma', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.islr,
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => ok(draftJson()));

      final result = await api.startIslrReturn(
        year: 2025,
        form: IslrReturnForm.definitive,
      );

      expect((result as Success<IslrReturnDraft>).value.id, 'b-1');
      final data = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.islr,
          data: captureAny(named: 'data'),
        ),
      ).captured.single;
      expect(data, {'ejercicio': 2025, 'forma': 'DEFINITIVA'});
    });

    test('guarda las casillas en bolivares', () async {
      when(
        () => dio.put<Map<String, dynamic>>(
          DeclarationPaths.islrItems('b-1'),
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => ok(draftJson()));

      await api.saveIslrReturn(
        draftId: 'b-1',
        valuesCents: {'101': 300050, '103': 0},
      );

      final data = verify(
        () => dio.put<Map<String, dynamic>>(
          DeclarationPaths.islrItems('b-1'),
          data: captureAny(named: 'data'),
        ),
      ).captured.single;
      expect(data, {
        'items': {'101': 3000.5, '103': 0.0},
      });
    });

    test('un id o una casilla raros no salen a la red', () async {
      final badId = await api.saveIslrReturn(
        draftId: '../x',
        valuesCents: const {},
      );
      final badCasilla = await api.saveIslrReturn(
        draftId: 'b-1',
        valuesCents: {'1/2': 1},
      );

      expect(badId, isA<Error<IslrReturnDraft>>());
      expect(badCasilla, isA<Error<IslrReturnDraft>>());
      verifyNever(
        () => dio.put<Map<String, dynamic>>(any(), data: any(named: 'data')),
      );
    });

    test('presenta con el total, la clave y la llave', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.islrRegister('b-1'),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => ok({
          'id': 'g-1',
          'periodo': '2025',
          'estado': 'PENDIENTE_PAGO',
          'montoAPagar': 471.45,
          'fechaPresentacion': '2026-12-19T10:00:00-04:00',
        }),
      );

      final result = await api.presentIslrReturn(
        draftId: 'b-1',
        totalCents: 47145,
        authorization: const ConversionAuthorization.key('Clave-123'),
        idempotencyKey: 'k-1',
      );

      expect((result as Success<VatDeclaration>).value.id, 'g-1');
      final captured = verify(
        () => dio.post<Map<String, dynamic>>(
          DeclarationPaths.islrRegister('b-1'),
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      expect(captured[0], {'totalAPagar': 471.45, 'pin': 'Clave-123'});
      expect(
        (captured[1] as Options).headers,
        containsPair('Idempotency-Key', 'k-1'),
      );
    });
  });

  group('IslrReturnNotifier', () {
    late FakeDeclarations repository;
    late ProviderContainer container;

    final provider = islrReturnProvider(2025, IslrReturnForm.definitive);

    setUp(() {
      repository = FakeDeclarations()
        ..islrDrafts.add(Success(_draft(canRegister: true, payable: 100)));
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
      container.listen(provider, (_, _) {});
    });

    Future<SignResult> present({int cents = 100}) =>
        container.read(provider.notifier).present(totalCents: cents, key: 'K');

    test('abrir inicia la declaracion en el core', () async {
      final draft = await container.read(provider.future);

      expect(draft.id, 'b-1');
      expect(repository.calls.single['start'], isTrue);
      expect(repository.calls.single['year'], 2025);
    });

    test('guardar deja en el estado el borrador recalculado', () async {
      await container.read(provider.future);
      repository.islrSaves.add(Success(_draft(income: 500, payable: 7)));

      final error = await container.read(provider.notifier).save({'101': 500});

      expect(error, isNull);
      expect(container.read(provider).value!.payableCents, 7);
      expect(repository.calls.last['values'], {'101': 500});
    });

    test('un fallo al guardar devuelve su texto y deja el borrador', () async {
      await container.read(provider.future);
      repository.islrSaves.add(
        const Error(
          ValidationFailure(message: 'x', code: 'DECLARACION_INCOMPLETA'),
        ),
      );

      final error = await container.read(provider.notifier).save({'101': 1});

      expect(error, contains('Faltan datos'));
      expect(container.read(provider).value!.id, 'b-1');
    });

    test('presentar deja la declaracion en el estado', () async {
      await container.read(provider.future);
      repository.answers.add(Success(_declaration));

      final result = await present();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.last['totalCents'], 100);
      expect(
        container.read(provider).value!.declaration!.formNumber,
        '99025-2025-000001',
      );
    });

    test('un reintento reusa la llave; otro total estrena otra', () async {
      await container.read(provider.future);
      const wrong = ValidationFailure(message: 'x', code: 'PIN_INVALIDO');
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      await present();
      await present();
      await present(cents: 5);

      final used = [
        for (final c in repository.calls)
          if (c['present'] == true) c['idempotencyKey'],
      ];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test('MONTO_DESACTUALIZADO se explica', () async {
      await container.read(provider.future);
      repository.answers.add(
        const Error(
          ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
        ),
      );

      final result = await present();

      expect((result as SignFailed).message, contains('Calcula de nuevo'));
    });

    test('islrReturnAvailable es true solo con opciones', () async {
      expect(await container.read(islrReturnAvailableProvider.future), isFalse);

      repository.islrOptions = const [
        IslrReturnOption(
          year: 2025,
          form: IslrReturnForm.definitive,
          canStart: true,
        ),
      ];
      container
        ..invalidate(islrReturnOptionsProvider)
        ..invalidate(islrReturnAvailableProvider);

      expect(await container.read(islrReturnAvailableProvider.future), isTrue);
    });
  });

  group('pantallas de renta', () {
    late FakeDeclarations repository;

    Future<List<(int, IslrReturnForm)>> pumpOptions(
      WidgetTester tester,
    ) async {
      final opened = <(int, IslrReturnForm)>[];
      await _pump(
        tester,
        repository,
        IslrReturnScreen(onOpen: (y, f) => opened.add((y, f))),
      );
      return opened;
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    setUp(() => repository = FakeDeclarations());

    testWidgets('sin opciones lo explica', (tester) async {
      repository.islrOptions = const [];
      await pumpOptions(tester);

      expect(find.byKey(const Key('islr_unavailable')), findsOneWidget);
    });

    testWidgets('lista las opciones: iniciar, ya presentada y no se puede', (
      tester,
    ) async {
      repository.islrOptions = [
        const IslrReturnOption(
          year: 2025,
          form: IslrReturnForm.definitive,
          canStart: true,
          late: true,
        ),
        IslrReturnOption(
          year: 2026,
          form: IslrReturnForm.estimated,
          declaration: _declaration,
        ),
        const IslrReturnOption(
          year: 2026,
          form: IslrReturnForm.definitive,
          reason: 'Aún no termina.',
        ),
      ];
      final opened = await pumpOptions(tester);

      expect(find.text('Declaración extemporánea'), findsOneWidget);
      expect(find.text('99025-2025-000001'), findsOneWidget);
      expect(find.text('Aún no termina.'), findsOneWidget);

      await tap(tester, 'islr_start_2025_DEFINITIVA');

      expect(opened, [(2025, IslrReturnForm.definitive)]);
    });

    testWidgets('escribir, calcular y firmar', (tester) async {
      repository
        ..islrDrafts.add(Success(_draft()))
        ..islrSaves.add(
          Success(_draft(income: 300000, payable: 4714500, canRegister: true)),
        )
        ..answers.add(Success(_declaration));
      await _pump(
        tester,
        repository,
        const IslrReturnFormScreen(year: 2025, form: IslrReturnForm.definitive),
      );
      expect(find.byKey(const Key('islr_section_A')), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('islr_present')))
            .onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(const Key('islr_casilla_101')),
        '300000',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('islr_dirty')), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('islr_present')))
            .onPressed,
        isNull,
      );

      await tap(tester, 'islr_calculate');
      expect(find.byKey(const Key('islr_dirty')), findsNothing);
      expect(
        repository.calls.where((c) => c['save'] == true).single['values'],
        {
          '101': 300000,
        },
      );
      expect(find.text('Bs. 47.145,00'), findsWidgets);

      await tap(tester, 'islr_present');
      expect(find.text('Firmar la declaración de renta'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('islr_presented')), findsOneWidget);
      expect(find.text('99025-2025-000001'), findsOneWidget);
      expect(
        repository.calls
            .where((c) => c['present'] == true)
            .single['totalCents'],
        4714500,
      );
    });

    testWidgets('si el core dice que no se puede, lo explica', (tester) async {
      repository.islrDrafts.add(
        Success(_draft(reason: 'Escribe el enriquecimiento.')),
      );
      await _pump(
        tester,
        repository,
        const IslrReturnFormScreen(year: 2025, form: IslrReturnForm.definitive),
      );

      expect(find.byKey(const Key('islr_reason')), findsOneWidget);
    });

    testWidgets('un fallo al abrir ofrece reintentar', (tester) async {
      repository.islrDrafts.add(
        const Error(
          ValidationFailure(message: 'x', code: 'EJERCICIO_NO_DECLARABLE'),
        ),
      );
      await _pump(
        tester,
        repository,
        const IslrReturnFormScreen(year: 2025, form: IslrReturnForm.definitive),
      );

      expect(
        find.text('Ese ejercicio todavía no se puede declarar.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('islr_form_retry')), findsOneWidget);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  FakeDeclarations repository,
  Widget home,
) async {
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
      child: MaterialApp(theme: AppTheme.light, home: home),
    ),
  );
  await tester.pumpAndSettle();
}
