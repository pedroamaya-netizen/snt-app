import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/data/dtos/invoicing_access_dto.dart';
import 'package:seniat/features/invoicing/data/invoicing_access_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_logic.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_access_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_permission_gate.dart';

import '../../support/fake_invoicing_access.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _json({
  String estado = 'ACTIVO',
  List<Object?> permisos = const ['VER_FACTURAS', 'CREAR_FACTURAS'],
  String? rol = 'FACTURADOR',
}) => {
  'rif': 'J-40123456-7',
  'razonSocial': 'ALIMENTOS DEL VALLE, C.A.',
  'tipoPersona': 'JURIDICA',
  'estado': estado,
  'representanteLegal': false,
  'rol': rol,
  'permisos': permisos,
  'representante': {'nombre': 'Ana Pérez'},
};

void main() {
  group('InvoicingAccessDto', () {
    test('lee el acceso del core', () {
      final access = InvoicingAccessDto.access(_json());

      expect(access.taxId, 'J-40123456-7');
      expect(access.companyName, 'ALIMENTOS DEL VALLE, C.A.');
      expect(access.status, InvoicingAccessStatus.active);
      expect(access.roleCode, 'FACTURADOR');
      expect(access.representativeName, 'Ana Pérez');
      expect(access.permissions, {
        InvoicingPermission.viewInvoices,
        InvoicingPermission.createInvoices,
      });
    });

    test('descarta permisos desconocidos y tolera campos ausentes', () {
      final access = InvoicingAccessDto.access({
        'estado': 'ACTIVO',
        'permisos': ['VER_FACTURAS', 'INVENTADO', 7, null],
      });

      expect(access.permissions, {InvoicingPermission.viewInvoices});
      expect(access.roleCode, isNull);
      expect(access.representativeName, isNull);
      expect(access.taxId, isEmpty);
    });

    test('un estado desconocido se trata como pendiente', () {
      expect(
        InvoicingAccessDto.access(_json(estado: 'RARO')).status,
        InvoicingAccessStatus.pending,
      );
      expect(
        InvoicingAccessDto.access(_json(estado: 'RECHAZADO')).status,
        InvoicingAccessStatus.rejected,
      );
    });
  });

  group('InvoicingAccess', () {
    test('un acceso en espera no puede nada, aunque traiga permisos', () {
      final waiting = accessOf(
        status: InvoicingAccessStatus.pending,
        permissions: InvoicingPermission.values.toSet(),
      );

      expect(waiting.isLimited, isTrue);
      expect(
        InvoicingPermission.values.any(waiting.can),
        isFalse,
      );
    });

    test('firstMissingPermission: el primero que falta, o ninguno', () {
      final biller = accessOf(
        permissions: {
          InvoicingPermission.viewInvoices,
          InvoicingPermission.createInvoices,
        },
      );

      expect(
        firstMissingPermission(biller, [
          InvoicingPermission.viewInvoices,
          InvoicingPermission.issueNotes,
          InvoicingPermission.generateWithholdings,
        ]),
        InvoicingPermission.issueNotes,
      );
      expect(
        firstMissingPermission(biller, [InvoicingPermission.viewInvoices]),
        isNull,
      );
      expect(
        firstMissingPermission(null, InvoicingPermission.values),
        isNull,
        reason: 'sin dato del acceso no se restringe',
      );
    });

    test('el aviso usa el rotulo del permiso, como la web', () {
      expect(
        missingPermissionMessage(InvoicingPermission.issueNotes),
        'Tu rol no incluye «Emitir notas de crédito y débito». Pídeselo a '
        'quien gestiona las personas y accesos de la empresa.',
      );
    });

    test('rotula los roles del core', () {
      expect(invoicingRoleLabel('SOLO_VISUALIZACION'), 'Solo visualización');
      expect(invoicingRoleLabel('REPRESENTANTE_LEGAL'), 'Representante legal');
      expect(invoicingRoleLabel('OTRO'), 'OTRO');
      expect(invoicingRoleLabel(null), isNull);
      expect(invoicingRoleLabel(''), isNull);
    });
  });

  group('InvoicingAccessRepositoryImpl', () {
    late _MockDio dio;
    late InvoicingAccessRepositoryImpl repository;

    Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: '/x'),
    );

    DioException problem(int status, [Object? body]) {
      final options = RequestOptions(path: '/x');
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          statusCode: status,
          requestOptions: options,
          data: body,
        ),
      );
      return exception.copyWith(error: failureFrom(exception));
    }

    setUp(() {
      dio = _MockDio();
      repository = InvoicingAccessRepositoryImpl(dio);
    });

    test('myAccess lee /api/v1/accesos/mi-acceso', () async {
      when(
        () => dio.get<Map<String, dynamic>>(InvoicingAccessRepositoryImpl.path),
      ).thenAnswer((_) async => ok(_json()));

      final result = await repository.myAccess();

      final access = (result as Success<InvoicingAccess?>).value!;
      expect(access.roleCode, 'FACTURADOR');
    });

    test(
      'un 404 o 501 es «el core no lo publica»: null, no un fallo',
      () async {
        for (final status in [404, 501]) {
          when(
            () => dio.get<Map<String, dynamic>>(any()),
          ).thenThrow(problem(status));

          final result = await repository.myAccess();

          expect((result as Success<InvoicingAccess?>).value, isNull);
        }
      },
    );

    test('otro fallo vuelve como Error', () async {
      when(
        () => dio.get<Map<String, dynamic>>(any()),
      ).thenThrow(problem(500, {'detail': 'Se cayó.'}));

      expect(await repository.myAccess(), isA<Error<InvoicingAccess?>>());
    });

    test('requestAgain hace POST sin reintento y lee el acceso', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          '${InvoicingAccessRepositoryImpl.path}/solicitud',
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => ok(_json(estado: 'PENDIENTE', permisos: [])));

      final result = await repository.requestAgain();

      final access = (result as Success<InvoicingAccess>).value;
      expect(access.status, InvoicingAccessStatus.pending);
      final options =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  any(),
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.extra?[RetryInterceptor.noRetryFlag], isTrue);
    });

    test('requestAgain con un 409 trae el mensaje del core', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        problem(409, {
          'codigo': 'ACCESO_YA_APROBADO',
          'detail': 'Ya tienes acceso a esta empresa.',
        }),
      );

      final failure =
          ((await repository.requestAgain()) as Error<InvoicingAccess>).failure;

      expect(failure.message, 'Ya tienes acceso a esta empresa.');
    });
  });

  group('invoicingCan e InvoicingPermissionGate', () {
    Future<void> pumpGate(
      WidgetTester tester,
      FakeInvoicingAccessRepository repository, {
      List<InvoicingPermission> needs = const [InvoicingPermission.issueNotes],
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            invoicingAccessRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: InvoicingPermissionGate(
              needs: needs,
              onBack: () {},
              child: const Scaffold(body: Text('PANTALLA')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('deja pasar a quien tiene el permiso', (tester) async {
      await pumpGate(
        tester,
        FakeInvoicingAccessRepository(
          accessOf(permissions: {InvoicingPermission.issueNotes}),
        ),
      );

      expect(find.text('PANTALLA'), findsOneWidget);
    });

    testWidgets('explica qué permiso falta y no muestra la pantalla', (
      tester,
    ) async {
      await pumpGate(
        tester,
        FakeInvoicingAccessRepository(
          accessOf(permissions: {InvoicingPermission.viewInvoices}),
        ),
      );

      expect(find.text('PANTALLA'), findsNothing);
      expect(find.text('No tienes permiso para esta pantalla'), findsOneWidget);
      expect(
        find.textContaining('Emitir notas de crédito y débito'),
        findsOneWidget,
      );
    });

    testWidgets('un core que no publica el acceso no restringe', (
      tester,
    ) async {
      await pumpGate(tester, FakeInvoicingAccessRepository(null));

      expect(find.text('PANTALLA'), findsOneWidget);
    });

    testWidgets('acceso en espera: ninguna pantalla se abre', (tester) async {
      await pumpGate(
        tester,
        FakeInvoicingAccessRepository(
          accessOf(
            status: InvoicingAccessStatus.pending,
            permissions: InvoicingPermission.values.toSet(),
          ),
        ),
      );

      expect(find.text('PANTALLA'), findsNothing);
    });

    test('un fallo al leer el acceso no restringe (el core valida)', () async {
      final container = ProviderContainer(
        overrides: [
          invoicingAccessRepositoryProvider.overrideWithValue(
            _FailingAccessRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(invoicingAccessProvider.future)
          .then<void>((_) {}, onError: (_) {});

      expect(
        container.read(
          invoicingCanProvider(InvoicingPermission.createInvoices),
        ),
        isTrue,
      );
    });
  });
}

class _FailingAccessRepository extends FakeInvoicingAccessRepository {
  _FailingAccessRepository() : super(null);

  @override
  Future<Result<InvoicingAccess?>> myAccess() async =>
      const Error(NetworkFailure());
}
