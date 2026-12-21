import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationship_errors.dart';
import 'package:seniat/core/relationships/relationships_api.dart';
import 'package:seniat/core/relationships/relationships_source.dart';

class _MockApi extends Mock implements RelationshipsApi {}

Map<String, dynamic> _relationship(int id) => {
  'relationId': id,
  'counterpart': {'taxpayerId': 1, 'rif': 'J313371661', 'name': 'EXICOL'},
  'role': {'code': '02', 'description': 'SOCIO'},
  'startedOn': '2010-05-18',
  'authorized': false,
};

Map<String, dynamic> _page(
  List<Map<String, dynamic>> content, {
  required int page,
  required int totalPages,
}) => {
  'content': content,
  'page': page,
  'size': 100,
  'totalElements': content.length,
  'totalPages': totalPages,
};

Map<String, dynamic> _request(String status) => {
  'requestId': 5,
  'solicitant': {'taxpayerId': 2, 'rif': 'V138546221', 'name': 'FABIOLA'},
  'company': {'taxpayerId': 1, 'rif': 'J313371661', 'name': 'EXICOL'},
  'role': {'code': '06', 'description': 'AUTORIZADO USO INTERNET'},
  'status': status,
};

/// Replica lo que hace `ErrorInterceptor`: adjuntar el `Failure`. Sin
/// [code] es la respuesta de un ambiente sin el `code` de tax-payer.
DioException _dioError(int? status, {String? message, String? code}) {
  final options = RequestOptions(path: '/x');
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
            data: {'code': ?code, 'message': message},
          ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  late _MockApi api;
  late ApiRelationshipsSource source;

  setUp(() {
    api = _MockApi();
    source = ApiRelationshipsSource(api);
  });

  test('myRelationships recorre las paginas hasta totalPages', () async {
    when(() => api.myRelationships(page: 0, size: 100)).thenAnswer(
      (_) async => _page([_relationship(1)], page: 0, totalPages: 2),
    );
    when(() => api.myRelationships(page: 1, size: 100)).thenAnswer(
      (_) async => _page([_relationship(2)], page: 1, totalPages: 2),
    );

    final result = await source.myRelationships();

    final items = (result as Success<List<RelationshipDto>>).value;
    expect(items.map((e) => e.relationId), [1, 2]);
    verifyNever(() => api.myRelationships(page: 2, size: 100));
  });

  test('myRequests manda PENDING,REJECTED en un solo query', () async {
    when(
      () => api.myRequests(
        status: any(named: 'status'),
        page: 0,
        size: 100,
      ),
    ).thenAnswer(
      (_) async => _page([_request('PENDING')], page: 0, totalPages: 1),
    );

    final result = await source.myRequests([
      RelationshipStatus.pending,
      RelationshipStatus.rejected,
    ]);

    expect(result, isA<Success<List<RelationshipRequestDto>>>());
    verify(
      () => api.myRequests(status: 'PENDING,REJECTED', page: 0, size: 100),
    ).called(1);
  });

  test('roles con purpose lo manda en el query', () async {
    when(() => api.roles(purpose: 'REQUEST')).thenAnswer(
      (_) async => [
        {
          'code': '06',
          'description': 'AUTORIZADO USO INTERNET',
          'default': true,
          'summary': 'Consulta la empresa y descarga sus documentos.',
        },
      ],
    );

    final result = await source.roles(purpose: RolePurpose.request);

    final role = result.valueOrNull!.single;
    expect(role.code, '06');
    expect(role.preselected, isTrue);
    verify(() => api.roles(purpose: 'REQUEST')).called(1);
  });

  group('changeMember', () {
    final relation = {
      'relationId': 7,
      'counterpart': {'rif': 'V138546221', 'name': 'CANO PIRA FABIOLA'},
      'role': {'code': '07', 'description': 'PAGADOR AUTORIZADO'},
      'authorized': true,
      'accessAdmin': true,
    };

    test('manda solo la marca y lee las relaciones', () async {
      when(
        () => api.changeMember(any(), any()),
      ).thenAnswer((_) async => [relation]);

      final result = await source.changeMember(
        'V138546221',
        accessAdmin: true,
      );

      expect(result.valueOrNull!.single.accessAdmin, isTrue);
      verify(
        () => api.changeMember('V138546221', {'accessAdmin': true}),
      ).called(1);
    });

    test('manda cargo y marca cuando vienen los dos', () async {
      when(
        () => api.changeMember(any(), any()),
      ).thenAnswer((_) async => [relation]);

      await source.changeMember(
        'V138546221',
        relationCode: '07',
        accessAdmin: false,
      );

      verify(
        () => api.changeMember('V138546221', {
          'relationCode': '07',
          'accessAdmin': false,
        }),
      ).called(1);
    });

    test('un 409 es Error con su code', () async {
      when(() => api.changeMember(any(), any())).thenThrow(
        _dioError(
          409,
          message: 'El cargo no se puede cambiar.',
          code: 'RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE',
        ),
      );

      final result = await source.changeMember(
        'V138546221',
        relationCode: '07',
      );

      expect(
        result.failureOrNull?.code,
        'RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE',
      );
    });
  });

  test('roles lee un arreglo plano', () async {
    when(() => api.roles()).thenAnswer(
      (_) async => [
        {'code': '01', 'description': 'REPRESENTANTE LEGAL'},
      ],
    );

    final result = await source.roles();

    expect(
      (result as Success<List<RelationshipRoleDto>>).value.single.code,
      '01',
    );
  });

  group('createRequest', () {
    Future<Result<CreateRequestOutcome>> create() =>
        source.createRequest(companyRif: 'J-31337166-1', relationCode: '06');

    test('201 es RequestCreated y manda el cuerpo del spec', () async {
      when(
        () => api.createRequest(any()),
      ).thenAnswer((_) async => _request('PENDING'));

      final result = await create();

      final outcome = (result as Success<CreateRequestOutcome>).value;
      expect((outcome as RequestCreated).request.requestId, 5);
      verify(
        () => api.createRequest({
          'companyRif': 'J-31337166-1',
          'relationCode': '06',
        }),
      ).called(1);
    });

    for (final (code, outcome) in [
      ('RELATIONSHIP_REQUEST_ALREADY_PENDING', isA<RequestAlreadyPending>()),
      ('RELATIONSHIP_ALREADY_AUTHORIZED', isA<RoleAlreadyAuthorized>()),
    ]) {
      test('el code $code decide sin mirar el texto', () async {
        when(() => api.createRequest(any())).thenThrow(
          _dioError(409, message: 'Un texto que la app no conoce.', code: code),
        );

        final result = await create();

        expect((result as Success<CreateRequestOutcome>).value, outcome);
      });
    }

    test('otro code es un fallo aunque el texto se parezca', () async {
      when(() => api.createRequest(any())).thenThrow(
        _dioError(
          409,
          message: 'Hay otra solicitud pendiente en curso.',
          code: 'COMPANY_WRITE_IN_PROGRESS',
        ),
      );

      final result = await create();

      expect(
        result.failureOrNull?.message,
        'Hay otra solicitud pendiente en curso.',
      );
    });

    test(
      'sin code, 409 de solicitud pendiente es RequestAlreadyPending',
      () async {
        when(() => api.createRequest(any())).thenThrow(
          _dioError(
            409,
            message:
                'Ya tiene una solicitud pendiente con esa empresa para ese '
                'cargo.',
          ),
        );

        final result = await create();

        expect(
          (result as Success<CreateRequestOutcome>).value,
          isA<RequestAlreadyPending>(),
        );
      },
    );

    test(
      'sin code, 409 de cargo autorizado es RoleAlreadyAuthorized',
      () async {
        when(() => api.createRequest(any())).thenThrow(
          _dioError(
            409,
            message: 'Ya tiene ese cargo autorizado en la empresa.',
          ),
        );

        final result = await create();

        expect(
          (result as Success<CreateRequestOutcome>).value,
          isA<RoleAlreadyAuthorized>(),
        );
      },
    );

    test('404 es Error(NotFoundFailure) con el mensaje del servidor', () async {
      when(() => api.createRequest(any())).thenThrow(
        _dioError(404, message: 'No existe una empresa con ese RIF.'),
      );

      final result = await create();

      expect(result.failureOrNull, isA<NotFoundFailure>());
      expect(
        result.failureOrNull?.message,
        'No existe una empresa con ese RIF.',
      );
    });
  });

  test('reject manda el motivo recortado en el cuerpo', () async {
    when(() => api.reject(7, any())).thenAnswer((_) async => null);

    final result = await source.reject(7, reason: '  No lo conozco ');

    expect(result, isA<Success<void>>());
    verify(() => api.reject(7, {'reason': 'No lo conozco'})).called(1);
  });

  test('reject sin motivo, o en blanco, no manda reason', () async {
    // Opcional desde de8f67f87 (2026-12-04).
    when(() => api.reject(7, any())).thenAnswer((_) async => null);

    await source.reject(7);
    await source.reject(7, reason: '   ');

    verify(() => api.reject(7, <String, dynamic>{})).called(2);
  });

  test('revoke y approve no mandan cuerpo', () async {
    when(() => api.revoke(7)).thenAnswer((_) async => null);
    when(() => api.approve(7)).thenAnswer((_) async => null);

    await source.revoke(7);
    await source.approve(7);

    verify(() => api.revoke(7)).called(1);
    verify(() => api.approve(7)).called(1);
  });

  group('leaveCompany', () {
    test('200 es left, con el motivo recortado', () async {
      when(
        () => api.leaveCompany(any(), any()),
      ).thenAnswer(
        (_) async => {
          'rif': 'J313371661',
          'endedRelations': [31208282],
          'endedOn': '2026-12-07',
        },
      );

      final result = await source.leaveCompany(
        'J-31337166-1',
        reason: '  Ya no trabajo ahí. ',
      );

      expect(
        (result as Success<LeaveCompanyOutcome>).value,
        LeaveCompanyOutcome.left,
      );
      verify(
        () => api.leaveCompany('J-31337166-1', {
          'reason': 'Ya no trabajo ahí.',
        }),
      ).called(1);
    });

    test('sin motivo, o en blanco, va sin reason', () async {
      when(
        () => api.leaveCompany(any(), any()),
      ).thenAnswer((_) async => <String, dynamic>{});

      await source.leaveCompany('J313371661');
      await source.leaveCompany('J313371661', reason: '  ');

      verify(
        () => api.leaveCompany('J313371661', <String, dynamic>{}),
      ).called(2);
    });

    for (final (status, code, outcome) in [
      (404, 'RELATIONSHIP_LEAVE_NOT_FOUND', LeaveCompanyOutcome.notLinked),
      (
        409,
        'RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE',
        LeaveCompanyOutcome.onlyLegalRepresentative,
      ),
    ]) {
      test('el code $code es ${outcome.name}', () async {
        when(
          () => api.leaveCompany(any(), any()),
        ).thenThrow(_dioError(status, message: 'x', code: code));

        final result = await source.leaveCompany('J313371661');

        expect((result as Success<LeaveCompanyOutcome>).value, outcome);
      });
    }

    test('el 403 dentro de una empresa es un error', () async {
      when(() => api.leaveCompany(any(), any())).thenThrow(
        _dioError(
          403,
          message: 'Solo una persona natural puede hacerlo.',
          code: 'RELATIONSHIP_NATURAL_PERSON_ONLY',
        ),
      );

      final result = await source.leaveCompany('J313371661');

      expect(result.failureOrNull, isA<UnauthorizedFailure>());
    });

    test('un 409 sin el code conocido es un error', () async {
      when(
        () => api.leaveCompany(any(), any()),
      ).thenThrow(_dioError(409, message: 'Otro conflicto.'));

      final result = await source.leaveCompany('J313371661');

      expect(result.failureOrNull?.message, 'Otro conflicto.');
    });
  });

  group('cancelMyRequest', () {
    test('200 es RequestCancelled', () async {
      when(
        () => api.cancelMyRequest(8),
      ).thenAnswer((_) async => _request('CANCELLED'));

      final result = await source.cancelMyRequest(8);

      expect(
        (result as Success<CancelRequestOutcome>).value,
        isA<RequestCancelled>(),
      );
    });

    for (final (status, code) in [
      (404, 'RELATIONSHIP_REQUEST_NOT_FOUND'),
      (409, 'RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION'),
    ]) {
      test('el code $code es RequestNoLongerPending', () async {
        when(
          () => api.cancelMyRequest(8),
        ).thenThrow(_dioError(status, message: 'x', code: code));

        final result = await source.cancelMyRequest(8);

        expect(
          (result as Success<CancelRequestOutcome>).value,
          isA<RequestNoLongerPending>(),
        );
      });
    }

    test(
      'un 409 con otro code es un fallo, no una solicitud respondida',
      () async {
        when(() => api.cancelMyRequest(8)).thenThrow(
          _dioError(
            409,
            message: 'Hay otro cambio en curso para esta empresa.',
            code: 'COMPANY_WRITE_IN_PROGRESS',
          ),
        );

        final result = await source.cancelMyRequest(8);

        expect(result, isA<Error<CancelRequestOutcome>>());
      },
    );

    for (final status in [404, 409]) {
      test('sin code, $status es RequestNoLongerPending', () async {
        when(() => api.cancelMyRequest(8)).thenThrow(
          _dioError(
            status,
            message: 'Una solicitud APPROVED no puede pasar a CANCELLED.',
          ),
        );

        final result = await source.cancelMyRequest(8);

        expect(
          (result as Success<CancelRequestOutcome>).value,
          isA<RequestNoLongerPending>(),
        );
      });
    }

    test('un 403 es Error con el texto del servidor', () async {
      when(() => api.cancelMyRequest(8)).thenThrow(
        _dioError(403, message: 'Solo una persona natural puede hacerlo.'),
      );

      final result = await source.cancelMyRequest(8);

      expect(
        (result as Error<CancelRequestOutcome>).failure.message,
        'Solo una persona natural puede hacerlo.',
      );
    });
  });

  group('companyForRequest', () {
    Map<String, dynamic> party(String rif, String name) => {
      'taxpayerId': 7,
      'rif': rif,
      'name': name,
    };
    final role = {'code': '06', 'description': 'AUTORIZADO USO INTERNET'};

    test('trae la razon social, las relaciones y lo pendiente; pide sin '
        'guiones', () async {
      when(() => api.companyForRequest('J313371661')).thenAnswer(
        (_) async => {
          'rif': 'J313371661',
          'name': 'EXICOL C.A',
          'relationships': [
            {
              'relationId': 81234,
              'counterpart': party('J313371661', 'EXICOL C.A'),
              'role': role,
              'startedOn': '2026-11-06',
              'authorized': true,
            },
          ],
          'pendingRequests': [
            {
              'requestId': 6,
              'solicitant': party('V123456789', 'PEDRO PEREZ'),
              'company': party('J313371661', 'EXICOL C.A'),
              'role': role,
              'status': 'PENDING',
              'origin': 'COMPANY',
            },
          ],
        },
      );

      final result = await source.companyForRequest('J-31337166-1');

      final found = (result as Success<CompanyLookupOutcome>).value;
      final company = (found as CompanyFound).company;
      expect(company.name, 'EXICOL C.A');
      expect(company.relationships.single.authorized, isTrue);
      expect(company.pendingRequests.single.isInvitation, isTrue);
    });

    test('el 409 de empresa sin activar es un desenlace', () async {
      when(() => api.companyForRequest(any())).thenThrow(
        _dioError(
          409,
          message: 'La empresa no esta activada',
          code: 'RELATIONSHIP_COMPANY_NOT_ACTIVATED',
        ),
      );

      final result = await source.companyForRequest('J-31337166-1');

      expect(
        (result as Success<CompanyLookupOutcome>).value,
        isA<CompanyNotActivated>(),
      );
    });

    for (final code in ['RELATIONSHIP_COMPANY_NOT_FOUND', null]) {
      test('el 404 ${code ?? 'sin code'} es que no es una empresa', () async {
        when(
          () => api.companyForRequest(any()),
        ).thenThrow(_dioError(404, message: 'No existe', code: code));

        final result = await source.companyForRequest('V-13854622-1');

        expect(
          (result as Success<CompanyLookupOutcome>).value,
          isA<CompanyNotFound>(),
        );
      });
    }

    test('otro fallo se devuelve', () async {
      when(() => api.companyForRequest(any())).thenThrow(
        _dioError(
          400,
          message: 'El RIF de la empresa no tiene un formato valido.',
          code: 'RELATIONSHIP_COMPANY_RIF_INVALID',
        ),
      );

      final result = await source.companyForRequest('J-1');

      expect(
        (result as Error<CompanyLookupOutcome>).failure.message,
        'El RIF de la empresa no tiene un formato valido.',
      );
    });
  });

  test('isCompanyNotActivated por code y, sin el, por texto', () {
    expect(
      RelationshipErrors.isCompanyNotActivated(
        const ServerFailure(
          statusCode: 409,
          message: 'x',
          code: 'RELATIONSHIP_COMPANY_NOT_ACTIVATED',
        ),
      ),
      isTrue,
    );
    expect(
      RelationshipErrors.isCompanyNotActivated(
        const ServerFailure(
          statusCode: 409,
          message: 'La empresa no esta activada',
        ),
      ),
      isTrue,
    );
    expect(
      RelationshipErrors.isCompanyNotActivated(
        const ServerFailure(
          statusCode: 409,
          message: 'La empresa no esta activada',
          code: 'OTRO',
        ),
      ),
      isFalse,
    );
  });

  group('invite', () {
    Future<Result<InviteOutcome>> invite() =>
        source.invite(personRif: 'V-13854622-1', relationCode: '02');

    test('201 es InvitationSent y manda el cuerpo del spec', () async {
      when(() => api.invite(any())).thenAnswer(
        (_) async => {..._request('PENDING'), 'origin': 'COMPANY'},
      );

      final result = await invite();

      final outcome = (result as Success<InviteOutcome>).value;
      final invitation = (outcome as InvitationSent).invitation;
      expect(invitation.isInvitation, isTrue);
      expect(invitation.solicitant.name, 'FABIOLA');
      verify(
        () => api.invite({'personRif': 'V-13854622-1', 'relationCode': '02'}),
      ).called(1);
    });

    for (final (status, code, outcome) in [
      (
        409,
        'RELATIONSHIP_INVITATION_ALREADY_PENDING',
        isA<InvitationAlreadyPending>(),
      ),
      (
        409,
        'RELATIONSHIP_INVITATION_ALREADY_AUTHORIZED',
        isA<InvitationAlreadyAuthorized>(),
      ),
      (404, 'RELATIONSHIP_PERSON_NOT_FOUND', isA<InvitedPersonNotFound>()),
    ]) {
      test('el code $code decide sin mirar el texto', () async {
        when(() => api.invite(any())).thenThrow(
          _dioError(status, message: 'Un texto desconocido.', code: code),
        );

        final result = await invite();

        expect((result as Success<InviteOutcome>).value, outcome);
      });
    }

    for (final (status, message, outcome) in [
      (
        409,
        'Ya hay una solicitud o invitacion pendiente de esa persona con la '
            'empresa para ese cargo.',
        isA<InvitationAlreadyPending>(),
      ),
      (
        409,
        'La persona ya tiene ese cargo autorizado en la empresa.',
        isA<InvitationAlreadyAuthorized>(),
      ),
      (404, 'La persona no existe', isA<InvitedPersonNotFound>()),
    ]) {
      test('sin code, $status "$message" se lee igual', () async {
        when(
          () => api.invite(any()),
        ).thenThrow(_dioError(status, message: message));

        final result = await invite();

        expect((result as Success<InviteOutcome>).value, outcome);
      });
    }

    test('el 400 del RIF es un fallo con el texto del servidor', () async {
      when(() => api.invite(any())).thenThrow(
        _dioError(
          400,
          message: 'El RIF de la persona no tiene un formato valido.',
          code: 'RELATIONSHIP_PERSON_RIF_INVALID',
        ),
      );

      final result = await invite();

      expect(
        result.failureOrNull?.message,
        'El RIF de la persona no tiene un formato valido.',
      );
    });

    test('el 409 de copiar al contribuyente es un fallo', () async {
      when(() => api.invite(any())).thenThrow(
        _dioError(
          409,
          message: 'El contribuyente no se puede copiar a la base nueva.',
          code: 'TAXPAYER_RIF_TAKEN',
        ),
      );

      final result = await invite();

      expect(result, isA<Error<InviteOutcome>>());
    });
  });

  group('cancelInvitation', () {
    test('200 es RequestCancelled', () async {
      when(
        () => api.cancelInvitation(12),
      ).thenAnswer((_) async => _request('CANCELLED'));

      final result = await source.cancelInvitation(12);

      expect(
        (result as Success<CancelRequestOutcome>).value,
        isA<RequestCancelled>(),
      );
    });

    test('ya aceptada (409) es RequestNoLongerPending', () async {
      when(() => api.cancelInvitation(12)).thenThrow(
        _dioError(
          409,
          message: 'Una solicitud APPROVED no puede pasar a CANCELLED.',
          code: 'RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION',
        ),
      );

      final result = await source.cancelInvitation(12);

      expect(
        (result as Success<CancelRequestOutcome>).value,
        isA<RequestNoLongerPending>(),
      );
    });

    test('una solicitud de la persona (409) es un fallo', () async {
      when(() => api.cancelInvitation(12)).thenThrow(
        _dioError(
          409,
          message: 'La solicitud no es una invitacion de la empresa.',
          code: 'RELATIONSHIP_REQUEST_NOT_AN_INVITATION',
        ),
      );

      final result = await source.cancelInvitation(12);

      expect(result, isA<Error<CancelRequestOutcome>>());
    });
  });

  group('acceptInvitation y rejectInvitation', () {
    test('aceptar no manda cuerpo y es InvitationAnswered', () async {
      when(() => api.acceptInvitation(12)).thenAnswer(
        (_) async => {
          ..._request('APPROVED'),
          'origin': 'COMPANY',
          'relationId': 4410397,
        },
      );

      final result = await source.acceptInvitation(12);

      final outcome = (result as Success<AnswerInvitationOutcome>).value;
      expect((outcome as InvitationAnswered).invitation.relationId, 4410397);
    });

    test('rechazar no manda cuerpo', () async {
      when(
        () => api.rejectInvitation(12),
      ).thenAnswer((_) async => {..._request('REJECTED'), 'origin': 'COMPANY'});

      final result = await source.rejectInvitation(12);

      expect(
        (result as Success<AnswerInvitationOutcome>).value,
        isA<InvitationAnswered>(),
      );
      verify(() => api.rejectInvitation(12)).called(1);
    });

    for (final (status, code) in [
      (404, 'RELATIONSHIP_REQUEST_NOT_FOUND'),
      (409, 'RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION'),
      (404, null),
      (409, null),
    ]) {
      test(
        '$status ${code ?? 'sin code'} es InvitationNoLongerPending',
        () async {
          when(
            () => api.acceptInvitation(12),
          ).thenThrow(_dioError(status, message: 'x', code: code));

          final result = await source.acceptInvitation(12);

          expect(
            (result as Success<AnswerInvitationOutcome>).value,
            isA<InvitationNoLongerPending>(),
          );
        },
      );
    }

    test('un 400 es un fallo con el texto del servidor', () async {
      when(() => api.rejectInvitation(12)).thenThrow(
        _dioError(
          400,
          message: 'Solicitud inválida.',
          code: 'REQUEST_VALIDATION_FAILED',
        ),
      );

      final result = await source.rejectInvitation(12);

      expect(result.failureOrNull?.message, 'Solicitud inválida.');
    });
  });

  test('un DioException sin respuesta es Error(NetworkFailure)', () async {
    when(() => api.approve(7)).thenThrow(_dioError(null));

    final result = await source.approve(7);

    expect(result.failureOrNull, isA<NetworkFailure>());
  });

  test('un JSON con otra forma es UnknownFailure', () async {
    when(() => api.roles()).thenAnswer((_) async => 'nada');

    final result = await source.roles();

    expect(result.failureOrNull, isA<UnknownFailure>());
  });
}
