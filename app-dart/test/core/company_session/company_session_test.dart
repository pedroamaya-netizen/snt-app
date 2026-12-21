import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_api.dart';
import 'package:seniat/core/company_session/company_session_source.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/company_role.dart';

class _MockApi extends Mock implements CompanySessionApi {}

/// Ejemplo de Bruno: accionista que ademas es pagador autorizado.
const _shareholder = <String, dynamic>{
  'company': {'rif': 'J313371661', 'legalName': 'EXICOL C.A'},
  'person': {'rif': 'V138546221', 'name': 'CANO PIRA FABIOLA'},
  'role': {'code': 'SHAREHOLDER', 'label': 'Accionista'},
  'permissions': ['APPROVE_ACCESS_REQUESTS', 'PAY_ONLINE', 'DOWNLOAD'],
};

DioException _dioError(int? status, {String? code}) {
  final options = RequestOptions(path: '/api/taxpayers/companies/me/session');
  final exception = DioException(
    requestOptions: options,
    type: status == null
        ? DioExceptionType.connectionError
        : DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: {'message': 'x', 'status': status, 'code': ?code},
          ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('CompanySession.fromJson', () {
    test('lee el ejemplo de Bruno del accionista', () {
      final session = CompanySession.fromJson(_shareholder);

      expect(session.roleLabel, 'Accionista');
      expect(session.permissions, {
        CompanyAction.approveAccessRequests,
        CompanyAction.payOnline,
        CompanyAction.download,
      });
      expect(session.can(CompanyAction.approveAccessRequests), isTrue);
      expect(session.can(CompanyAction.inviteUsers), isFalse);
    });

    test('lee los siete permisos del representante legal', () {
      final json = <String, dynamic>{
        ..._shareholder,
        'permissions': [
          'APPROVE_ACCESS_REQUESTS',
          'INVITE_USERS',
          'REVOKE_USERS',
          'CANCEL_INVITATIONS',
          'PAY_ONLINE',
          'DOWNLOAD',
          'MANAGE_COMPANY_DATA',
        ],
      };
      final session = CompanySession.fromJson(json);

      expect(session.permissions, CompanyAction.values.toSet());
    });

    test('ignora permisos desconocidos y basura', () {
      final json = <String, dynamic>{
        ..._shareholder,
        'permissions': ['FOO', 3, null, 'DOWNLOAD'],
      };
      final session = CompanySession.fromJson(json);

      expect(session.permissions, {CompanyAction.download});
    });

    test('sin permissions ni role no puede nada', () {
      final session = CompanySession.fromJson(const {});

      expect(session.permissions, isEmpty);
      expect(session.roleLabel, '');
    });

    test('none no puede nada', () {
      for (final action in CompanyAction.values) {
        expect(CompanySession.none.can(action), isFalse, reason: '$action');
      }
    });
  });

  group('CompanySession.fromDemoRole (USE_FAKE_AUTH)', () {
    test('un rol que administra personas tiene todos los permisos', () {
      expect(
        CompanySession.fromDemoRole(CompanyRole.administrator).permissions,
        CompanyAction.values.toSet(),
      );
    });

    test('un rol sin personas solo descarga', () {
      expect(
        CompanySession.fromDemoRole(CompanyRole.shareholder).permissions,
        {CompanyAction.download},
      );
    });
  });

  group('ApiCompanySessionSource', () {
    late _MockApi api;
    late ApiCompanySessionSource source;

    setUp(() {
      api = _MockApi();
      source = ApiCompanySessionSource(api);
    });

    test('lee la sesion', () async {
      when(api.session).thenAnswer((_) async => _shareholder);

      final result = await source.session();

      expect(result.valueOrNull?.roleLabel, 'Accionista');
    });

    test(
      '403 COMPANY_SESSION_MEMBERS_ONLY es una sesion sin permisos',
      () async {
        when(api.session).thenThrow(
          _dioError(403, code: CompanySession.membersOnlyCode),
        );

        final result = await source.session();

        expect(result.valueOrNull?.permissions, isEmpty);
      },
    );

    test('otro fallo es un Error', () async {
      when(api.session).thenThrow(_dioError(null));

      final result = await source.session();

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('un cuerpo que no es un objeto es un fallo de contrato', () async {
      when(api.session).thenAnswer((_) async => 'no');

      final result = await source.session();

      expect(result.failureOrNull, isA<UnknownFailure>());
    });
  });
}
