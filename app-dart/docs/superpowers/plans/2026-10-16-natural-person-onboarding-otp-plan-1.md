# Persona natural — OTP reales (Plan 1: captcha, sesión y "ya tengo usuario") Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mover el captcha a `core/`, construir la capa de la sesión de onboarding
(`/api/onboarding/*`) y dejar el camino "ya tengo usuario SENIAT" con prueba de vida antes del
correo y OTP reales de correo y teléfono.

**Architecture:** El captcha pasa a `lib/core/captcha/` (API, repositorio con fake, notifier y
widget) y lo consumen `auth` y `onboarding` sin depender entre sí. La sesión de onboarding es un
repositorio nuevo de `features/onboarding` (retrofit + fake), y su estado vive en
`OnboardingData`. Las pantallas de contacto y OTP pasan a recibir callbacks asíncronos. El router
decide por camino: real para "ya tengo usuario", y demo, con el comportamiento de hoy, para "soy
nuevo", empresa y Perfil.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 + riverpod_generator 4.0.3, freezed 3.2.5,
json_serializable 6.13.0, retrofit 4.10 + dio 5.11, go_router 17.5, mocktail.

**Spec:** `docs/superpowers/specs/2026-10-16-natural-person-onboarding-otp-design.md`

**Alcance de este plan:** fases 1, 2 y 3 de la spec (§8), más la documentación de lo que cambia.
Las fases 4 y 5 ("soy nuevo" completo, signup) van en el Plan 2, que se escribe al cerrar este,
sobre el código ya integrado.

## Global Constraints

- Todo comando de Flutter/Dart va con `fvm` (`fvm flutter …`, `fvm dart …`). Codegen: `make gen`.
- Prohibido `pub upgrade` y cualquier paquete nuevo (CLAUDE.md §2).
- `domain` es Dart puro: sin `flutter`, `dio` ni Riverpod (CLAUDE.md §3.1).
- Una feature no importa otra; lo compartido sube a `core/` (CLAUDE.md §3.6). `core/` no importa
  `features/`, salvo `bootstrap.dart` y `core/router/*` (CLAUDE.md §3.7).
- `mapDioException` es el único lugar que lee un `statusCode` (CLAUDE.md §3 "Errores").
- Providers con I/O: `@Riverpod(retry: _noAutoRetry)` (CLAUDE.md §7).
- Todo miembro público lleva dartdoc; líneas de 80 columnas; los comentarios de código van en
  ASCII y el texto que ve el usuario lleva acentos (CLAUDE.md §3 "Interfaz", §6, §7).
- Al mover un archivo con `part`, se borran sus generados y se regeneran (CLAUDE.md §7).
- Todos los endpoints de `/api/onboarding/**` van sin JWT (`AuthInterceptor.skipAuthFlag`) y los
  POST que escriben llevan `RetryInterceptor.noRetryFlag`.
- `sessionToken` solo en memoria (`OnboardingData`).
- `fvm flutter analyze` con 0 issues y `make test` en verde al cerrar cada fase. Antes de cada
  `analyze` correr `fvm dart format lib test`: el código del plan no siempre respeta las 80
  columnas, y el formateador lo corrige (lo que no corrija, se corta a mano).
- Fases (preferencia de trabajo de Ezequiel): al cerrar la **Fase 1** (Task 1), la **Fase 2**
  (Tasks 2-3) y la **Fase 3** (Tasks 4-8) se corren `fvm flutter analyze` y `make test`, se pega
  la salida real y se **para** hasta que Ezequiel dé el visto bueno.

## Review Focus

1. **Pedir otro código anula el anterior:** después de "Reenviar", el `verificationId` viejo no
   debe volver a usarse. Lo prueba Task 4 (`requestContactCode` reemplaza el desafío).
2. **Reintentar el guardado tras un código aceptado no vuelve a validar:** si `PUT email/me` falla
   con el código ya aceptado, "Verificar código" solo reintenta el guardado, porque revalidar daría
   «La verificación ya no está activa». Lo prueba Task 7 (`codeAccepted`).
3. **Un 404 después de la prueba de vida no manda otra vez a la cámara:** si SAIME no dejó la
   verificación registrada, se muestra un mensaje. Lo prueba Task 7.
4. **Sesión vencida a mitad del correo:** vuelve a "Verificar identidad", no se queda en un error
   sin salida. Lo prueba Task 7 (`isExpiredSession`).
5. **Los demás consumidores no cambian de comportamiento:** "soy nuevo", empresa y Perfil →
   Actualizar RIF siguen con el código demo `123456`. Lo prueba Task 6 (`demoOtpCheck`) y Task 7
   (prueba del camino nuevo).

---

## Mapa de archivos

**Fase 1: captcha a `core/`**
- Crear `lib/core/captcha/captcha_challenge.dart`: entity (movida desde auth).
- Crear `lib/core/captcha/captcha_dtos.dart`: `VerifyCaptchaRequestDto` (movido desde
  `auth_dtos.dart`).
- Crear `lib/core/captcha/captcha_api.dart`: los tres endpoints (retrofit).
- Crear `lib/core/captcha/captcha_repository.dart`: interfaz, implementación real y fake.
- Crear `lib/core/captcha/captcha_providers.dart`: providers de API y repositorio.
- Crear `lib/core/captcha/captcha_notifier.dart`: `Captcha` (`captchaProvider`), movido.
- Crear `lib/core/captcha/captcha_field.dart`: `CaptchaField`, movido.
- Modificar auth: `auth_api.dart`, `auth_remote_data_source.dart`, `auth_repository.dart`,
  `auth_repository_impl.dart`, `dtos/auth_dtos.dart`, `auth_notifier.dart`,
  `screens/login_screen.dart`.
- Modificar el router: `lib/core/router/onboarding_routes.dart` (imports).
- Borrar `features/auth/domain/entities/captcha_challenge.dart`,
  `features/auth/presentation/captcha_notifier.dart` (+ `.g.dart`) y
  `features/auth/presentation/widgets/captcha_field.dart`.

**Fase 2: fallos y datos de la sesión**
- Modificar `lib/core/error/failure.dart` y `lib/core/error/error_mapper.dart`.
- Crear en `lib/features/onboarding/domain/`:
  - `entities/onboarding_session.dart`
  - `onboarding_session_repository.dart`
- Crear en `lib/features/onboarding/data/`:
  - `dtos/onboarding_session_dtos.dart`
  - `onboarding_session_api.dart`
  - `onboarding_session_repository_impl.dart`
  - `fake_onboarding_session_repository.dart`
- Crear `lib/features/onboarding/presentation/onboarding_session_providers.dart`.

**Fase 3: camino "ya tengo usuario"**
- Modificar el estado y el notifier:
  - `domain/entities/onboarding_data.dart`
  - `domain/entities/onboarding_step.dart`
  - `presentation/onboarding_notifier.dart`
- Crear las piezas nuevas de pantalla:
  - `presentation/screens/identity_check_screen.dart`
  - `presentation/otp_check.dart`
  - `presentation/contact_verification_messages.dart`
- Modificar `presentation/screens/contact_verification_screens.dart`.
- Modificar el router: `lib/core/router/onboarding_routes.dart` y `lib/core/router/profile_routes.dart`.
- Documentación:
  - `docs/features/onboarding.md`
  - `docs/features/auth.md`
  - `docs/backend-api.md`
  - `CLAUDE.md` (§3 "Capa de red": URL de la colección)

---

## Fase 1

### Task 1: Captcha a `core/captcha`

**Files:**
- Create: `lib/core/captcha/captcha_challenge.dart`, `captcha_dtos.dart`, `captcha_api.dart`,
  `captcha_repository.dart`, `captcha_providers.dart`, `captcha_notifier.dart`,
  `captcha_field.dart`
- Modify: `lib/features/auth/data/auth_api.dart:21-46`,
  `lib/features/auth/data/auth_remote_data_source.dart`,
  `lib/features/auth/domain/auth_repository.dart:20-37`,
  `lib/features/auth/data/auth_repository_impl.dart:46-72`,
  `lib/features/auth/data/dtos/auth_dtos.dart:54-72`,
  `lib/features/auth/presentation/auth_notifier.dart:13-17,152-182,227-233`,
  `lib/features/auth/presentation/screens/login_screen.dart:17`,
  `lib/core/router/onboarding_routes.dart` (imports)
- Delete: `lib/features/auth/domain/entities/captcha_challenge.dart`,
  `lib/features/auth/presentation/captcha_notifier.dart`,
  `lib/features/auth/presentation/captcha_notifier.g.dart`,
  `lib/features/auth/presentation/widgets/captcha_field.dart`
- Test: crear `test/core/captcha/captcha_repository_test.dart`; modificar
  `test/features/auth/data/auth_repository_impl_test.dart`,
  `test/features/auth/data/fake_auth_remote_data_source_test.dart`,
  `test/features/auth/presentation/auth_notifier_test.dart`,
  `test/features/auth/presentation/login_screen_test.dart`,
  `test/core/router/app_router_test.dart`, `test/live/auth_api_live_test.dart`

**Interfaces:**
- Produces:
  - `CaptchaChallenge({required String token, required Uint8List image})`
    (`package:seniat/core/captcha/captcha_challenge.dart`)
  - `abstract interface class CaptchaRepository { Future<Result<CaptchaChallenge>> requestCaptcha(); Future<Result<bool>> verifyCaptcha({required String token, required String code}); }`
  - `ApiCaptchaRepository(CaptchaApi)` y `FakeCaptchaRepository({Duration latency})`
  - `captchaRepositoryProvider`, `captchaApiProvider` (`captcha_providers.dart`)
  - `captchaProvider` (clase `Captcha`, `captcha_notifier.dart`) con `refresh()`
  - `CaptchaField` (`captcha_field.dart`), misma firma que hoy

- [ ] **Step 1: Escribir la prueba del repositorio en su lugar nuevo (falla: no existe)**

Crear `test/core/captcha/captcha_repository_test.dart`:

```dart
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/result.dart';

class _MockCaptchaApi extends Mock implements CaptchaApi {}

DioException _httpError(int statusCode) {
  final options = RequestOptions(path: '/api/captcha');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: statusCode),
  );
}

void main() {
  late _MockCaptchaApi api;
  late ApiCaptchaRepository repository;

  setUpAll(() {
    registerFallbackValue(const VerifyCaptchaRequestDto(token: '', code: ''));
  });

  setUp(() {
    api = _MockCaptchaApi();
    repository = ApiCaptchaRepository(api);
  });

  group('ApiCaptchaRepository.requestCaptcha', () {
    test('encadena token e imagen en ese orden y recorta el token', () async {
      // `GET /api/captcha` es el request que genera el codigo: sin la imagen
      // pedida, verificar falla siempre.
      when(api.captchaToken).thenAnswer((_) async => 'uuid-1\n');
      when(() => api.captchaImage('uuid-1')).thenAnswer((_) async => [1, 2]);

      final result = await repository.requestCaptcha();

      final challenge = (result as Success<CaptchaChallenge>).value;
      expect(challenge.token, 'uuid-1');
      expect(challenge.image, Uint8List.fromList([1, 2]));
      verifyInOrder([api.captchaToken, () => api.captchaImage('uuid-1')]);
    });

    test('un fallo de la imagen es un Error, no una excepcion', () async {
      when(api.captchaToken).thenAnswer((_) async => 'uuid-1');
      when(() => api.captchaImage(any())).thenThrow(_httpError(500));

      expect(await repository.requestCaptcha(), isA<Error<CaptchaChallenge>>());
    });
  });

  group('ApiCaptchaRepository.verifyCaptcha', () {
    test('manda el codigo recortado y en mayusculas', () async {
      when(() => api.verifyCaptcha(any())).thenAnswer((_) async => true);

      await repository.verifyCaptcha(token: 'uuid-1', code: ' gyq8jz ');

      verify(
        () => api.verifyCaptcha(
          const VerifyCaptchaRequestDto(token: 'uuid-1', code: 'GYQ8JZ'),
        ),
      ).called(1);
    });

    test('false es un Success: el token sigue vivo', () async {
      when(() => api.verifyCaptcha(any())).thenAnswer((_) async => false);

      final result = await repository.verifyCaptcha(token: 't', code: 'x');

      expect((result as Success<bool>).value, isFalse);
    });
  });

  group('FakeCaptchaRepository', () {
    final fake = FakeCaptchaRepository(latency: Duration.zero);

    test('emite un token distinto en cada pedido', () async {
      final first = await fake.requestCaptcha();
      final second = await fake.requestCaptcha();
      expect(
        (first as Success<CaptchaChallenge>).value.token,
        isNot((second as Success<CaptchaChallenge>).value.token),
      );
    });

    test('solo rechaza el codigo vacio', () async {
      expect(
        await fake.verifyCaptcha(token: 't', code: 'ABC123'),
        isA<Success<bool>>().having((s) => s.value, 'value', isTrue),
      );
      expect(
        await fake.verifyCaptcha(token: 't', code: '   '),
        isA<Success<bool>>().having((s) => s.value, 'value', isFalse),
      );
    });
  });
}
```

- [ ] **Step 2: Correrla y verificar que falla**

Run: `fvm flutter test test/core/captcha/captcha_repository_test.dart`
Expected: FAIL de compilación (`Target of URI doesn't exist: 'package:seniat/core/captcha/...'`).

- [ ] **Step 3: Crear la entity y el DTO en `core/captcha`**

`lib/core/captcha/captcha_challenge.dart`: copiar **verbatim** el contenido de
`lib/features/auth/domain/entities/captcha_challenge.dart` (la clase `CaptchaChallenge` con su
dartdoc y su `toString`). No cambia nada más que la ruta.

`lib/core/captcha/captcha_dtos.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'captcha_dtos.freezed.dart';
part 'captcha_dtos.g.dart';

// Mover aca, verbatim, el bloque `VerifyCaptchaRequestDto` de
// `lib/features/auth/data/dtos/auth_dtos.dart` (lineas 54-72: dartdoc,
// `@freezed abstract class VerifyCaptchaRequestDto` y su `fromJson`).
```

El comentario de arriba es la instrucción del paso: el archivo final contiene la clase movida y no
ese comentario. Borrar el bloque de `auth_dtos.dart`.

- [ ] **Step 4: Crear `lib/core/captcha/captcha_api.dart`**

```dart
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/network/auth_interceptor.dart';

part 'captcha_api.g.dart';

/// Captcha de `auth-service`: lo piden el login, la apertura de la sesion de
/// onboarding y, mas adelante, el alta de usuario.
///
/// Vive en `core` porque lo consumen dos features que no pueden importarse
/// entre si. Los tres pasos van sin `Authorization`: son publicos.
@RestApi()
abstract class CaptchaApi {
  /// Crea el cliente sobre [dio].
  factory CaptchaApi(Dio dio, {String? baseUrl}) = _CaptchaApi;

  /// Paso 1: pide un token nuevo.
  ///
  /// Devuelve el **UUID pelado en texto plano**, no un JSON. De ahi el
  /// `ResponseType.plain`.
  @GET('/api/captcha/token')
  @DioResponseType(ResponseType.plain)
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<String> captchaToken();

  /// Paso 2: baja la imagen del desafio. **Este request genera el codigo.**
  @GET('/api/captcha')
  @DioResponseType(ResponseType.bytes)
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<List<int>> captchaImage(@Query('token') String token);

  /// Paso 3: verifica el codigo. Responde un booleano crudo; `false` es
  /// codigo incorrecto, no error.
  @POST('/api/captcha')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<bool> verifyCaptcha(@Body() VerifyCaptchaRequestDto body);
}
```

- [ ] **Step 5: Crear `lib/core/captcha/captcha_repository.dart`**

```dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';

/// Desafio de captcha: pedirlo y verificarlo.
///
/// **Nunca lanza.** Todo fallo viaja como `Error<Failure>`.
abstract interface class CaptchaRepository {
  /// Pide un desafio nuevo: token + imagen, en ese orden. Es de un solo uso:
  /// hay que pedir otro despues de cada intento que lo consuma.
  Future<Result<CaptchaChallenge>> requestCaptcha();

  /// Comprueba [code] contra la imagen de [token]. `false` no es un fallo:
  /// el token sigue vivo para reintentar.
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  });
}

/// Implementacion contra `auth-service`.
class ApiCaptchaRepository implements CaptchaRepository {
  /// Crea el repositorio.
  const ApiCaptchaRepository(this._api);

  final CaptchaApi _api;

  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() => _guard(() async {
    // El token llega en texto plano y a veces con un salto de linea: se
    // recorta antes de que viaje en un query string.
    final token = (await _api.captchaToken()).trim();
    final image = await _api.captchaImage(token);
    return CaptchaChallenge(token: token, image: Uint8List.fromList(image));
  });

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) {
    // El backend genera el codigo en mayusculas y compara distinguiendo caja;
    // el teclado del telefono no garantiza nada.
    return _guard(
      () => _api.verifyCaptcha(
        VerifyCaptchaRequestDto(token: token, code: code.trim().toUpperCase()),
      ),
    );
  }

  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Captcha en memoria para el flavor dev sin backend.
///
/// Acepta cualquier codigo menos el vacio, para que el estado de error de la
/// pantalla se pueda ver. La imagen es un patron de relleno.
class FakeCaptchaRepository implements CaptchaRepository {
  /// Crea el fake. [latency] simula la red para que los estados de carga se
  /// vean de verdad.
  FakeCaptchaRepository({this.latency = const Duration(milliseconds: 600)});

  /// Demora simulada de cada llamada.
  final Duration latency;

  var _counter = 0;

  // Mover aca, verbatim, el `_placeholderImage` (base64Decode) que hoy vive
  // en `FakeAuthRemoteDataSource`, como `static final Uint8List`.

  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() async {
    await Future<void>.delayed(latency);
    return Success(
      CaptchaChallenge(
        token: 'fake-captcha-token-${++_counter}',
        image: _placeholderImage,
      ),
    );
  }

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) async {
    await Future<void>.delayed(latency);
    return Success(code.trim().isNotEmpty);
  }
}
```

El comentario `Mover aca, verbatim…` es la instrucción: el archivo final tiene
`static final Uint8List _placeholderImage = base64Decode('iVBORw0K…');` con el mismo literal de
`auth_remote_data_source.dart:161-171`, y el `import 'dart:convert';` lo usa.

- [ ] **Step 6: Crear los providers y mover el notifier y el widget**

`lib/core/captcha/captcha_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';

part 'captcha_providers.g.dart';

/// Cliente REST del captcha sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
CaptchaApi captchaApi(Ref ref) => CaptchaApi(ref.watch(dioProvider));

/// Repositorio del captcha, real o falso segun el flavor.
///
/// Una sola instancia: el fake numera los tokens que emite.
@Riverpod(keepAlive: true)
CaptchaRepository captchaRepository(Ref ref) => AppConfig.useFakeAuth
    ? FakeCaptchaRepository()
    : ApiCaptchaRepository(ref.watch(captchaApiProvider));
```

`lib/core/captcha/captcha_notifier.dart`: copiar verbatim
`lib/features/auth/presentation/captcha_notifier.dart` con dos cambios:
- los imports pasan a `package:seniat/core/captcha/captcha_challenge.dart` y
  `package:seniat/core/captcha/captcha_providers.dart` (se quita `auth_providers.dart`);
- `_request()` lee `ref.read(captchaRepositoryProvider).requestCaptcha()`.

En el dartdoc de la clase, cambiar "Desafio de captcha vigente en la pantalla de login" por
"Desafio de captcha vigente en la pantalla que lo muestra (login, verificacion de identidad)".

`lib/core/captcha/captcha_field.dart`: copiar verbatim
`lib/features/auth/presentation/widgets/captcha_field.dart`, cambiando solo los imports de
`captcha_challenge.dart` y `captcha_notifier.dart` a sus rutas de `core/captcha`.

- [ ] **Step 7: Sacar el captcha de `auth`**

- `auth_api.dart`: borrar los métodos `captchaToken`, `captchaImage` y `verifyCaptcha` (líneas
  21-46) con sus dartdocs.
- `auth_remote_data_source.dart`:
  - borrar los tres métodos de captcha de la interfaz `AuthRemoteDataSource`, de
    `ApiAuthRemoteDataSource` y de `FakeAuthRemoteDataSource`;
  - borrar en el fake `_captchaCounter` y `_placeholderImage`;
  - borrar el párrafo de su dartdoc "**El captcha del fake acepta cualquier codigo.**…";
  - quitar los imports que queden sin uso (`dart:convert`, `dart:typed_data`).
- `auth_repository.dart`: borrar `requestCaptcha` y `verifyCaptcha` con sus dartdocs, y el import
  de `captcha_challenge.dart`. En el dartdoc de `login`, "[captchaToken] tiene que estar
  verificado con [verifyCaptcha]" pasa a "…verificado con `CaptchaRepository.verifyCaptcha`".
- `auth_repository_impl.dart`: borrar los overrides `requestCaptcha` y `verifyCaptcha` (líneas
  46-72) y los imports de `dart:typed_data` y `captcha_challenge.dart`.
- `auth_notifier.dart`:
  - import `package:seniat/core/captcha/captcha_notifier.dart` y
    `package:seniat/core/captcha/captcha_providers.dart`, en lugar de
    `features/auth/presentation/captcha_notifier.dart`;
  - en `login`, reemplazar `_repository.verifyCaptcha(` por
    `ref.read(captchaRepositoryProvider).verifyCaptcha(`.
- `login_screen.dart`: el import de `captcha_field.dart` pasa a
  `package:seniat/core/captcha/captcha_field.dart`.
- `onboarding_routes.dart`: el import de `CaptchaField` pasa a
  `package:seniat/core/captcha/captcha_field.dart`.
- Borrar los cuatro archivos listados en **Delete** (incluido el `.g.dart`: no se mueven
  generados).

- [ ] **Step 8: Regenerar y ajustar las pruebas existentes**

Run: `make gen`
Expected: genera `captcha_dtos.freezed.dart`, `captcha_dtos.g.dart`, `captcha_api.g.dart`,
`captcha_providers.g.dart` y `captcha_notifier.g.dart` en `lib/core/captcha/`, y reescribe
`auth_api.g.dart` y `auth_dtos.*`.

Ajustes en las pruebas:
- `test/features/auth/data/auth_repository_impl_test.dart`: borrar los grupos
  `AuthRepositoryImpl.requestCaptcha` y `AuthRepositoryImpl.verifyCaptcha` (líneas 58-145), el
  import de `captcha_challenge.dart` y `dart:typed_data` si queda sin uso.
- `test/features/auth/data/fake_auth_remote_data_source_test.dart`:
  - borrar los tres tests de captcha (líneas 77-96);
  - en los tests de `signIn` que usan `await fake.captchaToken()`, pasar el literal
    `'fake-captcha-token'`, que el fake ya no valida.
- `auth_notifier_test.dart`, `login_screen_test.dart` y `app_router_test.dart`, en los tres:
  1. Cambiar los imports de `captcha_challenge.dart` y `captcha_notifier.dart` a
     `core/captcha/…`, y agregar `import 'package:seniat/core/captcha/captcha_providers.dart';` e
     `import 'package:seniat/core/captcha/captcha_repository.dart';`.
  2. Declarar `class _MockCaptchaRepository extends Mock implements CaptchaRepository {}`.
  3. Crear `captcha = _MockCaptchaRepository()` en el `setUp`, junto a `repository`.
  4. Agregar `captchaRepositoryProvider.overrideWithValue(captcha)` a la lista de `overrides`
     del contenedor o `ProviderScope`.
  5. Reemplazar cada `repository.verifyCaptcha(` por `captcha.verifyCaptcha(`, tanto en los
     `when` como en los `verify`.
- `test/live/auth_api_live_test.dart`:
  - agregar `late CaptchaApi captcha;`, creado en `setUp` como
    `CaptchaApi(buildBareDio(baseUrl: baseUrl))`;
  - reemplazar `remote.captchaToken()` por `(await captcha.captchaToken()).trim()`,
    `remote.captchaImage(token)` por `captcha.captchaImage(token)` y
    `remote.verifyCaptcha(token: token, code: 'ZZZZZZ')` por
    `captcha.verifyCaptcha(VerifyCaptchaRequestDto(token: token, code: 'ZZZZZZ'))`.

- [ ] **Step 9: Correr las pruebas del captcha y de auth**

Run: `fvm flutter test test/core/captcha test/features/auth test/core/router/app_router_test.dart`
Expected: PASS.

- [ ] **Step 10: Fin de Fase 1. Análisis y suite completa**

Run: `fvm flutter analyze && make test`
Expected: `No issues found!` y todos los tests en verde. **Pegar la salida real y parar** hasta el
visto bueno.

- [ ] **Step 11: Commit**

```bash
git add lib/core/captcha lib/features/auth lib/core/router/onboarding_routes.dart test
git commit -m "refactor(captcha): move the captcha to core so onboarding can use it"
```

---

## Fase 2

### Task 2: `NotFoundFailure` y `RateLimitedFailure`

**Files:**
- Modify: `lib/core/error/failure.dart` (después de `ValidationFailure`),
  `lib/core/error/error_mapper.dart:50-68`
- Test: `test/core/error/error_mapper_test.dart:103-111`

**Interfaces:**
- Produces: `final class NotFoundFailure extends Failure` y
  `final class RateLimitedFailure extends Failure`, los dos con `{String message, Object? cause}`.

- [ ] **Step 1: Cambiar y agregar pruebas**

En `test/core/error/error_mapper_test.dart`, reemplazar el test
`'404 es UnknownFailure, no ServerFailure'` por:

```dart
    test('404 es NotFoundFailure, con el mensaje del servicio', () {
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 404,
          data: {'message': 'No encontrado', 'status': 404},
        ),
      );

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'No encontrado');
    });

    test('429 es RateLimitedFailure, con el mensaje del servicio', () {
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 429,
          data: {'message': 'Espere un momento antes de solicitar otro código.'},
        ),
      );

      expect(failure, isA<RateLimitedFailure>());
      expect(failure.message, contains('Espere un momento'));
    });

    test('el cuerpo por defecto de Spring (@Valid) usa el mensaje generico', () {
      // Sin `message`: es el body que Spring arma cuando falla `@Valid`.
      final failure = mapDioException(
        _exception(
          DioExceptionType.badResponse,
          statusCode: 400,
          data: {
            'timestamp': '2026-10-16T13:42:10.123+00:00',
            'status': 400,
            'error': 'Bad Request',
            'path': '/api/onboarding/contacts/otp/validate',
          },
        ),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.message, 'Revisa los datos ingresados.');
    });
```

Si `_exception` no acepta `data:`, agregar ese parámetro opcional (`Object? data`) y pasarlo como
`data:` al `Response<dynamic>` que arma.

- [ ] **Step 2: Correrlas y verificar que fallan**

Run: `fvm flutter test test/core/error/error_mapper_test.dart`
Expected: FAIL (`NotFoundFailure` / `RateLimitedFailure` no existen).

- [ ] **Step 3: Agregar las variantes**

En `lib/core/error/failure.dart`, después de `ValidationFailure`:

```dart
/// El recurso no existe, o el backend no quiere decir si existe (404).
///
/// Separado de [UnknownFailure] porque hay flujos que dependen de el: abrir la
/// sesion de onboarding responde 404 cuando la cedula todavia no paso por la
/// verificacion facial, y eso manda a la camara, no a un error.
final class NotFoundFailure extends Failure {
  /// Crea un [NotFoundFailure].
  const NotFoundFailure({
    super.message = 'No encontramos lo que buscabas.',
    super.cause,
  });

  @override
  String toString() => 'NotFoundFailure($message)';
}

/// Demasiados intentos en poco tiempo (429).
///
/// No se reintenta solo: el tope lo pone el servidor y reintentar lo agrava.
final class RateLimitedFailure extends Failure {
  /// Crea un [RateLimitedFailure].
  const RateLimitedFailure({
    super.message =
        'Hiciste demasiados intentos. Vuelve a intentarlo más tarde.',
    super.cause,
  });

  @override
  String toString() => 'RateLimitedFailure($message)';
}
```

En `lib/core/error/error_mapper.dart`, dentro del `switch (statusCode)` de `_mapStatusCode`,
antes de `>= 500 =>`:

```dart
    404 => NotFoundFailure(
      message: _serverMessage(response) ?? 'No encontramos lo que buscabas.',
      cause: exception,
    ),
    429 => RateLimitedFailure(
      message:
          _serverMessage(response) ??
          'Hiciste demasiados intentos. Vuelve a intentarlo más tarde.',
      cause: exception,
    ),
```

- [ ] **Step 4: Correr y verificar que pasan**

Run: `fvm flutter test test/core/error`
Expected: PASS.

- [ ] **Step 5: Correr la suite para detectar dependencias del 404 viejo**

Run: `make test`
Expected: PASS. Si algún test esperaba `UnknownFailure` para un 404 o un 429, se cambia a la
variante nueva (es el comportamiento buscado). No se toca código de producción por eso.

- [ ] **Step 6: Commit**

```bash
git add lib/core/error test/core/error
git commit -m "feat(error): tell 404 and 429 apart from unknown failures"
```

### Task 3: Capa de datos de la sesión de onboarding

**Files:**
- Create:
  - `lib/features/onboarding/domain/entities/onboarding_session.dart`
  - `lib/features/onboarding/domain/onboarding_session_repository.dart`
  - `lib/features/onboarding/data/dtos/onboarding_session_dtos.dart`
  - `lib/features/onboarding/data/onboarding_session_api.dart`
  - `lib/features/onboarding/data/onboarding_session_repository_impl.dart`
  - `lib/features/onboarding/data/fake_onboarding_session_repository.dart`
  - `lib/features/onboarding/presentation/onboarding_session_providers.dart`
- Test:
  - `test/features/onboarding/data/onboarding_session_repository_impl_test.dart`
  - `test/features/onboarding/data/fake_onboarding_session_repository_test.dart`

**Interfaces:**
- Consumes: `NotFoundFailure`, `RateLimitedFailure` (Task 2); `IdentityDocument`
  (`domain/entities/identity_document.dart`, ya existe: `.code`, `.serial`).
- Produces (en `onboarding_session.dart`):
  - `enum OnboardingNextStep { confirmEmail, confirmPhone, readyToRegister, unknown }`
  - `enum VerificationChannel { email, sms }`
  - `class SessionContact({required bool confirmed, String? masked})`
  - `class OnboardingSession({required String token, required DateTime? expiresAt, required SessionContact email, required SessionContact phone, required OnboardingNextStep nextStep})`
    con `OnboardingSession withNextStep(OnboardingNextStep)`
  - `class OtpChallenge({required String verificationId, required VerificationChannel channel, required String maskedDestination, required DateTime? expiresAt})`
  - `enum ContactUnavailableReason { invalidFormat, disposableDomain, alreadyLinked, unknown }`
  - `class ContactAvailability`: `.available()` y `.unavailable(ContactUnavailableReason)`, con
    `bool get isAvailable` y `ContactUnavailableReason? reason`
  - `sealed class SessionOpening` con `SessionOpened(OnboardingNextStep)`, `SessionNotVerified()`,
    `SessionOpeningWrongCaptcha()` y `SessionOpeningFailed(Failure)`
  - `const expiredSessionField = 'sessionToken'` y `bool isExpiredSession(Failure)`
- Produces (repositorio):
  - `OnboardingSessionRepository` con:
    - `open({required IdentityDocument document, required String captchaToken})` →
      `Result<OnboardingSession>`
    - `availability({required String sessionToken, required VerificationChannel channel, required String destination})`
      → `Result<ContactAvailability>`
    - `requestCode({…mismos parámetros…})` → `Result<OtpChallenge>`
    - `validateCode({required String sessionToken, required String verificationId, required String code})`
      → `Result<OnboardingNextStep>`
  - `ApiOnboardingSessionRepository(OnboardingSessionApi)` y
    `FakeOnboardingSessionRepository({Duration latency})` con `static const demoCode = '123456'`.
  - `onboardingSessionRepositoryProvider`.

- [ ] **Step 1: Escribir la prueba del repositorio real (falla: no existe)**

