# Persona natural — "Soy nuevo" hasta el RIF y el usuario (Plan 2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Llevar el camino "soy nuevo" de punta a punta contra el backend: cédula + captcha, OTP
reales, expediente con `sessionToken`, domicilio en el expediente, ISLR, cierre con el RIF, y
`signup` + `signin` reales.

**Architecture:** Sobre lo del Plan 1 (captcha en `core/captcha`, sesión de onboarding, pantallas
de contacto con callbacks). Se agrega un `RegistrationRepository` en `features/onboarding` para las
secciones del expediente y el cierre. `Onboarding` gana `closeRegistration()`. Hay dos pantallas
nuevas: cierre y RIF. Se reescriben la pantalla de cédula (con captcha) y la de credenciales
(signup real). El router recablea el camino `newUser`. `signup` vive en `features/auth` y el router
lo compone, porque `onboarding` no puede importar `auth`.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 + riverpod_generator 4.0.3, freezed 3.2.5, retrofit
4.10 + dio 5.11, go_router 17.5, mocktail.

**Spec:** `docs/superpowers/specs/2026-10-16-natural-person-onboarding-otp-design.md` (fases 4, 5 y 6).
**Plan anterior:** `docs/superpowers/plans/2026-10-16-natural-person-onboarding-otp-plan-1.md`, ya
integrado en `dev` (`8bd45ce`).

## Decisiones de este plan (revisar antes de ejecutar)

| # | Decisión | Por qué |
|---|---|---|
| D1 | **Contraseña de `signup`:** 8 a 10 caracteres, solo minúsculas y dígitos, empieza por letra, al menos un dígito. Es un enum nuevo, `PortalPasswordRule`; el `PasswordRule` actual (mayúscula y símbolo) queda para la pantalla de cambio de contraseña, que sigue en demo | El backend rechaza cualquier otra cosa (`^[a-z](?=[a-z0-9]{7,9}$)(?=[a-z0-9]*[0-9])[a-z0-9]{7,9}$`). Con las reglas de hoy nadie podría crear su cuenta |
| D2 | **Después de `signup`:** pantalla "Inicia sesión" (`OnboardingLoginScreen`) con el usuario precargado y un **segundo captcha** → biometría → fin → Inicio con sesión real | `signin` consume su propio captcha. Se reutiliza el login del flujo |
| D3 | **Cédula `E-` bloqueada en la pantalla de cédula**, antes de abrir sesión, con el mismo aviso de hoy | Bloquearla al abrir el expediente le gastaría un SMS a quien igual no puede inscribirse |
| D4 | **Retomar en "soy nuevo":** se salta el correo o el teléfono solo si su código se aceptó **en esta ejecución** (`codeAccepted`). Si no, se repite aunque `nextStep` diga que ya estaba | La búsqueda y el solicitante necesitan el correo en claro, y el servidor solo lo devuelve enmascarado. Ajusta la regla de la spec §2 ("respetar `nextStep`") |
| D5 | **El RIF se copia, no se comparte** | Compartir exige un paquete nuevo (`share_plus`); CLAUDE.md §2 obliga a proponerlo aparte |
| D6 | **Copia de cédula y foto facial salen del camino "soy nuevo"** | La spec §4.3 no las incluye; las dos son de demo y no llegan al expediente |
| D7 | **ISLR = código `25`** («25-IMPUESTO SOBRE LA RENTA A PERSONAS NATURALES») | Ejemplo de `catalogos/impuestos` en la colección |
| D8 | **Timeout del cierre:** mensaje "Tu inscripción pudo haberse completado" y botón "Reintentar". Reintentar vuelve a cerrar; un segundo cierre responde 400 «ya cerrado» y se muestra tal cual. No se consulta `completitud` | Después de un cierre exitoso el temporal se purga, así que `completitud` no tiene nada que contestar |

## Global Constraints

- Las mismas del Plan 1 (fvm, sin paquetes nuevos, `domain` puro, sin dependencias entre
  features, `mapDioException` como único lector de `statusCode`, `retry: _noAutoRetry`, dartdoc,
  80 columnas, `fvm dart format` antes de `analyze`, borrar los generados al mover).
- Pruebas de widgets o router que llamen a un fake con `Future.delayed` **fuera** de un `pump`:
  envolver en `tester.runAsync` (ruling del Plan 1). Correr las suites con `--timeout 60s`.
- `make test` excluye `live`. El rojo previo de `home_screens_test` no se toca.
- **Fases** (preferencia de Ezequiel): Fase 4 = Tasks 1–5, Fase 5 = Tasks 6–7, Fase 6 = Task 8.
  Al cerrar cada una: `fvm dart format`, `fvm flutter analyze`, `make test`, pegar la salida real y
  **parar** hasta el visto bueno.

## Review Focus

