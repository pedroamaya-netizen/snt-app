import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/login_username.dart';

void main() {
  test('un usuario se escribe sin espacios y con su caja', () {
    expect(LoginUsername.prefillable(' MSalas1985 '), 'MSalas1985');
    expect(LoginUsername.prefillable('horizonte01'), 'horizonte01');
    expect(LoginUsername.prefillable('jpendiente000000022'), isNotNull);
  });

  test('un RIF o una cedula no se escriben', () {
    for (final value in [
      'V123456783',
      'v123456783',
      'V-12345678-3',
      'J-00000001-1',
      'J000000011',
      '12345678',
      '000000011',
    ]) {
      expect(LoginUsername.prefillable(value), isNull, reason: value);
    }
  });

  test('letra y ocho digitos es un usuario del padron, no un RIF', () {
    // Asi se llaman muchas cuentas viejas: la cedula sin digito verificador.
    expect(LoginUsername.prefillable('v27056028'), 'v27056028');
  });

  test('vacio o nulo no se escribe', () {
    expect(LoginUsername.prefillable(null), isNull);
    expect(LoginUsername.prefillable('   '), isNull);
  });

  group('mask', () {
    test('dos primeros, cinco asteriscos y el ultimo (Vercel UM)', () {
      expect(LoginUsername.mask('msalas1985'), 'ms*****5');
      expect(LoginUsername.mask('abcd'), 'ab*****d');
    });

    test(
      'usuario corto o vacio: solo asteriscos, para no revelarlo entero',
      () {
        expect(LoginUsername.mask(''), '*****');
        expect(LoginUsername.mask('a'), '*****');
        expect(LoginUsername.mask('abc'), '*****');
      },
    );

    test('recorta espacios antes de enmascarar', () {
      expect(LoginUsername.mask('  horizonte01 '), 'ho*****1');
      expect(LoginUsername.mask('  abc  '), '*****');
    });
  });
}
