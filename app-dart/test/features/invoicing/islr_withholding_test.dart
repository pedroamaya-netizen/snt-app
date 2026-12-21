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
import 'package:seniat/features/invoicing/data/dtos/islr_withholding_dto.dart';
import 'package:seniat/features/invoicing/data/islr_withholding_api.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/islr_withholding_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/islr_withholding_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/islr_withholding_screen.dart';

import '../../support/fake_signing_key_service.dart';

class _MockDio extends Mock implements Dio {}

class _FakeIslr implements IslrWithholdingRepository {
  IslrWithholdingState? current;
  Failure? stateFailure;
  final List<Result<IslrVoucher>> answers = [];
  final List<Map<String, Object?>> calls = [];

  @override
  Future<Result<IslrWithholdingState?>> state(String documentId) async =>
      switch (stateFailure) {
        final failure? => Error(failure),
        null => Success(current),
      };

  @override
  Future<Result<IslrCalculation>> calculate({
    required String documentId,
    required String concept,
    required int percentage,
  }) async => Success(
    IslrCalculation(
      baseCents: 2675000,
      percentage: percentage,
      grossCents: 2675000 * percentage ~/ 100,
      subtrahendCents: 0,
      withheldCents: percentage == 1 ? 0 : 2675000 * percentage ~/ 100,
    ),
  );

  @override
  Future<Result<IslrVoucher>> issue({
    required String documentId,
    required String concept,
    required int percentage,
    required int withheldCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) async {
    calls.add({
      'documentId': documentId,
      'concept': concept,
      'percentage': percentage,
      'withheldCents': withheldCents,
      'idempotencyKey': idempotencyKey,
    });
    return answers.removeAt(0);
  }
}

const _party = WithholdingParty(taxId: 'J403456789', name: 'EDITORIAL C.A.');

final _voucher = IslrVoucher(
  id: 'v-1',
  number: '202612-000001',
  issuedAt: DateTime(2026, 12, 19),
  conceptCode: '055',
  conceptDescription: 'Servicios de contratistas',
  calculation: const IslrCalculation(
    baseCents: 2675000,
    percentage: 2,
    grossCents: 53500,
    subtrahendCents: 0,
    withheldCents: 53500,
  ),
  beneficiary: _party,
);

const _concepts = [
  IslrConcept(
    code: '053',
    description: 'Honorarios profesionales',
    percentages: [1, 3, 5],
  ),
  IslrConcept(
    code: '055',
    description: 'Servicios de contratistas',
    percentages: [2],
  ),
];

const _pending = IslrWithholdingState(
  documentId: 'doc-1',
  status: IslrStatus.pending,
  beneficiary: _party,
  documentNumber: '000002',
  concepts: _concepts,
);

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA SALAS');

void main() {
  group('la intencion que se firma', () {
    String intent({int cents = 53500}) => islrWithholdingSigningIntent(
      documentId: 'doc-1',
      concept: '055',
      percentage: 2,
      withheldCents: cents,
      idempotencyKey: 'k-1',
    );

    test('lleva documento, concepto, porcentaje, retenido y llave', () {
      expect(
        intent(),
        'RETENCION_ISLR\ndocumento=doc-1\nconcepto=055\nporcentaje=2\n'
        'retenido=53500\nllave=k-1',
      );
    });

    test('otro monto es otro texto', () {
      expect(intent(cents: 1), isNot(intent()));
    });
  });

  group('los fallos de la retencion de ISLR', () {
    String message(String code) => islrWithholdingFailureMessage(
      ValidationFailure(message: 'del core', code: code),
    );

    test('los de ISLR se explican', () {
      expect(message(notIslrAgentCode), contains('designada'));
      expect(message('RETENCION_YA_EMITIDA'), contains('ya tiene'));
      expect(message('MONTO_DESACTUALIZADO'), contains('cálculo'));
      expect(message('CONCEPTO_NO_VALIDO'), contains('concepto'));
    });

    test('los de IVA caen en su texto y el resto sale tal cual', () {
      expect(message('CERTIFICADO_REQUERIDO'), contains('certificado'));
      expect(message('OTRO'), 'del core');
    });
  });

  group('IslrWithholdingDto', () {
    test('lee el estado con conceptos y numero del documento', () {
      final state = IslrWithholdingDto.state({
        'documentoId': 'doc-1',
        'estado': 'PENDIENTE',
        'documento': {'numero': '000002'},
        'beneficiario': {'rif': 'J-40345678-9', 'nombre': 'EDITORIAL C.A.'},
        'conceptos': [
          {
            'codigo': '053',
            'descripcion': 'Honorarios profesionales',
            'porcentajes': [1, 3, 5],
          },
        ],
      });

      expect(state.status, IslrStatus.pending);
      expect(state.documentNumber, '000002');
      expect(state.beneficiary.taxId, 'J403456789');
      expect(state.concepts.single.percentages, [1, 3, 5]);
      expect(state.voucher, isNull);
    });

    test('un estado desconocido es "no aplica" y lee el comprobante', () {
      final state = IslrWithholdingDto.state({
        'documentoId': 'doc-1',
        'estado': 'EMITIDO',
        'beneficiario': {'rif': 'J-1', 'nombre': 'X'},
        'comprobante': {
          'id': 'v-1',
          'numero': '202612-000001',
          'fechaEmision': '2026-12-19T12:00:00-04:00',
          'concepto': {'codigo': '055', 'descripcion': 'Contratistas'},
          'beneficiario': {'rif': 'J-1', 'nombre': 'X'},
          'base': 26750,
          'porcentaje': 2,
          'bruto': 535,
          'sustraendo': 0,
          'retenido': 535,
        },
      });

      expect(state.status, IslrStatus.issued);
      expect(state.voucher!.number, '202612-000001');
      expect(state.voucher!.calculation.withheldCents, 53500);
      expect(
        IslrWithholdingDto.state({
          'documentoId': 'd',
          'estado': 'OTRO',
          'beneficiario': {'rif': 'J-1', 'nombre': 'X'},
        }).status,
        IslrStatus.notApplicable,
      );
    });
  });

  group('IslrWithholdingApi', () {
    late _MockDio dio;
    late IslrWithholdingApi api;

    setUp(() {
      dio = _MockDio();
      api = IslrWithholdingApi(dio);
    });

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: IslrWithholdingPaths.vouchers),
    );

    test('con 404 el core aun no la tiene: responde null, sin fallo', () async {
      final options = RequestOptions(path: IslrWithholdingPaths.document('d'));
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(statusCode: 404, requestOptions: options),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          IslrWithholdingPaths.document('d'),
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.state('d');

      expect((result as Success<IslrWithholdingState?>).value, isNull);
    });

    test('un id con caracteres raros no sale a la red', () async {
      final result = await api.state('../x');

      expect(result, isA<Error<IslrWithholdingState?>>());
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });

    test('calcula con concepto y porcentaje en el query', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          IslrWithholdingPaths.calculation('d'),
          queryParameters: {'concepto': '053', 'porcentaje': 3},
        ),
      ).thenAnswer(
        (_) async => ok({
          'base': 100,
          'porcentaje': 3,
          'bruto': 3,
          'sustraendo': 0,
          'retenido': 3,
        }),
      );