1. **El cierre corre una sola vez por toque:** el botón queda deshabilitado mientras corre (hasta
   30 s) y nada lo reintenta solo. Lo prueba la Task 4 ("mientras cierra, el boton no se puede
   tocar").
2. **El RIF no se pierde al navegar:** queda en `OnboardingData.assignedRif`, y volver a la
   pantalla del cierre con RIF asignado muestra el RIF en vez de cerrar otra vez. Task 3 y Task 4.
3. **`signup` con el correo confirmado:** `primaryEmail` es el correo validado por OTP, no uno que se
   pueda escribir en la pantalla de credenciales. Task 6.
4. **Ninguna ruta del camino nuevo siembra `personal-demo-access`.** Task 7.
5. **Un 403 del cierre (personalidad con correlativo) no cierra la sesión** y muestra el aviso de
   oficina. Task 3.

---

## Mapa de archivos

**Fase 4: "soy nuevo" hasta el RIF**
- Crear `lib/features/onboarding/domain/entities/registration.dart`: `CompletenessIssue` y
  `ClosingOutcome`.
- Crear `lib/features/onboarding/domain/registration_repository.dart`.
- Crear `lib/features/onboarding/data/dtos/registration_dtos.dart`.
- Crear `lib/features/onboarding/data/registration_repository_impl.dart`: real y fake.
- Modificar `lib/features/onboarding/data/inscription_api.dart`: 4 endpoints nuevos.
- Modificar `lib/features/onboarding/data/dtos/preregistration_dtos.dart` y
  `preregistration_mapper.dart`: `sessionToken` y sin `correo`.
- Modificar el repositorio de preinscripción (`sessionToken`):
  - `lib/features/onboarding/domain/preregistration_repository.dart`
  - `lib/features/onboarding/data/preregistration_repository_impl.dart`
- Modificar `lib/features/onboarding/presentation/inscription_providers.dart`:
  - agregar `registrationRepositoryProvider`;
  - quitar `manualApplicantEntryEnabledProvider`.
- Modificar el estado y el notifier:
  - `lib/features/onboarding/domain/entities/onboarding_data.dart`: `assignedRif`,
    `obligationDeclared`, `addressSentToFile`.
  - `lib/features/onboarding/presentation/onboarding_notifier.dart`: `openPreregistration` con
    sesión, `submitAddress` al expediente y `closeRegistration`.
- Crear `lib/features/onboarding/presentation/screens/registration_closing_screen.dart`: cierre y RIF.
- Reescribir `lib/features/onboarding/presentation/screens/id_number_screen.dart`: captcha.
- Modificar `lib/core/router/onboarding_routes.dart`: camino `newUser`.

**Fase 5: usuario del portal**
- Modificar `lib/features/auth/`: `auth_api.dart`, `dtos/auth_dtos.dart`,
  `auth_remote_data_source.dart`, `domain/auth_repository.dart`, `data/auth_repository_impl.dart`
  (`signup`).
- Crear `lib/features/onboarding/presentation/widgets/portal_password_rules.dart`.
- Reescribir `lib/features/onboarding/presentation/screens/create_credentials_screen.dart`.
- Modificar `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`:
  `initialUsername`.
- Modificar `lib/core/router/onboarding_routes.dart`: credenciales, login nuevo y fin sin token
  demo.

**Fase 6: documentación**
- `docs/features/onboarding.md`, `docs/features/auth.md`, `docs/backend-api.md`.

---

## Fase 4

### Task 1: API y repositorio del expediente

**Files:**
- Create:
  - `lib/features/onboarding/domain/entities/registration.dart`
  - `lib/features/onboarding/domain/registration_repository.dart`
  - `lib/features/onboarding/data/dtos/registration_dtos.dart`
  - `lib/features/onboarding/data/registration_repository_impl.dart`
- Modify:
  - `lib/features/onboarding/data/inscription_api.dart` (después de
    `openLegalEntityPreregistration`)
  - `lib/features/onboarding/presentation/inscription_providers.dart`
- Test: `test/features/onboarding/data/registration_repository_impl_test.dart`

**Interfaces:**
- Produces (dominio):
  - `class CompletenessIssue({required String code, required String message})`
  - `sealed class ClosingOutcome` con estas variantes:
    - `ClosedWithRif(String rif)`
    - `ClosingIncomplete(List<CompletenessIssue> issues)`
    - `ClosingNeedsOfficer()`
    - `ClosingTimedOut()`
    - `ClosingFailed(Failure failure)`
  - `const naturalPersonIncomeTaxCode = '25'`
  - `abstract interface class RegistrationRepository` con:
    - `addFiscalAddress({required int fileId, required FiscalAddress address, required String phone, required String email})` → `Future<Result<void>>`
    - `declareObligation({required int fileId, required String taxCode})` → `Future<Result<void>>`
    - `completeness(int fileId)` → `Future<Result<List<CompletenessIssue>>>`
    - `closeNatural({required int fileId, required String sessionToken})` → `Future<ClosingOutcome>`
- Produces (data): `ApiRegistrationRepository(InscriptionApi)` y
  `FakeRegistrationRepository({Duration latency})`.
- Produces (provider): `registrationRepositoryProvider`.

- [ ] **Step 1: Escribir la prueba (falla)**

`test/features/onboarding/data/registration_repository_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/dtos/registration_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/registration_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';

class _MockApi extends Mock implements InscriptionApi {}

DioException _http(int status, {Object? body, DioExceptionType? type}) {
  final options = RequestOptions(path: '/api/v1/inscripciones');
  return DioException(
    requestOptions: options,
    type: type ?? DioExceptionType.badResponse,
    response: type == null
        ? Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: body,
          )
        : null,
  );
}

const _address = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '02', label: 'ALTAGRACIA'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'Centro',
  roadType: CatalogOption(code: '01', label: 'AVENIDA'),
  roadName: 'Urdaneta',
  buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
  buildingName: 'Torre A',
  premisesType: CatalogOption(code: '01', label: 'APARTAMENTO'),
  premisesName: '4-B',
  reference: 'Frente a la plaza',
);

void main() {
  late _MockApi api;
  late ApiRegistrationRepository repository;

  setUpAll(() {
    registerFallbackValue(const FiscalAddressRequestDto(fields: {}));
    registerFallbackValue(const DeclareObligationRequestDto(taxCode: ''));
    registerFallbackValue(const CloseNaturalRequestDto(sessionToken: ''));
    registerFallbackValue(Options());
  });

  setUp(() {
    api = _MockApi();
    repository = ApiRegistrationRepository(api);
  });

  test('el domicilio viaja como fiscal 00 con los codigos del catalogo', () async {
    when(() => api.addAddress(any(), any())).thenAnswer((_) async {});

    await repository.addFiscalAddress(
      fileId: 7,
      address: _address,
      phone: '04141234567',
      email: 'a@b.com',
    );

    final body =
        verify(() => api.addAddress(7, captureAny())).captured.single
            as FiscalAddressRequestDto;
    expect(body.toJson(), {
      'fiscal': true,
      'tipoDireccion': '00',
      'estado': '01',
      'municipio': '01',
      'parroquia': '02',
      'ciudad': '001',
      'zonaPostal': '1010',
      'tipoSector': '01',
      'nombreSector': 'CENTRO',
      'tipoVialidad': '01',
      'nombreVialidad': 'URDANETA',
      'tipoEdificacion': '01',
      'nombreEdificacion': 'TORRE A',
      'tipoLocal': '01',
      'nombreLocal': '4-B',
      'referencia': 'FRENTE A LA PLAZA',
      'telefonoPrincipal': '04141234567',
      'correo': 'a@b.com',
    });
  });

  test('declara la obligacion con el codigo del impuesto', () async {
    when(() => api.declareObligation(any(), any())).thenAnswer((_) async {});

    await repository.declareObligation(fileId: 7, taxCode: '25');

    final body =
        verify(() => api.declareObligation(7, captureAny())).captured.single
            as DeclareObligationRequestDto;
    expect(body.toJson(), {'impuesto': '25', 'fechaInicio': null});
  });

  test('completitud vacia es una lista vacia', () async {
    when(() => api.completeness(7)).thenAnswer((_) async => <dynamic>[]);

    final result = await repository.completeness(7);

    expect((result as Success<List<CompletenessIssue>>).value, isEmpty);
  });

  test('completitud con reglas pendientes las devuelve', () async {
    when(() => api.completeness(7)).thenAnswer(
      (_) async => [
        {'codigo': 'RN-CIE-01', 'mensaje': 'Falta el domicilio fiscal'},
      ],
    );

    final result = await repository.completeness(7);

    final issues = (result as Success<List<CompletenessIssue>>).value;
    expect(issues.single.code, 'RN-CIE-01');
    expect(issues.single.message, 'Falta el domicilio fiscal');
  });

  group('closeNatural', () {
    test('200 devuelve el RIF', () async {
      when(
        () => api.closeNatural(any(), any(), any()),
      ).thenAnswer((_) async => {'id': 7, 'rif': 'V178555509'});

      final outcome = await repository.closeNatural(
        fileId: 7,
        sessionToken: 'tok',
      );

      expect(outcome, isA<ClosedWithRif>());
      expect((outcome as ClosedWithRif).rif, 'V178555509');
    });

    test('200 sin rif es un fallo de contrato', () async {
      when(
        () => api.closeNatural(any(), any(), any()),
      ).thenAnswer((_) async => {'id': 7});

      final outcome = await repository.closeNatural(
        fileId: 7,
        sessionToken: 'tok',
      );

      expect(outcome, isA<ClosingFailed>());
    });

    test('403 pide funcionario', () async {
      when(
        () => api.closeNatural(any(), any(), any()),
      ).thenThrow(_http(403));

      final outcome = await repository.closeNatural(
        fileId: 7,
        sessionToken: 'tok',
      );

      expect(outcome, isA<ClosingNeedsOfficer>());
    });

    test('un timeout no se confunde con un rechazo', () async {
      when(() => api.closeNatural(any(), any(), any())).thenThrow(
        _http(0, type: DioExceptionType.receiveTimeout),
      );

      final outcome = await repository.closeNatural(
        fileId: 7,
        sessionToken: 'tok',
      );

      expect(outcome, isA<ClosingTimedOut>());
    });

    test('un 400 llega con el mensaje del servicio', () async {
      when(() => api.closeNatural(any(), any(), any())).thenThrow(
        _http(400, body: {'message': 'Falta confirmar el celular.'}),
      );

      final outcome = await repository.closeNatural(
        fileId: 7,
        sessionToken: 'tok',
      );

      expect(
        (outcome as ClosingFailed).failure.message,
        'Falta confirmar el celular.',
      );
    });

    test('el cierre espera hasta 35 s', () async {
      when(
        () => api.closeNatural(any(), any(), any()),
      ).thenAnswer((_) async => {'rif': 'V1'});

      await repository.closeNatural(fileId: 7, sessionToken: 'tok');

      final options =
          verify(
                () => api.closeNatural(7, any(), captureAny()),
              ).captured.single
              as Options;
      expect(options.receiveTimeout, const Duration(seconds: 35));
    });
  });

  test('un fallo al declarar es un Error', () async {
    when(
      () => api.declareObligation(any(), any()),
    ).thenThrow(_http(500));

    final result = await repository.declareObligation(fileId: 7, taxCode: '25');

    expect(result.failureOrNull, isA<ServerFailure>());
  });
}
```

Run: `fvm flutter test --timeout 60s test/features/onboarding/data/registration_repository_impl_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Dominio**

`lib/features/onboarding/domain/entities/registration.dart`:

```dart
import 'package:seniat/core/error/failure.dart';

/// Codigo del ISLR de personas naturales en `catalogos/impuestos`.
///
/// La obligacion de quien se inscribe solo, sin negocio: la spec decidio
/// declararla sola en vez de preguntarla (spec §2).
const naturalPersonIncomeTaxCode = '25';

/// Una regla `RN-CIE-*` que hoy impediria cerrar el expediente.
class CompletenessIssue {
  /// Crea la regla.
  const CompletenessIssue({required this.code, required this.message});

  /// Codigo de la regla (`RN-CIE-01`).
  final String code;

  /// Texto para mostrar.
  final String message;
}

/// Desenlace de cerrar el expediente de "soy nuevo".
sealed class ClosingOutcome {
  const ClosingOutcome();
}

/// Cerrado: el RIF quedo asignado.
final class ClosedWithRif extends ClosingOutcome {
  /// Crea el desenlace.
  const ClosedWithRif(this.rif);

  /// RIF asignado. **No se puede volver a consultar**: hay que guardarlo.
  final String rif;
}

/// Faltan secciones: no se intento cerrar.
final class ClosingIncomplete extends ClosingOutcome {
  /// Crea el desenlace.
  const ClosingIncomplete(this.issues);

  /// Lo que falta.
  final List<CompletenessIssue> issues;
}

/// La personalidad pide correlativo: solo un funcionario puede cerrar (403).
final class ClosingNeedsOfficer extends ClosingOutcome {
  /// Crea el desenlace.
  const ClosingNeedsOfficer();
}

/// El cierre no contesto a tiempo: pudo haberse completado igual.
final class ClosingTimedOut extends ClosingOutcome {
  /// Crea el desenlace.
  const ClosingTimedOut();
}

/// Cualquier otro rechazo o fallo.
final class ClosingFailed extends ClosingOutcome {
  /// Crea el desenlace.
  const ClosingFailed(this.failure);

  /// El fallo a mostrar.
  final Failure failure;
}
```

`lib/features/onboarding/domain/registration_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';

/// Secciones y cierre del expediente temporal de "soy nuevo".
///
/// Todas las rutas son anonimas; lo que autoriza el cierre es el
/// `sessionToken` de la inscripcion. **Nunca lanza.**
abstract interface class RegistrationRepository {
  /// Agrega el domicilio fiscal (`fiscal: true`, `tipoDireccion: 00`).
  Future<Result<void>> addFiscalAddress({
    required int fileId,
    required FiscalAddress address,
    required String phone,
    required String email,
  });

  /// Declara la obligacion [taxCode] con fecha de inicio calculada por el
  /// servidor.
  Future<Result<void>> declareObligation({
    required int fileId,
    required String taxCode,
  });

  /// Lo que hoy impediria cerrar. Lista vacia = cerraria.
  Future<Result<List<CompletenessIssue>>> completeness(int fileId);

  /// Cierra y asigna el RIF. Sincrono: puede tardar hasta 30 s.
  Future<ClosingOutcome> closeNatural({
    required int fileId,
    required String sessionToken,
  });
}
```

- [ ] **Step 3: DTOs y API**

`lib/features/onboarding/data/dtos/registration_dtos.dart`, escritos a mano porque llevan mapas
(CLAUDE.md §7):

```dart
import 'package:flutter/foundation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

/// Cuerpo de `POST /api/v1/inscripciones/{id}/direcciones`.
///
/// Los codigos geograficos son los de los catalogos del padron, que ya
/// respetan los anchos de `T_DIRECCION_CONTRIBUYENTE` (estado, municipio y
/// parroquia de dos, ciudad de tres). Los nombres van en mayusculas, como los
/// guarda el padron.
@immutable
class FiscalAddressRequestDto {
  /// Crea el cuerpo a partir de los campos ya armados.
  const FiscalAddressRequestDto({required this.fields});

  /// Arma el cuerpo desde el domicilio del formulario.
  factory FiscalAddressRequestDto.from({
    required FiscalAddress address,
    required String phone,
    required String email,
  }) {
    String up(String value) => value.trim().toUpperCase();
    return FiscalAddressRequestDto(
      fields: {
        'fiscal': true,
        'tipoDireccion': '00',
        'estado': address.state?.code,
        'municipio': address.municipality?.code,
        'parroquia': address.parish?.code,
        'ciudad': address.city?.code,
        'zonaPostal': address.postalZone?.code,
        'tipoSector': address.sectorType?.code,
        'nombreSector': up(address.sectorName),
        'tipoVialidad': address.roadType?.code,
        'nombreVialidad': up(address.roadName),
        'tipoEdificacion': address.buildingType?.code,
        'nombreEdificacion': up(address.buildingName),
        'tipoLocal': address.premisesType?.code,
        'nombreLocal': up(address.premisesName),
        'referencia': up(address.reference),
        'telefonoPrincipal': phone.trim(),
        'correo': email.trim(),
      },
    );
  }

  /// Campos del cuerpo.
  final Map<String, Object?> fields;

  /// Serializa.
  Map<String, dynamic> toJson() => Map<String, dynamic>.of(fields);
}

/// Cuerpo de `POST /api/v1/inscripciones/{id}/obligaciones`.
@immutable
class DeclareObligationRequestDto {
  /// Crea el cuerpo.
  const DeclareObligationRequestDto({required this.taxCode});

  /// Codigo del impuesto en `catalogos/impuestos`.
  final String taxCode;

  /// Serializa. `fechaInicio` en `null`: la calcula el servidor.
  Map<String, dynamic> toJson() => {'impuesto': taxCode, 'fechaInicio': null};
}

/// Cuerpo de `POST /api/v1/inscripciones/{id}/cierre-natural`.
@immutable
class CloseNaturalRequestDto {
  /// Crea el cuerpo.
  const CloseNaturalRequestDto({required this.sessionToken});

  /// Token de la inscripcion: es lo que autoriza el cierre.
  final String sessionToken;

  /// Serializa.
  Map<String, dynamic> toJson() => {'sessionToken': sessionToken};
}
```

En `inscription_api.dart`, después de `openLegalEntityPreregistration` (con los imports de
`registration_dtos.dart`):

```dart
  /// `POST /api/v1/inscripciones/{id}/direcciones`: el domicilio fiscal.
  @POST('/api/v1/inscripciones/{id}/direcciones')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> addAddress(
    @Path('id') int fileId,
    @Body() FiscalAddressRequestDto body,
  );

  /// `POST /api/v1/inscripciones/{id}/obligaciones`.
  @POST('/api/v1/inscripciones/{id}/obligaciones')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> declareObligation(
    @Path('id') int fileId,
    @Body() DeclareObligationRequestDto body,
  );

  /// `GET /api/v1/inscripciones/{id}/completitud`: lista de reglas que
  /// faltan. Se recibe crudo (CLAUDE.md §7: retrofit no genera bien colecciones
  /// de mapas).
  @GET('/api/v1/inscripciones/{id}/completitud')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<dynamic> completeness(@Path('id') int fileId);

  /// `POST /api/v1/inscripciones/{id}/cierre-natural`: asigna el RIF.
  ///
  /// Sincrono y de hasta 30 s: [options] trae el `receiveTimeout` propio.
  /// Nunca se reintenta.
  @POST('/api/v1/inscripciones/{id}/cierre-natural')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> closeNatural(
    @Path('id') int fileId,
    @Body() CloseNaturalRequestDto body,
    @DioOptions() Options options,
  );
```

Si `retrofit_generator` no acepta `@DioOptions()` junto con `@Extra`, se quita el `@Extra` del
método y se pasa en las `Options` (`Options(receiveTimeout: …, extra: {RetryInterceptor.noRetryFlag:
true})`); se anota como ruling.

- [ ] **Step 4: Repositorio real y fake**

`lib/features/onboarding/data/registration_repository_impl.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/data/dtos/registration_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';
import 'package:seniat/features/onboarding/domain/registration_repository.dart';

/// Secciones y cierre del expediente contra `tax-payer`.
class ApiRegistrationRepository implements RegistrationRepository {
  /// Crea el repositorio.
  const ApiRegistrationRepository(this._api);

  final InscriptionApi _api;

  /// Tiempo de espera del cierre: el borde corta a los 30 s.
  static const closingTimeout = Duration(seconds: 35);

  /// Aviso cuando la personalidad necesita un funcionario.
  static const needsOfficerMessage =
      'Este caso requiere atención en una oficina del SENIAT.';

  @override
  Future<Result<void>> addFiscalAddress({
    required int fileId,
    required FiscalAddress address,
    required String phone,
    required String email,
  }) => _guard(
    () => _api.addAddress(
      fileId,
      FiscalAddressRequestDto.from(
        address: address,
        phone: phone,
        email: email,
      ),
    ),
  );

  @override
  Future<Result<void>> declareObligation({
    required int fileId,
    required String taxCode,
  }) => _guard(
    () => _api.declareObligation(
      fileId,
      DeclareObligationRequestDto(taxCode: taxCode),
    ),
  );

  @override
  Future<Result<List<CompletenessIssue>>> completeness(int fileId) =>
      _guard(() async {
        final raw = await _api.completeness(fileId);
        final list = raw is List ? raw : const <dynamic>[];
        return [
          for (final item in list.whereType<Map<dynamic, dynamic>>())
            CompletenessIssue(
              code: '${item['codigo'] ?? ''}',
              message: '${item['mensaje'] ?? ''}',
            ),
        ];
      });

  @override
  Future<ClosingOutcome> closeNatural({
    required int fileId,
    required String sessionToken,
  }) async {
    try {
      final raw = await _api.closeNatural(
        fileId,
        CloseNaturalRequestDto(sessionToken: sessionToken),
        Options(receiveTimeout: closingTimeout),
      );
      final rif = raw is Map ? raw['rif'] : null;
      if (rif is! String || rif.isEmpty) {
        return const ClosingFailed(
          UnknownFailure(
            message: 'El servidor no devolvió el RIF asignado.',
          ),
        );
      }
      return ClosedWithRif(rif);
    } on DioException catch (exception) {
      if (exception.type == DioExceptionType.receiveTimeout) {
        return const ClosingTimedOut();
      }
      final failure = failureFrom(exception);
      // Un 403 aca es la personalidad con correlativo, no una sesion caida:
      // la ruta es anonima.
      if (failure is UnauthorizedFailure) return const ClosingNeedsOfficer();
      return ClosingFailed(failure);
    } on Object catch (error, stackTrace) {
      return ClosingFailed(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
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

/// Expediente de demo para `USE_FAKE_AUTH`: no toca el padron.
class FakeRegistrationRepository implements RegistrationRepository {
  /// Crea el fake con [latency] simulada.
  const FakeRegistrationRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// RIF de demo que devuelve el cierre.
  static const demoRif = 'V000000019';

  /// Demora simulada.
  final Duration latency;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Result<void>> addFiscalAddress({
    required int fileId,
    required FiscalAddress address,
    required String phone,
    required String email,
  }) async {
    await _wait();
    return const Success(null);
  }

  @override
  Future<Result<void>> declareObligation({
    required int fileId,
    required String taxCode,
  }) async {
    await _wait();
    return const Success(null);
  }

  @override
  Future<Result<List<CompletenessIssue>>> completeness(int fileId) async {
    await _wait();
    return const Success([]);
  }

  @override
  Future<ClosingOutcome> closeNatural({
    required int fileId,
    required String sessionToken,
  }) async {
    await _wait();
    return const ClosedWithRif(demoRif);
  }
}
```

El import de `retry_interceptor.dart` sobra si no se usa en las `Options`; `analyze` lo marca, y
en ese caso se quita.

En `inscription_providers.dart`:

```dart
/// Secciones y cierre del expediente de "soy nuevo", real o de demo.
@Riverpod(keepAlive: true)
RegistrationRepository registrationRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const FakeRegistrationRepository()
    : ApiRegistrationRepository(ref.watch(inscriptionApiProvider));
```

- [ ] **Step 5: Generar y correr**

Run: `make gen && fvm flutter test --timeout 60s test/features/onboarding/data/registration_repository_impl_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/features/onboarding test/features/onboarding/data/registration_repository_impl_test.dart
git commit -m "feat(onboarding): add the registry file sections and the natural person closing"
```

### Task 2: Abrir el expediente con `sessionToken`

**Files:**
- Modify:
  - `lib/features/onboarding/data/dtos/preregistration_dtos.dart:137-198`
  - `lib/features/onboarding/data/preregistration_mapper.dart:43-58`
  - `lib/features/onboarding/domain/preregistration_repository.dart`
  - `lib/features/onboarding/data/preregistration_repository_impl.dart`
  - `lib/features/onboarding/presentation/onboarding_notifier.dart` (`openPreregistration`)
- Test:
  - `test/features/onboarding/data/preregistration_repository_impl_test.dart`
  - `test/features/onboarding/presentation/onboarding_notifier_test.dart`

**Interfaces:**
- Produces:
  - `PreregistrationRepository.openNaturalPersonFile(NewTaxpayerApplicant applicant, {required String sessionToken})`
  - `toOpenRequest({required String sessionToken})`
  - `OpenPreregistrationRequestDto` sin `correo` y con `sessionToken`.
- Consumes: `OnboardingData.onboardingSession` (Plan 1).

- [ ] **Step 1: Pruebas (fallan)**

En `preregistration_repository_impl_test.dart`, agregar:

```dart
  test('la apertura manda el sessionToken y no manda correo', () async {
    when(() => api.searchByApplicant(any())).thenAnswer(
      (_) async => const PreregistrationSearchDto(
        yaInscrito: false,
        yaPreinscrito: false,
        puedeInscribir: true,
      ),
    );
    when(
      () => api.openPreregistration(any()),
    ).thenAnswer((_) async => const CreatedResourceDto(id: 9));

    await repository.openNaturalPersonFile(applicant, sessionToken: 'tok-1');

    final body =
        verify(() => api.openPreregistration(captureAny())).captured.single
            as OpenPreregistrationRequestDto;
    expect(body.toJson()['sessionToken'], 'tok-1');
    expect(body.toJson().containsKey('correo'), isFalse);
  });
```

Ajustar el resto de las llamadas existentes de ese archivo y del fake a
`openNaturalPersonFile(applicant, sessionToken: 'tok-1')`. Si en ese archivo el solicitante tiene
otro nombre o `PreregistrationSearchDto` tiene otra firma, usar los que ya existen ahí.

En `onboarding_notifier_test.dart`, agregar:

```dart
  test('sin sesion de inscripcion no abre el expediente', () async {
    final result = await notifier().openPreregistration(_applicant());

    expect(result.failureOrNull?.message, Onboarding.missingSessionMessage);
  });
```

Si el archivo no tiene `_applicant()`, crear el `NewTaxpayerApplicant` igual que lo hacen sus pruebas
existentes de `openPreregistration`.

Run: `fvm flutter test --timeout 60s test/features/onboarding`
Expected: FAIL de compilación (`sessionToken` no existe).

- [ ] **Step 2: Implementar**

- En `OpenPreregistrationRequestDto`, reemplazar el campo `correo`, su dartdoc y su entrada en
  `toJson` por:

```dart
  /// Token de la inscripcion. Con el presente, el servidor toma el correo de
  /// la inscripcion y no del cuerpo: por eso el cuerpo ya no lo lleva.
  final String sessionToken;
```

  y `'sessionToken': sessionToken,` en `toJson`. En el constructor, `required this.correo` pasa a
  ser `required this.sessionToken`.
- En `preregistration_mapper.dart`: `OpenPreregistrationRequestDto toOpenRequest({required String
  sessionToken})`, con `sessionToken: sessionToken` en lugar de `correo: email.trim()`.
- En la interfaz y en los dos repositorios: `openNaturalPersonFile(NewTaxpayerApplicant applicant,
  {required String sessionToken})`. El real pasa `applicant.toOpenRequest(sessionToken:
  sessionToken)`.
- En `Onboarding.openPreregistration`, antes de `existing`:

```dart
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
```

  Y la llamada pasa a `.openNaturalPersonFile(applicant, sessionToken: session.token)`.

- [ ] **Step 3: Correr**

Run: `fvm flutter test --timeout 60s test/features/onboarding test/core/router`
Expected: PASS. Las pruebas de router que abren el expediente sin sesión (`onboarding_order_test`:
"con los datos de SAIME abre el expediente y sigue", "el correo cambiado vuelve a abrir el
expediente", entre otras) **necesitan sesión**. Antes de abrir, se abre la sesión con el helper
`_openSession(tester, container)`, que ya existe en ese archivo. Si un test verifica otra cosa y no
necesita expediente, se deja como está.

- [ ] **Step 4: Commit**

```bash
git add lib/features/onboarding test
git commit -m "feat(onboarding): open the new person's file with the onboarding session"
```

### Task 3: Domicilio en el expediente y cierre en el notifier

**Files:**
- Modify:
  - `lib/features/onboarding/domain/entities/onboarding_data.dart`
  - `lib/features/onboarding/presentation/onboarding_notifier.dart`
- Test: `test/features/onboarding/presentation/registration_notifier_test.dart`

**Interfaces:**
- Consumes: `RegistrationRepository`, `ClosingOutcome` y `naturalPersonIncomeTaxCode` (Task 1).
- Produces en `OnboardingData`: `String? assignedRif` y `@Default(false) bool obligationDeclared`.
- Produces en `Onboarding`:
  - `Future<ClosingOutcome> closeRegistration()`
  - `bool get _writesToFile` (privado)
  - `submitAddress()` escribe en el expediente cuando corresponde.

- [ ] **Step 1: Prueba (falla)**

`test/features/onboarding/presentation/registration_notifier_test.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';
import 'package:seniat/features/onboarding/domain/registration_repository.dart';
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';

class _MockRegistration extends Mock implements RegistrationRepository {}

const _session = OnboardingSession(
  token: 'tok-1',
  expiresAt: null,
  email: SessionContact(confirmed: true),
  phone: SessionContact(confirmed: true),
  nextStep: OnboardingNextStep.readyToRegister,
);

void main() {
  late _MockRegistration registration;
  late ProviderContainer container;

  setUpAll(() => registerFallbackValue(const FiscalAddress()));

  setUp(() {
    registration = _MockRegistration();
    container = ProviderContainer(
      overrides: [
        registrationRepositoryProvider.overrideWithValue(registration),
      ],
    );
    addTearDown(container.dispose);
  });

  Onboarding notifier() => container.read(onboardingProvider.notifier);

  /// Deja el flujo como lo dejaria "soy nuevo" con el expediente abierto.
  void seedNewUserWithFile() {
    notifier()
      ..selectSituation(AccountSituation.newUser)
      ..debugSeed(
        (data) => data.copyWith(
          onboardingSession: _session,
          preregistrationId: 7,
          email: const VerifiedContact(value: 'a@b.com', isVerified: true),
          phone: const VerifiedContact(value: '04141234567', isVerified: true),
        ),
      );
  }

  test('en "soy nuevo" el domicilio va al expediente', () async {
    seedNewUserWithFile();
    when(
      () => registration.addFiscalAddress(
        fileId: any(named: 'fileId'),
        address: any(named: 'address'),
        phone: any(named: 'phone'),
        email: any(named: 'email'),
      ),
    ).thenAnswer((_) async => const Success(null));

    final result = await notifier().submitAddress();

    expect(result.isSuccess, isTrue);
    expect(container.read(onboardingProvider).addressConfirmed, isTrue);
    verify(
      () => registration.addFiscalAddress(
        fileId: 7,
        address: any(named: 'address'),
        phone: '04141234567',
        email: 'a@b.com',
      ),
    ).called(1);
  });

  group('closeRegistration', () {
    setUp(seedNewUserWithFile);

    void stubHappyPath() {
      when(
        () => registration.declareObligation(
          fileId: 7,
          taxCode: naturalPersonIncomeTaxCode,
        ),
      ).thenAnswer((_) async => const Success(null));
      when(
        () => registration.completeness(7),
      ).thenAnswer((_) async => const Success([]));
      when(
        () => registration.closeNatural(fileId: 7, sessionToken: 'tok-1'),
      ).thenAnswer((_) async => const ClosedWithRif('V000000019'));
    }

    test('declara ISLR, mira la completitud, cierra y guarda el RIF', () async {
      stubHappyPath();

      final outcome = await notifier().closeRegistration();

      expect(outcome, isA<ClosedWithRif>());
      expect(container.read(onboardingProvider).assignedRif, 'V000000019');
      verifyInOrder([
        () => registration.declareObligation(
          fileId: 7,
          taxCode: naturalPersonIncomeTaxCode,
        ),
        () => registration.completeness(7),
        () => registration.closeNatural(fileId: 7, sessionToken: 'tok-1'),
      ]);
    });

    test('con el RIF ya asignado no vuelve a cerrar', () async {
      stubHappyPath();
      await notifier().closeRegistration();

      final again = await notifier().closeRegistration();

      expect((again as ClosedWithRif).rif, 'V000000019');
      verify(
        () => registration.closeNatural(
          fileId: any(named: 'fileId'),
          sessionToken: any(named: 'sessionToken'),
        ),
      ).called(1);
    });

    test('la obligacion se declara una sola vez aunque se reintente', () async {
      stubHappyPath();
      when(
        () => registration.closeNatural(fileId: 7, sessionToken: 'tok-1'),
      ).thenAnswer((_) async => const ClosingTimedOut());

      await notifier().closeRegistration();
      await notifier().closeRegistration();

      verify(
        () => registration.declareObligation(
          fileId: 7,
          taxCode: naturalPersonIncomeTaxCode,
        ),
      ).called(1);
    });

    test('con reglas pendientes no intenta cerrar', () async {
      stubHappyPath();
      when(() => registration.completeness(7)).thenAnswer(
        (_) async => const Success([
          CompletenessIssue(code: 'RN-CIE-01', message: 'Falta el domicilio'),
        ]),
      );

      final outcome = await notifier().closeRegistration();

      expect(outcome, isA<ClosingIncomplete>());
      verifyNever(
        () => registration.closeNatural(
          fileId: any(named: 'fileId'),
          sessionToken: any(named: 'sessionToken'),
        ),
      );
    });

    test('un fallo al declarar se devuelve como ClosingFailed', () async {
      stubHappyPath();
      when(
        () => registration.declareObligation(
          fileId: 7,
          taxCode: naturalPersonIncomeTaxCode,
        ),
      ).thenAnswer((_) async => const Error(ServerFailure(statusCode: 500)));

      final outcome = await notifier().closeRegistration();

      expect(outcome, isA<ClosingFailed>());
    });
  });
}
```

`debugSeed` es un método nuevo y solo para pruebas (ver Step 2). Las pruebas existentes del notifier
arman el estado con la API pública; aquí hace falta un expediente y una sesión sin recorrer el flujo.

Run: `fvm flutter test --timeout 60s test/features/onboarding/presentation/registration_notifier_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Implementar**

En `OnboardingData`, después de `phoneChallenge`:

```dart
    /// RIF que asigno el cierre. **No se puede volver a consultar**: es lo
    /// unico que queda del expediente despues de cerrarlo.
    String? assignedRif,

    /// `true` cuando el ISLR ya quedo declarado en el expediente. Evita
    /// declararlo de nuevo si el cierre se reintenta.
    @Default(false) bool obligationDeclared,
```

En `Onboarding`:

```dart
  /// Reemplaza el estado con lo que devuelva [update]. **Solo para pruebas**:
  /// arma un punto del flujo sin recorrerlo.
  @visibleForTesting
  void debugSeed(OnboardingData Function(OnboardingData) update) =>
      state = update(state);

  /// `true` si el domicilio va al expediente de "soy nuevo" y no a la ficha.
  bool get _writesToFile =>
      state.situation == AccountSituation.newUser &&
      state.preregistrationId != null;

  RegistrationRepository get _registration =>
      ref.read(registrationRepositoryProvider);

  /// Mensaje cuando se intenta cerrar sin expediente abierto.
  static const missingFileMessage =
      'No encontramos tu expediente. Vuelve a abrirlo.';

  /// Declara el ISLR, comprueba la completitud y cierra el expediente.
  ///
  /// Con el RIF ya asignado no hace nada mas: un segundo cierre responderia
  /// «ya cerrado» y el RIF de esta ejecucion es lo unico que hay.
  Future<ClosingOutcome> closeRegistration() async {
    final rif = state.assignedRif;
    if (rif != null) return ClosedWithRif(rif);

    final fileId = state.preregistrationId;
    final session = state.onboardingSession;
    if (fileId == null) {
      return const ClosingFailed(ValidationFailure(message: missingFileMessage));
    }
    if (session == null) {
      return const ClosingFailed(
        ValidationFailure(message: missingSessionMessage),
      );
    }

    if (!state.obligationDeclared) {
      final declared = await _registration.declareObligation(
        fileId: fileId,
        taxCode: naturalPersonIncomeTaxCode,
      );
      if (declared.failureOrNull case final failure?) {
        return ClosingFailed(failure);
      }
      state = state.copyWith(obligationDeclared: true);
    }

    switch (await _registration.completeness(fileId)) {
      case Error(:final failure):
        return ClosingFailed(failure);
      case Success(value: final issues) when issues.isNotEmpty:
        return ClosingIncomplete(issues);
      case Success():
        break;
    }

    final outcome = await _registration.closeNatural(
      fileId: fileId,
      sessionToken: session.token,
    );
    if (outcome case ClosedWithRif(:final rif)) {
      state = state.copyWith(assignedRif: rif);
    }
    return outcome;
  }
```

`submitAddress()` queda así:

```dart
  Future<Result<void>> submitAddress() async {
    final address = state.address;
    final fileId = state.preregistrationId;
    final result = _writesToFile && fileId != null
        ? await _registration.addFiscalAddress(
            fileId: fileId,
            address: address,
            phone: state.phone.value,
            email: state.email.value,
          )
        : await _updates.updateFiscalAddress(address);
    if (result.isSuccess && state.address == address) {
      state = state.copyWith(addressConfirmed: true);
    }
    return result;
  }
```

Imports: `package:flutter/foundation.dart` (para `visibleForTesting`), `registration.dart`,
`registration_repository.dart` y `account_choice.dart` si falta. Actualizar el dartdoc de
`submitAddress` para que diga a dónde escribe en cada camino.

- [ ] **Step 3: Generar y correr**

Run: `make gen && fvm flutter test --timeout 60s test/features/onboarding/presentation`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/onboarding test/features/onboarding/presentation/registration_notifier_test.dart
git commit -m "feat(onboarding): send the new person's address to the file and close it for a RIF"
```

### Task 4: Pantalla de cierre y RIF

**Files:**
- Create: `lib/features/onboarding/presentation/screens/registration_closing_screen.dart`
- Test: `test/features/onboarding/presentation/registration_closing_screen_test.dart`, más la
  entrada en `onboarding_accessibility_test.dart`

**Interfaces:**
- Consumes: `ClosingOutcome` y sus variantes (Task 1).
- Produces: `RegistrationClosingScreen({required Future<ClosingOutcome> Function() onClose, required VoidCallback onContinue, VoidCallback? onExit, String? initialRif})`.
  - Claves: `closing_rif`, `closing_copy`, `closing_continue`, `closing_retry`, `closing_error`.
  - Arranca el cierre al montarse, salvo que reciba `initialRif`.

- [ ] **Step 1: Prueba (falla)**

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';
import 'package:seniat/features/onboarding/presentation/screens/registration_closing_screen.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Future<ClosingOutcome> Function() onClose,
  VoidCallback? onContinue,
  String? initialRif,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: RegistrationClosingScreen(
        onClose: onClose,
        onContinue: onContinue ?? () {},
        initialRif: initialRif,
      ),
    ),
  );
}

void main() {
  testWidgets('cierra al abrir y muestra el RIF', (tester) async {
    await _pump(tester, onClose: () async => const ClosedWithRif('V000000019'));
    await tester.pump();

    expect(find.text('V-00000001-9'), findsOneWidget);
    expect(find.byKey(const Key('closing_continue')), findsOneWidget);
  });

  testWidgets('con el RIF ya asignado no vuelve a cerrar', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      initialRif: 'V000000019',
      onClose: () async {
        calls++;
        return const ClosedWithRif('V000000019');
      },
    );
    await tester.pump();

    expect(calls, 0);
    expect(find.text('V-00000001-9'), findsOneWidget);
  });

  testWidgets('mientras cierra, el boton no se puede tocar', (tester) async {
    final pending = Completer<ClosingOutcome>();
    var calls = 0;
    await _pump(
      tester,
      onClose: () {
        calls++;
        return pending.future;
      },
    );
    await tester.pump();

    expect(find.textContaining('30 segundos'), findsOneWidget);
    expect(find.byKey(const Key('closing_retry')), findsNothing);
    expect(calls, 1);
    pending.complete(const ClosedWithRif('V000000019'));
    await tester.pump();
  });

  testWidgets('copia el RIF al portapapeles', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await _pump(tester, onClose: () async => const ClosedWithRif('V000000019'));
    await tester.pump();

    await tester.tap(find.byKey(const Key('closing_copy')));
    await tester.pump();

    expect(copied, ['V000000019']);
  });

  testWidgets('un timeout ofrece reintentar y explica', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      onClose: () async {
        calls++;
        return calls == 1
            ? const ClosingTimedOut()
            : const ClosedWithRif('V000000019');
      },
    );
    await tester.pump();

    expect(find.textContaining('pudo haberse completado'), findsOneWidget);
    await tester.tap(find.byKey(const Key('closing_retry')));
    await tester.pump();

    expect(calls, 2);
    expect(find.text('V-00000001-9'), findsOneWidget);
  });

  testWidgets('el 403 muestra el aviso de oficina, sin reintento', (
    tester,
  ) async {
    await _pump(tester, onClose: () async => const ClosingNeedsOfficer());
    await tester.pump();

    expect(find.textContaining('oficina del SENIAT'), findsOneWidget);
    expect(find.byKey(const Key('closing_retry')), findsNothing);
  });

  testWidgets('las reglas pendientes se listan', (tester) async {
    await _pump(
      tester,
      onClose: () async => const ClosingIncomplete([
        CompletenessIssue(code: 'RN-CIE-01', message: 'Falta el domicilio'),
      ]),
    );
    await tester.pump();

    expect(find.text('Falta el domicilio'), findsOneWidget);
  });

  testWidgets('un rechazo muestra el mensaje y permite reintentar', (
    tester,
  ) async {
    await _pump(
      tester,
      onClose: () async =>
          const ClosingFailed(ValidationFailure(message: 'Ya cerrado')),
    );
    await tester.pump();

    expect(find.byKey(const Key('closing_error')), findsOneWidget);
    expect(find.text('Ya cerrado'), findsOneWidget);
    expect(find.byKey(const Key('closing_retry')), findsOneWidget);
  });
}
```

Run: `fvm flutter test --timeout 60s test/features/onboarding/presentation/registration_closing_screen_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Implementar**

Antes de escribirla, ver si ya existe un formateador de RIF (`grep -rn "formatRif\|String.*Rif(" lib/core`)
y usar ese. Si no existe, va este helper privado en el archivo.

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/domain/entities/registration.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Cierre del expediente de "soy nuevo" y el RIF asignado.
///
/// Cierra **una vez** al montarse, salvo que ya haya RIF. El cierre es
/// sincrono y tarda hasta 30 s, asi que mientras corre no hay boton que lo
/// repita. El RIF no se puede volver a consultar: se muestra en grande y se
/// ofrece copiarlo.
class RegistrationClosingScreen extends StatefulWidget {
  /// Crea la pantalla.
  const RegistrationClosingScreen({
    required this.onClose,
    required this.onContinue,
    super.key,
    this.onExit,
    this.initialRif,
  });

  /// Declara, comprueba y cierra. Lo arma el router con el notifier.
  final Future<ClosingOutcome> Function() onClose;

  /// Sigue a crear el usuario del portal.
  final VoidCallback onContinue;

  /// Sale del flujo, cuando el caso necesita un funcionario.
  final VoidCallback? onExit;

  /// RIF ya asignado en esta ejecucion: se muestra sin volver a cerrar.
  final String? initialRif;

  @override
  State<RegistrationClosingScreen> createState() =>
      _RegistrationClosingScreenState();
}

class _RegistrationClosingScreenState extends State<RegistrationClosingScreen> {
  ClosingOutcome? _outcome;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    final rif = widget.initialRif;
    if (rif != null) {
      _outcome = ClosedWithRif(rif);
    } else {
      _close();
    }
  }

  Future<void> _close() async {
    if (_isClosing) return;
    setState(() => _isClosing = true);
    final outcome = await widget.onClose();
    if (!mounted) return;
    setState(() {
      _isClosing = false;
      _outcome = outcome;
    });
  }

  /// `V000000019` → `V-00000001-9`.
  static String _formatRif(String rif) => rif.length == 10
      ? '${rif[0]}-${rif.substring(1, 9)}-${rif[9]}'
      : rif;

  @override
  Widget build(BuildContext context) {
    final outcome = _outcome;
    final theme = Theme.of(context);

    return OnboardingScaffold(
      header: const OnboardingHeader(
        step: null,
        title: 'Tu RIF',
      ),
      bottomBar: outcome is ClosedWithRif
          ? BottomActionBar(
              children: [
                AppButton.primary(
                  key: const Key('closing_continue'),
                  label: 'Crear mi usuario SENIAT',
                  onPressed: widget.onContinue,
                ),
              ],
            )
          : null,
      children: [
        if (_isClosing || outcome == null) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.info(
            message:
                'Estamos asignando tu RIF. Puede tardar hasta 30 segundos; '
                'no cierres la aplicación.',
          ),
        ] else
          ...switch (outcome) {
            ClosedWithRif(:final rif) => [
              Text('Tu RIF es', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(
                _formatRif(rif),
                key: const Key('closing_rif'),
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton.secondary(
                key: const Key('closing_copy'),
                label: 'Copiar RIF',
                icon: Icons.copy_rounded,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: rif));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('RIF copiado')),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              const InfoBanner.warning(
                message:
                    'Guárdalo ahora: no podrás volver a consultarlo desde '
                    'esta pantalla.',
              ),
            ],
            ClosingIncomplete(:final issues) => [
              const InfoBanner.error(
                message: 'Tu expediente todavía no se puede cerrar:',
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final issue in issues) Text(issue.message),
              const SizedBox(height: AppSpacing.md),
              _retry(),
            ],
            ClosingNeedsOfficer() => [
              const InfoBanner.error(
                message:
                    'Este caso requiere atención en una oficina del SENIAT.',
              ),
              if (widget.onExit != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppButton.secondary(
                  label: 'Salir',
                  onPressed: widget.onExit,
                ),
              ],
            ],
            ClosingTimedOut() => [
              const InfoBanner.warning(
                message:
                    'El servidor no respondió a tiempo. Tu inscripción pudo '
                    'haberse completado: revisa tu correo antes de '
                    'reintentar.',
              ),
              const SizedBox(height: AppSpacing.md),
              _retry(),
            ],
            ClosingFailed(:final failure) => [
              InfoBanner.error(
                key: const Key('closing_error'),
                message: failure.message,
              ),
              const SizedBox(height: AppSpacing.md),
              _retry(),
            ],
          },
      ],
    );
  }

  Widget _retry() => AppButton.primary(
    key: const Key('closing_retry'),
    label: 'Reintentar',
    onPressed: _close,
  );
}
```

Si `OnboardingHeader` exige `step`, se usa `OnboardingStep.address.indicatorWith('Tu RIF')`. Si
`InfoBanner.warning` no acepta `message` posicional, se usa la misma forma con nombre que en el resto
del archivo.

`pumpAndSettle` no termina con un `CircularProgressIndicator` (CLAUDE.md §7): las pruebas usan
`pump`.

- [ ] **Step 3: Accesibilidad**

Agregar a `_screens()` de `onboarding_accessibility_test.dart` la entrada
`'RegistrationClosingScreen (RIF)': RegistrationClosingScreen(onClose: () async => const ClosedWithRif('V000000019'), onContinue: () {}, initialRif: 'V000000019')`.
Se usa `initialRif` para que no haya spinner.

Run: `fvm flutter test --timeout 60s test/features/onboarding/presentation/registration_closing_screen_test.dart test/features/onboarding/presentation/onboarding_accessibility_test.dart`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/onboarding/presentation/screens/registration_closing_screen.dart test/features/onboarding/presentation
git commit -m "feat(onboarding): show the closing and the assigned RIF"
```

### Task 5: Cédula con captcha y router de "soy nuevo"

**Files:**
- Modify:
  - `lib/features/onboarding/presentation/screens/id_number_screen.dart` (reescritura)
  - `lib/core/router/onboarding_routes.dart`
  - `lib/features/onboarding/presentation/inscription_providers.dart` (quitar
    `manualApplicantEntryEnabled`)
  - `lib/features/onboarding/data/onboarding_demo_source.dart` (quitar `registeredIdNumbers` si
    queda sin uso)
- Test:
  - `test/features/onboarding/presentation/new_account_screens_test.dart` (pantalla de cédula)
  - `test/core/router/onboarding_order_test.dart`
  - `onboarding_accessibility_test.dart`

**Interfaces:**
- Consumes: `IdentityCheckFeedback`, `CaptchaFeedback` y `BannerFeedback`
  (`identity_check_screen.dart`, Plan 1); `CaptchaField`; `RegistrationClosingScreen` (Task 4).
- Produces:
  - `IdNumberScreen({required Future<IdentityCheckFeedback?> Function(String nationality, String idNumber, String captchaCode) onSubmit, VoidCallback? onBack})`
  - Ruta `OnboardingRoutes.registrationClosing = '$_existing/registration'`.

- [ ] **Step 1: Pruebas (fallan)**

En `new_account_screens_test.dart`, reemplazar el grupo de `IdNumberScreen` por este. Montar con el
mismo `_ReadyCaptcha` del Plan 1, en un `ProviderScope` con
`captchaProvider.overrideWith(_ReadyCaptcha.new)`.

```dart
  group('IdNumberScreen', () {
    testWidgets('pide cedula y captcha antes de habilitar', (tester) async {
      await _pumpIdNumber(tester, (_, _, _) async => null);

      expect(_enabled(tester, const Key('id_number_validate')), isFalse);
      await tester.enterText(find.byKey(const Key('id_number_field')), '12345678');
      await tester.pump();
      expect(_enabled(tester, const Key('id_number_validate')), isFalse);
      await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
      await tester.pump();
      expect(_enabled(tester, const Key('id_number_validate')), isTrue);
    });

    testWidgets('envia nacionalidad, numero y codigo', (tester) async {
      (String, String, String)? sent;
      await _pumpIdNumber(tester, (n, id, code) async {
        sent = (n, id, code);
        return null;
      });

      await tester.enterText(find.byKey(const Key('id_number_field')), '12345678');
      await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
      await tester.pump();
      await tester.tap(find.byKey(const Key('id_number_validate')));
      await tester.pump();

      expect(sent, ('V', '12345678', 'ABC123'));
    });

    testWidgets('el error del captcha va bajo el campo', (tester) async {
      await _pumpIdNumber(
        tester,
        (_, _, _) async => const CaptchaFeedback('No coincide'),
      );

      await tester.enterText(find.byKey(const Key('id_number_field')), '12345678');
      await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
      await tester.pump();
      await tester.tap(find.byKey(const Key('id_number_validate')));
      await tester.pump();

      expect(find.text('No coincide'), findsOneWidget);
    });
  });
```

`_pumpIdNumber` monta `IdNumberScreen(onSubmit: …)` con `pumpAndSettle` y `_enabled` es el helper
que ya existe en ese archivo. Si el archivo no lo tiene, se copia del de `onboarding_screens_test.dart`.

En `onboarding_order_test.dart`:
- Reemplazar `'en "soy nuevo", la cédula validada lleva al correo'` por el par de abajo.
- Reemplazar `'en "soy nuevo", el correo verificado sigue a la prueba de vida'` por
  `'en "soy nuevo", el correo verificado lleva al teléfono'`: con `setEmail('a@b.test')`, tocar
  `'Continuar al teléfono'` y esperar `_path(OnboardingRoutes.phone, AccountSituation.newUser)`.

```dart
  testWidgets('en "soy nuevo", la cédula sin SAIME lleva a la prueba de vida', (
    tester,
  ) async {
    final container = await _pumpApp(tester);

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    // Reloj real: el captcha y la sesion de demo esperan un `Future.delayed`.
    final outcome = await tester.runAsync(
      () => tester
          .widget<IdNumberScreen>(find.byType(IdNumberScreen))
          .onSubmit('V', '12345678', 'ABC123'),
    );
    await tester.pumpAndSettle();

    expect(outcome, isNull);
    expect(
      _location(container),
      _path(OnboardingRoutes.liveness, AccountSituation.newUser),
    );
  });

  testWidgets('en "soy nuevo", la cédula E se bloquea antes de abrir sesión', (
    tester,
  ) async {
    final container = await _pumpApp(tester);

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.idNumber, AccountSituation.newUser),
    );
    final outcome = await tester.runAsync(
      () => tester
          .widget<IdNumberScreen>(find.byType(IdNumberScreen))
          .onSubmit('E', '12345678', 'ABC123'),
    );
    await tester.pump();

    expect(outcome, isA<BannerFeedback>());
    expect(container.read(onboardingProvider).onboardingSession, isNull);
  });

  testWidgets('en "soy nuevo", el teléfono verificado lleva a tus datos', (
    tester,
  ) async {
    // SAIME sin datos (el caso de hoy): "Confirma tus datos" en cualquier flavor.
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
      ..setEmail('a@b.test')
      ..setPhone('04141234567');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.phoneVerified, AccountSituation.newUser),
    );
    await tester.tap(find.text(ContactChannel.phone.nextLabel));
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.personalData, AccountSituation.newUser),
    );
  });

  testWidgets('en "soy nuevo", el domicilio confirmado lleva al cierre', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.addressDone, AccountSituation.newUser),
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      _location(container),
      _path(OnboardingRoutes.registrationClosing, AccountSituation.newUser),
    );
  });