`test/features/onboarding/data/onboarding_session_repository_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

class _MockApi extends Mock implements OnboardingSessionApi {}

DioException _httpError(int statusCode, {Object? body}) {
  final options = RequestOptions(path: '/api/onboarding');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
    ),
  );
}

void main() {
  late _MockApi api;
  late ApiOnboardingSessionRepository repository;
  final document = IdentityDocument.fromParts(
    nationality: 'V',
    number: '17855550',
  );

  setUpAll(() {
    registerFallbackValue(
      const OpenOnboardingSessionRequestDto(
        identificationCode: '',
        identificationSerial: '',
        captchaToken: '',
      ),
    );
    registerFallbackValue(
      const ContactRequestDto(sessionToken: '', channel: '', destination: ''),
    );
    registerFallbackValue(
      const ValidateOtpRequestDto(
        sessionToken: '',
        verificationId: '',
        code: '',
      ),
    );
  });

  setUp(() {
    api = _MockApi();
    repository = ApiOnboardingSessionRepository(api);
  });

  group('open', () {
    test('manda CI + serial con letra y guion, y mapea la sesion', () async {
      when(() => api.openSession(any())).thenAnswer(
        (_) async => OnboardingSessionDto.fromJson(const {
          'sessionToken': 'tok-1',
          'expiresAt': '2026-10-17T01:42:10Z',
          'email': {'confirmed': true, 'masked': '****@dominio.com'},
          'phone': {'confirmed': false, 'masked': null},
          'nextStep': 'CONFIRM_PHONE',
        }),
      );

      final result = await repository.open(
        document: document,
        captchaToken: 'cap-1',
      );

      final session = (result as Success<OnboardingSession>).value;
      expect(session.token, 'tok-1');
      expect(session.nextStep, OnboardingNextStep.confirmPhone);
      expect(session.email.confirmed, isTrue);
      expect(session.email.masked, '****@dominio.com');
      expect(session.expiresAt, DateTime.utc(2026, 10, 17, 1, 42, 10));
      verify(
        () => api.openSession(
          const OpenOnboardingSessionRequestDto(
            identificationCode: 'CI',
            identificationSerial: 'V-17855550',
            captchaToken: 'cap-1',
          ),
        ),
      ).called(1);
    });

    test('un nextStep desconocido no revienta: es unknown', () async {
      when(() => api.openSession(any())).thenAnswer(
        (_) async => OnboardingSessionDto.fromJson(const {
          'sessionToken': 'tok-1',
          'nextStep': 'ALGO_NUEVO',
        }),
      );

      final result = await repository.open(
        document: document,
        captchaToken: 'c',
      );

      expect(
        (result as Success<OnboardingSession>).value.nextStep,
        OnboardingNextStep.unknown,
      );
    });

    test('404 es NotFoundFailure: no paso la verificacion facial', () async {
      when(() => api.openSession(any())).thenThrow(_httpError(404));

      final result = await repository.open(document: document, captchaToken: 'c');

      expect(result.failureOrNull, isA<NotFoundFailure>());
    });

    test('429 es RateLimitedFailure', () async {
      when(() => api.openSession(any())).thenThrow(_httpError(429));

      final result = await repository.open(document: document, captchaToken: 'c');

      expect(result.failureOrNull, isA<RateLimitedFailure>());
    });

    test('una sesion sin token es un fallo de contrato', () async {
      when(() => api.openSession(any())).thenAnswer(
        (_) async => OnboardingSessionDto.fromJson(const {
          'nextStep': 'CONFIRM_EMAIL',
        }),
      );

      final result = await repository.open(document: document, captchaToken: 'c');

      expect(result.failureOrNull, isA<UnknownFailure>());
    });
  });

  group('requestCode', () {
    test('acepta un verificationId numerico y lo trata como texto', () async {
      when(() => api.requestCode(any())).thenAnswer(
        (_) async => OtpChallengeDto.fromJson(const {
          'verificationId': 4821,
          'channel': 'EMAIL',
          'maskedDestination': '****@dominio.com',
          'expiresAt': '2026-10-16T13:47:10Z',
          'attemptsLeft': 1,
        }),
      );

      final result = await repository.requestCode(
        sessionToken: 'tok-1',
        channel: VerificationChannel.email,
        destination: 'juan@dominio.com',
      );

      final challenge = (result as Success<OtpChallenge>).value;
      expect(challenge.verificationId, '4821');
      expect(challenge.maskedDestination, '****@dominio.com');
      verify(
        () => api.requestCode(
          const ContactRequestDto(
            sessionToken: 'tok-1',
            channel: 'EMAIL',
            destination: 'juan@dominio.com',
          ),
        ),
      ).called(1);
    });

    test('la sesion vencida se marca en fieldErrors', () async {
      when(() => api.requestCode(any())).thenThrow(
        _httpError(
          400,
          body: {
            'message':
                'La inscripción no es válida o ya venció. Comience de nuevo.',
          },
        ),
      );

      final result = await repository.requestCode(
        sessionToken: 'viejo',
        channel: VerificationChannel.sms,
        destination: '04141234567',
      );

      expect(isExpiredSession(result.failureOrNull!), isTrue);
    });

    test('otro 400 no se confunde con la sesion vencida', () async {
      when(() => api.requestCode(any())).thenThrow(
        _httpError(
          400,
          body: {'message': 'Confirme primero su correo electrónico'},
        ),
      );

      final result = await repository.requestCode(
        sessionToken: 'tok-1',
        channel: VerificationChannel.sms,
        destination: '04141234567',
      );

      expect(isExpiredSession(result.failureOrNull!), isFalse);
      expect(
        result.failureOrNull!.message,
        'Confirme primero su correo electrónico',
      );
    });
  });

  group('availability', () {
    test('mapea cada reason', () async {
      for (final (raw, reason) in [
        ('INVALID_FORMAT', ContactUnavailableReason.invalidFormat),
        ('DISPOSABLE_DOMAIN', ContactUnavailableReason.disposableDomain),
        ('ALREADY_LINKED', ContactUnavailableReason.alreadyLinked),
        ('OTRO', ContactUnavailableReason.unknown),
      ]) {
        when(() => api.availability(any())).thenAnswer(
          (_) async => ContactAvailabilityDto.fromJson({
            'available': false,
            'reason': raw,
          }),
        );

        final result = await repository.availability(
          sessionToken: 't',
          channel: VerificationChannel.email,
          destination: 'x@y.com',
        );

        expect((result as Success<ContactAvailability>).value.reason, reason);
      }
    });

    test('disponible no trae reason', () async {
      when(() => api.availability(any())).thenAnswer(
        (_) async => ContactAvailabilityDto.fromJson(const {
          'available': true,
          'reason': null,
        }),
      );

      final result = await repository.availability(
        sessionToken: 't',
        channel: VerificationChannel.email,
        destination: 'x@y.com',
      );

      expect((result as Success<ContactAvailability>).value.isAvailable, isTrue);
    });
  });

  group('validateCode', () {
    test('devuelve el paso siguiente', () async {
      when(() => api.validateCode(any())).thenAnswer(
        (_) async => OtpValidationDto.fromJson(const {
          'confirmed': true,
          'nextStep': 'READY_TO_REGISTER',
        }),
      );

      final result = await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '482913',
      );

      expect(
        (result as Success<OnboardingNextStep>).value,
        OnboardingNextStep.readyToRegister,
      );
    });

    test('codigo incorrecto llega con el mensaje del servicio', () async {
      when(() => api.validateCode(any())).thenThrow(
        _httpError(400, body: {'message': 'El código es incorrecto.'}),
      );

      final result = await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '000000',
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(result.failureOrNull!.message, 'El código es incorrecto.');
    });
  });
}
```

- [ ] **Step 2: Correrla y verificar que falla**

Run: `fvm flutter test test/features/onboarding/data/onboarding_session_repository_impl_test.dart`
Expected: FAIL de compilación (no existen los archivos).

- [ ] **Step 3: Crear el dominio**

`lib/features/onboarding/domain/entities/onboarding_session.dart`:

```dart
import 'package:seniat/core/error/failure.dart';

/// Paso que falta de la inscripcion, segun el servidor.
///
/// La navegacion se decide con esto y no con los booleanos de cada contacto:
/// si el orden cambia del lado del servidor, la app no se entera y sigue
/// funcionando.
enum OnboardingNextStep {
  /// Falta confirmar el correo.
  confirmEmail,

  /// Falta confirmar el telefono movil.
  confirmPhone,

  /// Los dos contactos estan anotados: se puede abrir el expediente.
  readyToRegister,

  /// Un valor que esta version de la app no conoce. Se trata como
  /// [confirmEmail], que es el comienzo seguro.
  unknown,
}

/// Canal por el que se confirma un contacto.
enum VerificationChannel {
  /// Correo electronico.
  email,

  /// Telefono movil, por SMS.
  sms,
}

/// Estado de un contacto dentro de la inscripcion.
///
/// [confirmed] significa **"se le mando un codigo"**, no "esta confirmado": el
/// servidor anota el contacto al enviar y no persiste la validacion. Por eso
/// la app lleva su propio estado (`VerifiedContact.codeAccepted`).
class SessionContact {
  /// Crea el contacto.
  const SessionContact({required this.confirmed, this.masked});

  /// Si ya se le envio un codigo a este contacto.
  final bool confirmed;

  /// El contacto enmascarado (`****@dominio.com`, `*********567`).
  final String? masked;
}

/// Sesion de inscripcion de `auth-service` (`/api/onboarding/session`).
///
/// Solo existe sobre una cedula que ya paso la verificacion facial de SAIME.
/// Dura 12 horas y perderla no pierde el tramite: reabrir con la misma cedula
/// lo retoma.
class OnboardingSession {
  /// Crea la sesion.
  const OnboardingSession({
    required this.token,
    required this.expiresAt,
    required this.email,
    required this.phone,
    required this.nextStep,
  });

  /// Token opaco de la sesion. Va en el cuerpo o como query param, **nunca**
  /// en `Authorization`.
  final String token;

  /// Vencimiento de la sesion, si el servidor lo informo.
  final DateTime? expiresAt;

  /// Estado del correo.
  final SessionContact email;

  /// Estado del telefono.
  final SessionContact phone;

  /// Paso que falta.
  final OnboardingNextStep nextStep;

  /// Copia con otro [nextStep], el que devuelve validar un codigo.
  OnboardingSession withNextStep(OnboardingNextStep step) => OnboardingSession(
    token: token,
    expiresAt: expiresAt,
    email: email,
    phone: phone,
    nextStep: step,
  );

  // El token autoriza a seguir el tramite: no se imprime.
  @override
  String toString() => 'OnboardingSession(<oculto>, $nextStep)';
}

/// Codigo emitido a un contacto, pendiente de validar.
class OtpChallenge {
  /// Crea el desafio.
  const OtpChallenge({
    required this.verificationId,
    required this.channel,
    required this.maskedDestination,
    required this.expiresAt,
  });

  /// Identificador opaco que consume la validacion.
  final String verificationId;

  /// Canal por el que se envio.
  final VerificationChannel channel;

  /// Destino enmascarado, para que el dueno lo reconozca.
  final String maskedDestination;

  /// Cuando vence el codigo (5 minutos desde el envio).
  final DateTime? expiresAt;

  @override
  String toString() => 'OtpChallenge($channel, $maskedDestination)';
}

/// Por que un contacto no sirve.
enum ContactUnavailableReason {
  /// No tiene forma de correo ni de celular venezolano.
  invalidFormat,

  /// Dominio de correo temporal.
  disposableDomain,

  /// Ya figura en otro contribuyente o en otra inscripcion en curso.
  alreadyLinked,

  /// Un motivo que esta version de la app no conoce.
  unknown,
}

/// Si un contacto se puede usar, consultado antes de gastar un mensaje.
class ContactAvailability {
  /// El contacto sirve.
  const ContactAvailability.available() : reason = null;

  /// El contacto no sirve, por [reason].
  const ContactAvailability.unavailable(ContactUnavailableReason this.reason);

  /// Motivo del rechazo, o `null` si sirve.
  final ContactUnavailableReason? reason;

  /// `true` si se puede usar.
  bool get isAvailable => reason == null;
}

/// Desenlace de intentar abrir la sesion con un captcha.
sealed class SessionOpening {
  const SessionOpening();
}

/// La sesion quedo abierta (o retomada).
final class SessionOpened extends SessionOpening {
  /// Crea el desenlace con el paso que falta.
  const SessionOpened(this.nextStep);

  /// Paso que falta, segun el servidor.
  final OnboardingNextStep nextStep;
}

/// La cedula todavia no paso la verificacion facial (o no existe: el
/// servidor no los distingue a proposito).
final class SessionNotVerified extends SessionOpening {
  /// Crea el desenlace.
  const SessionNotVerified();
}

/// El codigo del captcha no coincide con la imagen. El desafio sigue vivo.
final class SessionOpeningWrongCaptcha extends SessionOpening {
  /// Crea el desenlace.
  const SessionOpeningWrongCaptcha();
}

/// Cualquier otro fallo: red, tope de intentos, servidor caido.
final class SessionOpeningFailed extends SessionOpening {
  /// Crea el desenlace con [failure].
  const SessionOpeningFailed(this.failure);

  /// El fallo a mostrar.
  final Failure failure;
}

/// Clave de `ValidationFailure.fieldErrors` con la que el repositorio marca
/// una sesion vencida o inexistente.
///
/// `Failure` es `sealed` y no se puede extender desde una feature; marcar el
/// campo es el mismo recurso que usa el login con `fieldErrors['captcha']`.
const expiredSessionField = 'sessionToken';

/// `true` si [failure] dice que la sesion de onboarding ya no sirve.
bool isExpiredSession(Failure failure) =>
    failure is ValidationFailure &&
    failure.fieldErrors.containsKey(expiredSessionField);
```

`lib/features/onboarding/domain/onboarding_session_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

/// Sesion de inscripcion de `auth-service` y confirmacion de contactos.
///
/// **Nunca lanza.** Una sesion vencida llega como `ValidationFailure` marcada
/// con [expiredSessionField] (ver [isExpiredSession]).
abstract interface class OnboardingSessionRepository {
  /// Abre la sesion de [document], o retoma la que ya tenia.
  ///
  /// Consume [captchaToken], que tiene que estar verificado. Devuelve
  /// `NotFoundFailure` si la cedula no paso la verificacion facial.
  Future<Result<OnboardingSession>> open({
    required IdentityDocument document,
    required String captchaToken,
  });

  /// Pregunta si [destination] sirve, sin enviar nada.
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  });

  /// Envia un codigo a [destination]. Anula el anterior del mismo canal.
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  });

  /// Valida [code]. **Un solo intento**: acierte o no, la verificacion
  /// queda consumida.
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  });
}
```

- [ ] **Step 4: Crear los DTOs**