      final result = await api.calculate(
        documentId: 'd',
        concept: '053',
        percentage: 3,
      );

      expect((result as Success<IslrCalculation>).value.withheldCents, 300);
    });

    test(
      'emite con lo retenido, la clave y la llave de idempotencia',
      () async {
        when(
          () => dio.post<Map<String, dynamic>>(
            IslrWithholdingPaths.vouchers,
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => ok({
            'id': 'v-1',
            'numero': '202612-000001',
            'fechaEmision': '2026-12-19T12:00:00-04:00',
            'concepto': {'codigo': '055', 'descripcion': 'Contratistas'},
            'beneficiario': {'rif': 'J-1', 'nombre': 'X'},
            'base': 26750,
            'porcentaje': 2,
            'bruto': 535,
            'sustraendo': 0,
            'retenido': 535,
          }),
        );

        final result = await api.issue(
          documentId: 'd',
          concept: '055',
          percentage: 2,
          withheldCents: 53500,
          authorization: const ConversionAuthorization.key('Clave-123'),
          idempotencyKey: 'k-1',
        );

        expect((result as Success<IslrVoucher>).value.number, '202612-000001');
        final captured = verify(
          () => dio.post<Map<String, dynamic>>(
            IslrWithholdingPaths.vouchers,
            data: captureAny(named: 'data'),
            options: captureAny(named: 'options'),
          ),
        ).captured;
        expect(captured[0], {
          'documentoId': 'd',
          'concepto': '055',
          'porcentaje': 2,
          'retenido': 535.0,
          'pin': 'Clave-123',
        });
        expect(
          (captured[1] as Options).headers,
          containsPair('Idempotency-Key', 'k-1'),
        );
      },
    );
  });

  group('IslrWithholdingNotifier', () {
    late _FakeIslr repository;
    late ProviderContainer container;

    setUp(() {
      repository = _FakeIslr()..current = _pending;
      container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => false),
          signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          islrWithholdingRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
        ],
      );
      addTearDown(container.dispose);
      container.listen(islrWithholdingProvider('doc-1'), (_, _) {});
    });

    Future<SignResult> issue({int cents = 53500, String concept = '055'}) =>
        container
            .read(islrWithholdingProvider('doc-1').notifier)
            .issue(
              concept: concept,
              percentage: 2,
              withheldCents: cents,
              key: 'Clave',
            );

    test('emitir deja el comprobante y conserva los conceptos', () async {
      await container.read(islrWithholdingProvider('doc-1').future);
      repository.answers.add(Success(_voucher));

      final result = await issue();

      expect(result, isA<SignAccepted>());
      expect(repository.calls.single['withheldCents'], 53500);
      final state = container.read(islrWithholdingProvider('doc-1')).value!;
      expect(state.voucher!.number, '202612-000001');
      expect(state.concepts, hasLength(2));
      expect(state.justIssued, isTrue);
    });

    test('un reintento reusa la llave; otro monto estrena otra', () async {
      await container.read(islrWithholdingProvider('doc-1').future);
      const wrong = ValidationFailure(message: 'x', code: 'PIN_INVALIDO');
      repository.answers.addAll([
        const Error(wrong),
        const Error(wrong),
        const Error(wrong),
      ]);

      await issue();
      await issue();
      await issue(cents: 100);

      final used = [for (final c in repository.calls) c['idempotencyKey']];
      expect(used[0], used[1]);
      expect(used[2], isNot(used[0]));
    });

    test(
      'MONTO_DESACTUALIZADO se explica en palabras del contribuyente',
      () async {
        await container.read(islrWithholdingProvider('doc-1').future);
        repository.answers.add(
          const Error(
            ValidationFailure(message: 'x', code: 'MONTO_DESACTUALIZADO'),
          ),
        );

        final result = await issue();

        expect((result as SignFailed).message, contains('cálculo'));
      },
    );

    test('islrAvailable es true solo si el core la ofrece', () async {
      expect(await container.read(islrAvailableProvider('doc-1').future), true);

      repository.current = const IslrWithholdingState(
        documentId: 'doc-2',
        status: IslrStatus.notApplicable,
        beneficiary: _party,
      );
      expect(
        await container.read(islrAvailableProvider('doc-2').future),
        false,
      );

      repository.stateFailure = const ValidationFailure(
        message: 'x',
        code: notIslrAgentCode,
      );
      expect(
        await container.read(islrAvailableProvider('doc-3').future),
        false,
      );
    });
  });

  group('IslrWithholdingScreen', () {
    late _FakeIslr repository;

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          hasDeviceCertificateProvider.overrideWith((ref) async => false),
          signingKeyServiceProvider.overrideWithValue(FakeSigningKeyService()),
          biometricServiceProvider.overrideWithValue(CountingBiometrics()),
          islrWithholdingRepositoryProvider.overrideWithValue(repository),
          invoicingAccountProvider.overrideWithValue(_account),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const IslrWithholdingScreen(documentId: 'doc-1'),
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

    setUp(() => repository = _FakeIslr());

    testWidgets('sin servicio en el core lo dice', (tester) async {
      await pump(tester);

      expect(find.byKey(const Key('islr_unavailable')), findsOneWidget);
      // El encabezado dice ISLR, no el «Retención de IVA» del otro proceso.
      expect(find.text('Retención de IVA'), findsNothing);
    });

    testWidgets('sin designacion muestra el texto del core', (tester) async {
      repository.stateFailure = const ValidationFailure(
        message: 'x',
        code: notIslrAgentCode,
      );
      await pump(tester);

      expect(find.textContaining('designada'), findsOneWidget);
    });

    testWidgets('elige concepto, ve el calculo del core y firma', (
      tester,
    ) async {
      repository
        ..current = _pending
        ..answers.add(Success(_voucher));
      await pump(tester);
      expect(find.text('Factura Nº 000002'), findsOneWidget);
      expect(find.byKey(const Key('islr_sign')), findsNothing);

      await tap(tester, 'islr_concept_055');
      expect(find.byKey(const Key('islr_calculation')), findsOneWidget);
      expect(find.text('Bs. 535,00'), findsWidgets);

      await tap(tester, 'islr_sign');
      expect(find.text('Firmar el comprobante de ISLR'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sign_sheet_start')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('sign_sheet_key')),
        'Clave-123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('islr_issued_banner')), findsOneWidget);
      expect(find.text('202612-000001'), findsOneWidget);
      expect(repository.calls.single['concept'], '055');
      expect(repository.calls.single['withheldCents'], 53500);
    });

    testWidgets('con varios porcentajes deja elegir y recalcula', (
      tester,
    ) async {
      repository.current = _pending;
      await pump(tester);

      await tap(tester, 'islr_concept_053');
      expect(find.byKey(const Key('islr_percentage_3')), findsOneWidget);
      // El primero (1 %) deja el sustraendo cubriendo todo: nada que retener.
      expect(find.byKey(const Key('islr_zero')), findsOneWidget);
      expect(find.byKey(const Key('islr_sign')), findsNothing);

      await tap(tester, 'islr_percentage_3');
      expect(find.byKey(const Key('islr_sign')), findsOneWidget);
    });

    testWidgets('un documento que no aplica lo explica y no ofrece firmar', (
      tester,
    ) async {
      repository.current = const IslrWithholdingState(
        documentId: 'doc-1',
        status: IslrStatus.notApplicable,
        beneficiary: _party,
        reason: 'Solo las facturas llevan retención.',
      );
      await pump(tester);

      expect(find.text('Solo las facturas llevan retención.'), findsOneWidget);
      expect(find.byKey(const Key('islr_concept_053')), findsNothing);
    });

    testWidgets('ya emitido muestra el comprobante', (tester) async {
      repository.current = IslrWithholdingState(
        documentId: 'doc-1',
        status: IslrStatus.issued,
        beneficiary: _party,
        voucher: _voucher,
      );
      await pump(tester);

      expect(find.byKey(const Key('islr_voucher')), findsOneWidget);
      expect(find.byKey(const Key('islr_issued_banner')), findsNothing);
    });
  });
}