```

Además:
- quitar el parámetro `manualEntry` de `_pumpApp` y su override;
- en los tests que lo pasaban, borrar el argumento;
- el test `'en dev y sin datos de SAIME, lleva a confirmar los datos'` queda reemplazado por el de
  teléfono → datos, así que se borra.

Run: `fvm flutter test --timeout 60s test/core/router/onboarding_order_test.dart test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Reescribir `IdNumberScreen`**

Se conservan `NationalityToggle`, el campo `id_number_field` con sus formatters, el texto de ayuda y
el header. Cambios:
- Se quitan `_Status`, la validación local, `OnboardingDemoSource` y el banner "Demo: ingresa…".
- Se quita `onGoToLogin`: la búsqueda del expediente ya lleva al login a quien está inscrito.
- Debajo del campo va un `CaptchaField(controller: _captcha, imageHeight: 48, imageWidth: 160, enabled: !_isSubmitting, errorText: feedback is CaptchaFeedback ? feedback.message : null, onChanged: (_) => setState(() => _feedback = null))`.
- Si hay `BannerFeedback`, se muestra `InfoBanner.error(key: const Key('id_number_error'), message: …)`.
- El botón `id_number_validate` queda habilitado con `_number.length >= 6 && _captcha.text.trim().isNotEmpty && !_isSubmitting`.
- Al enviar:

