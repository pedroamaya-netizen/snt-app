import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';

void main() {
  test('RelationshipDto lee el ejemplo de socio de EXICOL', () {
    final dto = RelationshipDto.fromJson(const {
      'relationId': 31208282,
      'counterpart': {
        'taxpayerId': 7562240,
        'rif': 'J313371661',
        'name': 'EXICOL C.A',
      },
      'role': {'code': '02', 'description': 'SOCIO'},
      'startedOn': '2010-05-18',
      'authorized': false,
    });

    expect(dto.relationId, 31208282);
    expect(dto.counterpart.rif, 'J313371661');
    expect(dto.role.code, '02');
    expect(dto.startedOn, '2010-05-18');
    expect(dto.authorized, isFalse);
  });

  group('T1 MR 2', () {
    test('un cargo de purpose=INVITE trae default y summary', () {
      final roles = [
        for (final json in const [
          {
            'code': '02',
            'description': 'SOCIO',
            'summary':
                'Consulta la empresa, descarga sus documentos y aprueba o '
                'rechaza las solicitudes de acceso.',
          },
          {
            'code': '06',
            'description': 'AUTORIZADO USO INTERNET',
            'default': true,
            'summary': 'Consulta la empresa y descarga sus documentos.',
          },
        ])
          RelationshipRoleDto.fromJson(json),
      ];

      expect(roles[0].preselected, isFalse);
      expect(roles[0].summary, startsWith('Consulta la empresa, descarga'));
      expect(roles[1].preselected, isTrue);
      expect(
        roles[1].summary,
        'Consulta la empresa y descarga sus documentos.',
      );
    });

    test('sin purpose no hay default ni summary', () {
      final role = RelationshipRoleDto.fromJson(const {
        'code': '01',
        'description': 'REPRESENTANTE LEGAL',
      });

      expect(role.preselected, isFalse);
      expect(role.summary, isNull);
    });

    test('accessAdmin se lee y, si falta, es false', () {
      Map<String, dynamic> relation({Object? accessAdmin}) => {
        'relationId': 1,
        'counterpart': {'rif': 'V138546221'},
        'role': {'code': '06', 'description': 'AUTORIZADO USO INTERNET'},
        'authorized': true,
        'accessAdmin': ?accessAdmin,
      };

      expect(
        RelationshipDto.fromJson(relation(accessAdmin: true)).accessAdmin,
        isTrue,
      );
      expect(RelationshipDto.fromJson(relation()).accessAdmin, isFalse);
      expect(
        RelationshipDto.fromJson(relation(accessAdmin: 'S')).accessAdmin,
        isFalse,
      );
    });
  });

  test('RelationshipRequestDto lee la solicitud pendiente', () {
    final dto = RelationshipRequestDto.fromJson(const {
      'requestId': 5,
      'solicitant': {
        'taxpayerId': 11286188,
        'rif': 'V138546221',
        'name': 'CANO PIRA FABIOLA',
      },
      'company': {
        'taxpayerId': 7562240,
        'rif': 'J313371661',
        'name': 'EXICOL C.A',
      },
      'role': {'code': '06', 'description': 'AUTORIZADO USO INTERNET'},
      'status': 'PENDING',
      'reason': null,
      'requestedAt': '2026-11-09T10:00:00',
      'resolvedAt': null,
      'relationId': null,
    });

    expect(dto.requestId, 5);
    expect(dto.status, RelationshipStatus.pending);
    expect(dto.relationId, isNull);
    expect(dto.company.name, 'EXICOL C.A');
  });

  test(
    'origin separa la invitacion de la solicitud; sin origin, solicitud',
    () {
      RelationshipRequestDto parse(String? origin) =>
          RelationshipRequestDto.fromJson({
            'requestId': 12,
            'solicitant': const {'rif': 'V138546221'},
            'company': const {'rif': 'J313371661'},
            'role': const {'code': '02', 'description': 'SOCIO'},
            'status': 'PENDING',
            'origin': ?origin,
          });

      expect(parse('COMPANY').isInvitation, isTrue);
      expect(parse('PERSON').isInvitation, isFalse);
      expect(parse(null).isInvitation, isFalse);
    },
  );

  test('una pagina con page 0 y totalPages 2 tiene siguiente', () {
    final page = RelationshipPageDto.fromJson(
      const {
        'content': <Map<String, dynamic>>[],
        'page': 0,
        'size': 100,
        'totalElements': 150,
        'totalPages': 2,
      },
      RelationshipDto.fromJson,
    );

    expect(page.hasNext, isTrue);
  });

  test('una contraparte con rif y name nulos no lanza', () {
    final dto = RelationshipDto.fromJson(const {
      'relationId': 1,
      'counterpart': {'rif': null, 'name': null},
      'role': {'code': '01', 'description': 'REPRESENTANTE LEGAL'},
      'authorized': true,
    });

    expect(dto.counterpart.rif, isNull);
    expect(dto.counterpart.name, isNull);
  });
}