`lib/features/onboarding/data/dtos/onboarding_session_dtos.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

part 'onboarding_session_dtos.freezed.dart';
part 'onboarding_session_dtos.g.dart';

/// Cuerpo de `POST /api/onboarding/session`.
@freezed
abstract class OpenOnboardingSessionRequestDto
    with _$OpenOnboardingSessionRequestDto {
  /// Crea el request.
  const factory OpenOnboardingSessionRequestDto({
    /// `CI` para cedula (`V`/`E`), `P` para pasaporte.
    required String identificationCode,

    /// Letra + guion + documento: `V-17855550`, **no** la cedula pelada.
    required String identificationSerial,

    /// UUID del captcha ya verificado. Se consume.
    required String captchaToken,
  }) = _OpenOnboardingSessionRequestDto;

  /// Deserializa desde JSON.
  factory OpenOnboardingSessionRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OpenOnboardingSessionRequestDtoFromJson(json);
}

/// Estado de un contacto en la respuesta de la sesion.
@freezed
abstract class ContactStatusDto with _$ContactStatusDto {
  /// Crea el DTO.
  const factory ContactStatusDto({
    /// "Se le mando un codigo", no "esta confirmado".
    @Default(false) bool confirmed,

    /// Contacto enmascarado, o `null` si todavia no hay.
    String? masked,
  }) = _ContactStatusDto;

  /// Deserializa desde JSON.
  factory ContactStatusDto.fromJson(Map<String, dynamic> json) =>
      _$ContactStatusDtoFromJson(json);
}

/// Respuesta de `POST` y `GET /api/onboarding/session`.
@freezed
abstract class OnboardingSessionDto with _$OnboardingSessionDto {
  /// Crea el DTO.
  const factory OnboardingSessionDto({
    /// Token de la sesion. `null` en el `GET`: quien pregunta ya lo tiene.
    String? sessionToken,

    /// ISO-8601 en UTC.
    String? expiresAt,
    ContactStatusDto? email,
    ContactStatusDto? phone,

    /// `CONFIRM_EMAIL`, `CONFIRM_PHONE` o `READY_TO_REGISTER`.
    String? nextStep,
  }) = _OnboardingSessionDto;

  /// Deserializa desde JSON.
  factory OnboardingSessionDto.fromJson(Map<String, dynamic> json) =>
      _$OnboardingSessionDtoFromJson(json);
}

/// Cuerpo de `availability` y de pedir el codigo: son iguales.
@freezed
abstract class ContactRequestDto with _$ContactRequestDto {
  /// Crea el request.
  const factory ContactRequestDto({
    required String sessionToken,

    /// `EMAIL` o `SMS`.
    required String channel,
    required String destination,
  }) = _ContactRequestDto;

  /// Deserializa desde JSON.
  factory ContactRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ContactRequestDtoFromJson(json);
}

/// Respuesta de `POST /api/onboarding/contacts/availability`. Llega con 200
/// aunque el contacto no sirva.
@freezed
abstract class ContactAvailabilityDto with _$ContactAvailabilityDto {
  /// Crea el DTO.
  const factory ContactAvailabilityDto({
    required bool available,

    /// `INVALID_FORMAT`, `DISPOSABLE_DOMAIN`, `ALREADY_LINKED` o `null`.
    String? reason,
  }) = _ContactAvailabilityDto;

  /// Deserializa desde JSON.
  factory ContactAvailabilityDto.fromJson(Map<String, dynamic> json) =>
      _$ContactAvailabilityDtoFromJson(json);
}

/// El servidor documenta `verificationId` como texto, pero en otro flujo
/// llega como numero. Se acepta cualquiera y se guarda como texto opaco.
String _opaqueId(Object? value) => '$value';

/// Respuesta de `POST /api/onboarding/contacts/otp`.
@freezed
abstract class OtpChallengeDto with _$OtpChallengeDto {
  /// Crea el DTO.
  const factory OtpChallengeDto({
    @JsonKey(fromJson: _opaqueId) required String verificationId,
    String? channel,
    String? maskedDestination,
    String? expiresAt,

    /// Siempre 1. No se muestra: el texto de la pantalla lo explica.
    int? attemptsLeft,
  }) = _OtpChallengeDto;

  /// Deserializa desde JSON.
  factory OtpChallengeDto.fromJson(Map<String, dynamic> json) =>
      _$OtpChallengeDtoFromJson(json);
}

/// Cuerpo de `POST /api/onboarding/contacts/otp/validate`.
@freezed
abstract class ValidateOtpRequestDto with _$ValidateOtpRequestDto {
  /// Crea el request.
  const factory ValidateOtpRequestDto({
    required String sessionToken,
    required String verificationId,

    /// Seis digitos (`^\d{6}$`).
    required String code,
  }) = _ValidateOtpRequestDto;

  /// Deserializa desde JSON.
  factory ValidateOtpRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ValidateOtpRequestDtoFromJson(json);
}

/// Respuesta de validar el codigo.
@freezed
abstract class OtpValidationDto with _$OtpValidationDto {
  /// Crea el DTO.
  const factory OtpValidationDto({
    @Default(false) bool confirmed,
    String? nextStep,
  }) = _OtpValidationDto;

  /// Deserializa desde JSON.
  factory OtpValidationDto.fromJson(Map<String, dynamic> json) =>
      _$OtpValidationDtoFromJson(json);
}

/// Traduce el `nextStep` del servidor. Un valor desconocido no revienta.
OnboardingNextStep nextStepFrom(String? raw) => switch (raw) {
  'CONFIRM_EMAIL' => OnboardingNextStep.confirmEmail,
  'CONFIRM_PHONE' => OnboardingNextStep.confirmPhone,
  'READY_TO_REGISTER' => OnboardingNextStep.readyToRegister,
  _ => OnboardingNextStep.unknown,
};

/// Nombre del canal en el contrato.
String channelName(VerificationChannel channel) => switch (channel) {
  VerificationChannel.email => 'EMAIL',
  VerificationChannel.sms => 'SMS',
};

/// Mapeo a la entity.
extension OnboardingSessionDtoMapper on OnboardingSessionDto {
  /// Sesion de dominio. Lanza [FormatException] si falta el token: el
  /// repositorio lo convierte en un fallo de contrato.
  OnboardingSession toEntity() {
    final token = sessionToken;
    if (token == null || token.isEmpty) {
      throw const FormatException('La sesion llego sin sessionToken');
    }
    return OnboardingSession(
      token: token,
      expiresAt: expiresAt == null ? null : DateTime.tryParse(expiresAt!),
      email: email.toEntity(),
      phone: phone.toEntity(),
      nextStep: nextStepFrom(nextStep),
    );
  }
}

extension on ContactStatusDto? {
  SessionContact toEntity() => SessionContact(
    confirmed: this?.confirmed ?? false,
    masked: this?.masked,
  );
}

/// Mapeo a la entity.
extension OtpChallengeDtoMapper on OtpChallengeDto {
  /// Desafio de dominio. [requested] es el canal pedido: manda sobre el que
  /// informe la respuesta.
  OtpChallenge toEntity(VerificationChannel requested, String destination) =>
      OtpChallenge(
        verificationId: verificationId,
        channel: requested,
        maskedDestination: maskedDestination ?? destination,
        expiresAt: expiresAt == null ? null : DateTime.tryParse(expiresAt!),
      );
}

/// Mapeo a la entity.
extension ContactAvailabilityDtoMapper on ContactAvailabilityDto {
  /// Disponibilidad de dominio.
  ContactAvailability toEntity() => available
      ? const ContactAvailability.available()
      : ContactAvailability.unavailable(switch (reason) {
          'INVALID_FORMAT' => ContactUnavailableReason.invalidFormat,
          'DISPOSABLE_DOMAIN' => ContactUnavailableReason.disposableDomain,
          'ALREADY_LINKED' => ContactUnavailableReason.alreadyLinked,
          _ => ContactUnavailableReason.unknown,
        });
}
```

- [ ] **Step 5: Crear la API y el repositorio**

`lib/features/onboarding/data/onboarding_session_api.dart`:

```dart
import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';

part 'onboarding_session_api.g.dart';

/// Sesion de inscripcion de `auth-service` (`/api/onboarding/**`).
///
/// Publica y **sin JWT**: quien se inscribe puede no tener cuenta, y un
/// usuario existente no necesita mandar la suya. Ir con `skipAuth` evita
/// ademas que un 401 de estas rutas dispare el cierre de sesion.
@RestApi()
abstract class OnboardingSessionApi {
  /// Crea el cliente sobre [dio].
  factory OnboardingSessionApi(Dio dio, {String? baseUrl}) =
      _OnboardingSessionApi;

  /// Abre o retoma la sesion. Consume el captcha: nunca se reintenta.
  @POST('/api/onboarding/session')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<OnboardingSessionDto> openSession(
    @Body() OpenOnboardingSessionRequestDto body,
  );

  /// Pregunta si un contacto sirve. No envia nada.
  @POST('/api/onboarding/contacts/availability')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<ContactAvailabilityDto> availability(@Body() ContactRequestDto body);

  /// Envia un codigo. Nunca se reintenta: cada envio cuenta para el tope.
  @POST('/api/onboarding/contacts/otp')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<OtpChallengeDto> requestCode(@Body() ContactRequestDto body);

  /// Valida un codigo. Nunca se reintenta: el primer intento lo consume.
  @POST('/api/onboarding/contacts/otp/validate')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<OtpValidationDto> validateCode(@Body() ValidateOtpRequestDto body);
}
```

`lib/features/onboarding/data/onboarding_session_repository_impl.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

/// Implementacion contra `auth-service`.
class ApiOnboardingSessionRepository implements OnboardingSessionRepository {
  /// Crea el repositorio.
  const ApiOnboardingSessionRepository(this._api);

  final OnboardingSessionApi _api;

  /// Parte estable del mensaje de sesion vencida o inexistente. El servidor
  /// manda «La inscripción no es válida o ya venció…» en todos los pasos.
  static const _expiredMarker = 'no es válida o ya venció';

  @override
  Future<Result<OnboardingSession>> open({
    required IdentityDocument document,
    required String captchaToken,
  }) => _guard(
    () async => (await _api.openSession(
      OpenOnboardingSessionRequestDto(
        identificationCode: document.code,
        identificationSerial: document.serial,
        captchaToken: captchaToken,
      ),
    )).toEntity(),
  );

  @override
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) => _guard(
    () async => (await _api.availability(
      ContactRequestDto(
        sessionToken: sessionToken,
        channel: channelName(channel),
        destination: destination,
      ),
    )).toEntity(),
  );

  @override
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) => _guard(
    () async => (await _api.requestCode(
      ContactRequestDto(
        sessionToken: sessionToken,
        channel: channelName(channel),
        destination: destination,
      ),
    )).toEntity(channel, destination),
  );

  @override
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) => _guard(
    () async => nextStepFrom(
      (await _api.validateCode(
        ValidateOtpRequestDto(
          sessionToken: sessionToken,
          verificationId: verificationId,
          code: code,
        ),
      )).nextStep,
    ),
  );

  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(_markExpired(failureFrom(exception)));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// Marca la sesion vencida en `fieldErrors` para que el router la
  /// reconozca sin leer el texto (ver [isExpiredSession]).
  Failure _markExpired(Failure failure) {
    if (failure is! ValidationFailure ||
        !failure.message.contains(_expiredMarker)) {
      return failure;
    }
    return ValidationFailure(
      message: failure.message,
      fieldErrors: {
        expiredSessionField: [failure.message],
      },
      cause: failure.cause,
    );
  }
}
```

- [ ] **Step 6: Regenerar y correr la prueba del repositorio**

Run: `make gen && fvm flutter test test/features/onboarding/data/onboarding_session_repository_impl_test.dart`
Expected: PASS.

- [ ] **Step 7: Escribir la prueba del fake (falla)**

`test/features/onboarding/data/fake_onboarding_session_repository_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

void main() {
  late FakeOnboardingSessionRepository fake;
  final document = IdentityDocument.fromParts(nationality: 'V', number: '1');

  setUp(() => fake = FakeOnboardingSessionRepository(latency: Duration.zero));

  Future<OnboardingSession> openVerified() async {
    await fake.open(document: document, captchaToken: 'c');
    final result = await fake.open(document: document, captchaToken: 'c');
    return (result as Success<OnboardingSession>).value;
  }

  test('la primera apertura de una cedula da 404; la segunda abre', () async {
    final first = await fake.open(document: document, captchaToken: 'c');
    expect(first.failureOrNull, isA<NotFoundFailure>());

    final session = await openVerified();
    expect(session.nextStep, OnboardingNextStep.confirmEmail);
  });

  test('SMS antes del correo se rechaza, como en el servidor', () async {
    final session = await openVerified();

    final result = await fake.requestCode(
      sessionToken: session.token,
      channel: VerificationChannel.sms,
      destination: '04141234567',
    );

    expect(result.failureOrNull, isA<ValidationFailure>());
  });

  test('el codigo demo avanza; un intento fallido consume el codigo', () async {
    final session = await openVerified();
    final challenge = (await fake.requestCode(
      sessionToken: session.token,
      channel: VerificationChannel.email,
      destination: 'a@b.com',
    ) as Success<OtpChallenge>).value;

    final wrong = await fake.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: '000000',
    );
    expect(wrong.failureOrNull?.message, 'El código es incorrecto.');

    final again = await fake.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );
    expect(again.failureOrNull?.message, contains('ya no está activa'));

    final fresh = (await fake.requestCode(
      sessionToken: session.token,
      channel: VerificationChannel.email,
      destination: 'a@b.com',
    ) as Success<OtpChallenge>).value;
    final ok = await fake.validateCode(
      sessionToken: session.token,
      verificationId: fresh.verificationId,
      code: FakeOnboardingSessionRepository.demoCode,
    );
    expect(
      (ok as Success<OnboardingNextStep>).value,
      OnboardingNextStep.confirmPhone,
    );
  });

  test('un token desconocido es una sesion vencida', () async {
    final result = await fake.requestCode(
      sessionToken: 'no-existe',
      channel: VerificationChannel.email,
      destination: 'a@b.com',
    );

    expect(isExpiredSession(result.failureOrNull!), isTrue);
  });
}
```

Run: `fvm flutter test test/features/onboarding/data/fake_onboarding_session_repository_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 8: Crear el fake y el provider**

`lib/features/onboarding/data/fake_onboarding_session_repository.dart`:

```dart
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

/// Sesion de onboarding en memoria, para el flavor dev sin backend.
///
/// Imita las reglas del servidor que cambian la UI:
/// - la **primera** apertura de cada cedula responde 404, para poder recorrer
///   la prueba de vida; desde la segunda abre;
/// - el SMS exige el correo anotado;
/// - el codigo valido es [demoCode] y **cualquier** intento consume la
///   verificacion.
class FakeOnboardingSessionRepository implements OnboardingSessionRepository {
  /// Crea el fake.
  FakeOnboardingSessionRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Codigo que el fake acepta. Es el mismo de la demo.
  static const demoCode = OnboardingDemoSource.demoOtp;

  /// Demora simulada de cada llamada.
  final Duration latency;

  final _seenSerials = <String>{};
  final _sessions = <String, _FakeSession>{};
  final _codes = <String, _FakeCode>{};
  var _counter = 0;

  static const _expired = ValidationFailure(
    message: 'La inscripción no es válida o ya venció. Comience de nuevo.',
    fieldErrors: {
      expiredSessionField: [
        'La inscripción no es válida o ya venció. Comience de nuevo.',
      ],
    },
  );

  @override
  Future<Result<OnboardingSession>> open({
    required IdentityDocument document,
    required String captchaToken,
  }) async {
    await Future<void>.delayed(latency);
    if (_seenSerials.add(document.serial)) {
      return const Error(
        NotFoundFailure(message: 'No encontramos una verificación facial.'),
      );
    }
    final session = _sessions.values
        .where((s) => s.serial == document.serial)
        .firstOrNull;
    final token = 'fake-onboarding-${++_counter}';
    _sessions.removeWhere((_, s) => s.serial == document.serial);
    _sessions[token] = session?.copyWith() ?? _FakeSession(document.serial);
    return Success(_toEntity(token));
  }

  @override
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) async {
    await Future<void>.delayed(latency);
    if (!_sessions.containsKey(sessionToken)) return const Error(_expired);
    return Success(
      _looksValid(channel, destination)
          ? const ContactAvailability.available()
          : const ContactAvailability.unavailable(
              ContactUnavailableReason.invalidFormat,
            ),
    );
  }

  @override
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) async {
    await Future<void>.delayed(latency);
    final session = _sessions[sessionToken];
    if (session == null) return const Error(_expired);
    if (channel == VerificationChannel.sms && !session.emailSent) {
      return const Error(
        ValidationFailure(message: 'Confirme primero su correo electrónico'),
      );
    }
    if (!_looksValid(channel, destination)) {
      return const Error(
        ValidationFailure(message: 'El formato del contacto no es válido.'),
      );
    }
    // Pedir otro anula el anterior del mismo canal.
    _codes.removeWhere(
      (_, c) => c.sessionToken == sessionToken && c.channel == channel,
    );
    if (channel == VerificationChannel.email) {
      session.emailSent = true;
    } else {
      session.phoneSent = true;
    }
    final id = '${++_counter}';
    _codes[id] = _FakeCode(sessionToken, channel);
    return Success(
      OtpChallenge(
        verificationId: id,
        channel: channel,
        maskedDestination: _mask(destination),
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      ),
    );
  }

  @override
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) async {
    await Future<void>.delayed(latency);
    if (!_sessions.containsKey(sessionToken)) return const Error(_expired);
    final pending = _codes.remove(verificationId);
    if (pending == null || pending.sessionToken != sessionToken) {
      return const Error(
        ValidationFailure(
          message:
              'La verificación ya no está activa. Solicite un código nuevo.',
        ),
      );
    }
    if (code != demoCode) {
      return const Error(ValidationFailure(message: 'El código es incorrecto.'));
    }
    return Success(_toEntity(sessionToken).nextStep);
  }

  OnboardingSession _toEntity(String token) {
    final session = _sessions[token]!;
    return OnboardingSession(
      token: token,
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      email: SessionContact(confirmed: session.emailSent),
      phone: SessionContact(confirmed: session.phoneSent),
      nextStep: !session.emailSent
          ? OnboardingNextStep.confirmEmail
          : !session.phoneSent
          ? OnboardingNextStep.confirmPhone
          : OnboardingNextStep.readyToRegister,
    );
  }

  static bool _looksValid(VerificationChannel channel, String value) =>
      switch (channel) {
        VerificationChannel.email => value.contains('@') && value.contains('.'),
        VerificationChannel.sms =>
          value.replaceAll(RegExp(r'\D'), '').length >= 10,
      };

  static String _mask(String value) => value.length <= 3
      ? value
      : '${'*' * (value.length - 3)}${value.substring(value.length - 3)}';
}

class _FakeSession {
  _FakeSession(this.serial);

  final String serial;
  bool emailSent = false;
  bool phoneSent = false;

  _FakeSession copyWith() => _FakeSession(serial)
    ..emailSent = emailSent
    ..phoneSent = phoneSent;
}

class _FakeCode {
  const _FakeCode(this.sessionToken, this.channel);

  final String sessionToken;
  final VerificationChannel channel;
}
```

`lib/features/onboarding/presentation/onboarding_session_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

part 'onboarding_session_providers.g.dart';

/// Cliente de `/api/onboarding/**`.
@Riverpod(keepAlive: true)
OnboardingSessionApi onboardingSessionApi(Ref ref) =>
    OnboardingSessionApi(ref.watch(dioProvider));

/// Sesion de onboarding, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las sesiones en memoria.
@Riverpod(keepAlive: true)
OnboardingSessionRepository onboardingSessionRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? FakeOnboardingSessionRepository()
    : ApiOnboardingSessionRepository(ref.watch(onboardingSessionApiProvider));
```

- [ ] **Step 9: Regenerar y correr**

Run: `make gen && fvm flutter test test/features/onboarding/data`
Expected: PASS.

- [ ] **Step 10: Fin de Fase 2**

Run: `fvm flutter analyze && make test`
Expected: `No issues found!` y todo en verde. **Pegar la salida real y parar.**

- [ ] **Step 11: Commit**

```bash
git add lib/features/onboarding/domain lib/features/onboarding/data lib/features/onboarding/presentation/onboarding_session_providers.dart lib/features/onboarding/presentation/onboarding_session_providers.g.dart test/features/onboarding/data
git commit -m "feat(onboarding): add the onboarding session and contact OTP data layer"
```

---

## Fase 3

### Task 4: Estado y notifier de la sesión

**Files:**
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart:31-39,105-156`,
  `lib/features/onboarding/presentation/onboarding_notifier.dart`
- Test: `test/features/onboarding/presentation/onboarding_session_notifier_test.dart`

**Interfaces:**
- Consumes: `captchaProvider`, `captchaRepositoryProvider` (Task 1);
  `onboardingSessionRepositoryProvider`, las entities de `onboarding_session.dart` (Task 3).
- Produces en `Onboarding` (`onboardingProvider.notifier`):
  - `Future<SessionOpening> openSession({required IdentityDocument document, required String captchaCode})`
  - `Future<Result<ContactAvailability>> checkContactAvailability(VerificationChannel channel, String destination)`
  - `Future<Result<OtpChallenge>> requestContactCode(VerificationChannel channel, String destination)`
  - `Future<Result<void>> validateContactCode(VerificationChannel channel, String code)`
  - constantes `wrongCaptchaMessage`, `missingCaptchaMessage`, `missingSessionMessage`,
    `missingChallengeMessage`
- Produces en `OnboardingData`: `OnboardingSession? onboardingSession`,
  `OtpChallenge? emailChallenge`, `OtpChallenge? phoneChallenge`.
- Produces en `VerifiedContact`: `bool codeAccepted` (por defecto `false`).

- [ ] **Step 1: Escribir la prueba (falla)**

`test/features/onboarding/presentation/onboarding_session_notifier_test.dart`:

```dart
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

class _MockSessions extends Mock implements OnboardingSessionRepository {}

class _MockCaptcha extends Mock implements CaptchaRepository {}

class _ReadyCaptcha extends Captcha {
  static int refreshes = 0;

  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: Uint8List(0));

  @override
  Future<void> refresh() async => refreshes++;
}

const _session = OnboardingSession(
  token: 'tok-1',
  expiresAt: null,
  email: SessionContact(confirmed: false),
  phone: SessionContact(confirmed: false),
  nextStep: OnboardingNextStep.confirmEmail,
);

const _challenge = OtpChallenge(
  verificationId: '4821',
  channel: VerificationChannel.email,
  maskedDestination: '****@b.com',
  expiresAt: null,
);

void main() {
  late _MockSessions sessions;
  late _MockCaptcha captcha;
  late ProviderContainer container;
  final document = IdentityDocument.fromParts(nationality: 'V', number: '1');

  setUpAll(() => registerFallbackValue(document));

  setUp(() async {
    sessions = _MockSessions();
    captcha = _MockCaptcha();
    _ReadyCaptcha.refreshes = 0;
    container = ProviderContainer(
      overrides: [
        onboardingSessionRepositoryProvider.overrideWithValue(sessions),
        captchaRepositoryProvider.overrideWithValue(captcha),
        captchaProvider.overrideWith(_ReadyCaptcha.new),
      ],
    );
    addTearDown(container.dispose);
    // El captcha es autoDispose: se mantiene vivo como lo haria la pantalla.
    container.listen(captchaProvider, (_, _) {});
    await container.read(captchaProvider.future);
    when(
      () => captcha.verifyCaptcha(
        token: any(named: 'token'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => const Success(true));
  });

  Onboarding notifier() => container.read(onboardingProvider.notifier);

  group('openSession', () {
    test('200 guarda la sesion, devuelve el paso y refresca el captcha',
        () async {
      when(
        () => sessions.open(
          document: any(named: 'document'),
          captchaToken: 'cap-1',
        ),
      ).thenAnswer((_) async => const Success(_session));

      final outcome = await notifier().openSession(
        document: document,
        captchaCode: 'ABC123',
      );

      expect(outcome, isA<SessionOpened>());
      expect(container.read(onboardingProvider).onboardingSession?.token,
          'tok-1');
      expect(_ReadyCaptcha.refreshes, 1);
    });

    test('404 es SessionNotVerified', () async {
      when(
        () => sessions.open(
          document: any(named: 'document'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Error(NotFoundFailure()));

      final outcome = await notifier().openSession(
        document: document,
        captchaCode: 'ABC123',
      );

      expect(outcome, isA<SessionNotVerified>());
    });

    test('captcha que no coincide no abre ni refresca la imagen', () async {
      when(
        () => captcha.verifyCaptcha(
          token: any(named: 'token'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Success(false));

      final outcome = await notifier().openSession(
        document: document,
        captchaCode: 'MAL',
      );

      expect(outcome, isA<SessionOpeningWrongCaptcha>());
      expect(_ReadyCaptcha.refreshes, 0);
      verifyNever(
        () => sessions.open(
          document: any(named: 'document'),
          captchaToken: any(named: 'captchaToken'),
        ),
      );
    });
  });

  group('codigos', () {
    setUp(() async {
      when(
        () => sessions.open(
          document: any(named: 'document'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(_session));
      await notifier().openSession(document: document, captchaCode: 'A');
    });

    test('pedir el codigo guarda el contacto y el desafio', () async {
      when(
        () => sessions.requestCode(
          sessionToken: 'tok-1',
          channel: VerificationChannel.email,
          destination: 'a@b.com',
        ),
      ).thenAnswer((_) async => const Success(_challenge));

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');

      final data = container.read(onboardingProvider);
      expect(data.email.value, 'a@b.com');
      expect(data.email.codeAccepted, isFalse);
      expect(data.emailChallenge?.verificationId, '4821');
    });

    test('reenviar reemplaza el desafio: el id viejo no vuelve a usarse',
        () async {
      var calls = 0;
      when(
        () => sessions.requestCode(
          sessionToken: any(named: 'sessionToken'),
          channel: any(named: 'channel'),
          destination: any(named: 'destination'),
        ),
      ).thenAnswer(
        (_) async => Success(
          OtpChallenge(
            verificationId: '${++calls}',
            channel: VerificationChannel.email,
            maskedDestination: 'x',
            expiresAt: null,
          ),
        ),
      );
      when(
        () => sessions.validateCode(
          sessionToken: any(named: 'sessionToken'),
          verificationId: any(named: 'verificationId'),
          code: any(named: 'code'),
        ),
      ).thenAnswer(
        (_) async => const Success(OnboardingNextStep.confirmPhone),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().validateContactCode(VerificationChannel.email, '123456');

      verify(
        () => sessions.validateCode(
          sessionToken: 'tok-1',
          verificationId: '2',
          code: '123456',
        ),
      ).called(1);
    });

    test('validar bien marca codeAccepted y avanza el paso', () async {
      when(
        () => sessions.requestCode(
          sessionToken: any(named: 'sessionToken'),
          channel: any(named: 'channel'),
          destination: any(named: 'destination'),
        ),
      ).thenAnswer((_) async => const Success(_challenge));
      when(
        () => sessions.validateCode(
          sessionToken: 'tok-1',
          verificationId: '4821',
          code: '123456',
        ),
      ).thenAnswer(
        (_) async => const Success(OnboardingNextStep.confirmPhone),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      final result = await notifier().validateContactCode(
        VerificationChannel.email,
        '123456',
      );

      final data = container.read(onboardingProvider);
      expect(result.isSuccess, isTrue);
      expect(data.email.codeAccepted, isTrue);
      expect(data.emailChallenge, isNull);
      expect(data.onboardingSession?.nextStep, OnboardingNextStep.confirmPhone);
    });

    test('un intento fallido tambien consume el desafio', () async {
      when(
        () => sessions.requestCode(
          sessionToken: any(named: 'sessionToken'),
          channel: any(named: 'channel'),
          destination: any(named: 'destination'),
        ),
      ).thenAnswer((_) async => const Success(_challenge));
      when(
        () => sessions.validateCode(
          sessionToken: any(named: 'sessionToken'),
          verificationId: any(named: 'verificationId'),
          code: any(named: 'code'),
        ),
      ).thenAnswer(
        (_) async =>
            const Error(ValidationFailure(message: 'El código es incorrecto.')),
      );

      await notifier().requestContactCode(VerificationChannel.email, 'a@b.com');
      await notifier().validateContactCode(VerificationChannel.email, '000000');

      final data = container.read(onboardingProvider);
      expect(data.emailChallenge, isNull);
      expect(data.email.codeAccepted, isFalse);
    });
  });

  test('sin sesion, pedir un codigo no llama al servidor', () async {
    final result = await notifier().requestContactCode(
      VerificationChannel.email,
      'a@b.com',
    );

    expect(result.failureOrNull?.message, Onboarding.missingSessionMessage);
    verifyZeroInteractions(sessions);
  });
}
```

En `setUpAll`, agregar además `registerFallbackValue(VerificationChannel.email);`, que hace falta
para `any(named: 'channel')`.

- [ ] **Step 2: Correrla y verificar que falla**

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_session_notifier_test.dart`
Expected: FAIL de compilación (`openSession`, `codeAccepted`… no existen).

- [ ] **Step 3: Ampliar el estado**

En `onboarding_data.dart`:
- Agregar a `VerifiedContact`, después de `isVerified`:

```dart
    /// `true` cuando el servidor acepto el codigo de este contacto.
    ///
    /// Separado de [isVerified] (guardado en el padron) porque el codigo es de
    /// un solo intento: si guardar falla despues, reintentar tiene que saltarse
    /// la validacion, que ya no serviria.
    @Default(false) bool codeAccepted,
```

- Agregar a `OnboardingData`, después de `preregistrationId` (con el import
  `package:seniat/features/onboarding/domain/entities/onboarding_session.dart`):

```dart
    /// Sesion de inscripcion de `auth-service`, abierta con captcha tras la
    /// verificacion facial. Solo en memoria: perderla cuesta un captcha.
    OnboardingSession? onboardingSession,

    /// Codigo pendiente del correo. Se borra al primer intento de validarlo.
    OtpChallenge? emailChallenge,

    /// Codigo pendiente del telefono. Mismo criterio que [emailChallenge].
    OtpChallenge? phoneChallenge,
```

- [ ] **Step 4: Agregar los métodos al notifier**

En `onboarding_notifier.dart`, agregar los imports de `core/captcha/captcha_notifier.dart`,
`core/captcha/captcha_providers.dart`, `domain/entities/identity_document.dart`,
`domain/entities/onboarding_session.dart`, `domain/onboarding_session_repository.dart` y
`presentation/onboarding_session_providers.dart`. Agregar después de `refreshSaimeIdentity`:

```dart
  /// Mensaje cuando se intenta abrir la sesion sin desafio cargado.
  static const missingCaptchaMessage =
      'Espera a que cargue la imagen de verificación.';

  /// Mensaje cuando el codigo no coincide con la imagen.
  static const wrongCaptchaMessage =
      'El código no coincide con la imagen. Intenta de nuevo.';

  /// Mensaje cuando un paso de contactos llega sin sesion abierta.
  static const missingSessionMessage =
      'Tu verificación de identidad venció. Vuelve a verificarla.';

  /// Mensaje cuando se valida sin un codigo pendiente.
  static const missingChallengeMessage =
      'Este código ya no sirve. Solicita uno nuevo.';

  OnboardingSessionRepository get _sessions =>
      ref.read(onboardingSessionRepositoryProvider);

  /// Abre la sesion de inscripcion de [document] con el captcha en pantalla.
  ///
  /// El captcha se verifica primero y se renueva despues de abrir, salga bien
  /// o mal: la apertura lo consume. Un codigo que no coincide **no** renueva
  /// la imagen, igual que en el login.
  Future<SessionOpening> openSession({
    required IdentityDocument document,
    required String captchaCode,
  }) async {
    final challenge = ref.read(captchaProvider).value;
    if (challenge == null) {
      return const SessionOpeningFailed(
        ValidationFailure(message: missingCaptchaMessage),
      );
    }

    switch (await ref
        .read(captchaRepositoryProvider)
        .verifyCaptcha(token: challenge.token, code: captchaCode)) {
      case Success(value: false):
        return const SessionOpeningWrongCaptcha();
      case Error(:final failure):
        await _refreshCaptcha();
        return SessionOpeningFailed(failure);
      case Success():
        break;
    }

    final result = await _sessions.open(
      document: document,
      captchaToken: challenge.token,
    );
    await _refreshCaptcha();

    switch (result) {
      case Success(value: final session):
        state = state.copyWith(
          onboardingSession: session,
          emailChallenge: null,
          phoneChallenge: null,
        );
        return SessionOpened(session.nextStep);
      case Error(failure: NotFoundFailure()):
        return const SessionNotVerified();
      case Error(:final failure):
        return SessionOpeningFailed(failure);
    }
  }

  Future<void> _refreshCaptcha() =>
      ref.read(captchaProvider.notifier).refresh();

  /// Pregunta si [destination] sirve, sin gastar un mensaje.
  Future<Result<ContactAvailability>> checkContactAvailability(
    VerificationChannel channel,
    String destination,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    return _sessions.availability(
      sessionToken: session.token,
      channel: channel,
      destination: destination,
    );
  }

  /// Envia un codigo a [destination] y lo deja pendiente de validar.
  ///
  /// Guarda el contacto **sin** marcarlo: un dato nuevo arranca sin codigo
  /// aceptado. El desafio nuevo reemplaza al anterior, que el servidor anulo.
  Future<Result<OtpChallenge>> requestContactCode(
    VerificationChannel channel,
    String destination,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final result = await _sessions.requestCode(
      sessionToken: session.token,
      channel: channel,
      destination: destination,
    );
    if (result case Success(value: final challenge)) {
      state = switch (channel) {
        VerificationChannel.email => state.copyWith(
          email: VerifiedContact(value: destination),
          emailChallenge: challenge,
        ),
        VerificationChannel.sms => state.copyWith(
          phone: VerifiedContact(value: destination),
          phoneChallenge: challenge,
        ),
      };
    }
    return result;
  }

  /// Valida [code] contra el desafio pendiente de [channel].
  ///
  /// **El desafio se descarta antes de mirar el resultado**: el primer
  /// intento lo consume en el servidor, acierte o no.
  Future<Result<void>> validateContactCode(
    VerificationChannel channel,
    String code,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final challenge = switch (channel) {
      VerificationChannel.email => state.emailChallenge,
      VerificationChannel.sms => state.phoneChallenge,
    };
    if (challenge == null) {
      return const Error(ValidationFailure(message: missingChallengeMessage));
    }

    final result = await _sessions.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: code,
    );
    state = switch (channel) {
      VerificationChannel.email => state.copyWith(emailChallenge: null),
      VerificationChannel.sms => state.copyWith(phoneChallenge: null),
    };

    switch (result) {
      case Success(value: final next):
        state = state.copyWith(
          onboardingSession: state.onboardingSession?.withNextStep(next),
          email: channel == VerificationChannel.email
              ? state.email.copyWith(codeAccepted: true)
              : state.email,
          phone: channel == VerificationChannel.sms
              ? state.phone.copyWith(codeAccepted: true)
              : state.phone,
        );
        return const Success(null);
      case Error(:final failure):
        return Error(failure);
    }
  }
```

- [ ] **Step 5: Regenerar y correr**

Run: `make gen && fvm flutter test test/features/onboarding/presentation/onboarding_session_notifier_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/features/onboarding/domain/entities/onboarding_data.dart lib/features/onboarding/domain/entities/onboarding_data.freezed.dart lib/features/onboarding/presentation/onboarding_notifier.dart lib/features/onboarding/presentation/onboarding_notifier.g.dart test/features/onboarding/presentation/onboarding_session_notifier_test.dart
git commit -m "feat(onboarding): open the onboarding session and verify contacts with OTP"
```

### Task 5: Pantalla "Verificar identidad"

**Files:**
- Create: `lib/features/onboarding/presentation/screens/identity_check_screen.dart`
- Test: `test/features/onboarding/presentation/identity_check_screen_test.dart`

**Interfaces:**
- Consumes: `CaptchaField` y `captchaProvider` (Task 1).
- Produces:
  - `sealed class IdentityCheckFeedback { String get message; }` con
    `CaptchaFeedback(String)` y `BannerFeedback(String)`.
  - `IdentityCheckScreen({required Future<IdentityCheckFeedback?> Function(String captchaCode) onSubmit, VoidCallback? onBack})`.
  - Claves: `identity_check_submit`, `identity_check_error`; el campo es `login_captcha_field`
    (viene de `CaptchaField`).

- [ ] **Step 1: Escribir la prueba (falla)**

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/onboarding/presentation/screens/identity_check_screen.dart';

import '../../../support/tiny_png.dart';

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

Future<void> _pump(
  WidgetTester tester,
  Future<IdentityCheckFeedback?> Function(String) onSubmit,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: IdentityCheckScreen(onSubmit: onSubmit),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester) {
  final button = tester.widget<AppButton>(
    find.byKey(const Key('identity_check_submit')),
  );
  return button.onPressed != null && !button.isLoading;
}

void main() {
  const field = Key('login_captcha_field');

  testWidgets('el boton espera a que haya codigo', (tester) async {
    await _pump(tester, (_) async => null);
    expect(_enabled(tester), isFalse);

    await tester.enterText(find.byKey(field), 'ABC123');
    await tester.pump();

    expect(_enabled(tester), isTrue);
  });

  testWidgets('envia el codigo escrito', (tester) async {
    String? sent;
    await _pump(tester, (code) async {
      sent = code;
      return null;
    });

    await tester.enterText(find.byKey(field), ' abc123 ');
    await tester.tap(find.byKey(const Key('identity_check_submit')));
    await tester.pumpAndSettle();

    expect(sent, 'abc123');
  });

  testWidgets('un error del captcha va bajo el campo, no en el banner', (
    tester,
  ) async {
    await _pump(tester, (_) async => const CaptchaFeedback('No coincide'));

    await tester.enterText(find.byKey(field), 'ABC123');
    await tester.tap(find.byKey(const Key('identity_check_submit')));
    await tester.pumpAndSettle();

    expect(find.text('No coincide'), findsOneWidget);
    expect(find.byKey(const Key('identity_check_error')), findsNothing);
  });

  testWidgets('cualquier otro error va en el banner', (tester) async {
    await _pump(tester, (_) async => const BannerFeedback('Servidor caído'));

    await tester.enterText(find.byKey(field), 'ABC123');
    await tester.tap(find.byKey(const Key('identity_check_submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('identity_check_error')), findsOneWidget);
    expect(find.text('Servidor caído'), findsOneWidget);
  });

  testWidgets('mientras envia, el boton queda cargando', (tester) async {
    final pending = Completer<IdentityCheckFeedback?>();
    await _pump(tester, (_) => pending.future);

    await tester.enterText(find.byKey(field), 'ABC123');
    await tester.tap(find.byKey(const Key('identity_check_submit')));
    await tester.pump();

    expect(_enabled(tester), isFalse);
    pending.complete(null);
    await tester.pumpAndSettle();
  });
}
```

Verificar que `test/support/tiny_png.dart` expone `kTinyPng`. `app_router_test.dart` ya lo usa;
si el nombre es otro, usar ese.

Run: `fvm flutter test test/features/onboarding/presentation/identity_check_screen_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Implementar la pantalla**

```dart
import 'package:flutter/material.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Lo que la pantalla muestra despues de un intento fallido.
sealed class IdentityCheckFeedback {
  const IdentityCheckFeedback(this.message);

  /// Texto a mostrar.
  final String message;
}

/// El codigo no coincide con la imagen: va bajo el campo del captcha.
final class CaptchaFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const CaptchaFeedback(super.message);
}

/// Cualquier otro fallo: va en el banner.
final class BannerFeedback extends IdentityCheckFeedback {
  /// Crea el aviso.
  const BannerFeedback(super.message);
}

/// "Verifica que eres tu": captcha antes de abrir la sesion de inscripcion.
///
/// El servidor exige un captcha de un solo uso para abrir la sesion. La
/// pantalla no sabe que pasa despues: el router decide si va al correo o a la
/// prueba de vida, segun lo que [onSubmit] haya resuelto.
class IdentityCheckScreen extends StatefulWidget {
  /// Crea la pantalla.
  const IdentityCheckScreen({required this.onSubmit, super.key, this.onBack});

  /// Abre la sesion con el codigo del captcha.
  ///
  /// Devuelve `null` si salio bien (y el router ya navego) o el aviso a
  /// mostrar.
  final Future<IdentityCheckFeedback?> Function(String captchaCode) onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<IdentityCheckScreen> createState() => _IdentityCheckScreenState();
}

class _IdentityCheckScreenState extends State<IdentityCheckScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  bool _isSubmitting = false;
  IdentityCheckFeedback? _feedback;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_isSubmitting && _controller.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });
    final feedback = await widget.onSubmit(_controller.text.trim());
    if (!mounted) return;
    // El captcha se consume o se renueva en cada intento: el texto viejo ya
    // no corresponde a la imagen.
    _controller.clear();
    setState(() {
      _isSubmitting = false;
      _feedback = feedback;
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedback = _feedback;

    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: OnboardingStep.identity.indicatorWith('Verificar identidad'),
        title: 'Verifica que eres tú',
      ),
      children: [
        const InfoBanner.info(
          message:
              'Escribe los caracteres de la imagen. Así protegemos tu trámite '
              'de intentos automáticos.',
        ),
        const SizedBox(height: AppSpacing.md),
        CaptchaField(
          controller: _controller,
          focusNode: _focusNode,
          imageHeight: 48,
          imageWidth: 160,
          enabled: !_isSubmitting,
          errorText: feedback is CaptchaFeedback ? feedback.message : null,
          onChanged: (_) => setState(() => _feedback = null),
          onSubmitted: (_) => _submit(),
        ),
        if (feedback is BannerFeedback) ...[
          const SizedBox(height: AppSpacing.sm),
          InfoBanner.error(
            key: const Key('identity_check_error'),
            message: feedback.message,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          key: const Key('identity_check_submit'),
          label: 'Continuar',
          isLoading: _isSubmitting,
          onPressed: _canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
```

- [ ] **Step 3: Correr la prueba**

Run: `fvm flutter test test/features/onboarding/presentation/identity_check_screen_test.dart`
Expected: PASS.

- [ ] **Step 4: Sumarla a la prueba de accesibilidad**

En `test/features/onboarding/presentation/onboarding_accessibility_test.dart`:
- Agregar la entrada `'IdentityCheckScreen': IdentityCheckScreen(onSubmit: (_) async => null),`
  al mapa de pantallas.
- Si ese test monta las pantallas sin `captchaProvider`, agregar a su `ProviderScope` el override
  `captchaProvider.overrideWith(_ReadyCaptcha.new)`, con la clase `_ReadyCaptcha` de Step 1.

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_accessibility_test.dart`
Expected: PASS (sobrevive a 320 px y tipografía al 160 %).

- [ ] **Step 5: Commit**

```bash
git add lib/features/onboarding/presentation/screens/identity_check_screen.dart test/features/onboarding/presentation
git commit -m "feat(onboarding): add the captcha step that opens the onboarding session"
```

### Task 6: Pantallas de contacto y OTP con callbacks asíncronos

**Files:**
- Create: `lib/features/onboarding/presentation/otp_check.dart`,
  `lib/features/onboarding/presentation/contact_verification_messages.dart`
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`,
  `lib/core/router/onboarding_routes.dart:795-951` (los cuatro constructores de contacto/OTP),
  `lib/core/router/profile_routes.dart:224-249`
- Test: `test/features/onboarding/presentation/onboarding_screens_test.dart` (grupo
  `OtpVerificationScreen`), `test/features/onboarding/presentation/contact_screens_test.dart`
  (nuevo), `onboarding_accessibility_test.dart`

**Interfaces:**
- Produces (`otp_check.dart`):
  - `sealed class OtpCheck` con `OtpAccepted()`, `OtpRejected(String message, {bool needsNewCode = false})`
    y `OtpSaveFailed(String message)`.
  - `sealed class OtpResend` con `OtpResent({String? destination, DateTime? expiresAt})` y
    `OtpResendFailed(String message)`.
  - `Future<OtpCheck> Function(String) demoOtpCheck(Future<String?> Function() onVerified)`.
  - `const demoWrongCodeMessage = 'Código incorrecto — verifica e intenta de nuevo'`.
- Produces (`contact_verification_messages.dart`):
  `String contactUnavailableMessage(ContactUnavailableReason reason, VerificationChannel channel)`.
- Produces (pantallas):
  - `ContactInputScreen({required ContactChannel channel, required Future<String?> Function(String value) onSubmit, String? initialValue, VoidCallback? onBack, Future<String?> Function(String value)? onCheckAvailability})`
  - `OtpVerificationScreen({required ContactChannel channel, required String destination, required Future<OtpCheck> Function(String code) onSubmitCode, Future<OtpResend> Function()? onResend, VoidCallback? onChangeDestination, VoidCallback? onBack, bool showsStep = true, DateTime? expiresAt, Duration resendCooldown = Duration.zero, bool singleAttempt = false})`
  - Claves nuevas: `otp_error`, `otp_single_attempt_hint`, `otp_expiry`, `otp_resend_button`.

- [ ] **Step 1: Escribir las pruebas nuevas (fallan)**

`test/features/onboarding/presentation/contact_screens_test.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [demoHelpersEnabledProvider.overrideWithValue(false)],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pump();
}

bool _enabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

const _otp = Key('otp_field');
const _verify = Key('otp_verify_button');
const _resend = Key('otp_resend_button');

void main() {
  group('ContactInputScreen', () {
    testWidgets('muestra el error que devuelve onSubmit', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          channel: ContactChannel.email,
          initialValue: 'a@b.com',
          onSubmit: (_) async => 'Ya está asociado a otro contribuyente.',
        ),
      );

      await tester.tap(find.byKey(const Key('contact_send_code_button')));
      await tester.pump();

      expect(
        find.text('Ya está asociado a otro contribuyente.'),
        findsOneWidget,
      );
    });

    testWidgets('consulta la disponibilidad al salir del campo', (
      tester,
    ) async {
      String? checked;
      await _pump(
        tester,
        ContactInputScreen(
          channel: ContactChannel.email,
          onSubmit: (_) async => null,
          onCheckAvailability: (value) async {
            checked = value;
            return 'No se aceptan correos temporales.';
          },
        ),
      );

      await tester.enterText(
        find.byKey(const Key('contact_input_field')),
        'x@temp.com',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump();

      expect(checked, 'x@temp.com');
      expect(find.text('No se aceptan correos temporales.'), findsOneWidget);
    });

    testWidgets('sin valor inicial no precarga datos de demo', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          channel: ContactChannel.email,
          onSubmit: (_) async => null,
        ),
      );

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, isEmpty);
    });
  });

  group('OtpVerificationScreen en modo real', () {
    Widget screen({
      required Future<OtpCheck> Function(String) onSubmitCode,
      Future<OtpResend> Function()? onResend,
    }) => OtpVerificationScreen(
      channel: ContactChannel.email,
      destination: '****@b.com',
      onSubmitCode: onSubmitCode,
      onResend: onResend,
      singleAttempt: true,
      resendCooldown: const Duration(seconds: 60),
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );

    testWidgets('avisa que es un solo intento y no cuenta intentos', (
      tester,
    ) async {
      await _pump(tester, screen(onSubmitCode: (_) async => const OtpAccepted()));

      expect(find.byKey(const Key('otp_single_attempt_hint')), findsOneWidget);
      expect(find.textContaining('intentos'), findsNothing);
    });

    testWidgets('no envia con menos de seis digitos', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async {
            calls++;
            return const OtpAccepted();
          },
        ),
      );

      await tester.enterText(find.byKey(_otp), '12345');
      await tester.pump();

      expect(_enabled(tester, _verify), isFalse);
      expect(calls, 0);
    });

    testWidgets('reenviar espera 60 s con cuenta regresiva', (tester) async {
      await _pump(tester, screen(onSubmitCode: (_) async => const OtpAccepted()));

      expect(_enabled(tester, _resend), isFalse);
      expect(find.textContaining('60 s'), findsOneWidget);

      await tester.pump(const Duration(seconds: 59));
      expect(_enabled(tester, _resend), isFalse);

      await tester.pump(const Duration(seconds: 1));
      expect(_enabled(tester, _resend), isTrue);
    });

    testWidgets('muestra la vigencia y avisa al vencer', (tester) async {
      await _pump(tester, screen(onSubmitCode: (_) async => const OtpAccepted()));

      expect(find.byKey(const Key('otp_expiry')), findsOneWidget);
      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump(const Duration(minutes: 5, seconds: 1));

      expect(find.textContaining('venció'), findsOneWidget);
      expect(_enabled(tester, _verify), isFalse);
    });

    testWidgets('un rechazo que consume el codigo obliga a pedir otro', (
      tester,
    ) async {
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async =>
              const OtpRejected('El código es incorrecto.', needsNewCode: true),
          onResend: () async => const OtpResent(),
        ),
      );

      await tester.enterText(find.byKey(_otp), '000000');
      await tester.pump();
      await tester.tap(find.byKey(_verify));
      await tester.pump();

      expect(find.byKey(const Key('otp_error')), findsOneWidget);
      // El campo queda deshabilitado y vacio hasta pedir otro codigo.
      expect(_enabled(tester, _verify), isFalse);
      final field = tester.widget<TextField>(
        find.descendant(of: find.byKey(_otp), matching: find.byType(TextField)),
      );
      expect(field.enabled, isFalse);
    });

    testWidgets('reenviar actualiza el destino y reinicia la espera', (
      tester,
    ) async {
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async => const OtpAccepted(),
          onResend: () async => const OtpResent(destination: '***@nuevo.com'),
        ),
      );

      await tester.pump(const Duration(seconds: 60));
      await tester.tap(find.byKey(_resend));
      await tester.pump();

      expect(find.textContaining('***@nuevo.com'), findsWidgets);
      expect(_enabled(tester, _resend), isFalse);
    });
  });

  group('demoOtpCheck', () {
    test('acepta el codigo demo y guarda', () async {
      var saved = false;
      final check = demoOtpCheck(() async {
        saved = true;
        return null;
      });

      expect(await check('123456'), isA<OtpAccepted>());
      expect(saved, isTrue);
    });

    test('rechaza otro codigo sin guardar ni consumir', () async {
      final result = await demoOtpCheck(() async => null)('000000');

      expect(result, isA<OtpRejected>());
      expect((result as OtpRejected).needsNewCode, isFalse);
    });

    test('un fallo al guardar es OtpSaveFailed', () async {
      final result = await demoOtpCheck(() async => 'Sin conexión')('123456');

      expect(result, isA<OtpSaveFailed>());
    });
  });
}
```

Run: `fvm flutter test test/features/onboarding/presentation/contact_screens_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Crear `otp_check.dart` y `contact_verification_messages.dart`**

`lib/features/onboarding/presentation/otp_check.dart`:

```dart
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';

/// Resultado de comprobar el codigo que escribio la persona.
sealed class OtpCheck {
  const OtpCheck();
}

/// Codigo aceptado y dato guardado. El router ya navego.
final class OtpAccepted extends OtpCheck {
  /// Crea el resultado.
  const OtpAccepted();
}

/// El codigo no sirvio.
final class OtpRejected extends OtpCheck {
  /// Crea el rechazo.
  const OtpRejected(this.message, {this.needsNewCode = false});

  /// Por que.
  final String message;

  /// `true` si el intento consumio el codigo y hay que pedir otro.
  final bool needsNewCode;
}

/// El codigo estaba bien, pero guardar el dato fallo. Reintentar solo vuelve
/// a guardar.
final class OtpSaveFailed extends OtpCheck {
  /// Crea el resultado.
  const OtpSaveFailed(this.message);

  /// Por que fallo el guardado.
  final String message;
}

/// Resultado de pedir otro codigo.
sealed class OtpResend {
  const OtpResend();
}

/// Se envio un codigo nuevo.
final class OtpResent extends OtpResend {
  /// Crea el resultado.
  const OtpResent({this.destination, this.expiresAt});

  /// Destino enmascarado del codigo nuevo, si cambio.
  final String? destination;

  /// Vencimiento del codigo nuevo.
  final DateTime? expiresAt;
}

/// No se pudo enviar.
final class OtpResendFailed extends OtpResend {
  /// Crea el resultado.
  const OtpResendFailed(this.message);

  /// Por que.
  final String message;
}

/// Mensaje del codigo demo incorrecto. Es el mismo texto de siempre.
const demoWrongCodeMessage = 'Código incorrecto — verifica e intenta de nuevo';

/// Comprobacion de demo: el codigo valido es [OnboardingDemoSource.demoOtp].
///
/// La usan los caminos que todavia no tienen OTP real ("soy nuevo", empresa,
/// Perfil). Conserva el comportamiento de antes: se puede reintentar, y si
/// el codigo es el bueno se llama a [onVerified], que guarda el dato y
/// devuelve `null` o el error.
Future<OtpCheck> Function(String code) demoOtpCheck(
  Future<String?> Function() onVerified,
) => (code) async {
  await Future<void>.delayed(const Duration(milliseconds: 400));
  if (code != OnboardingDemoSource.demoOtp) {
    return const OtpRejected(demoWrongCodeMessage);
  }
  final error = await onVerified();
  return error == null ? const OtpAccepted() : OtpSaveFailed(error);
};
```

`lib/features/onboarding/presentation/contact_verification_messages.dart`:

```dart
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

/// Texto para cada motivo por el que un contacto no sirve.
///
/// Cada uno se corrige distinto: un dedazo, otro tipo de correo, u otro dato
/// porque ese ya es de alguien mas.
String contactUnavailableMessage(
  ContactUnavailableReason reason,
  VerificationChannel channel,
) => switch (reason) {
  ContactUnavailableReason.invalidFormat => switch (channel) {
    VerificationChannel.email => 'El formato del correo no es válido.',
    VerificationChannel.sms =>
      'Ingresa un celular venezolano (0412, 0414, 0416, 0422, 0424 o 0426).',
  },
  ContactUnavailableReason.disposableDomain =>
    'No se aceptan correos temporales. Usa uno personal o de trabajo.',
  ContactUnavailableReason.alreadyLinked =>
    'Este dato ya está asociado a otro contribuyente.',
  ContactUnavailableReason.unknown => 'No pudimos validar este dato.',
};
```

- [ ] **Step 3: Reescribir `ContactInputScreen`**

En `contact_verification_screens.dart`:
- Reemplazar el parámetro `onCodeSent` (`ValueChanged<String>`) por:

```dart
  /// Pide el codigo para el dato ingresado.
  ///
  /// Devuelve `null` si se envio (y el router ya navego) o el mensaje a
  /// mostrar bajo el campo.
  final Future<String?> Function(String value) onSubmit;

  /// Pregunta, al salir del campo, si el dato sirve. Devuelve `null` si sirve
  /// o el aviso. Es opcional: los caminos de demo no lo usan.
  final Future<String?> Function(String value)? onCheckAvailability;
```

- Agregar `this.onCheckAvailability` al constructor y cambiar `required this.onCodeSent` por
  `required this.onSubmit`.
- En el estado:
  - el controller arranca con `widget.initialValue ?? ''`, **sin** el respaldo
    `channel.suggestedValue`, porque la precarga de demo la decide el router;
  - agregar `final _focusNode = FocusNode();`, `bool _isSubmitting = false;` y, en `initState`,
    `_focusNode.addListener(_onFocusChange);`;
  - hacer `dispose` del focus node.
- Agregar:

```dart
  Future<void> _onFocusChange() async {
    final check = widget.onCheckAvailability;
    if (_focusNode.hasFocus || check == null) return;
    final value = _controller.text.trim();
    if (_localError(value) != null) return;
    final warning = await check(value);
    // Si el dato cambio mientras se consultaba, el aviso ya no aplica.
    if (!mounted || _controller.text.trim() != value) return;
    setState(() => _error = warning);
  }

  String? _localError(String value) => switch (widget.channel) {
    // Validacion deliberadamente laxa: la autoridad es el backend.
    ContactChannel.email =>
      value.contains('@') && value.contains('.')
          ? null
          : 'Ingresa un correo válido.',
    ContactChannel.phone =>
      value.replaceAll(RegExp(r'\D'), '').length >= 10
          ? null
          : 'Ingresa un número de 11 dígitos con el código de operadora.',
  };

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final value = _controller.text.trim();
    final error = _localError(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _isSubmitting = true;
    });
    final serverError = await widget.onSubmit(value);
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _error = serverError;
    });
  }
```

- En `build`: pasar `focusNode: _focusNode` a los dos `AppTextField`, y en el botón
  `isLoading: _isSubmitting`.

- [ ] **Step 4: Reescribir `OtpVerificationScreen`**

Reemplazar el parámetro `onVerified` por `onSubmitCode` y agregar los nuevos (ver
**Interfaces**). Estado y lógica completos:

```dart
class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _controller = TextEditingController();

  bool _isVerifying = false;
  bool _isResending = false;

  /// Por que no se acepto el codigo.
  String? _rejection;

  /// `true` si el intento consumio el codigo y hay que pedir otro.
  bool _needsNewCode = false;

  /// Por que no se pudo guardar el dato, con el codigo ya aceptado.
  String? _saveError;

  late String _destination = widget.destination;

  /// Lo que falta para poder reenviar. Se descuenta por ticks y no con el
  /// reloj del sistema: asi la cuenta es la misma en un test con tiempo falso.
  late Duration _resendLeft = widget.resendCooldown;

  /// Lo que le queda al codigo, o `null` si no se informo el vencimiento.
  Duration? _expiryLeft;

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _expiryLeft = _until(widget.expiresAt);
    _startTicker();
  }

  static Duration? _until(DateTime? moment) {
    if (moment == null) return null;
    final left = moment.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  void _startTicker() {
    _ticker?.cancel();
    if (_resendLeft == Duration.zero && (_expiryLeft ?? Duration.zero) == Duration.zero) {
      return;
    }
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _resendLeft = _minusSecond(_resendLeft);
        final expiry = _expiryLeft;
        if (expiry != null) _expiryLeft = _minusSecond(expiry);
      });
      if (_resendLeft == Duration.zero &&
          (_expiryLeft ?? Duration.zero) == Duration.zero) {
        _ticker?.cancel();
      }
    });
  }

  static Duration _minusSecond(Duration value) => value <= const Duration(seconds: 1)
      ? Duration.zero
      : value - const Duration(seconds: 1);

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool get _expired => _expiryLeft == Duration.zero;

  bool get _canVerify =>
      _controller.text.length == 6 &&
      !_isVerifying &&
      !_needsNewCode &&
      !_expired;

  Future<void> _verify() async {
    if (!_canVerify) return;
    setState(() {
      _isVerifying = true;
      _rejection = null;
      _saveError = null;
    });
    final result = await widget.onSubmitCode(_controller.text);
    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      switch (result) {
        case OtpAccepted():
          break;
        case OtpRejected(:final message, :final needsNewCode):
          _rejection = message;
          _needsNewCode = needsNewCode;
          if (needsNewCode) _controller.clear();
        case OtpSaveFailed(:final message):
          _saveError = message;
      }
    });
  }

  Future<void> _resend() async {
    setState(() => _isResending = true);
    final result = await (widget.onResend?.call() ??
        Future<OtpResend>.value(const OtpResent()));
    if (!mounted) return;
    setState(() {
      _isResending = false;
      switch (result) {
        case OtpResent(:final destination, :final expiresAt):
          _controller.clear();
          _rejection = null;
          _needsNewCode = false;
          _saveError = null;
          _destination = destination ?? _destination;
          _expiryLeft = _until(expiresAt) ?? _expiryLeft;
          _resendLeft = widget.resendCooldown;
        case OtpResendFailed(:final message):
          _rejection = message;
      }
    });
    if (result is OtpResent) {
      _startTicker();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enviamos un código nuevo a $_destination')),
      );
    }
  }

  static String _clock(Duration value) =>
      '${value.inMinutes}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';
```

En `build`, partiendo del actual:
- El banner de destino usa `_destination` en lugar de `widget.destination`.
- `OtpField`:
  - `hasError: _rejection != null`;
  - `enabled: !_isVerifying && !_needsNewCode`;
  - `onChanged: (_) => setState(() { _rejection = _needsNewCode ? _rejection : null; _saveError = null; })`.
- Si `widget.singleAttempt`, debajo del campo:

```dart
        if (widget.singleAttempt) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Si te equivocas tendrás que pedir otro código.',
            key: const Key('otp_single_attempt_hint'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (_expiryLeft case final left?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            left == Duration.zero
                ? 'El código venció. Pide uno nuevo.'
                : 'El código vence en ${_clock(left)}',
            key: const Key('otp_expiry'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
```

- El banner de error: `if (_rejection case final message?) InfoBanner.error(key: const Key('otp_error'), message: message)`.
  Reemplaza el `if (_hasError)` con su texto fijo.
- El banner de guardado (`otp_save_error`) no cambia; usa `_saveError`.
- Botón de reenvío:

```dart
              child: AppButton.secondary(
                key: const Key('otp_resend_button'),
                label: _resendLeft > Duration.zero
                    ? 'Reenviar en ${_resendLeft.inSeconds} s'
                    : 'Reenviar código',
                isLoading: _isResending,
                onPressed: _isVerifying || _resendLeft > Duration.zero
                    ? null
                    : _resend,
              ),
```

- El botón de verificar usa `isLoading: _isVerifying` y `onPressed: _canVerify ? _verify : null`.
- Borrar `_hasError`, el `Future.delayed` de 400 ms y la comparación con `demoOtp`, porque ahora
  viven en `demoOtpCheck`.
- Imports: agregar `dart:async` y `package:seniat/features/onboarding/presentation/otp_check.dart`.

Si `AppButton.secondary` no acepta `isLoading` o `key`, agregarlos al componente en
`lib/core/widgets/app_button.dart` igual que `AppButton.primary` (CLAUDE.md: la variante se
agrega al componente).

- [ ] **Step 5: Adaptar a los consumidores de demo**

En `lib/core/router/onboarding_routes.dart`, en `_emailScreen` y `_phoneScreen` (por ahora todas
las ramas son demo; Task 7 agrega la real):

```dart
      initialValue: _initialContact(
        ref,
        ref.watch(onboardingProvider).email.value,
        ContactChannel.email,
      ),
      onSubmit: (value) async {
        ref.read(onboardingProvider.notifier).setEmail(value);
        unawaited(context.push(_route(state, OnboardingRoutes.emailOtp)));
        return null;
      },
```

En `_phoneScreen`, lo mismo con `.phone.value`, `ContactChannel.phone`, `setPhone` y `phoneOtp`.

Agregar el helper:

```dart
/// Valor con el que arranca un campo de contacto: el que ya se escribio o,
/// solo con las ayudas de demo, el de las maquetas.
String? _initialContact(WidgetRef ref, String value, ContactChannel channel) {
  if (value.isNotEmpty) return value;
  return ref.read(demoHelpersEnabledProvider) ? channel.suggestedValue : null;
}
```

En `_emailOtpScreen` y `_phoneOtpScreen`, reemplazar `onVerified: () async { … }` por
`onSubmitCode: demoOtpCheck(() async { …mismo cuerpo… })`.

En `lib/core/router/profile_routes.dart:229`, lo mismo: `onSubmitCode: demoOtpCheck(() async { …mismo cuerpo… })`.

Agregar los imports de `otp_check.dart` en los dos routers, y en `onboarding_routes.dart` el de
`core/device/device_providers.dart` si falta.

- [ ] **Step 6: Ajustar las pruebas existentes de pantalla**

- `onboarding_screens_test.dart`, grupo `OtpVerificationScreen`:
  - `onVerified: x` pasa a `onSubmitCode: demoOtpCheck(x)` (con el import de `otp_check.dart`);
  - los tests que esperan el texto `'Código incorrecto — verifica e intenta de nuevo'` siguen
    valiendo, porque es `demoWrongCodeMessage`.
- `onboarding_accessibility_test.dart`:
  - `ContactInputScreen(… onCodeSent: (_) {})` pasa a `onSubmit: (_) async => null`;
  - `OtpVerificationScreen(… onVerified: () async => null)` pasa a
    `onSubmitCode: demoOtpCheck(() async => null)`.

- [ ] **Step 7: Correr**

Run: `make gen && fvm flutter test test/features/onboarding test/core/router test/features/profile`
Expected: PASS, contactos nuevos incluidos. Si un test de router pulsaba "Enviar código" esperando
navegación síncrona, agregar un `await tester.pumpAndSettle()` después del tap.

- [ ] **Step 8: Commit**

```bash
git add lib/features/onboarding/presentation lib/core/router lib/core/widgets test
git commit -m "feat(onboarding): let contact and OTP screens talk to the server"
```

### Task 7: Router del camino "ya tengo usuario"

**Files:**
- Modify:
  - `lib/core/router/onboarding_routes.dart`:
    - constantes y `build()`, líneas 70-271;
    - `_identityScreen` (`:531-550`);
    - `_livenessResultScreen` (`:735-794`);
    - los cuatro constructores de contacto/OTP;
    - `_emailVerifiedScreen`.
  - `lib/features/onboarding/domain/entities/onboarding_step.dart:40-67`
  - `lib/features/onboarding/presentation/onboarding_notifier.dart` (`lastCompletedStep`)
- Test: `test/core/router/onboarding_order_test.dart`,
  `test/features/onboarding/domain/onboarding_step_test.dart`

**Interfaces:**
- Consumes: todo lo de Tasks 3-6.
- Produces: la ruta `OnboardingRoutes.identityCheck = '$_existing/identity-check'`.

- [ ] **Step 1: Escribir las pruebas del orden nuevo (fallan)**

En `test/core/router/onboarding_order_test.dart`:

1. Agregar a los overrides de `_pumpApp`:

```dart
      captchaProvider.overrideWith(_ReadyCaptcha.new),
      captchaRepositoryProvider.overrideWithValue(FakeCaptchaRepository(latency: Duration.zero)),
      onboardingSessionRepositoryProvider.overrideWithValue(sessions),
```

   - Agregar el parámetro `OnboardingSessionRepository? sessions` a `_pumpApp`, con valor por
     defecto `FakeOnboardingSessionRepository(latency: Duration.zero)`.
   - Agregar la clase `_ReadyCaptcha` que se muestra abajo.
   - Agregar los imports de `core/captcha/*`, `fake_onboarding_session_repository.dart`,
     `onboarding_session_providers.dart`, `onboarding_session_repository.dart`,
     `onboarding_session.dart` y `identity_check_screen.dart`, y `support/tiny_png.dart`.

```dart
class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

/// Helper: envia el captcha de "Verificar identidad".
Future<void> _submitIdentityCheck(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
  await tester.tap(find.byKey(const Key('identity_check_submit')));
  await tester.pumpAndSettle();
}
```

2. Reemplazar `'la identidad lleva al correo, no a la prueba de vida'` por:

```dart
  testWidgets('la identidad lleva a verificar identidad', (tester) async {
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setIdentity(OnboardingDemoSource.identity);

    await _go(tester, container, _path(OnboardingRoutes.identity));
    final button = find.byKey(const Key('identity_validate_button'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.identityCheck));
  });

  testWidgets('sin verificacion facial, el captcha lleva a la prueba de vida', (
    tester,
  ) async {
    // El fake responde 404 la primera vez por cedula.
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setIdentity(OnboardingDemoSource.identity);

    await _go(tester, container, _path(OnboardingRoutes.identityCheck));
    await _submitIdentityCheck(tester);

    expect(_location(container), _path(OnboardingRoutes.liveness));
  });

  testWidgets('ya verificado, el captcha lleva al correo', (tester) async {
    final sessions = FakeOnboardingSessionRepository(latency: Duration.zero);
    // Primera apertura (404) fuera de la UI: la cedula ya paso por SAIME.
    await sessions.open(
      document: IdentityDocument.tryParse(
        OnboardingDemoSource.identity.fullIdNumber,
      )!,
      captchaToken: 'x',
    );
    final container = await _pumpApp(tester, sessions: sessions);
    container
        .read(onboardingProvider.notifier)
        .setIdentity(OnboardingDemoSource.identity);

    await _go(tester, container, _path(OnboardingRoutes.identityCheck));
    await _submitIdentityCheck(tester);

    expect(_location(container), _path(OnboardingRoutes.email));
  });

  testWidgets('un 404 despues de la prueba de vida no vuelve a la camara', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity)
      ..setSaimeVerification(_approvedWithout());

    await _go(tester, container, _path(OnboardingRoutes.identityCheck));
    await _submitIdentityCheck(tester);

    expect(_location(container), _path(OnboardingRoutes.identityCheck));
    expect(find.byKey(const Key('identity_check_error')), findsOneWidget);
  });
```

3. Reemplazar `'el correo verificado lleva a la prueba de vida'` por dos tests:

```dart
  testWidgets('con usuario, el correo verificado lleva al teléfono', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity)
      ..setEmail('a@b.test');

    await _go(tester, container, _path(OnboardingRoutes.emailVerified));
    await tester.tap(find.text('Continuar al teléfono'));
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.phone));
  });

  testWidgets('en "soy nuevo", el correo verificado sigue a la prueba de vida',
      (tester) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
      ..setEmail('a@b.test');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.emailVerified, AccountSituation.newUser),
    );
    await tester.tap(find.text('Continuar a la prueba de vida'));
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.liveness, AccountSituation.newUser),
    );
  });
```

4. Reemplazar `'con usuario, la prueba de vida aprobada lleva al teléfono'` por
   `'con usuario, la prueba de vida aprobada vuelve a verificar identidad'`, con la misma
   preparación y
   `expect(_location(container), _path(OnboardingRoutes.identityCheck));`.

5. Agregar el recorrido del correo con OTP real y la sesión vencida:

```dart
  testWidgets('con usuario, el correo pide y valida un codigo real', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    final notifier = container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity);
    // Sesion abierta como la dejaria "Verificar identidad".
    final document = IdentityDocument.tryParse(
      OnboardingDemoSource.identity.fullIdNumber,
    )!;
    await notifier.openSession(document: document, captchaCode: 'A'); // 404
    await notifier.openSession(document: document, captchaCode: 'A'); // 200

    await _go(tester, container, _path(OnboardingRoutes.email));
    await tester.enterText(
      find.byKey(const Key('contact_input_field')),
      'persona@correo.com',
    );
    await tester.tap(find.byKey(const Key('contact_send_code_button')));
    await tester.pumpAndSettle();
    expect(_location(container), _path(OnboardingRoutes.emailOtp));
    expect(find.byKey(const Key('otp_single_attempt_hint')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otp_field')), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const Key('otp_verify_button')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(_location(container), _path(OnboardingRoutes.emailVerified));
    expect(container.read(onboardingProvider).email.codeAccepted, isTrue);
  });

  testWidgets('sesion vencida al pedir el codigo vuelve a verificar identidad',
      (tester) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setIdentity(OnboardingDemoSource.identity);
    // Sin openSession: no hay sesion en memoria.

    await _go(tester, container, _path(OnboardingRoutes.email));
    await tester.enterText(
      find.byKey(const Key('contact_input_field')),
      'persona@correo.com',
    );
    await tester.tap(find.byKey(const Key('contact_send_code_button')));
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.identityCheck));
  });
```

`_approvedWithout()` ya existe en este archivo. Si `setSaimeVerification` exige otro tipo, usar
el mismo `FaceVerification` de `_approvedWithout()`.

Si `pumpAndSettle` tarda en la pantalla de OTP por los contadores, usar
`tester.pump(const Duration(seconds: 1))` en lugar de `pumpAndSettle`, después de llegar al OTP.

Run: `fvm flutter test test/core/router/onboarding_order_test.dart`
Expected: FAIL (`identityCheck` no existe).

- [ ] **Step 2: Reordenar `OnboardingStep`**

En `onboarding_step.dart`, mover `liveness` antes de `email` y actualizar los dos dartdoc:

```dart
  /// Confirmacion de la cedula asociada a la cuenta.
  identity('Identidad'),

  /// Prueba de vida en vivo contra SAIME.
  ///
  /// Va **antes** del correo: la sesion de inscripcion, sin la cual no se
  /// puede pedir ningun codigo, solo se abre sobre una cedula verificada.
  liveness('Prueba de vida SAIME'),

  /// Verificacion del correo electronico con codigo.
  email('Verificar correo electrónico'),
```

En `onboarding_step_test.dart`, actualizar los números esperados: `liveness` es el paso 2 y
`email` el 3.

En `lastCompletedStep` (`onboarding_notifier.dart`):

```dart
      // La sesion de inscripcion solo existe sobre una cedula verificada por
      // SAIME, asi que tenerla prueba la prueba de vida. El camino de empresa
      // (correo antes de SAIME) se sigue reconociendo por el correo.
      OnboardingStep.liveness =>
        data.onboardingSession != null ||
            (data.identity != null && data.email.isVerified),
```

- [ ] **Step 3: Agregar la ruta y su pantalla**

En `OnboardingRoutes`:

```dart
  /// "Verificar identidad": captcha que abre la sesion de inscripcion. Va
  /// despues de la identidad y otra vez despues de la prueba de vida.
  static const identityCheck = '$_existing/identity-check';
```

En `build()`, después de `GoRoute(path: identity, …)`:
`GoRoute(path: identityCheck, builder: _identityCheckScreen),`.

Constructor de pantalla e helpers, junto a `_identityScreen`:

```dart
/// Mensaje cuando no hay una cedula con la que abrir la sesion.
const _missingDocumentMessage =
    'No encontramos tu cédula. Vuelve a iniciar el proceso.';

/// Mensaje cuando la prueba de vida se aprobo pero el servidor todavia no la
/// ve. No se manda a la camara otra vez: repetirla no lo arreglaria.
const _livenessNotRecordedMessage =
    'Tu prueba de vida todavía no aparece registrada. Intenta de nuevo en '
    'unos minutos.';

Widget _identityCheckScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => IdentityCheckScreen(
      onBack: _pop(context) ?? leavePendingOnboarding(context, ref),
      onSubmit: (captchaCode) async {
        final document = _livenessDocument(ref);
        if (document == null) {
          return const BannerFeedback(_missingDocumentMessage);
        }
        final outcome = await ref
            .read(onboardingProvider.notifier)
            .openSession(document: document, captchaCode: captchaCode);
        if (!context.mounted) return null;
        switch (outcome) {
          case SessionOpened():
            // "Ya tengo usuario" siempre repite correo y telefono: sin eso no
            // hay escritura en su ficha (ver la spec, seccion 2).
            unawaited(context.push(_route(state, OnboardingRoutes.email)));
            return null;
          case SessionNotVerified():
            if (ref.read(onboardingProvider).saimeTransactionCode != null) {
              return const BannerFeedback(_livenessNotRecordedMessage);
            }
            unawaited(context.push(_route(state, OnboardingRoutes.liveness)));
            return null;
          case SessionOpeningWrongCaptcha():
            return const CaptchaFeedback(Onboarding.wrongCaptchaMessage);
          case SessionOpeningFailed(:final failure):
            return BannerFeedback(failure.message);
        }
      },
    ),
  );
}

/// `true` si los contactos de este recorrido se confirman con OTP reales.
///
/// Por ahora solo "ya tengo usuario" fuera del flujo de empresa. "Soy nuevo"
/// y empresa siguen con la demo hasta su fase (Plan 2).
bool _verifiesWithBackend(GoRouterState state, WidgetRef ref) =>
    _situationOf(state) == AccountSituation.existingUser &&
    !ref.read(onboardingProvider).startedFromCompany;

/// Lleva a "Verificar identidad" cuando la sesion no existe o vencio.
void _reopenSession(BuildContext context, GoRouterState state) =>
    context.go(_route(state, OnboardingRoutes.identityCheck));
```

En `_identityScreen`, `onValidate` pasa a
`unawaited(context.push(_route(state, OnboardingRoutes.identityCheck)))`.

En `_livenessResultScreen`, rama de éxito, el `if (_situationOf(state) != AccountSituation.newUser)`
pasa a:

```dart
          if (_situationOf(state) != AccountSituation.newUser) {
            // Con la verificacion facial hecha, se vuelve a abrir la sesion.
            // `go` limpia la pila: la flecha no vuelve a una captura gastada.
            context.go(_route(state, OnboardingRoutes.identityCheck));
            return;
          }
```

- [ ] **Step 4: Conectar correo y teléfono a la sesión**

Agregar los helpers del router:

```dart
/// Espera entre reenvios que impone el servidor.
const _resendCooldown = Duration(seconds: 60);

Future<String?> _availabilityMessage(
  WidgetRef ref,
  VerificationChannel channel,
  String value,
) async {
  final result = await ref
      .read(onboardingProvider.notifier)
      .checkContactAvailability(channel, value);
  return switch (result) {
    Success(value: final availability) =>
      availability.reason == null
          ? null
          : contactUnavailableMessage(availability.reason!, channel),
    // La consulta es un aviso temprano, no la guarda: si falla, se sigue.
    Error() => null,
  };
}

Future<String?> _requestCode(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  VerificationChannel channel,
  String value,
  String otpRoute,
) async {
  if (ref.read(onboardingProvider).onboardingSession == null) {
    _reopenSession(context, state);
    return null;
  }
  final result = await ref
      .read(onboardingProvider.notifier)
      .requestContactCode(channel, value);
  if (!context.mounted) return null;
  switch (result) {
    case Success():
      unawaited(context.push(_route(state, otpRoute)));
      return null;
    case Error(:final failure) when isExpiredSession(failure):
      _reopenSession(context, state);
      return null;
    case Error(:final failure):
      return failure.message;
  }
}

Future<OtpCheck> _checkCode(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state, {
  required VerificationChannel channel,
  required String code,
  required Future<Result<void>> Function() save,
  required String next,
}) async {
  final notifier = ref.read(onboardingProvider.notifier);
  final data = ref.read(onboardingProvider);
  final contact = channel == VerificationChannel.email
      ? data.email
      : data.phone;

  // Con el codigo ya aceptado, reintentar solo vuelve a guardar: validar de
  // nuevo daria «La verificacion ya no esta activa».
  if (!contact.codeAccepted) {
    final validation = await notifier.validateContactCode(channel, code);
    if (validation.failureOrNull case final failure?) {
      if (isExpiredSession(failure) && context.mounted) {
        _reopenSession(context, state);
      }
      return OtpRejected(failure.message, needsNewCode: true);
    }
  }

  final saved = await save();
  if (saved.failureOrNull case final failure?) {
    return OtpSaveFailed(failure.message);
  }
  if (context.mounted) unawaited(context.push(_route(state, next)));
  return const OtpAccepted();
}

Future<OtpResend> _resendCode(WidgetRef ref, VerificationChannel channel) async {
  final data = ref.read(onboardingProvider);
  final value = channel == VerificationChannel.email
      ? data.email.value
      : data.phone.value;
  final result = await ref
      .read(onboardingProvider.notifier)
      .requestContactCode(channel, value);
  return switch (result) {
    Success(value: final challenge) => OtpResent(
      destination: challenge.maskedDestination,
      expiresAt: challenge.expiresAt,
    ),
    Error(:final failure) => OtpResendFailed(failure.message),
  };
}
```

`_emailScreen` queda así:

```dart
Widget _emailScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final real = _verifiesWithBackend(state, ref);
      return ContactInputScreen(
        channel: ContactChannel.email,
        initialValue: _initialContact(
          ref,
          ref.watch(onboardingProvider).email.value,
          ContactChannel.email,
        ),
        onBack: _pop(context),
        onCheckAvailability: real
            ? (value) =>
                  _availabilityMessage(ref, VerificationChannel.email, value)
            : null,
        onSubmit: real
            ? (value) => _requestCode(
                context,
                ref,
                state,
                VerificationChannel.email,
                value,
                OnboardingRoutes.emailOtp,
              )
            : (value) async {
                ref.read(onboardingProvider.notifier).setEmail(value);
                unawaited(
                  context.push(_route(state, OnboardingRoutes.emailOtp)),
                );
                return null;
              },
      );
    },
  );
}
```

`_emailOtpScreen` queda así:

```dart
Widget _emailOtpScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      final notifier = ref.read(onboardingProvider.notifier);
      final real = _verifiesWithBackend(state, ref);
      return OtpVerificationScreen(
        channel: ContactChannel.email,
        destination: real
            ? data.emailChallenge?.maskedDestination ?? data.email.value
            : data.email.value,
        expiresAt: real ? data.emailChallenge?.expiresAt : null,
        resendCooldown: real ? _resendCooldown : Duration.zero,
        singleAttempt: real,
        onBack: _pop(context),
        onChangeDestination: context.pop,
        onResend: real
            ? () => _resendCode(ref, VerificationChannel.email)
            : null,
        onSubmitCode: real
            ? (code) => _checkCode(
                context,
                ref,
                state,
                channel: VerificationChannel.email,
                code: code,
                save: notifier.confirmEmail,
                next: OnboardingRoutes.emailVerified,
              )
            : demoOtpCheck(() async {
                final result = await notifier.confirmEmail();
                if (result.isSuccess && context.mounted) {
                  unawaited(
                    context.push(_route(state, OnboardingRoutes.emailVerified)),
                  );
                }
                return result.failureOrNull?.message;
              }),
      );
    },
  );
}
```

`_phoneScreen` y `_phoneOtpScreen` son iguales a los de correo, con estos cambios:
- `ContactChannel.phone`, `VerificationChannel.sms` y `.phone.value`;
- `setPhone` en lugar de `setEmail`;
- `phoneChallenge`;
- `OnboardingRoutes.phoneOtp` y `OnboardingRoutes.phoneVerified`;
- `notifier.confirmPhone` en lugar de `notifier.confirmEmail`.

Escribirlos completos; no derivarlos en tiempo de ejecución.

En `_emailVerifiedScreen`:
- La cadena de `actionLabel` agrega, antes del valor por defecto
  `ContactChannel.email.nextLabel`, la condición
  `: _verifiesWithBackend(state, ref) ? 'Continuar al teléfono'`.
- En `onAction`, justo antes del bloque `startedFromCompany`:

```dart
        if (_verifiesWithBackend(state, ref)) {
          unawaited(context.push(_route(state, OnboardingRoutes.phone)));
          return;
        }
```

Imports nuevos en `onboarding_routes.dart`:
- `features/onboarding/domain/entities/onboarding_session.dart`
- `features/onboarding/presentation/contact_verification_messages.dart`
- `features/onboarding/presentation/otp_check.dart`
- `features/onboarding/presentation/screens/identity_check_screen.dart`

- [ ] **Step 5: Correr las pruebas del router y del onboarding**

Run: `fvm flutter test test/core/router test/features/onboarding`
Expected: PASS. Si `app_router_test.dart` u `onboarding_routes_test.dart` afirman el orden viejo
del camino "ya tengo usuario" (identidad → correo, o prueba de vida → teléfono), se actualizan al
orden nuevo: identidad → verificar identidad, y prueba de vida → verificar identidad. Los de "soy
nuevo" y empresa **no** cambian; si alguno falla, es una regresión que hay que corregir en el
código.

- [ ] **Step 6: Commit**

```bash
git add lib/core/router lib/features/onboarding test
git commit -m "feat(router): verify identity before contacts and use real OTP for existing users"
```

### Task 8: Documentación y cierre de la Fase 3

**Files:**
- Modify: `docs/features/onboarding.md`, `docs/features/auth.md`, `docs/backend-api.md`,
  `CLAUDE.md` (§3 "Capa de red")

- [ ] **Step 1: Actualizar los documentos**

- `docs/features/onboarding.md`:
  - **Orden del camino "ya tengo usuario":** identidad → verificar identidad (captcha) →
    [prueba de vida si 404] → verificar identidad → correo + OTP → teléfono + OTP → resto igual.
  - **Endpoints nuevos:** la tabla de `/api/onboarding/**`, igual a la spec §3.2.
  - **Reglas del OTP:** un solo intento, 60 s entre envíos, 5 min de vigencia, destino
    enmascarado, `codeAccepted` y reintento del guardado.
  - **`_verifiesWithBackend`:** qué caminos siguen en demo y por qué.
  - **Sesión vencida:** marca `fieldErrors['sessionToken']` y vuelve a verificar identidad.
  - En "Qué quedó afuera": "soy nuevo" real, signup y cierre (Plan 2); `GET /session`, que no se
    usa todavía; cédula `E-`.
- `docs/features/auth.md`, en la sección del captcha (`:74-86`): ahora vive en `core/captcha`,
  quiénes lo usan, y que `AuthRepository` ya no lo expone.
- `docs/backend-api.md`:
  - la URL vigente de la colección (`https://seniat-api-docs-documentation.vercel.app/`) y cómo
    extraerla (el YAML viene embebido en el HTML como `const collectionData = "…"`);
  - los endpoints de `/api/onboarding/**` con sus errores;
  - los pendientes de backend de la spec §9.
- `CLAUDE.md`, §3 "Capa de red": reemplazar la URL de Netlify por la de Vercel.

- [ ] **Step 2: Fin de la Fase 3: CI local**

Run: `make ci`
Expected: formato, análisis (`No issues found!`), tests, codegen al día y APK debug de `dev` en
verde. **Pegar la salida real y parar** para el visto bueno.

- [ ] **Step 3: Commit**

```bash
git add docs CLAUDE.md
git commit -m "docs(onboarding): document real OTP for existing users and the captcha move"
```

- [ ] **Step 4: Prueba manual contra dev (cuando backend dé el visto bueno)**

Con `config/dev.json` en `USE_FAKE_AUTH: false`:
1. Iniciar sesión con un usuario con `onboarding: false`.
2. Recorrer identidad → verificar identidad.
3. Con `V-13854622` debe ir a la prueba de vida (404). Con `V-17855550` debe ir directo al correo.
4. Pedir el código de correo y validarlo.
5. Probar un código incorrecto: debe pedir uno nuevo.
6. Hacer el teléfono.
7. Anotar lo observado en `docs/backend-api.md`. En especial: si `availability` responde
   `ALREADY_LINKED` con el propio correo del usuario existente.