```dart
  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });
    final feedback = await widget.onSubmit(
      _nationality,
      _number,
      _captcha.text.trim(),
    );
    if (!mounted) return;
    _captcha.clear();
    setState(() {
      _isSubmitting = false;
      _feedback = feedback;
    });
  }
```

- El dartdoc de la clase pasa a decir: "la cédula y el captcha abren la sesión de inscripción; la
  respuesta decide si sigue a la prueba de vida o a los contactos".
- `ConsumerStatefulWidget` pasa a `StatefulWidget` si ya no lee providers (el `CaptchaField` es su
  propio `Consumer`).

- [ ] **Step 3: Recablear el router**

En `OnboardingRoutes`, la constante y su ruta:

```dart
  /// Cierre del expediente de "soy nuevo" y el RIF asignado.
  static const registrationClosing = '$_existing/registration';
```

y `GoRoute(path: registrationClosing, builder: _registrationClosingScreen),` en `build()`.

Helpers (junto a `_verifiesWithBackend`):

```dart
/// Aviso para la cedula de extranjero, que esta fase no inscribe. Va antes
/// de abrir la sesion para no gastarle un SMS a quien no puede seguir.
const _foreignerNotSupportedMessage =
    'Por ahora el registro en línea es solo para cédula venezolana (V). '
    'Acude a una oficina del SENIAT.';

/// Primer paso de contactos que le falta a "soy nuevo" en esta ejecucion.
///
/// Se salta un contacto solo si su codigo se acepto aca: el servidor lo
/// devuelve enmascarado, y el expediente necesita el correo en claro.
String _newUserContactsStep(WidgetRef ref) {
  final data = ref.read(onboardingProvider);
  if (!data.email.codeAccepted) return OnboardingRoutes.email;
  if (!data.phone.codeAccepted) return OnboardingRoutes.phone;
  return _newUserFileStep(ref);
}

/// Despues de los contactos: los datos a mano si SAIME no los trajo, o la
/// apertura directa.
String _newUserFileStep(WidgetRef ref) =>
    _readinessOf(ref) is MissingSaimeData
    ? OnboardingRoutes.personalData
    : OnboardingRoutes.fileOpening;
```

