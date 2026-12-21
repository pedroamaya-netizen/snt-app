import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';

import '../../../support/taxpayer_fixtures.dart';

void main() {
  test('sigue leyendo userId, username y roles', () {
    final user = MeResponseDto.fromJson(naturalMeJson).toEntity();

    expect(user.id, 1000001);
    expect(user.username, 'pnatural');
  });

  test('natural: identidad de persona, ordinaria', () {
    final identity = MeResponseDto.fromJson(naturalMeJson).toEntity().taxpayer!;

    expect(identity.rif, 'V000000019');
    expect(identity.displayName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    expect(identity.personhood, Personhood.natural);
    expect(identity.isSpecial, isFalse);
    expect(identity.withholdingAgent, isFalse);
  });

  test('ordinaria: juridica, no especial', () {
    final identity = MeResponseDto.fromJson(ordinaryMeJson)
        .toEntity()
        .taxpayer!;

    expect(identity.personhood, Personhood.legal);
    expect(identity.isSpecial, isFalse);
  });

  test('especial: juridica, especial y agente de retencion', () {
    final identity = MeResponseDto.fromJson(specialMeJson).toEntity().taxpayer!;

    expect(identity.personhood, Personhood.legal);
    expect(identity.isSpecial, isTrue);
    expect(identity.withholdingAgent, isTrue);
  });

  test('la cadena "null" y los campos ausentes no rompen el parseo', () {
    final dto = MeResponseDto.fromJson(const {
      'userId': 1,
      'username': 'u',
      'roles': ['CONTRIBUYENTE'],
      'userRif': 'null',
    });

    expect(dto.userRif, isNull);
    expect(dto.toEntity().taxpayer, isNull);
  });

  test('empresas: solo J/G, agrupadas', () {
    final links = MeResponseDto.fromJson(linkedMeJson).toEntity().links;

    expect(links.companies.single.rif, 'J401084400');
    expect(links.companies.single.relations, ['Directivo', 'Socio']);
    expect(links.origin, isNull);
  });

  test('token de switch: origen con el usuario de origen', () {
    final user = MeResponseDto.fromJson(switchedMeJson).toEntity();

    expect(user.links.origin, const SessionOrigin(username: 'pnatural'));
    expect(user.taxpayer!.isLegalEntity, isTrue);
  });

  test('sin empresas ni origen, links vacio', () {
    final user = MeResponseDto.fromJson(naturalMeJson).toEntity();
    expect(user.links, SessionLinks.none);
  });

  test('empresas con basura no rompen el parseo', () {
    final dto = MeResponseDto.fromJson(const {
      'userId': 1,
      'username': 'u',
      'roles': ['CONTRIBUYENTE'],
      'empresas': [
        'x',
        null,
        {'rifRelacion': 'null'},
      ],
      'origen': 'no-numero',
      'origenUsername': 'alguien',
    });
    expect(dto.toEntity().links, SessionLinks.none);
  });

  group('onboarding', () {
    Map<String, dynamic> me({Object? onboarding, bool omit = false}) => {
      'userId': 32436195,
      'username': 'vriverov',
      'roles': ['CONTRIBUYENTE'],
      'userRif': 'V178555509',
      'personalidad': '1',
      'empresas': [
        {
          'razonSocial': 'RIVERO VELÁSQUEZ VÍCTOR JOSÉ',
          'tipoRelacion': 'SOCIO',
          'rifRelacion': 'J400054435',
          'relacionRazonSocial': 'COOPERATIVA TECNO 2021 RI ',
          'onboarding': false,
        },
      ],
      if (!omit) 'onboarding': onboarding,
    };

    test('true: ya hizo el onboarding', () {
      final user = MeResponseDto.fromJson(me(onboarding: true)).toEntity();
      expect(user.hasCompletedOnboarding, isTrue);
    });

    test('false: el onboarding esta pendiente', () {
      final user = MeResponseDto.fromJson(me(onboarding: false)).toEntity();
      expect(user.hasCompletedOnboarding, isFalse);
    });

    test('sin el campo, no se pide: un backend viejo no encierra a nadie', () {
      final user = MeResponseDto.fromJson(me(omit: true)).toEntity();
      expect(user.hasCompletedOnboarding, isTrue);
    });

    test('el de la empresa no se confunde con el del usuario', () {
      // `empresas[].onboarding` es false, el del usuario true.
      final user = MeResponseDto.fromJson(me(onboarding: true)).toEntity();
      expect(user.hasCompletedOnboarding, isTrue);
    });

    test('forma parte de la igualdad del usuario', () {
      final done = MeResponseDto.fromJson(me(onboarding: true)).toEntity();
      final pending = MeResponseDto.fromJson(me(onboarding: false)).toEntity();
      expect(done, isNot(pending));
    });

    test('withLinks lo conserva', () {
      final user = MeResponseDto.fromJson(me(onboarding: false)).toEntity();
      expect(
        user.withLinks(SessionLinks.none).hasCompletedOnboarding,
        isFalse,
      );
    });
  });

  group('documentoIdentidad', () {
    String? idNumberOf(Object? value, {bool omit = false}) =>
        MeResponseDto.fromJson({
          ...naturalMeJson,
          if (!omit) 'documentoIdentidad': value,
        }).toEntity().idNumber;

    test('el numero como texto queda tal cual', () {
      expect(idNumberOf('17855550'), '17855550');
    });

    test('como numero JSON tambien se lee', () {
      expect(idNumberOf(17855550), '17855550');
    });

    test('con letra, guion o puntos quedan solo los digitos', () {
      // El formato no esta confirmado: el de inscripcion lleva la letra.
      expect(idNumberOf('V17855550'), '17855550');
      expect(idNumberOf('V-17.855.550'), '17855550');
    });

    test('ausente, null, "null" o sin digitos es null', () {
      expect(idNumberOf(null, omit: true), isNull);
      expect(idNumberOf(null), isNull);
      expect(idNumberOf('null'), isNull);
      expect(idNumberOf('V-'), isNull);
    });

    test('enmascarado (token opaco) es null, no los digitos visibles', () {
      // Desde el token opaco `/me` cambia por `*` todo digito salvo los
      // ultimos 4. Quedarse con "7106" haria fallar toda comparacion con la
      // cedula; sin el dato, quien lo usa la saca del RIF.
      expect(idNumberOf('V-****7106'), isNull);
      expect(idNumberOf('J-*****678-9'), isNull);
      expect(idNumberOf('****'), isNull);
    });

    test('forma parte de la igualdad y withLinks lo conserva', () {
      final user = MeResponseDto.fromJson(const {
        ...naturalMeJson,
        'documentoIdentidad': '1',
      }).toEntity();
      final other = MeResponseDto.fromJson(const {
        ...naturalMeJson,
        'documentoIdentidad': '2',
      }).toEntity();

      expect(user, isNot(other));
      expect(user.withLinks(SessionLinks.none).idNumber, '1');
    });

    test('no se imprime en el toString', () {
      final user = MeResponseDto.fromJson(const {
        ...naturalMeJson,
        'documentoIdentidad': '17855550',
      }).toEntity();

      expect(user.toString(), isNot(contains('17855550')));
    });
  });
}
