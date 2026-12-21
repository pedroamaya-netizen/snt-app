import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';

void main() {
  late FakeAuthRemoteDataSource fake;

  setUp(() => fake = FakeAuthRemoteDataSource(latency: Duration.zero));

  Future<SignInResponseDto> signInWithDemo() async => fake.signIn(
    username: FakeAuthRemoteDataSource.demoUsername,
    password: FakeAuthRemoteDataSource.demoPassword,
    captchaToken: 'fake-captcha-token',
  );

  group('FakeAuthRemoteDataSource', () {
    test('acepta el par de demostracion del diseno', () async {
      final response = await signInWithDemo();

      expect(response.token, isNotEmpty);
    });

    test('tolera mayusculas y espacios en el usuario', () async {
      // El teclado del telefono capitaliza la primera letra sin que nadie lo
      // pida: rechazar por eso seria un error inventado por la maqueta.
      final response = await fake.signIn(
        username: '  MSalas1985 ',
        password: FakeAuthRemoteDataSource.demoPassword,
        captchaToken: 'fake-captcha-token',
      );

      expect(response.token, isNotEmpty);
    });

    test('rechaza la clave incorrecta con un 401 y el mensaje del comp', () {
      // El fake tiene que fallar igual que el backend real: si devolviera el
      // error de otra forma, el camino de error que se prueba en dev no seria
      // el que corre en produccion.
      expect(
        fake.signIn(
          username: FakeAuthRemoteDataSource.demoUsername,
          password: 'incorrecta',
          captchaToken: 'cualquiera',
        ),
        throwsA(
          isA<DioException>()
              .having((e) => e.response?.statusCode, 'statusCode', 401)
              .having(
                (e) => (e.response?.data as Map)['message'],
                'message',
                FakeAuthRemoteDataSource.wrongCredentialsMessage,
              ),
        ),
      );
    });

    test('rechaza un usuario desconocido con el mismo 401', () {
      // El mismo mensaje para usuario inexistente y clave incorrecta: decir
      // "ese usuario no existe" le confirma a un atacante cuales si existen.
      expect(
        fake.signIn(
          username: 'otrousuario',
          password: FakeAuthRemoteDataSource.demoPassword,
          captchaToken: 'cualquiera',
        ),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
    });

    group('captcha por riesgo (2026-11-23)', () {
      Future<Map<String, dynamic>> rejection({String? captchaToken}) async {
        try {
          await fake.signIn(
            username: FakeAuthRemoteDataSource.demoUsername,
            password: 'incorrecta',
            captchaToken: captchaToken,
          );
        } on DioException catch (e) {
          return e.response!.data as Map<String, dynamic>;
        }
        throw StateError('se esperaba un rechazo');
      }

      test('entra sin captcha', () async {
        final response = await fake.signIn(
          username: FakeAuthRemoteDataSource.demoUsername,
          password: FakeAuthRemoteDataSource.demoPassword,
        );
        expect(response.token, isNotEmpty);
      });

      test('el segundo rechazo pide el captcha, y sin el despues es '
          'CAPTCHA_REQUIRED', () async {
        expect(await rejection(), isNot(contains('captchaRequired')));
        expect((await rejection())['captchaRequired'], isTrue);

        final blocked = await rejection();
        expect(blocked['code'], 'CAPTCHA_REQUIRED');
        expect(blocked['captchaRequired'], isTrue);

        // Con captcha vuelve a evaluarse la clave.
        final withCaptcha = await rejection(captchaToken: 'cap');
        expect(withCaptcha, isNot(contains('code')));
      });
    });

    test('me devuelve el usuario del login', () async {
      await signInWithDemo();

      final user = await fake.me();

      expect(user.username, FakeAuthRemoteDataSource.demoUsername);
      expect(user.roles, ['CONTRIBUYENTE']);
    });

    test('el usuario demo ya hizo el onboarding', () async {
      await signInWithDemo();

      expect((await fake.me()).onboarding, isTrue);
    });

    test('el usuario pendiente entra y responde onboarding false', () async {
      await fake.signIn(
        username: FakeAuthRemoteDataSource.demoPendingUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
        captchaToken: 'fake-captcha-token',
      );

      final user = await fake.me();

      expect(user.username, FakeAuthRemoteDataSource.demoPendingUsername);
      expect(user.onboarding, isFalse);
    });

    test('el usuario pendiente esta asociado a la empresa pendiente', () async {
      // Es quien opera la empresa en el camino A en dev: escribe su cedula
      // en el panel e inicia sesion con su usuario, y la app comprueba que
      // la empresa este entre las suyas.
      await fake.signIn(
        username: FakeAuthRemoteDataSource.demoPendingUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
        captchaToken: 'fake-captcha-token',
      );

      final user = (await fake.me()).toEntity();

      expect(
        user.links.companies.map((company) => company.rif),
        contains(FakeAuthRemoteDataSource.demoCompanyRif),
      );
    });

    test('la empresa pendiente entra como juridica sin onboarding', () async {
      // Es la cuenta del acceso empresarial del onboarding en dev.
      await fake.signIn(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
        captchaToken: 'fake-captcha-token',
      );

      final user = (await fake.me()).toEntity();

      expect(user.taxpayer?.isLegalEntity, isTrue);
      expect(user.taxpayer?.rif, FakeAuthRemoteDataSource.demoCompanyRif);
      expect(user.hasCompletedOnboarding, isFalse);
    });

    test('me responde tras reiniciar el proceso', () async {
      // Instancia nueva = proceso reiniciado. El token sigue en el
      // almacenamiento seguro, asi que la restauracion de sesion debe funcionar
      // en dev y no expulsar al usuario.
      final restarted = FakeAuthRemoteDataSource(latency: Duration.zero);

      final user = await restarted.me();

      expect(user.username, isNotEmpty);
    });
  });

  group('FakeAuthRemoteDataSource switch', () {
    test('switch a la empresa demo y back vuelven a la persona', () async {
      await fake.switchSession(FakeAuthRemoteDataSource.demoCompanyRif);
      final company = await fake.meWith('x');
      expect(company.origenUsername, FakeAuthRemoteDataSource.demoUsername);

      await fake.restoreSession();
      final person = await fake.meWith('x');
      expect(person.origenUsername, isNull);
      expect(person.empresas, isNotEmpty);
    });

    test('switch a un RIF ajeno responde 403', () async {
      await expectLater(
        fake.switchSession('J999999999'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            403,
          ),
        ),
      );
    });

    test('back sin haber cambiado responde 400', () async {
      await expectLater(
        fake.restoreSession(),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            400,
          ),
        ),
      );
    });
  });
}