Cambios en los constructores:

1. `_verifiesWithBackend`: los dos caminos de persona natural, fuera de empresa.

```dart
bool _verifiesWithBackend(GoRouterState state, WidgetRef ref) =>
    !ref.read(onboardingProvider).startedFromCompany;
```

   Actualizar su dartdoc: solo empresa sigue en demo.

2. `_idNumberScreen`:

```dart
Widget _idNumberScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => IdNumberScreen(
      onBack: _pop(context),
      onSubmit: (nationality, idNumber, captchaCode) async {
        if (nationality != 'V') {
          return const BannerFeedback(_foreignerNotSupportedMessage);
        }
        final notifier = ref.read(onboardingProvider.notifier)
          ..setValidatedIdNumber(nationality: nationality, idNumber: idNumber);
        final outcome = await notifier.openSession(
          document: IdentityDocument.fromParts(
            nationality: nationality,
            number: idNumber,
          ),
          captchaCode: captchaCode,
        );
        if (!context.mounted) return null;
        return _afterSessionOpening(context, ref, state, outcome);
      },
    ),
  );
}
```

3. Extraer de `_identityCheckScreen` el `switch (outcome)` a una función compartida:

```dart
/// Lo que sigue a intentar abrir la sesion, en los dos caminos.
IdentityCheckFeedback? _afterSessionOpening(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  SessionOpening outcome, {
  bool afterLiveness = false,
}) {
  switch (outcome) {
    case SessionOpened():
      final next = _situationOf(state) == AccountSituation.newUser
          ? _newUserContactsStep(ref)
          // "Ya tengo usuario" siempre repite correo y telefono: sin eso no
          // hay escritura en su ficha (spec §2).
          : OnboardingRoutes.email;
      unawaited(context.push(_route(state, next)));
      return null;
    case SessionNotVerified():
      if (afterLiveness) {
        return const BannerFeedback(_livenessNotRecordedMessage);
      }
      unawaited(context.push(_route(state, OnboardingRoutes.liveness)));
      return null;
    case SessionOpeningWrongCaptcha():
      return const CaptchaFeedback(Onboarding.wrongCaptchaMessage);
    case SessionOpeningFailed(:final failure):
      return BannerFeedback(failure.message);
  }
}
```

   `_identityCheckScreen` pasa a llamarla con
   `afterLiveness: state.uri.queryParameters[OnboardingRoutes.afterLivenessParam] == '1'`.

4. `_livenessResultScreen`, rama de éxito: **los dos caminos** van a
   `identityCheckAfterLivenessPath(_situationOf(state))`. Se borra la rama `newUser` (la que iba a
   `personalData`/`fileOpening` con `manualApplicantEntryEnabledProvider`).

5. `_phoneVerifiedScreen.onAction`: antes del `push` a `document`, agregar

```dart
        if (_situationOf(state) == AccountSituation.newUser) {
          unawaited(context.push(_route(state, _newUserFileStep(ref))));
          return;
        }
```

6. `_fileOpeningScreen` y `_personalDataScreen`: `onOpened` pasa a
   `context.go(_route(state, OnboardingRoutes.addressForm))` (antes iba a `phone`).

7. `_addressDoneScreen.onAction`: en "soy nuevo" sin `returnTo`, va al cierre:

```dart
        onAction: () {
          if (_returnsToReview(state)) return _goToReview(context, state);
          if (_situationOf(state) == AccountSituation.newUser) {
            context.go(_route(state, OnboardingRoutes.registrationClosing));
            return;
          }
          unawaited(context.push(_reviewPath(state)));
        },
```

8. Pantalla nueva:

```dart
Widget _registrationClosingScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => RegistrationClosingScreen(
      initialRif: ref.read(onboardingProvider).assignedRif,
      onClose: ref.read(onboardingProvider.notifier).closeRegistration,
      onExit: _leaveNewUserFlow(context, ref),
      // `go`: volver al cierre con el RIF asignado no tiene sentido.
      onContinue: () =>
          context.go(_route(state, OnboardingRoutes.credentials)),
    ),
  );
}
```

9. Borrar `manualApplicantEntryEnabledProvider` de `inscription_providers.dart`, y sus imports o
   usos en el router y los tests. En `fvm flutter analyze`, sus usos aparecen como errores.

Imports nuevos en el router: `registration_closing_screen.dart`, `identity_document.dart`.

- [ ] **Step 4: Generar, formatear y correr**

Run: `make gen && fvm dart fix --apply --code=directives_ordering lib && fvm dart fix --apply --code=directives_ordering test && fvm dart format lib test && fvm flutter analyze && fvm flutter test --timeout 60s test/core/router test/features/onboarding test/features/profile`
Expected: 0 issues y PASS.
- Las pruebas que siguen el orden viejo de "soy nuevo" (correo → prueba de vida, prueba de vida →
  datos o apertura, apertura → teléfono) se actualizan al orden nuevo.
- Las de "ya tengo usuario" y empresa **no** cambian; si alguna falla, es una regresión del código.

- [ ] **Step 5: Fin de Fase 4**

Run: `fvm dart format --set-exit-if-changed lib test && fvm flutter analyze && make test`
Expected: 0 cambios, 0 issues, todo en verde salvo el rojo previo de Home. **Pegar la salida real y
parar.**

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat(router): take new people from their ID and captcha to the assigned RIF"
```

---

## Fase 5

### Task 6: `signup` en `auth`

**Files:**
- Modify:
  - `lib/features/auth/data/auth_api.dart`
  - `lib/features/auth/data/dtos/auth_dtos.dart`
  - `lib/features/auth/data/auth_remote_data_source.dart`: interfaz, Api y Fake.
  - `lib/features/auth/domain/auth_repository.dart`
  - `lib/features/auth/data/auth_repository_impl.dart`
- Test:
  - `test/features/auth/data/auth_repository_impl_test.dart`
  - `test/features/auth/data/fake_auth_remote_data_source_test.dart`

**Interfaces:**
- Produces:
  - `class PortalAccountRequest({required String username, required String password, required String securityQuestion, required String securityAnswer, required String primaryEmail, required String alternativeEmail, required String rif})`
    en `features/auth/domain/entities/portal_account_request.dart`.
  - `AuthRepository.signUp({required PortalAccountRequest account, required String captchaToken})`
    → `Future<Result<void>>`.
  - El fake recuerda las cuentas creadas y su `signIn` las acepta.

- [ ] **Step 1: Pruebas (fallan)**

En `auth_repository_impl_test.dart`:

```dart
  group('AuthRepositoryImpl.signUp', () {
    const account = PortalAccountRequest(
      username: 'jperez',
      password: 'abc12345',
      securityQuestion: '¿Color favorito?',
      securityAnswer: 'Azul',
      primaryEmail: 'a@b.com',
      alternativeEmail: 'a@b.com',
      rif: 'V000000019',
    );

    test('manda el cuerpo de signup con confirmPassword y el captcha', () async {
      when(() => remote.signUp(any())).thenAnswer((_) async {});

      final result = await repository.signUp(
        account: account,
        captchaToken: 'cap-1',
      );

      expect(result.isSuccess, isTrue);
      final body = verify(() => remote.signUp(captureAny())).captured.single
          as SignUpRequestDto;
      expect(body.toJson(), {
        'captchaToken': 'cap-1',
        'username': 'jperez',
        'password': 'abc12345',
        'confirmPassword': 'abc12345',
        'securityQuestion': '¿Color favorito?',
        'securityAnswer': 'Azul',
        'primaryEmail': 'a@b.com',
        'alternativeEmail': 'a@b.com',
        'rif': 'V000000019',
      });
    });

    test('un rechazo llega con el mensaje del servicio', () async {
      when(() => remote.signUp(any())).thenThrow(
        _httpError(400, body: {'message': 'El usuario ya existe'}),
      );

      final result = await repository.signUp(
        account: account,
        captchaToken: 'cap-1',
      );

      expect(result.failureOrNull?.message, 'El usuario ya existe');
    });
  });
```

`setUpAll` registra el fallback `const SignUpRequestDto(captchaToken: '', username: '', password: '',
confirmPassword: '', securityQuestion: '', securityAnswer: '', primaryEmail: '', alternativeEmail: '',
rif: '')`.

En `fake_auth_remote_data_source_test.dart`:

```dart
    test('una cuenta creada en el fake puede iniciar sesion', () async {
      await fake.signUp(
        const SignUpRequestDto(
          captchaToken: 'c',
          username: 'jperez',
          password: 'abc12345',
          confirmPassword: 'abc12345',
          securityQuestion: 'q',
          securityAnswer: 'a',
          primaryEmail: 'a@b.com',
          alternativeEmail: 'a@b.com',
          rif: 'V000000019',
        ),
      );

      final response = await fake.signIn(
        username: 'jperez',
        password: 'abc12345',
        captchaToken: 'c',
      );

      expect(response.token, isNotEmpty);
    });
```

Run: `fvm flutter test --timeout 60s test/features/auth`
Expected: FAIL de compilación.

- [ ] **Step 2: Implementar**

- `auth_dtos.dart`: `@freezed abstract class SignUpRequestDto` con los nueve campos `required String`
  del cuerpo de `signup` (spec §3.4) y `fromJson`. Cada campo lleva dartdoc de una línea.
- `auth_api.dart`:

```dart
  /// Crea el usuario del portal para un RIF que ya existe.
  ///
  /// Consume el captcha. Responde 200 sin cuerpo. Nunca se reintenta: crear
  /// dos veces la misma cuenta es un error, no una operacion idempotente.
  @POST('/api/auth/signup')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<void> signUp(@Body() SignUpRequestDto body);
```

- `AuthRemoteDataSource`: `Future<void> signUp(SignUpRequestDto body);`.
  - En el real, delega en la API.
  - En el fake: `final _accounts = <String, String>{};`; en `signUp`, después de la latencia,
    `_accounts[body.username.trim().toLowerCase()] = body.password;`.
  - En `signIn` del fake, antes del `switch`, si `_accounts[user] == password` guarda un
    `MeResponseDto(userId: 9, username: user, roles: const ['CONTRIBUYENTE'], userRif: <rif guardado>, nombreCompleto: user.toUpperCase(), personalidad: '1', tipoContribuyente: '00', indAgenteRet: 'N', onboarding: false)`
    y devuelve el token. Para tener el RIF, `_accounts` guarda `({String password, String rif})`.
- `PortalAccountRequest` (dominio, Dart puro) con dartdoc por campo. El de `password` explica la
  regla del padrón.
- `AuthRepository.signUp` con dartdoc. En el impl:

```dart
  @override
  Future<Result<void>> signUp({
    required PortalAccountRequest account,
    required String captchaToken,
  }) => _guard(
    () => _remote.signUp(
      SignUpRequestDto(
        captchaToken: captchaToken,
        username: account.username.trim(),
        password: account.password,
        confirmPassword: account.password,
        securityQuestion: account.securityQuestion.trim(),
        securityAnswer: account.securityAnswer.trim(),
        primaryEmail: account.primaryEmail.trim(),
        alternativeEmail: account.alternativeEmail.trim(),
        rif: account.rif.replaceAll('-', '').toUpperCase(),
      ),
    ),
  );
```

- [ ] **Step 3: Generar y correr**

Run: `make gen && fvm flutter test --timeout 60s test/features/auth`
Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/features/auth test/features/auth
git commit -m "feat(auth): create the portal account with signup"
```

### Task 7: Credenciales reales, login y fin sin token de demo

**Files:**
- Create: `lib/features/onboarding/presentation/widgets/portal_password_rules.dart`
- Modify:
  - `lib/features/onboarding/presentation/screens/create_credentials_screen.dart` (reescritura)
  - `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`
  - `lib/core/router/onboarding_routes.dart`: `_createCredentialsScreen`, `_loginScreen` y
    `_successScreen`.
  - `lib/features/onboarding/data/onboarding_demo_source.dart`: quitar `takenUsernames` y
    `suggestedNewUsername` si quedan sin uso.
- Test:
  - `test/features/onboarding/presentation/new_account_screens_test.dart` (credenciales)
  - `test/core/router/onboarding_order_test.dart`
  - `onboarding_accessibility_test.dart`

**Interfaces:**
- Consumes: `AuthRepository.signUp`, `PortalAccountRequest` (Task 6); `CaptchaField`,
  `captchaProvider` y `captchaRepositoryProvider` (Plan 1).
- Produces:
  - `enum PortalPasswordRule { length, startsWithLetter, lowercaseAndDigitsOnly, hasDigit }`, con
    `isSatisfiedBy(String)` y `static bool allSatisfiedBy(String)`.
  - `class NewAccountForm({required String username, required String password, required String securityQuestion, required String securityAnswer, required String alternativeEmail, required String captchaCode})`.
  - `CreateCredentialsScreen({required String primaryEmail, required Future<IdentityCheckFeedback?> Function(NewAccountForm form) onSubmit, VoidCallback? onBack})`.
  - `OnboardingLoginScreen(... String? initialUsername)`.

- [ ] **Step 1: Pruebas (fallan)**

Reglas, en `new_account_screens_test.dart`:

```dart
  group('PortalPasswordRule', () {
    test('acepta lo que acepta el padron', () {
      expect(PortalPasswordRule.allSatisfiedBy('abc12345'), isTrue);
      expect(PortalPasswordRule.allSatisfiedBy('a123456789'), isTrue);
    });

    test('rechaza lo que el padron rechaza', () {
      for (final bad in [
        'Abc12345', // mayuscula
        'abc1234', // 7
        'abcdefghij1', // 11
        '1abc2345', // empieza por digito
        'abcdefgh', // sin digito
        'abc_1234', // simbolo
      ]) {
        expect(PortalPasswordRule.allSatisfiedBy(bad), isFalse, reason: bad);
      }
    });
  });
```

Pantalla de credenciales, en el mismo archivo y con `captchaProvider` sobreescrito:

```dart
  group('CreateCredentialsScreen', () {
    testWidgets('el correo principal es el confirmado y no se edita', (
      tester,
    ) async {
      await _pumpCredentials(tester, primaryEmail: 'a@b.com');

      expect(find.text('a@b.com'), findsWidgets);
      expect(find.byKey(const Key('credentials_primary_email')), findsOneWidget);
      final field = tester.widget<AppTextField>(
        find.byKey(const Key('credentials_primary_email')),
      );
      expect(field.enabled, isFalse);
    });

    testWidgets('envia el formulario completo', (tester) async {
      NewAccountForm? sent;
      await _pumpCredentials(
        tester,
        primaryEmail: 'a@b.com',
        onSubmit: (form) async {
          sent = form;
          return null;
        },
      );

      await tester.enterText(find.byKey(const Key('credentials_username_field')), 'jperez');
      await tester.enterText(find.byKey(const Key('credentials_password_field')), 'abc12345');
      await tester.enterText(find.byKey(const Key('credentials_repeat_field')), 'abc12345');
      await tester.enterText(find.byKey(const Key('credentials_question_field')), '¿Color?');
      await tester.enterText(find.byKey(const Key('credentials_answer_field')), 'Azul');
      await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('create_credentials_submit')));
      await tester.tap(find.byKey(const Key('create_credentials_submit')));
      await tester.pump();

      expect(sent?.username, 'jperez');
      expect(sent?.password, 'abc12345');
      expect(sent?.alternativeEmail, 'a@b.com');
      expect(sent?.captchaCode, 'ABC123');
    });

    testWidgets('una clave fuera de las reglas no habilita', (tester) async {
      await _pumpCredentials(tester, primaryEmail: 'a@b.com');

      await tester.enterText(find.byKey(const Key('credentials_username_field')), 'jperez');
      await tester.enterText(find.byKey(const Key('credentials_password_field')), 'Abc12345!');
      await tester.enterText(find.byKey(const Key('credentials_repeat_field')), 'Abc12345!');
      await tester.enterText(find.byKey(const Key('credentials_question_field')), '¿Color?');
      await tester.enterText(find.byKey(const Key('credentials_answer_field')), 'Azul');
      await tester.enterText(find.byKey(const Key('login_captcha_field')), 'ABC123');
      await tester.pump();

      expect(_enabled(tester, const Key('create_credentials_submit')), isFalse);
    });
  });
```

En el router (`onboarding_order_test.dart`):

```dart
  testWidgets(
    'en "soy nuevo", crear la cuenta lleva a iniciar sesion con el usuario',
    (tester) async {
      final container = await _pumpApp(tester);
      container.read(onboardingProvider.notifier)
        ..selectSituation(AccountSituation.newUser)
        ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678')
        ..setEmail('a@b.test')
        ..debugSeed((d) => d.copyWith(assignedRif: 'V000000019'));
      when(
        () => _authRepository(container).signUp(
          account: any(named: 'account'),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).thenAnswer((_) async => const Success(null));

      await _go(
        tester,
        container,
        _path(OnboardingRoutes.credentials, AccountSituation.newUser),
      );
      // Reloj real: el captcha de demo espera un `Future.delayed`.
      final feedback = await tester.runAsync(
        () => tester
            .widget<CreateCredentialsScreen>(
              find.byType(CreateCredentialsScreen),
            )
            .onSubmit(
              const NewAccountForm(
                username: 'jperez',
                password: 'abc12345',
                securityQuestion: 'q',
                securityAnswer: 'a',
                alternativeEmail: 'a@b.test',
                captchaCode: 'ABC123',
              ),
            ),
      );
      await tester.pumpAndSettle();

      expect(feedback, isNull);
      expect(
        _location(container),
        _path(OnboardingRoutes.login, AccountSituation.newUser),
      );
      expect(find.text('jperez'), findsOneWidget);
      verify(
        () => _authRepository(container).signUp(
          account: any(
            named: 'account',
            that: isA<PortalAccountRequest>()
                .having((a) => a.primaryEmail, 'primaryEmail', 'a@b.test')
                .having((a) => a.rif, 'rif', 'V000000019'),
          ),
          captchaToken: any(named: 'captchaToken'),
        ),
      ).called(1);
    },
  );
```

Y el ítem 4 de la revisión:

```dart
  testWidgets('el fin sin sesion ni empresa no siembra un token de demo', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(onboardingProvider.notifier)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.done, AccountSituation.newUser),
    );
    final home = find.byKey(const Key('onboarding_success_home'));
    await tester.ensureVisible(home);
    await tester.tap(home);
    await tester.pumpAndSettle();

    expect(
      await container.read(tokenStoreProvider).read(),
      isNull,
      reason: 'ningun personal-demo-access',
    );
    expect(_location(container), Routes.welcome);
  });
```

Usar la clave real del botón "Ir al inicio" de `OnboardingSuccessScreen` (buscarla con
`grep -n "Key(" lib/features/onboarding/presentation/screens/onboarding_success_screen.dart`) y la
API real de lectura de `TokenStore` (`grep -n "Future<" lib/core/session/token_store.dart`).

`_authRepository(container)` devuelve el mock que `_pumpApp` ya inyecta
(`container.read(authRepositoryProvider) as _MockAuthRepository`). Hay que registrar el fallback
`registerFallbackValue(const PortalAccountRequest(...))` en `setUpAll`.

Run: `fvm flutter test --timeout 60s test/features/onboarding/presentation/new_account_screens_test.dart test/core/router/onboarding_order_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 2: Reglas y pantalla de credenciales**

`portal_password_rules.dart`:

```dart
/// Reglas de la clave del portal, las que acepta el padron en `signup`.
///
/// Son mas debiles que `PasswordRule` y no por eleccion: el padron solo
/// admite 8 a 10 caracteres, minusculas y digitos, empezando por letra
/// (`^[a-z](?=[a-z0-9]{7,9}$)(?=[a-z0-9]*[0-9])[a-z0-9]{7,9}$`). Cualquier otra
/// cosa la rechaza.
enum PortalPasswordRule {
  /// Entre 8 y 10 caracteres.
  length('Entre 8 y 10 caracteres'),

  /// Empieza por una letra.
  startsWithLetter('Empieza por una letra'),

  /// Solo minusculas y numeros.
  lowercaseAndDigitsOnly('Solo letras minúsculas y números'),

  /// Al menos un numero.
  hasDigit('Al menos un número');

  const PortalPasswordRule(this.label);

  /// Texto que se muestra al usuario.
  final String label;

  /// `true` si [password] cumple esta regla.
  bool isSatisfiedBy(String password) => switch (this) {
    PortalPasswordRule.length =>
      password.length >= 8 && password.length <= 10,
    PortalPasswordRule.startsWithLetter => RegExp('^[a-z]').hasMatch(password),
    PortalPasswordRule.lowercaseAndDigitsOnly =>
      password.isNotEmpty && RegExp(r'^[a-z0-9]+$').hasMatch(password),
    PortalPasswordRule.hasDigit => password.contains(RegExp('[0-9]')),
  };

  /// `true` si [password] cumple **todas** las reglas.
  static bool allSatisfiedBy(String password) =>
      values.every((rule) => rule.isSatisfiedBy(password));
}
```

Reescritura de `CreateCredentialsScreen`:
- Se conserva `OnboardingScaffold`, el header con `OnboardingStep.password.indicatorWith('Crear credenciales')`
  y el botón `create_credentials_submit` en la `BottomActionBar`.
- Campos, en este orden:
  - `credentials_username_field`: sin precarga y sin la píldora de disponibilidad; lo valida el
    servidor.
  - `credentials_password_field` (`AppTextField.password`).
  - La lista de `PortalPasswordRule` con el mismo aspecto que `PasswordRulesChecklist`. Si ese widget
    recibe las reglas por parámetro, se reutiliza; si no, se replica su forma con un `Row` por regla.
  - `credentials_repeat_field` (`AppTextField.password`).
  - `credentials_question_field`: "Pregunta de seguridad", texto libre.
  - `credentials_answer_field`: "Respuesta".
  - `credentials_primary_email`: `AppTextField` deshabilitado con `primaryEmail`. La ayuda dice "Es
    el correo que confirmaste. No se puede cambiar aquí".
  - `credentials_alternative_email` (`AppTextField.email`, precargado con `primaryEmail`).
  - `CaptchaField(...)`, con el error del captcha bajo el campo, igual que en `IdNumberScreen`.
  - `InfoBanner.error(key: Key('credentials_error'))` si hay un `BannerFeedback`.
- El botón se habilita con usuario de 4 o más caracteres, `PortalPasswordRule.allSatisfiedBy`, la
  repetición igual, pregunta y respuesta no vacías, correo alternativo con `@` y captcha no vacío.
- Al enviar, la misma forma que `IdNumberScreen._submit`: arma `NewAccountForm`, `await
  widget.onSubmit(form)`, limpia el captcha y pinta el feedback.
- `NewAccountForm` se declara en el mismo archivo como clase simple con dartdoc.

- [ ] **Step 3: `initialUsername` en el login del flujo**

En `OnboardingLoginScreen` se agrega `this.initialUsername` (`final String? initialUsername;`, con
dartdoc). El controller del usuario arranca con `initialUsername ?? ''`, o con lo que ya use hoy si
existe otra fuente de precarga.

- [ ] **Step 4: Router**

`_createCredentialsScreen`:

```dart
Widget _createCredentialsScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      return CreateCredentialsScreen(
        primaryEmail: data.email.value,
        onBack: _pop(context),
        onSubmit: (form) => _createAccount(context, ref, state, form),
      );
    },
  );
}

/// Crea el usuario del portal: captcha, `signup` y, si sale bien, el login.
///
/// Vive en el router porque `onboarding` no puede importar `auth`.
Future<IdentityCheckFeedback?> _createAccount(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  NewAccountForm form,
) async {
  final data = ref.read(onboardingProvider);
  final rif = data.assignedRif;
  if (rif == null) return const BannerFeedback(Onboarding.missingFileMessage);

  final challenge = ref.read(captchaProvider).value;
  if (challenge == null) {
    return const BannerFeedback(Onboarding.missingCaptchaMessage);
  }
  switch (await ref
      .read(captchaRepositoryProvider)
      .verifyCaptcha(token: challenge.token, code: form.captchaCode)) {
    case Success(value: false):
      return const CaptchaFeedback(Onboarding.wrongCaptchaMessage);
    case Error(:final failure):
      await ref.read(captchaProvider.notifier).refresh();
      return BannerFeedback(failure.message);
    case Success():
      break;
  }

  final result = await ref
      .read(authRepositoryProvider)
      .signUp(
        account: PortalAccountRequest(
          username: form.username,
          password: form.password,
          securityQuestion: form.securityQuestion,
          securityAnswer: form.securityAnswer,
          // El correo del RIF es el confirmado por OTP: el padron exige que
          // coincidan.
          primaryEmail: data.email.value,
          alternativeEmail: form.alternativeEmail,
          rif: rif,
        ),
        captchaToken: challenge.token,
      );
  // `signup` consume el captcha, salga bien o mal.
  await ref.read(captchaProvider.notifier).refresh();
  if (result.failureOrNull case final failure?) {
    return BannerFeedback(failure.message);
  }

  ref.read(onboardingProvider.notifier).setCreatedUsername(form.username);
  // La persona ya completo el onboarding: sin esta marca, el login la
  // mandaria al onboarding del usuario existente.
  await ref.read(appPreferencesProvider).saveOnboardingCompleted(rif);
  if (context.mounted) {
    context.go(_route(state, OnboardingRoutes.login));
  }
  return null;
}
```

`_loginScreen`:
- `initialUsername: _situationOf(state) == AccountSituation.newUser ? ref.read(onboardingProvider).createdUsername : null`.
- En `onSubmit`, después del login exitoso:

```dart
          if (_situationOf(state) == AccountSituation.newUser) {
            // Recien creado: ya hizo todo el onboarding. Sigue la biometria.
            unawaited(
              context.push(_route(state, OnboardingRoutes.biometrics)),
            );
            return;
          }
```

  antes del `push` a `lookup`.
- `onBack` en "soy nuevo": `_pop(context) ?? _leaveNewUserFlow(context, ref)`.

`_successScreen.onGoHome`: el bloque `if (session.status != SessionStatus.authenticated)` siembra
solo el token de empresa. Si no hay sesión y tampoco empresa, no siembra nada y va a la bienvenida:

```dart
          if (session.status != SessionStatus.authenticated) {
            if (companyRif == null) {
              // Sin sesion real no hay Inicio al que ir: "soy nuevo" ya
              // inicia sesion antes de llegar aca.
              ref.read(onboardingProvider.notifier).reset();
              if (context.mounted) context.go(Routes.welcome);
              return;
            }
            await session.onAuthenticated(
              const AuthTokens(
                accessToken: 'company-demo-access',
                refreshToken: 'company-demo-refresh',
              ),
            );
          }
```

Imports nuevos en el router:
- `core/captcha/captcha_notifier.dart`
- `core/captcha/captcha_providers.dart`
- `features/auth/domain/entities/portal_account_request.dart`
- `features/auth/presentation/auth_providers.dart`, si no está

- [ ] **Step 5: Correr**

Run: `make gen && fvm dart fix --apply --code=directives_ordering lib && fvm dart fix --apply --code=directives_ordering test && fvm dart format lib test && fvm flutter analyze && fvm flutter test --timeout 60s test/core/router test/features/onboarding test/features/auth`
Expected: 0 issues y PASS. Se agregan las entradas `CreateCredentialsScreen` (con `primaryEmail`) e
`IdNumberScreen` (con `onSubmit`) a `_screens()` de la prueba de accesibilidad.

- [ ] **Step 6: Fin de Fase 5**

Run: `fvm dart format --set-exit-if-changed lib test && fvm flutter analyze && make test`
Expected: 0 cambios, 0 issues, verde salvo el rojo previo de Home. **Pegar la salida real y parar.**

- [ ] **Step 7: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): create the portal account and sign in with it"
```

---

## Fase 6

### Task 8: Documentación y cierre

**Files:**
- Modify: `docs/features/onboarding.md`, `docs/features/auth.md`, `docs/backend-api.md`

- [ ] **Step 1: Documentos**

- `docs/features/onboarding.md`:
  - Sección «"Soy nuevo" hasta el RIF», con:
    - el orden nuevo: cédula + captcha → [prueba de vida → verificar identidad] → correo →
      teléfono → [tus datos] → expediente → domicilio → cierre → RIF → credenciales → login →
      biometría → Inicio;
    - las decisiones D1 a D8 de este plan;
    - la tabla de endpoints: `direcciones`, `obligaciones`, `completitud`, `cierre-natural` y
      `signup`.
  - Actualizar "Qué quedó afuera": compartir el RIF, cédula `E-` y pasaporte, copia de cédula y foto
    en "soy nuevo", `GET /session`.
  - Quitar de "Fuera de alcance" lo que ya no es cierto: la verificación de cédula con lista de demo,
    `takenUsernames`, "escribir en el expediente de soy nuevo".
- `docs/features/auth.md`: `signup` (contrato, regla de la clave y por qué es débil) y el fake que
  acepta las cuentas creadas.
- `docs/backend-api.md`:
  - las rutas de `tax-payer` del autoservicio;
  - ISLR = `25`;
  - que la respuesta del cierre se lee solo por `rif`;
  - pendientes nuevos: contrato exacto de la respuesta del cierre, si `completitud` responde
    después de cerrar, y quién marca `onboarding: true` para una cuenta recién creada.

- [ ] **Step 2: CI local por pasos**

Run, en orden:
1. `fvm dart format --set-exit-if-changed lib test`
2. `fvm flutter analyze`
3. `make test`
4. `make build-apk-dev`

Expected: 0 cambios, 0 issues, verde salvo el rojo previo de Home, y el APK generado. **Pegar la
salida real y parar.**

- [ ] **Step 3: Commit**

```bash
git add docs
git commit -m "docs(onboarding): document the new person's path to the RIF and the portal account"
```

- [ ] **Step 4: Prueba manual contra dev (cuando backend dé el visto bueno)**

Con `USE_FAKE_AUTH: false`, recorrer "soy nuevo" con una cédula verificada **sin RIF**: hace falta que
backend siembre una, porque la única de prueba (`V-17855550`) ya tiene expediente y la búsqueda la
mandaría al login. **El cierre escribe en el padrón definitivo: solo en dev.** Anotar en
`docs/backend-api.md` la forma real de la respuesta del cierre.
