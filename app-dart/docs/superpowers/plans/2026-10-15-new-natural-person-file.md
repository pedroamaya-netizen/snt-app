# "Soy nuevo": abrir el expediente de persona natural — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** En el camino "Soy nuevo" de persona natural, después de la prueba de vida, la persona confirma sus datos y la app abre (o retoma) su expediente temporal en el padrón y guarda su `id`.

**Architecture:** SAIME aporta los datos biográficos si llegan (DTO tolerante → `SaimeIdentity`). La pantalla nueva "Confirma tus datos" arma un `NewTaxpayerApplicant`, y `ApiPreregistrationRepository` encadena `POST /api/v1/inscripciones/busqueda` → `POST /api/v1/inscripciones`, devolviendo una unión `FileOpening`. El notifier `Onboarding` guarda el `preregistrationId`; el router conecta la pantalla entre "Identidad validada" y el teléfono.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, freezed 3.2.5, retrofit + dio, go_router, mocktail.

**Spec:** [docs/superpowers/specs/2026-10-15-new-natural-person-file-design.md](../specs/2026-10-15-new-natural-person-file-design.md)

## Global Constraints

- **core-backend es solo lectura.** Todo cambio va en `app-contribuyente-mobile`; lo del servidor se anota en `docs/backend-api.md`.
- Comandos siempre con `fvm` (`fvm flutter test …`, `fvm dart format …`); codegen con `make gen`.
- No agregar paquetes. No correr `pub upgrade`.
- `domain/` es Dart puro: no importa `data/`, Flutter, dio ni Riverpod.
- Ningún `DioException` sale de `data/`; se traduce con `failureFrom(exception)`.
- DTOs reflejan el JSON tal cual (nombres incluidos). Mapeo DTO ↔ entity solo en `data/`.
- freezed 3: `@freezed abstract class` para datos, `@freezed sealed class` para uniones. Nada de `List`/`Set` dentro de una clase freezed.
- Dartdoc `///` en todo miembro público; comentarios en español **ASCII**; texto visible **con acentos**.
- `lines_longer_than_80_chars` aplica también a los comentarios. Ninguna línea de comentario empieza con "Todo".
- Ninguna pantalla define colores, tamaños de fuente ni radios literales; se usan `AppColors`, `AppSpacing` y los widgets de `core/widgets/`.
- Las pantallas no navegan solas: reciben callbacks.
- `fvm flutter analyze` con 0 issues al cerrar cada fase.
- Nada en los tests escribe en el padrón de dev. Una prueba en vivo del `POST /inscripciones` solo con autorización explícita de Ezequiel.
- Commits en inglés, cada uno terminado en:
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`
- Trabajo por fases: al cerrar cada fase se para, se muestra la salida real de `analyze` y de los tests, y se espera la revisión de Ezequiel.

## Review Focus

1. **Cambiar el correo después de abrir el expediente** → al volver y confirmar no se abre un segundo expediente: se reutiliza el `preregistrationId` (test en Task 5).
2. **`biographicData` con forma inesperada** (`"None"`, campos numéricos, fecha `1980-02-30`) → la prueba de vida sigue aprobada y el dato raro queda vacío para que la persona lo complete (tests en Task 1).
3. **Doble toque en "Confirmar y continuar"** → una sola llamada a la apertura (test en Task 6).
4. **Frontera de 1980** → el 01/01/1980 se acepta y el 31/12/1979 se rechaza, venga de SAIME o escrito a mano (tests en Tasks 3 y 6).
5. **Volver a "Confirma tus datos" desde "Cambiar correo"** → lo ya confirmado sigue cargado y la prueba de vida no se repite (tests en Tasks 6 y 7).

---

## Fase 0 — Rama de trabajo

### Task 0: Preparar la rama

El reorden correo → prueba de vida → teléfono está sin commitear en `feature/onboarding-email-before-liveness`, y este plan se apoya en él.

- [ ] **Step 1: Confirmar con Ezequiel quién commitea el reorden**

Si lo commitea él, esperar. Si lo pide, commitear sus archivos tal cual están (sin la spec ni el plan):

```bash
git status --short
git add docs/features/onboarding.md lib/ test/
git commit -m "feat(onboarding): verify email before the liveness check

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 2: Abrir la rama nueva y commitear la spec y el plan**

```bash
git switch -c feature/onboarding-new-person-file
git add docs/superpowers/specs/2026-10-15-new-natural-person-file-design.md \
        docs/superpowers/plans/2026-10-15-new-natural-person-file.md
git commit -m "docs(onboarding): add the new natural person file design and plan

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

## Fase 1 — Datos de SAIME

### Task 1: `SaimeIdentity` desde `biographicData`

**Files:**
- Create: `lib/features/onboarding/domain/entities/sex.dart`
- Create: `lib/features/onboarding/domain/entities/saime_identity.dart`
- Modify: `lib/features/onboarding/domain/entities/face_verification.dart` (clase `FaceVerification`)
- Modify: `lib/features/onboarding/data/dtos/saime_dtos.dart`
- Test: `test/features/onboarding/data/saime_dtos_test.dart`

**Interfaces:**
- Produces: `enum Sex { male, female }` con `String code` (`'M'`/`'F'`); `SaimeIdentity({String? givenNames, String? surnames, DateTime? birthDate, Sex? sex, String? maritalStatusCode})`; `FaceVerification.identity` (`SaimeIdentity?`); `SaimeTransactionDto.biographicData` (`SaimeBiographicDataDto?`).

- [ ] **Step 1: Escribir el test que falla**

`test/features/onboarding/data/saime_dtos_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

/// El bloque biografico tal como lo documenta SAIME, fecha imposible incluida.
const _documented = <String, dynamic>{
  'firstName': 'Pedro',
  'secondName': 'Jose',
  'firstSurname': 'Castillo',
  'secondSurname': 'Rojas',
  'gender': 'Male',
  'identificationType': 'Venezolano cedulado',
  'birthDate': '1980-02-30',
  'civilState': 'Married',
  'objection': 'Cédula sin problemas',
  'identificationClasification': 'Ciudadano Venezolano',
};

/// Transaccion cerrada y verificada con [biographicData].
Map<String, dynamic> _verified(Object? biographicData) => {
  'code': '99xx3e3b-8e88-4072-a39a-ef6c97f08fa9',
  'identificationCode': 'CI',
  'identificationSerial': 'V-12345678',
  'attempts': 1,
  'status': 'Closed',
  'result': 'Verified',
  'biographicData': biographicData,
  'biographicDataResult': 'Success',
};

SaimeIdentity? _identityOf(Map<String, dynamic> json) =>
    SaimeTransactionDto.fromJson(json).toEntity().identity;

void main() {
  test('lee la identidad documentada por SAIME', () {
    final identity = _identityOf(_verified(_documented));

    expect(
      identity,
      const SaimeIdentity(
        givenNames: 'PEDRO JOSE',
        surnames: 'CASTILLO ROJAS',
        sex: Sex.male,
        maritalStatusCode: '2',
      ),
    );
    expect(
      identity?.birthDate,
      isNull,
      reason: '1980-02-30 no existe: no se convierte en el 1 de marzo',
    );
  });

  test('una fecha valida se lee sin hora', () {
    final identity = _identityOf(
      _verified({..._documented, 'birthDate': '1985-02-20'}),
    );

    expect(identity?.birthDate, DateTime(1985, 2, 20));
  });

  test('sin biographicData la verificacion sigue aprobada', () {
    final json = _verified(null)..remove('biographicData');
    final verification = SaimeTransactionDto.fromJson(json).toEntity();

    expect(verification.isApproved, isTrue);
    expect(verification.identity, isNull);
  });

  test('"None" en lugar del bloque no rompe nada', () {
    expect(_identityOf(_verified('None')), isNull);
  });

  test('lo que no se entiende queda vacio y lo demas se conserva', () {
    final identity = _identityOf(
      _verified({
        ..._documented,
        'gender': 'Other',
        'civilState': 'Complicated',
        'birthDate': '20/02/1985',
        'secondName': 12,
      }),
    );

    expect(identity?.givenNames, 'PEDRO');
    expect(identity?.surnames, 'CASTILLO ROJAS');
    expect(identity?.sex, isNull);
    expect(identity?.maritalStatusCode, isNull);
    expect(identity?.birthDate, isNull);
  });

  test('un bloque sin nada utilizable da null', () {
    expect(_identityOf(_verified({'firstName': ' ', 'gender': 'X'})), isNull);
  });

  test('traduce los cuatro estados civiles de SAIME', () {
    String? codeOf(String civilState) => _identityOf(
      _verified({..._documented, 'civilState': civilState}),
    )?.maritalStatusCode;

    expect(codeOf('Single'), '1');
    expect(codeOf('Married'), '2');
    expect(codeOf('Widowed'), '3');
    expect(codeOf('Divorced'), '4');
  });
}
```

- [ ] **Step 2: Correr el test y verificar que falla**

Run: `fvm flutter test test/features/onboarding/data/saime_dtos_test.dart`
Expected: FAIL de compilación (`saime_identity.dart` y `sex.dart` no existen).

- [ ] **Step 3: Crear `Sex`**

`lib/features/onboarding/domain/entities/sex.dart`:

```dart
/// Sexo de una persona natural, como lo guarda el padron.
enum Sex {
  /// Masculino.
  male('M'),

  /// Femenino.
  female('F');

  const Sex(this.code);

  /// Codigo del padron: `M` o `F`.
  final String code;
}
```

- [ ] **Step 4: Crear `SaimeIdentity`**

`lib/features/onboarding/domain/entities/saime_identity.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

part 'saime_identity.freezed.dart';

/// Lo que SAIME informo de la persona al aprobar la prueba de vida.
///
/// Cada campo es opcional: es lo que SAIME logro informar. Hoy el puente del
/// backend no reenvia esos datos (ver `docs/backend-api.md`), asi que lo
/// normal en dev es que no llegue nada. Un dato presente se muestra bloqueado
/// en "Confirma tus datos"; uno ausente se le pide a la persona.
@freezed
abstract class SaimeIdentity with _$SaimeIdentity {
  /// Crea la identidad.
  const factory SaimeIdentity({
    /// Nombres, en mayusculas: `PEDRO JOSE`.
    String? givenNames,

    /// Apellidos, en mayusculas: `CASTILLO ROJAS`.
    String? surnames,

    /// Fecha de nacimiento, sin hora.
    DateTime? birthDate,

    /// Sexo.
    Sex? sex,

    /// Codigo del catalogo `estados-civiles`: de `1` a `4`.
    String? maritalStatusCode,
  }) = _SaimeIdentity;
}
```

- [ ] **Step 5: Sumar `identity` a `FaceVerification`**

En `lib/features/onboarding/domain/entities/face_verification.dart`, agregar el import y el campo:

```dart
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
```

En el constructor de `FaceVerification`, después de `this.attempts = 0,`:

```dart
    this.identity,
```

Y después del campo `attempts`:

```dart
  /// Lo que SAIME informo de la persona, o `null` si no informo nada.
  ///
  /// Solo tiene sentido en una verificacion aprobada; en las demas se ignora.
  final SaimeIdentity? identity;
```

- [ ] **Step 6: Leer `biographicData` en el DTO**

En `lib/features/onboarding/data/dtos/saime_dtos.dart`:

1. Agregar imports:

```dart
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
```

2. En `SaimeTransactionDto`: sumar `this.biographicData,` al constructor; en `fromJson`, sumar
   `biographicData: SaimeBiographicDataDto.tryFromJson(json['biographicData']),`; y el campo:

```dart
  /// Datos biograficos que SAIME informa al cerrar una verificacion.
  ///
  /// `null` si no vinieron o no eran un objeto. Hoy el puente del backend no
  /// los reenvia: ver `docs/backend-api.md`.
  final SaimeBiographicDataDto? biographicData;
```

3. En `SaimeTransactionDtoMapper.toEntity()`, sumar `identity: biographicData?.toEntity(),`.

4. Al final del archivo:

```dart
/// Bloque `biographicData` de una transaccion de SAIME.
///
/// Escrito a mano y tolerante por la misma razon que [SaimeTransactionDto]:
/// un bloque ausente, `"None"` o con un campo de otro tipo no puede tumbar
/// una prueba de vida que ya salio aprobada. Lo que no se entiende queda en
/// `null` y la persona lo completa en "Confirma tus datos".
@immutable
class SaimeBiographicDataDto {
  /// Crea el DTO.
  const SaimeBiographicDataDto({
    this.firstName,
    this.secondName,
    this.firstSurname,
    this.secondSurname,
    this.gender,
    this.birthDate,
    this.civilState,
  });

  /// Lee el bloque, o devuelve `null` si no es un objeto JSON.
  static SaimeBiographicDataDto? tryFromJson(Object? json) {
    if (json is! Map) return null;

    String? text(String key) {
      final value = json[key];
      return value is String ? value : null;
    }

    return SaimeBiographicDataDto(
      firstName: text('firstName'),
      secondName: text('secondName'),
      firstSurname: text('firstSurname'),
      secondSurname: text('secondSurname'),
      gender: text('gender'),
      birthDate: text('birthDate'),
      civilState: text('civilState'),
    );
  }

  /// Primer nombre.
  final String? firstName;

  /// Segundo nombre.
  final String? secondName;

  /// Primer apellido.
  final String? firstSurname;

  /// Segundo apellido.
  final String? secondSurname;

  /// `Male` o `Female`.
  final String? gender;

  /// Fecha `yyyy-MM-dd`. Puede venir imposible: la documentacion de SAIME
  /// trae `1980-02-30`.
  final String? birthDate;

  /// `Single`, `Married`, `Widowed` o `Divorced`.
  final String? civilState;
}

/// Conversion de [SaimeBiographicDataDto] al modelo de negocio.
extension SaimeBiographicDataDtoMapper on SaimeBiographicDataDto {
  /// Devuelve la identidad, o `null` si SAIME no informo nada utilizable.
  SaimeIdentity? toEntity() {
    final identity = SaimeIdentity(
      givenNames: _joinNames([firstName, secondName]),
      surnames: _joinNames([firstSurname, secondSurname]),
      birthDate: _strictDate(birthDate),
      sex: _sexOf(gender),
      maritalStatusCode: _maritalStatusOf(civilState),
    );
    return identity == const SaimeIdentity() ? null : identity;
  }
}

String? _joinNames(List<String?> parts) {
  final joined = parts
      .map((part) => part?.trim() ?? '')
      .where((part) => part.isNotEmpty)
      .join(' ')
      .toUpperCase();
  return joined.isEmpty ? null : joined;
}

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// `yyyy-MM-dd` que ademas exista. `DateTime.parse('1980-02-30')` devuelve
/// el 1 de marzo sin avisar; aca eso es `null`.
DateTime? _strictDate(String? value) {
  final match = _isoDate.firstMatch(value?.trim() ?? '');
  if (match == null) return null;

  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  final exists = date.year == year && date.month == month && date.day == day;
  return exists ? date : null;
}

/// Mayusculas y solo letras: el proveedor ya demostro cambiar el formato de
/// sus enumerados entre ambientes.
String _key(String? value) =>
    (value ?? '').toUpperCase().replaceAll(RegExp('[^A-Z]'), '');

Sex? _sexOf(String? gender) => switch (_key(gender)) {
  'MALE' || 'MASCULINO' => Sex.male,
  'FEMALE' || 'FEMENINO' => Sex.female,
  _ => null,
};

/// Codigo del catalogo `estados-civiles` (verificado en dev el 2026-10-15).
String? _maritalStatusOf(String? civilState) => switch (_key(civilState)) {
  'SINGLE' || 'SOLTERO' || 'SOLTERA' => '1',
  'MARRIED' || 'CASADO' || 'CASADA' => '2',
  'WIDOWED' || 'VIUDO' || 'VIUDA' => '3',
  'DIVORCED' || 'DIVORCIADO' || 'DIVORCIADA' => '4',
  _ => null,
};
```

- [ ] **Step 7: Generar código**

Run: `make gen`
Expected: genera `saime_identity.freezed.dart` sin errores. El aviso de "analyzer 3.11 más viejo que el SDK" es esperado.

- [ ] **Step 8: Correr los tests**

Run: `fvm flutter test test/features/onboarding/data/saime_dtos_test.dart test/features/onboarding/domain/face_verification_test.dart test/features/onboarding/data/identity_verification_repository_impl_test.dart`
Expected: PASS.

- [ ] **Step 9: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding/domain/entities/sex.dart \
        lib/features/onboarding/domain/entities/saime_identity.dart \
        lib/features/onboarding/domain/entities/saime_identity.freezed.dart \
        lib/features/onboarding/domain/entities/face_verification.dart \
        lib/features/onboarding/data/dtos/saime_dtos.dart \
        test/features/onboarding/data/saime_dtos_test.dart
git commit -m "feat(onboarding): read SAIME biographic data when it arrives

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

### Task 2: Entregar la verificación aprobada desde la captura

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/liveness_screens.dart` (clase `LivenessCaptureScreen` y `_resolveOutcome`)
- Test: `test/features/onboarding/presentation/liveness_integration_test.dart`

**Interfaces:**
- Consumes: `FaceVerification.identity` (Task 1).
- Produces: `LivenessCaptureScreen({ValueChanged<FaceVerification>? onVerified})`, llamado solo con `isApproved` y **antes** de `onOutcome`.

- [ ] **Step 1: Escribir los tests que fallan**

En `liveness_integration_test.dart`:

1. Importar `saime_identity.dart` y `sex.dart`.
2. Sumar a `_verificacion` el parámetro `SaimeIdentity? identity` y pasarlo como `identity: identity`.
3. Sumar a `pumpScreen` el parámetro `ValueChanged<FaceVerification>? onVerified` y pasarlo a `LivenessCaptureScreen(onVerified: onVerified, …)`.
4. Agregar al final de `main`:

```dart
  testWidgets('la verificacion aprobada se entrega antes del desenlace', (
    tester,
  ) async {
    const identity = SaimeIdentity(givenNames: 'PEDRO', sex: Sex.male);
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'Closed', result: 'Verified', identity: identity),
      ),
    );
    final events = <String>[];
    FaceVerification? received;

    await pumpScreen(
      tester,
      runtime: _FakeRuntimeEnvironmentService(isVirtual: false),
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      bypassEnabled: false,
      onVerified: (verification) {
        received = verification;
        events.add('verified');
      },
      onOutcome: (value) => events.add('outcome:${value.name}'),
    );

    expect(events, ['verified', 'outcome:success']);
    expect(received?.identity, identity);
  });

  testWidgets('una verificacion rechazada no se entrega', (tester) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async =>
          Success(_verificacion(status: 'Closed', result: 'NotVerified')),
    );
    FaceVerification? received;

    await pumpScreen(
      tester,
      runtime: _FakeRuntimeEnvironmentService(isVirtual: false),
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      bypassEnabled: false,
      onVerified: (verification) => received = verification,
      onOutcome: (_) {},
    );

    expect(received, isNull);
  });

  testWidgets('el atajo del emulador no inventa una verificacion', (
    tester,
  ) async {
    FaceVerification? received;

    await pumpScreen(
      tester,
      runtime: _FakeRuntimeEnvironmentService(isVirtual: true),
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      bypassEnabled: true,
      onVerified: (verification) => received = verification,
      onOutcome: (_) {},
    );

    expect(received, isNull);
  });
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/features/onboarding/presentation/liveness_integration_test.dart`
Expected: FAIL de compilación (`onVerified` no existe).

- [ ] **Step 3: Implementar**

En `LivenessCaptureScreen`, sumar `this.onVerified,` al constructor y el campo:

```dart
  /// Se llama con la verificacion aprobada, justo antes de [onOutcome].
  ///
  /// Va aparte de [onOutcome] porque solo el camino aprobado trae datos de
  /// SAIME, y el atajo del emulador aprueba sin verificacion real: ahi no se
  /// llama.
  final ValueChanged<FaceVerification>? onVerified;
```

En `_resolveOutcome`, dentro de `if (!value.isPending) {`, reemplazar la llamada a `widget.onOutcome(...)` por:

```dart
            if (value.isApproved) widget.onVerified?.call(value);
            widget.onOutcome(
              value.isApproved
                  ? LivenessOutcome.success
                  : LivenessOutcome.failed,
            );
```

- [ ] **Step 4: Correr los tests**

Run: `fvm flutter test test/features/onboarding/presentation/liveness_integration_test.dart`
Expected: PASS (los existentes y los 3 nuevos).

- [ ] **Step 5: Cierre de fase 1**

Run: `fvm flutter analyze` → `No issues found!`
Mostrar a Ezequiel la salida real de `analyze` y de los tests de Tasks 1 y 2, y **parar hasta su revisión**.

- [ ] **Step 6: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding/presentation/screens/liveness_screens.dart \
        test/features/onboarding/presentation/liveness_integration_test.dart
git commit -m "feat(onboarding): hand the approved SAIME verification to the router

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

## Fase 2 — Abrir el expediente

### Task 3: Búsqueda y apertura en el padrón

**Files:**
- Create: `lib/features/onboarding/domain/entities/new_taxpayer_applicant.dart`
- Create: `lib/features/onboarding/domain/entities/file_opening.dart`
- Create: `lib/features/onboarding/domain/preregistration_repository.dart`
- Create: `lib/features/onboarding/data/dtos/preregistration_dtos.dart`
- Create: `lib/features/onboarding/data/preregistration_mapper.dart`
- Create: `lib/features/onboarding/data/preregistration_repository_impl.dart`
- Modify: `lib/features/onboarding/data/inscription_api.dart`
- Modify: `lib/features/onboarding/presentation/inscription_providers.dart`
- Test: `test/features/onboarding/domain/new_taxpayer_applicant_test.dart`
- Test: `test/features/onboarding/data/preregistration_repository_impl_test.dart`

**Interfaces:**
- Consumes: `Sex` (Task 1); `PreregistrationSearchDto` (existente).
- Produces:
  - `NewTaxpayerApplicant({required String nationalId, required String givenNames, required String surnames, required DateTime birthDate, required Sex sex, required String maritalStatusCode, required String email})`, con `static DateTime minimumBirthDate`, `static bool acceptsBirthDate(DateTime)` y `String get fullName`.
  - `FileOpening.opened(int id)` = `FileOpened`, `.resumed(int id)` = `FileResumed`, `.alreadyRegistered()` = `AlreadyRegistered`, `.emailTaken()` = `EmailTaken`; `int? get fileId`.
  - `PreregistrationRepository.openNaturalPersonFile(NewTaxpayerApplicant) → Future<Result<FileOpening>>`.
  - `InscriptionApi.searchByApplicant(PreregistrationSearchRequestDto) → Future<PreregistrationSearchDto>` e `InscriptionApi.openPreregistration(OpenPreregistrationRequestDto) → Future<CreatedResourceDto>`.
  - `preregistrationRepositoryProvider`.

- [ ] **Step 1: Escribir los tests que fallan**

`test/features/onboarding/domain/new_taxpayer_applicant_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

void main() {
  test('el padron acepta desde el 1 de enero de 1980', () {
    expect(NewTaxpayerApplicant.acceptsBirthDate(DateTime(1980)), isTrue);
    expect(
      NewTaxpayerApplicant.acceptsBirthDate(DateTime(1979, 12, 31)),
      isFalse,
    );
  });

  test('el nombre completo une nombres y apellidos', () {
    final applicant = NewTaxpayerApplicant(
      nationalId: 'V12345678',
      givenNames: 'PEDRO JOSE',
      surnames: 'CASTILLO ROJAS',
      birthDate: DateTime(1985, 2, 20),
      sex: Sex.male,
      maritalStatusCode: '2',
      email: 'pedro@example.com',
    );

    expect(applicant.fullName, 'PEDRO JOSE CASTILLO ROJAS');
  });
}
```

`test/features/onboarding/data/preregistration_repository_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/dtos/preregistration_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/preregistration_mapper.dart';
import 'package:seniat/features/onboarding/data/preregistration_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/file_opening.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

class _MockApi extends Mock implements InscriptionApi {}

/// Con espacios y minusculas a proposito: el mapeo los normaliza.
final _applicant = NewTaxpayerApplicant(
  nationalId: 'V12345678',
  givenNames: ' Pedro Jose ',
  surnames: 'castillo rojas',
  birthDate: DateTime(1985, 2, 20),
  sex: Sex.male,
  maritalStatusCode: '2',
  email: ' pedro@example.com ',
);

DioException _badRequest(String message) {
  final options = RequestOptions(path: '/api/v1/inscripciones/busqueda');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: 400,
      data: {'message': message, 'status': 400},
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(_applicant.toSearchRequest());
    registerFallbackValue(_applicant.toOpenRequest());
  });

  late _MockApi api;
  late ApiPreregistrationRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiPreregistrationRepository(api);
  });

  void searchAnswers(PreregistrationSearchDto dto) =>
      when(() => api.searchByApplicant(any())).thenAnswer((_) async => dto);

  void openAnswers(int id) =>
      when(() => api.openPreregistration(any())).thenAnswer(
        (_) async =>
            CreatedResourceDto(id: id, path: '/api/v1/inscripciones/$id'),
      );

  test('la busqueda viaja con los datos de la persona', () async {
    searchAnswers(const PreregistrationSearchDto(puedeInscribir: true));
    openAnswers(86252718);

    await repository.openNaturalPersonFile(_applicant);

    final body =
        verify(() => api.searchByApplicant(captureAny())).captured.single
            as PreregistrationSearchRequestDto;
    expect(body.toJson(), {
      'type': 'NATURAL_PERSON',
      'personhoodCode': '1',
      'nationalId': 'V12345678',
      'firstName': 'PEDRO JOSE',
      'lastName': 'CASTILLO ROJAS',
      'email': 'pedro@example.com',
      'birthOrIncorporationDate': '1985-02-20',
      'domiciled': true,
    });
  });

  test('puede inscribir: abre con el cuerpo exacto del 04', () async {
    searchAnswers(const PreregistrationSearchDto(puedeInscribir: true));
    openAnswers(86252718);

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.valueOrNull, const FileOpening.opened(86252718));
    final body =
        verify(() => api.openPreregistration(captureAny())).captured.single
            as OpenPreregistrationRequestDto;
    expect(body.toJson(), {
      'tipo': 'NATURAL_PERSON',
      'personalidad': '1',
      'documentoIdentidad': 'V12345678',
      'nombre': 'PEDRO JOSE',
      'apellido': 'CASTILLO ROJAS',
      'correo': 'pedro@example.com',
      'fechaNacimientoOConstitucion': '1985-02-20',
      'domiciliado': true,
      'tieneLocalPrincipal': false,
      // Sin professionCode: SAIME no la trae y el backend acepta su ausencia.
      'personaNatural': {'sex': 'M', 'maritalStatusCode': '2'},
      'clasificacion': {
        'nationalityCode': 'VE',
        'taxpayerTypeCode': '00',
        'taxpayerClassCode': '00',
        'informationOrigin': '01',
        'withholdingAgent': 'N',
        'specialTaxpayer': 'N',
        'fiscalYearEndMonth': 12,
        'registryOfficeCode': '0001',
      },
    });
  });

  test('preinscrito: retoma ese expediente sin abrir otro', () async {
    searchAnswers(
      const PreregistrationSearchDto(
        yaPreinscrito: true,
        expedienteId: 78503594,
      ),
    );

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.valueOrNull, const FileOpening.resumed(78503594));
    verifyNever(() => api.openPreregistration(any()));
  });

  test('inscrito gana aunque tambien tenga expediente', () async {
    // Es lo que devolvio dev para V12345678 el 2026-10-15.
    searchAnswers(
      const PreregistrationSearchDto(
        yaInscrito: true,
        contribuyenteId: 9951632,
        yaPreinscrito: true,
        expedienteId: 78503594,
      ),
    );

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.valueOrNull, const FileOpening.alreadyRegistered());
    verifyNever(() => api.openPreregistration(any()));
  });

  test('una busqueda que no decide no abre nada', () async {
    searchAnswers(const PreregistrationSearchDto());

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.failureOrNull, isA<UnknownFailure>());
    verifyNever(() => api.openPreregistration(any()));
  });

  test('el correo ocupado es un desenlace, no un error', () async {
    when(() => api.searchByApplicant(any())).thenThrow(
      _badRequest(
        'El correo electronico ya esta asociado a otro contribuyente.',
      ),
    );

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.valueOrNull, const FileOpening.emailTaken());
  });

  test('otro 400 sale con el mensaje del backend', () async {
    searchAnswers(const PreregistrationSearchDto(puedeInscribir: true));
    when(
      () => api.openPreregistration(any()),
    ).thenThrow(_badRequest('Debe indicar la fecha de nacimiento.'));

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.failureOrNull, isA<ValidationFailure>());
    expect(
      result.failureOrNull?.message,
      'Debe indicar la fecha de nacimiento.',
    );
  });

  test('si la busqueda falla, no se abre', () async {
    when(() => api.searchByApplicant(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/inscripciones/busqueda'),
        type: DioExceptionType.connectionError,
      ),
    );

    final result = await repository.openNaturalPersonFile(_applicant);

    expect(result.failureOrNull, isA<Failure>());
    verifyNever(() => api.openPreregistration(any()));
  });

  test('la demo abre sin tocar la red', () async {
    final result = await const FakePreregistrationRepository(
      latency: Duration.zero,
    ).openNaturalPersonFile(_applicant);

    expect(
      result.valueOrNull,
      const FileOpening.opened(FakePreregistrationRepository.demoFileId),
    );
  });
}
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/features/onboarding/domain/new_taxpayer_applicant_test.dart test/features/onboarding/data/preregistration_repository_impl_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 3: Entidades y repositorio abstracto (domain)**

`lib/features/onboarding/domain/entities/new_taxpayer_applicant.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

part 'new_taxpayer_applicant.freezed.dart';

/// Los datos con los que "soy nuevo" abre su expediente en el padron.
///
/// Es lo que la persona confirmo en "Confirma tus datos": lo que informo
/// SAIME mas lo que ella completo. Todo es obligatorio porque el expediente
/// no se abre a medias.
@freezed
abstract class NewTaxpayerApplicant with _$NewTaxpayerApplicant {
  /// Crea el solicitante.
  const factory NewTaxpayerApplicant({
    /// Cedula con su letra y sin guion: `V12345678`.
    required String nationalId,

    /// Nombres.
    required String givenNames,

    /// Apellidos.
    required String surnames,

    /// Fecha de nacimiento, sin hora.
    required DateTime birthDate,

    /// Sexo.
    required Sex sex,

    /// Codigo del catalogo `estados-civiles`.
    required String maritalStatusCode,

    /// Correo confirmado en el paso 2.
    required String email,
  }) = _NewTaxpayerApplicant;

  const NewTaxpayerApplicant._();

  /// La fecha de nacimiento mas antigua que acepta el padron.
  ///
  /// No es una regla del SENIAT sino un `CHECK` de la tabla heredada
  /// `APPSTEMP.T_CONTRIBUYENTE`, y su rechazo no llega como mensaje legible.
  /// Por eso se valida aca, antes de enviar.
  static final minimumBirthDate = DateTime(1980);

  /// `true` si el padron acepta [date] como fecha de nacimiento.
  static bool acceptsBirthDate(DateTime date) =>
      !date.isBefore(minimumBirthDate);

  /// Nombre completo, como lo muestran las pantallas compartidas.
  String get fullName => '$givenNames $surnames';
}
```

`lib/features/onboarding/domain/entities/file_opening.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'file_opening.freezed.dart';

/// Como termino el intento de abrir el expediente de "soy nuevo".
///
/// Son desenlaces de negocio, no errores: los fallos de red o del servidor
/// viajan como `Failure` en el `Result` que envuelve a este tipo.
@freezed
sealed class FileOpening with _$FileOpening {
  /// Se abrio un expediente nuevo con este [id].
  const factory FileOpening.opened(int id) = FileOpened;

  /// La cedula ya tenia un expediente a medias y se retoma ese [id].
  const factory FileOpening.resumed(int id) = FileResumed;

  /// La cedula ya esta inscrita en el RIF: no corresponde abrir otro.
  const factory FileOpening.alreadyRegistered() = AlreadyRegistered;

  /// El correo ya es de otro contribuyente.
  const factory FileOpening.emailTaken() = EmailTaken;

  const FileOpening._();

  /// Id del expediente con el que seguir, o `null` si no hay ninguno.
  int? get fileId => switch (this) {
    FileOpened(:final id) || FileResumed(:final id) => id,
    AlreadyRegistered() || EmailTaken() => null,
  };
}
```

`lib/features/onboarding/domain/preregistration_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/file_opening.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';

/// Apertura del expediente temporal de "soy nuevo" en el padron.
// Un solo metodo a proposito: la interfaz existe para cambiar la fuente real
// por la de `USE_FAKE_AUTH` y por fakes en los tests.
// ignore: one_member_abstracts
abstract interface class PreregistrationRepository {
  /// Abre el expediente de [applicant], o retoma el que ya tiene.
  Future<Result<FileOpening>> openNaturalPersonFile(
    NewTaxpayerApplicant applicant,
  );
}
```

- [ ] **Step 4: DTOs de la búsqueda y la apertura**

`lib/features/onboarding/data/dtos/preregistration_dtos.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

/// Cuerpo de `POST /api/v1/inscripciones/busqueda`.
///
/// Los nombres van en ingles porque esta busqueda comparte contrato con el
/// alta del SAREN; la apertura, en cambio, va en espanol. Escrito a mano,
/// como los demas cuerpos de escritura.
@immutable
class PreregistrationSearchRequestDto {
  /// Crea el cuerpo.
  const PreregistrationSearchRequestDto({
    required this.type,
    required this.personhoodCode,
    required this.nationalId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.birthOrIncorporationDate,
    required this.domiciled,
  });

  /// Tipologia: `NATURAL_PERSON`.
  final String type;

  /// Personalidad: `1` para venezolano.
  final String personhoodCode;

  /// Cedula con su letra: `V12345678`.
  final String nationalId;

  /// Nombres.
  final String firstName;

  /// Apellidos.
  final String lastName;

  /// Correo. Sin el, el backend responde "correo ya asociado" (ver
  /// `docs/backend-api.md`).
  final String email;

  /// Fecha `yyyy-MM-dd`.
  final String birthOrIncorporationDate;

  /// Siempre `true` para la persona natural residente.
  final bool domiciled;

  /// Serializa.
  Map<String, dynamic> toJson() => {
    'type': type,
    'personhoodCode': personhoodCode,
    'nationalId': nationalId,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'birthOrIncorporationDate': birthOrIncorporationDate,
    'domiciled': domiciled,
  };
}

/// Bloque `personaNatural` de la apertura.
@immutable
class PreregistrationNaturalPersonDto {
  /// Crea el bloque.
  const PreregistrationNaturalPersonDto({
    required this.sex,
    required this.maritalStatusCode,
  });

  /// `M` o `F`.
  final String sex;

  /// Codigo del catalogo `estados-civiles`.
  final String maritalStatusCode;

  /// Serializa. **Omite `professionCode`**: SAIME no la trae y el backend
  /// acepta su ausencia.
  Map<String, dynamic> toJson() => {
    'sex': sex,
    'maritalStatusCode': maritalStatusCode,
  };
}

/// Bloque `clasificacion` de la apertura.
@immutable
class PreregistrationClassificationDto {
  /// Crea el bloque.
  const PreregistrationClassificationDto({
    required this.nationalityCode,
    required this.taxpayerTypeCode,
    required this.taxpayerClassCode,
    required this.informationOrigin,
    required this.withholdingAgent,
    required this.specialTaxpayer,
    required this.fiscalYearEndMonth,
    required this.registryOfficeCode,
  });

  /// Dos letras: `VE`.
  final String nationalityCode;

  /// Dos digitos.
  final String taxpayerTypeCode;

  /// Dos digitos.
  final String taxpayerClassCode;

  /// Dos digitos.
  final String informationOrigin;

  /// `S` o `N`.
  final String withholdingAgent;

  /// `S` o `N`.
  final String specialTaxpayer;

  /// Mes de cierre del ejercicio, de 1 a 12.
  final int fiscalYearEndMonth;

  /// Codigo de oficina de registro.
  final String registryOfficeCode;

  /// Serializa.
  Map<String, dynamic> toJson() => {
    'nationalityCode': nationalityCode,
    'taxpayerTypeCode': taxpayerTypeCode,
    'taxpayerClassCode': taxpayerClassCode,
    'informationOrigin': informationOrigin,
    'withholdingAgent': withholdingAgent,
    'specialTaxpayer': specialTaxpayer,
    'fiscalYearEndMonth': fiscalYearEndMonth,
    'registryOfficeCode': registryOfficeCode,
  };
}

/// Cuerpo de `POST /api/v1/inscripciones` para una persona natural.
@immutable
class OpenPreregistrationRequestDto {
  /// Crea el cuerpo.
  const OpenPreregistrationRequestDto({
    required this.tipo,
    required this.personalidad,
    required this.documentoIdentidad,
    required this.nombre,
    required this.apellido,
    required this.correo,
    required this.fechaNacimientoOConstitucion,
    required this.domiciliado,
    required this.tieneLocalPrincipal,
    required this.personaNatural,
    required this.clasificacion,
  });

  /// Tipologia: `NATURAL_PERSON`.
  final String tipo;

  /// Personalidad: `1` para venezolano.
  final String personalidad;

  /// Cedula con su letra: `V12345678`.
  final String documentoIdentidad;

  /// Nombres.
  final String nombre;

  /// Apellidos.
  final String apellido;

  /// Correo. El backend comprueba que no sea de otro contribuyente.
  final String correo;

  /// Fecha `yyyy-MM-dd`, no anterior al 01/01/1980.
  final String fechaNacimientoOConstitucion;

  /// Obligatorio: ausente no es `false` para el backend, es un 400.
  final bool domiciliado;

  /// `false`: activa la rama de firma personal si fuera `true`.
  final bool tieneLocalPrincipal;

  /// Sexo y estado civil.
  final PreregistrationNaturalPersonDto personaNatural;

  /// Clasificacion. Se envia siempre: el backend la lee sin chequear `null`.
  final PreregistrationClassificationDto clasificacion;

  /// Serializa.
  Map<String, dynamic> toJson() => {
    'tipo': tipo,
    'personalidad': personalidad,
    'documentoIdentidad': documentoIdentidad,
    'nombre': nombre,
    'apellido': apellido,
    'correo': correo,
    'fechaNacimientoOConstitucion': fechaNacimientoOConstitucion,
    'domiciliado': domiciliado,
    'tieneLocalPrincipal': tieneLocalPrincipal,
    'personaNatural': personaNatural.toJson(),
    'clasificacion': clasificacion.toJson(),
  };
}

/// Respuesta `201` de una alta del canal asistido.
@immutable
class CreatedResourceDto {
  /// Crea la respuesta.
  const CreatedResourceDto({required this.id, this.path});

  /// Deserializa. El `id` es indispensable: sin el no hay expediente.
  factory CreatedResourceDto.fromJson(Map<String, dynamic> json) =>
      CreatedResourceDto(
        id: (json['id'] as num).toInt(),
        path: json['ruta'] as String?,
      );

  /// Id del recurso creado.
  final int id;

  /// Ruta del recurso (`ruta` en el JSON).
  final String? path;
}
```

- [ ] **Step 5: Mapeo de la entity a los cuerpos**

`lib/features/onboarding/data/preregistration_mapper.dart`:

```dart
import 'package:seniat/features/onboarding/data/dtos/preregistration_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';

/// Tipologia de la persona natural residente.
const _naturalPersonType = 'NATURAL_PERSON';

/// Personalidad del venezolano con cedula. Esta fase solo inscribe `V`.
const _venezuelanPersonhood = '1';

/// Clasificacion fija de la persona natural que se inscribe desde la app.
///
/// Son los valores del ejemplo del backend ("04 abrir expediente
/// (natural)"): la app no tiene de donde sacarlos y el backend los lee sin
/// chequear `null`, asi que viajan siempre. A confirmar con backend,
/// principalmente `informationOrigin`, que podria distinguir el canal. Ver
/// `docs/backend-api.md`.
const venezuelanResidentClassification = PreregistrationClassificationDto(
  nationalityCode: 'VE',
  taxpayerTypeCode: '00',
  taxpayerClassCode: '00',
  informationOrigin: '01',
  withholdingAgent: 'N',
  specialTaxpayer: 'N',
  fiscalYearEndMonth: 12,
  registryOfficeCode: '0001',
);

/// Cuerpos de la busqueda y la apertura a partir del solicitante.
extension NewTaxpayerApplicantRequests on NewTaxpayerApplicant {
  /// Cuerpo de `POST /api/v1/inscripciones/busqueda`.
  PreregistrationSearchRequestDto toSearchRequest() =>
      PreregistrationSearchRequestDto(
        type: _naturalPersonType,
        personhoodCode: _venezuelanPersonhood,
        nationalId: nationalId,
        firstName: _upper(givenNames),
        lastName: _upper(surnames),
        email: email.trim(),
        birthOrIncorporationDate: _isoDate(birthDate),
        domiciled: true,
      );

  /// Cuerpo de `POST /api/v1/inscripciones`.
  OpenPreregistrationRequestDto toOpenRequest() =>
      OpenPreregistrationRequestDto(
        tipo: _naturalPersonType,
        personalidad: _venezuelanPersonhood,
        documentoIdentidad: nationalId,
        nombre: _upper(givenNames),
        apellido: _upper(surnames),
        correo: email.trim(),
        fechaNacimientoOConstitucion: _isoDate(birthDate),
        domiciliado: true,
        tieneLocalPrincipal: false,
        personaNatural: PreregistrationNaturalPersonDto(
          sex: sex.code,
          maritalStatusCode: maritalStatusCode,
        ),
        clasificacion: venezuelanResidentClassification,
      );
}

/// El padron guarda los nombres en mayusculas.
String _upper(String value) => value.trim().toUpperCase();

String _isoDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-'
      '${two(date.month)}-${two(date.day)}';
}
```

- [ ] **Step 6: Endpoints en `InscriptionApi`**

En `lib/features/onboarding/data/inscription_api.dart`:

1. Agregar imports:

```dart
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/preregistration_dtos.dart';
```

2. Borrar las dos líneas de comentario que justificaban un solo método (`// Un solo metodo: ver la nota de \`CatalogApi\`.` y `// ignore: one_member_abstracts`), y actualizar el dartdoc de la clase a: `/// Padron temporal que usa el onboarding: busqueda y apertura. Anonima en el borde.` (cortando a 80 columnas).

3. Después de `searchByPreviousRif`:

```dart
  /// `POST /api/v1/inscripciones/busqueda`: si la persona ya esta inscrita,
  /// preinscrita o puede inscribirse. No escribe nada.
  @POST('/api/v1/inscripciones/busqueda')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<PreregistrationSearchDto> searchByApplicant(
    @Body() PreregistrationSearchRequestDto body,
  );

  /// `POST /api/v1/inscripciones`: abre el expediente temporal.
  ///
  /// Nunca se reintenta: repetirlo abre un segundo expediente, porque el
  /// backend no detecta duplicados en la apertura.
  @POST('/api/v1/inscripciones')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<CreatedResourceDto> openPreregistration(
    @Body() OpenPreregistrationRequestDto body,
  );
```

- [ ] **Step 7: Repositorio real y de demo**

`lib/features/onboarding/data/preregistration_repository_impl.dart`:

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/preregistration_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/file_opening.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';
import 'package:seniat/features/onboarding/domain/preregistration_repository.dart';

/// Abre el expediente de "soy nuevo" en el padron, o retoma el que ya tiene.
///
/// Coordina dos llamadas, y por eso tiene logica propia: la apertura
/// (`POST /inscripciones`) **no detecta duplicados** —la documentacion
/// promete un 409 que el codigo no implementa—, asi que antes se pregunta
/// con la busqueda (`POST /busqueda`), que no escribe.
class ApiPreregistrationRepository implements PreregistrationRepository {
  /// Crea el repositorio sobre [_api].
  const ApiPreregistrationRepository(this._api);

  final InscriptionApi _api;

  /// Mensaje cuando la busqueda no permite decidir.
  static const inconclusiveSearchMessage =
      'No pudimos confirmar tu situación en el registro. Intenta de nuevo.';

  @override
  Future<Result<FileOpening>> openNaturalPersonFile(
    NewTaxpayerApplicant applicant,
  ) async {
    try {
      final search = await _api.searchByApplicant(applicant.toSearchRequest());

      // Quien ya tiene RIF no abre otra inscripcion, aunque tenga ademas un
      // expediente a medias: el cierre la rechazaria por duplicada. Es al
      // reves que en el usuario existente, donde el expediente es donde
      // escribir.
      if (search.yaInscrito) {
        return const Success(FileOpening.alreadyRegistered());
      }
      final existing = search.expedienteId;
      if (search.yaPreinscrito && existing != null) {
        return Success(FileOpening.resumed(existing));
      }
      if (!search.puedeInscribir) {
        return const Error(UnknownFailure(message: inconclusiveSearchMessage));
      }

      final created = await _api.openPreregistration(
        applicant.toOpenRequest(),
      );
      return Success(FileOpening.opened(created.id));
    } on DioException catch (exception) {
      final failure = failureFrom(exception);
      if (failure is ValidationFailure && _isEmailTaken(failure.message)) {
        return const Success(FileOpening.emailTaken());
      }
      return Error(failure);
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// El backend no da un codigo para el correo ocupado, solo el texto
  /// "El correo electronico ya esta asociado a otro contribuyente.". Se
  /// reconoce por la palabra, como los 400 de SAIME en
  /// `IdentityVerificationRepositoryImpl`. Si cambia el texto, lo peor que
  /// pasa es que se muestre el mensaje del backend sin ofrecer cambiar el
  /// correo.
  static bool _isEmailTaken(String message) =>
      message.toLowerCase().contains('correo');
}

/// Apertura de demo para `USE_FAKE_AUTH`: no toca el padron.
class FakePreregistrationRepository implements PreregistrationRepository {
  /// Crea la fuente con [latency] simulada.
  const FakePreregistrationRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Id del expediente de demo.
  static const demoFileId = 1;

  /// Demora simulada de la red.
  final Duration latency;

  @override
  Future<Result<FileOpening>> openNaturalPersonFile(
    NewTaxpayerApplicant applicant,
  ) async {
    // Sin latencia no se crea timer: ver `FakeRegistryRepository`.
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return const Success(FileOpening.opened(demoFileId));
  }
}
```

- [ ] **Step 8: Provider**

En `lib/features/onboarding/presentation/inscription_providers.dart`, importar `preregistration_repository_impl.dart` y `preregistration_repository.dart`, y agregar:

```dart
/// Apertura del expediente de "soy nuevo", real o de demo segun el flavor.
@Riverpod(keepAlive: true)
PreregistrationRepository preregistrationRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const FakePreregistrationRepository()
    : ApiPreregistrationRepository(ref.watch(inscriptionApiProvider));
```

- [ ] **Step 9: Generar código y correr los tests**

Run: `make gen`
Run: `fvm flutter test test/features/onboarding/domain/new_taxpayer_applicant_test.dart test/features/onboarding/data/preregistration_repository_impl_test.dart test/features/onboarding/data/registry_repository_impl_test.dart`
Expected: PASS.

- [ ] **Step 10: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding test/features/onboarding
git commit -m "feat(onboarding): open or resume the new person's registry file

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

### Task 4: Catálogo de estado civil

**Files:**
- Create: `lib/features/onboarding/domain/marital_status_catalog.dart`
- Create: `lib/features/onboarding/data/marital_status_catalog_impl.dart`
- Modify: `lib/features/onboarding/presentation/inscription_providers.dart`
- Test: `test/features/onboarding/data/marital_status_catalog_impl_test.dart`

**Interfaces:**
- Consumes: `CatalogApi`, `catalogApiProvider`, `CatalogEntryDto.toEntity()`, `CatalogOption` (de `core/taxpayer/`).
- Produces: `MaritalStatusCatalog.maritalStatuses() → Future<Result<List<CatalogOption>>>` (códigos `1`–`5`, ordenados); `maritalStatusCatalogProvider`.

- [ ] **Step 1: Escribir el test que falla**

`test/features/onboarding/data/marital_status_catalog_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/data/marital_status_catalog_impl.dart';

class _MockCatalogApi extends Mock implements CatalogApi {}

/// `GET /api/v1/catalogos/estados-civiles` tal como respondio dev el
/// 2026-10-15, en el mismo orden.
const _devEntries = [
  CatalogEntryDto(codigo: '2', descripcion: 'CASADO', terminal: true),
  CatalogEntryDto(codigo: '5', descripcion: 'CONCUBINATO', terminal: true),
  CatalogEntryDto(codigo: '4', descripcion: 'DIVORCIADO', terminal: true),
  CatalogEntryDto(codigo: '9', descripcion: 'NO APLICA', terminal: true),
  CatalogEntryDto(
    codigo: '0',
    descripcion: 'SIN INFORMACIÓN DISPONIBLE',
    terminal: true,
  ),
  CatalogEntryDto(codigo: '1', descripcion: 'SOLTERO', terminal: true),
  CatalogEntryDto(codigo: '3', descripcion: 'VIUDO', terminal: true),
];

void main() {
  late _MockCatalogApi api;

  setUp(() => api = _MockCatalogApi());

  test('ofrece de 1 a 5, en orden, sin "sin informacion" ni "no aplica"',
      () async {
    when(
      () => api.catalog('estados-civiles', const {}),
    ).thenAnswer((_) async => _devEntries);

    final result = await ApiMaritalStatusCatalog(api).maritalStatuses();

    expect(result.valueOrNull, const [
      CatalogOption(code: '1', label: 'SOLTERO'),
      CatalogOption(code: '2', label: 'CASADO'),
      CatalogOption(code: '3', label: 'VIUDO'),
      CatalogOption(code: '4', label: 'DIVORCIADO'),
      CatalogOption(code: '5', label: 'CONCUBINATO'),
    ]);
  });

  test('dos pedidos comparten una sola llamada', () async {
    when(
      () => api.catalog('estados-civiles', const {}),
    ).thenAnswer((_) async => _devEntries);
    final catalog = ApiMaritalStatusCatalog(api);

    await Future.wait([catalog.maritalStatuses(), catalog.maritalStatuses()]);

    verify(() => api.catalog('estados-civiles', const {})).called(1);
  });

  test('un fallo no queda en cache: reintentar vuelve a la red', () async {
    var calls = 0;
    when(() => api.catalog('estados-civiles', const {})).thenAnswer((_) async {
      calls++;
      if (calls == 1) {
        throw DioException(
          requestOptions: RequestOptions(path: '/api/v1/catalogos'),
          type: DioExceptionType.connectionError,
        );
      }
      return _devEntries;
    });
    final catalog = ApiMaritalStatusCatalog(api);

    final first = await catalog.maritalStatuses();
    final second = await catalog.maritalStatuses();

    expect(first.failureOrNull, isA<Failure>());
    expect(second.valueOrNull, hasLength(5));
  });
}
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/features/onboarding/data/marital_status_catalog_impl_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 3: Implementar**

`lib/features/onboarding/domain/marital_status_catalog.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';

/// Estados civiles que la persona puede elegir en "Confirma tus datos".
// Un solo metodo: la interfaz existe para cambiar la fuente en los tests.
// ignore: one_member_abstracts
abstract interface class MaritalStatusCatalog {
  /// Opciones elegibles, ordenadas por codigo.
  Future<Result<List<CatalogOption>>> maritalStatuses();
}
```

`lib/features/onboarding/data/marital_status_catalog_impl.dart`:

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/marital_status_catalog.dart';

/// `GET /api/v1/catalogos/estados-civiles`, con cache en memoria.
///
/// No vive en `AddressCatalogRepository`: el estado civil no es del
/// domicilio. Se cachea la request y se descarta si falla, igual que alla.
class ApiMaritalStatusCatalog implements MaritalStatusCatalog {
  /// Crea el catalogo sobre [_api].
  ApiMaritalStatusCatalog(this._api);

  final CatalogApi _api;
  Future<Result<List<CatalogOption>>>? _request;

  /// "Sin informacion disponible" y "No aplica": existen para que el padron
  /// guarde un vacio, no para que alguien los elija sobre si mismo.
  static const _notSelectable = {'0', '9'};

  @override
  Future<Result<List<CatalogOption>>> maritalStatuses() {
    final cached = _request;
    if (cached != null) return cached;

    final request = _fetch();
    _request = request;
    unawaited(
      request.then((result) {
        if (result is Error && identical(_request, request)) _request = null;
      }),
    );
    return request;
  }

  Future<Result<List<CatalogOption>>> _fetch() async {
    try {
      final entries = await _api.catalog('estados-civiles', const {});
      final options =
          entries
              .map((entry) => entry.toEntity())
              .whereType<CatalogOption>()
              .where((option) => !_notSelectable.contains(option.code))
              .toList()
            ..sort((a, b) => a.code.compareTo(b.code));
      return Success(List.unmodifiable(options));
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
```

En `inscription_providers.dart`, importar `package:seniat/core/taxpayer/taxpayer_providers.dart`, `marital_status_catalog.dart` y `marital_status_catalog_impl.dart`, y agregar:

```dart
/// Estados civiles del padron. Anonimo y real en todos los flavors, como los
/// catalogos del domicilio.
@Riverpod(keepAlive: true)
MaritalStatusCatalog maritalStatusCatalog(Ref ref) =>
    ApiMaritalStatusCatalog(ref.watch(catalogApiProvider));
```

- [ ] **Step 4: Generar código y correr los tests**

Run: `make gen`
Run: `fvm flutter test test/features/onboarding/data/marital_status_catalog_impl_test.dart`
Expected: PASS.

- [ ] **Step 5: Cierre de fase 2**

Run: `fvm flutter analyze` → `No issues found!`
Mostrar la salida real de `analyze` y de los tests de Tasks 3 y 4, y **parar hasta la revisión de Ezequiel**.

- [ ] **Step 6: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding test/features/onboarding
git commit -m "feat(onboarding): load selectable marital statuses from the registry

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

## Fase 3 — Estado, pantalla y router

### Task 5: Estado del flujo

**Files:**
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart` (`OnboardingData`)
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart` (`Onboarding`)
- Test: `test/features/onboarding/presentation/onboarding_notifier_test.dart`

**Interfaces:**
- Consumes: `SaimeIdentity`, `NewTaxpayerApplicant`, `FileOpening`, `preregistrationRepositoryProvider`.
- Produces: `OnboardingData.saimeIdentity` (`SaimeIdentity?`), `.applicant` (`NewTaxpayerApplicant?`), `.preregistrationId` (`int?`); `Onboarding.setSaimeIdentity(SaimeIdentity?)`; `Onboarding.openPreregistration(NewTaxpayerApplicant) → Future<Result<FileOpening>>`.

- [ ] **Step 1: Escribir los tests que fallan**

En `onboarding_notifier_test.dart`, importar `file_opening.dart`, `new_taxpayer_applicant.dart`, `saime_identity.dart`, `sex.dart`, `preregistration_repository.dart` e `inscription_providers.dart` (si no está), y agregar antes de `void main()`:

```dart
/// Apertura que responde lo que el test le pida y recuerda lo recibido.
class _Preregistration implements PreregistrationRepository {
  Result<FileOpening> response = const Success(FileOpening.opened(86252718));
  final received = <NewTaxpayerApplicant>[];

  @override
  Future<Result<FileOpening>> openNaturalPersonFile(
    NewTaxpayerApplicant applicant,
  ) async {
    received.add(applicant);
    return response;
  }
}

final _newApplicant = NewTaxpayerApplicant(
  nationalId: 'V12345678',
  givenNames: 'PEDRO JOSE',
  surnames: 'CASTILLO ROJAS',
  birthDate: DateTime(1985, 2, 20),
  sex: Sex.male,
  maritalStatusCode: '2',
  email: 'pedro@example.com',
);
```

Y dentro de `main`, un grupo nuevo:

```dart
  group('expediente de "soy nuevo"', () {
    late _Preregistration preregistration;

    setUp(() {
      preregistration = _Preregistration();
      container = ProviderContainer(
        overrides: [
          ..._demoWrites(),
          preregistrationRepositoryProvider.overrideWithValue(preregistration),
        ],
      );
      addTearDown(container.dispose);
      notifier().setValidatedIdNumber(nationality: 'V', idNumber: '12345678');
    });

    test('guarda lo que informo SAIME', () {
      const identity = SaimeIdentity(givenNames: 'PEDRO JOSE');

      notifier().setSaimeIdentity(identity);

      expect(data().saimeIdentity, identity);
    });

    test('abrir guarda el id, el solicitante y el nombre real', () async {
      final result = await notifier().openPreregistration(_newApplicant);

      expect(result.valueOrNull, const FileOpening.opened(86252718));
      expect(data().preregistrationId, 86252718);
      expect(data().applicant, _newApplicant);
      expect(data().identity?.fullName, 'PEDRO JOSE CASTILLO ROJAS');
    });

    test('retomar tambien guarda el id', () async {
      preregistration.response = const Success(FileOpening.resumed(78503594));

      await notifier().openPreregistration(_newApplicant);

      expect(data().preregistrationId, 78503594);
    });

    test('ya inscrito, correo ocupado o un fallo no guardan id', () async {
      for (final response in <Result<FileOpening>>[
        const Success(FileOpening.alreadyRegistered()),
        const Success(FileOpening.emailTaken()),
        const Error(UnknownFailure()),
      ]) {
        preregistration.response = response;
        await notifier().openPreregistration(_newApplicant);
        expect(data().preregistrationId, isNull, reason: '$response');
      }
    });

    test('con el expediente abierto no se abre otro', () async {
      await notifier().openPreregistration(_newApplicant);
      notifier().setEmail('otro@example.com');

      final again = await notifier().openPreregistration(
        _newApplicant.copyWith(email: 'otro@example.com'),
      );

      expect(again.valueOrNull, const FileOpening.resumed(86252718));
      expect(preregistration.received, hasLength(1));
    });

    test('reset limpia identidad SAIME, solicitante y expediente', () async {
      notifier().setSaimeIdentity(const SaimeIdentity(givenNames: 'PEDRO'));
      await notifier().openPreregistration(_newApplicant);

      notifier().reset();

      expect(data().saimeIdentity, isNull);
      expect(data().applicant, isNull);
      expect(data().preregistrationId, isNull);
    });
  });
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_notifier_test.dart`
Expected: FAIL de compilación.

- [ ] **Step 3: Campos nuevos en `OnboardingData`**

Importar `new_taxpayer_applicant.dart` y `saime_identity.dart`, y sumar al final del factory, después de `operatingForCompanyRif`:

```dart
    /// Lo que SAIME informo de la persona al aprobar la prueba de vida, en
    /// el camino "soy nuevo". `null` si no informo nada.
    SaimeIdentity? saimeIdentity,

    /// Los datos que la persona confirmo para abrir su expediente.
    NewTaxpayerApplicant? applicant,

    /// Id del expediente temporal abierto o retomado en el padron.
    ///
    /// Es la llave de los pasos siguientes de "soy nuevo": telefono,
    /// domicilio, documentos y cierre cuelgan de
    /// `/api/v1/inscripciones/{id}/...`.
    int? preregistrationId,
```

- [ ] **Step 4: Métodos del notifier**

Importar `file_opening.dart`, `new_taxpayer_applicant.dart` y `saime_identity.dart`. Agregar después de `setCreatedUsername`:

```dart
  /// Guarda lo que SAIME informo al aprobar la prueba de vida.
  void setSaimeIdentity(SaimeIdentity? identity) =>
      state = state.copyWith(saimeIdentity: identity);

  /// Abre el expediente de "soy nuevo" con [applicant], o lo retoma.
  ///
  /// Si ya hay uno abierto en este recorrido no se abre otro: se devuelve
  /// ese mismo como retomado. Pasa al volver de cambiar el correo, y la
  /// apertura no detecta duplicados por si sola.
  ///
  /// El nombre confirmado reemplaza al de demo en la identidad, que es la
  /// que leen las pantallas compartidas del resto del flujo.
  Future<Result<FileOpening>> openPreregistration(
    NewTaxpayerApplicant applicant,
  ) async {
    state = state.copyWith(
      applicant: applicant,
      identity: state.identity?.copyWith(fullName: applicant.fullName),
    );

    final existing = state.preregistrationId;
    if (existing != null) return Success(FileOpening.resumed(existing));

    final result = await ref
        .read(preregistrationRepositoryProvider)
        .openNaturalPersonFile(applicant);
    final fileId = result.valueOrNull?.fileId;
    if (fileId != null) state = state.copyWith(preregistrationId: fileId);
    return result;
  }
```

- [ ] **Step 5: Generar código y correr los tests**

Run: `make gen`
Run: `fvm flutter test test/features/onboarding/presentation/onboarding_notifier_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding test/features/onboarding
git commit -m "feat(onboarding): keep the opened registry file in the flow state

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

### Task 6: Pantalla "Confirma tus datos"

**Files:**
- Create: `lib/features/onboarding/presentation/screens/personal_data_screen.dart`
- Test: `test/features/onboarding/presentation/personal_data_screen_test.dart`
- Modify: `test/features/onboarding/presentation/onboarding_accessibility_test.dart` (mapa `_screens()`)

**Interfaces:**
- Consumes: `SaimeIdentity`, `Sex`, `NewTaxpayerApplicant`, `FileOpening`, `CatalogOption`, `CatalogSelectField`, `AppTextField`, `AppButton`, `InfoBanner`, `OnboardingScaffold`, `OnboardingHeader`, `OnboardingStep.liveness.indicatorWith`.
- Produces: `PersonalDataScreen({required String nationality, required String idNumber, required String email, required Future<Result<List<CatalogOption>>> Function() loadMaritalStatuses, required Future<Result<FileOpening>> Function(NewTaxpayerApplicant) onSubmit, required VoidCallback onOpened, required VoidCallback onChangeEmail, required VoidCallback onGoToLogin, SaimeIdentity? saimeIdentity, NewTaxpayerApplicant? initialApplicant, VoidCallback? onBack})`. Claves: `personal_data_given_names`, `personal_data_surnames`, `personal_data_birth_date`, `personal_data_sex`, `personal_data_marital_status`, `personal_data_submit`, `personal_data_foreigner`, `personal_data_before_1980`, `personal_data_go_to_login`, `personal_data_change_email`.

- [ ] **Step 1: Escribir los tests que fallan**

`test/features/onboarding/presentation/personal_data_screen_test.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/features/onboarding/domain/entities/file_opening.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/presentation/screens/personal_data_screen.dart';

const _maritalStatuses = [
  CatalogOption(code: '1', label: 'SOLTERO'),
  CatalogOption(code: '2', label: 'CASADO'),
  CatalogOption(code: '3', label: 'VIUDO'),
  CatalogOption(code: '4', label: 'DIVORCIADO'),
  CatalogOption(code: '5', label: 'CONCUBINATO'),
];

final _saime = SaimeIdentity(
  givenNames: 'PEDRO JOSE',
  surnames: 'CASTILLO ROJAS',
  birthDate: DateTime(1985, 2, 20),
  sex: Sex.male,
  maritalStatusCode: '2',
);

final _expected = NewTaxpayerApplicant(
  nationalId: 'V12345678',
  givenNames: 'PEDRO JOSE',
  surnames: 'CASTILLO ROJAS',
  birthDate: DateTime(1985, 2, 20),
  sex: Sex.male,
  maritalStatusCode: '2',
  email: 'pedro@example.com',
);

/// Callbacks de la pantalla que recuerdan lo que paso.
class _Harness {
  final submitted = <NewTaxpayerApplicant>[];
  Result<FileOpening> response = const Success(FileOpening.opened(86252718));
  Completer<void>? gate;
  int opened = 0;
  int changeEmail = 0;
  int goToLogin = 0;
  int catalogLoads = 0;
  Result<List<CatalogOption>> catalog = const Success(_maritalStatuses);

  Future<Result<FileOpening>> submit(NewTaxpayerApplicant applicant) async {
    submitted.add(applicant);
    await gate?.future;
    return response;
  }

  Future<Result<List<CatalogOption>>> loadCatalog() async {
    catalogLoads++;
    return catalog;
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  SaimeIdentity? saime,
  String nationality = 'V',
  NewTaxpayerApplicant? initial,
  _Harness? harness,
}) async {
  final h = harness ?? _Harness();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PersonalDataScreen(
        nationality: nationality,
        idNumber: '12345678',
        email: 'pedro@example.com',
        saimeIdentity: saime,
        initialApplicant: initial,
        loadMaritalStatuses: h.loadCatalog,
        onSubmit: h.submit,
        onOpened: () => h.opened++,
        onChangeEmail: () => h.changeEmail++,
        onGoToLogin: () => h.goToLogin++,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

Finder _submit() => find.byKey(const Key('personal_data_submit'));

bool _submitEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(_submit()).onPressed != null;

Future<void> _tapSubmit(WidgetTester tester) async {
  await tester.ensureVisible(_submit());
  await tester.tap(_submit(), warnIfMissed: false);
}

TextField _field(WidgetTester tester, String key) => tester.widget<TextField>(
  find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)),
);

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

CatalogSelectField _select(WidgetTester tester, String fieldKey) =>
    tester.widget<CatalogSelectField>(
      find.byWidgetPredicate(
        (widget) => widget is CatalogSelectField && widget.fieldKey == fieldKey,
      ),
    );

Future<void> _choose(WidgetTester tester, String fieldKey, String label) async {
  final dropdown = find.descendant(
    of: find.byKey(Key(fieldKey)),
    matching: find.byType(DropdownButtonFormField<String>),
  );
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lo de SAIME llega bloqueado y se envia tal cual', (
    tester,
  ) async {
    final h = await _pump(tester, saime: _saime);

    expect(find.text('Validado por SAIME'), findsNWidgets(5));
    expect(_field(tester, 'personal_data_given_names').enabled, isFalse);
    expect(_field(tester, 'personal_data_birth_date').enabled, isFalse);
    expect(_select(tester, 'personal_data_sex').onChanged, isNull);
    expect(_select(tester, 'personal_data_marital_status').onChanged, isNull);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(h.submitted.single, _expected);
    expect(h.opened, 1);
  });

  testWidgets('sin SAIME pide todo y no deja confirmar a medias', (
    tester,
  ) async {
    final h = await _pump(tester);
    expect(_submitEnabled(tester), isFalse);

    await _type(tester, 'personal_data_given_names', 'Ana Maria');
    await _type(tester, 'personal_data_surnames', 'Perez Gil');
    await _type(tester, 'personal_data_birth_date', '14/05/1990');
    expect(_submitEnabled(tester), isFalse);

    await _choose(tester, 'personal_data_sex', 'Femenino');
    await _choose(tester, 'personal_data_marital_status', 'SOLTERO');
    expect(_submitEnabled(tester), isTrue);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(
      h.submitted.single,
      NewTaxpayerApplicant(
        nationalId: 'V12345678',
        givenNames: 'Ana Maria',
        surnames: 'Perez Gil',
        birthDate: DateTime(1990, 5, 14),
        sex: Sex.female,
        maritalStatusCode: '1',
        email: 'pedro@example.com',
      ),
    );
  });

  testWidgets('nacido antes de 1980 segun SAIME: aviso y sin boton', (
    tester,
  ) async {
    await _pump(tester, saime: _saime.copyWith(birthDate: DateTime(1979, 12, 31)));

    expect(find.byKey(const Key('personal_data_before_1980')), findsOneWidget);
    expect(_submit(), findsNothing);
  });

  testWidgets('el 1 de enero de 1980 si se acepta', (tester) async {
    await _pump(tester, saime: _saime.copyWith(birthDate: DateTime(1980)));

    expect(find.byKey(const Key('personal_data_before_1980')), findsNothing);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('una fecha escrita anterior a 1980 tambien bloquea', (
    tester,
  ) async {
    await _pump(tester);

    await _type(tester, 'personal_data_birth_date', '31/12/1979');

    expect(find.byKey(const Key('personal_data_before_1980')), findsOneWidget);
    expect(_submit(), findsNothing);
  });

  testWidgets('una fecha inexistente o futura es error del campo', (
    tester,
  ) async {
    await _pump(tester);

    await _type(tester, 'personal_data_birth_date', '29/02/1990');
    expect(
      find.text('Escribe una fecha válida, por ejemplo 14/05/1990.'),
      findsOneWidget,
    );

    await _type(tester, 'personal_data_birth_date', '01/01/2999');
    expect(
      find.text('La fecha de nacimiento no puede ser futura.'),
      findsOneWidget,
    );
  });

  testWidgets('una cedula E: aviso y sin boton', (tester) async {
    await _pump(tester, saime: _saime, nationality: 'E');

    expect(find.byKey(const Key('personal_data_foreigner')), findsOneWidget);
    expect(_submit(), findsNothing);
  });

  testWidgets('un doble toque abre una sola vez', (tester) async {
    final h = _Harness()..gate = Completer<void>();
    await _pump(tester, saime: _saime, harness: h);

    await _tapSubmit(tester);
    await tester.pump();
    await _tapSubmit(tester);
    await tester.pump();
    h.gate!.complete();
    await tester.pumpAndSettle();

    expect(h.submitted, hasLength(1));
    expect(h.opened, 1);
  });

  testWidgets('ya inscrito: ofrece entrar con su usuario', (tester) async {
    final h = _Harness()
      ..response = const Success(FileOpening.alreadyRegistered());
    await _pump(tester, saime: _saime, harness: h);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('personal_data_go_to_login')),
    );
    await tester.tap(find.byKey(const Key('personal_data_go_to_login')));

    expect(h.goToLogin, 1);
    expect(h.opened, 0);
  });

  testWidgets('correo ocupado: ofrece cambiar el correo', (tester) async {
    final h = _Harness()..response = const Success(FileOpening.emailTaken());
    await _pump(tester, saime: _saime, harness: h);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('personal_data_change_email')),
    );
    await tester.tap(find.byKey(const Key('personal_data_change_email')));

    expect(h.changeEmail, 1);
    expect(h.opened, 0);
  });

  testWidgets('un error se muestra y se puede reintentar', (tester) async {
    final h = _Harness()
      ..response = const Error(UnknownFailure(message: 'Falló el servidor.'));
    await _pump(tester, saime: _saime, harness: h);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Falló el servidor.'), findsOneWidget);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('al volver de cambiar el correo conserva lo confirmado', (
    tester,
  ) async {
    await _pump(tester, initial: _expected);

    expect(_field(tester, 'personal_data_given_names').enabled, isTrue);
    expect(
      _field(tester, 'personal_data_given_names').controller?.text,
      'PEDRO JOSE',
    );
    expect(
      _field(tester, 'personal_data_birth_date').controller?.text,
      '20/02/1985',
    );
    expect(_select(tester, 'personal_data_marital_status').value?.code, '2');
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('un estado civil de SAIME fuera del catalogo queda editable', (
    tester,
  ) async {
    await _pump(tester, saime: _saime.copyWith(maritalStatusCode: '7'));

    final select = _select(tester, 'personal_data_marital_status');
    expect(select.onChanged, isNotNull);
    expect(select.value, isNull);
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('el catalogo caido se puede reintentar', (tester) async {
    final h = _Harness()
      ..catalog = const Error(UnknownFailure(message: 'Sin catálogo.'));
    await _pump(tester, harness: h);

    expect(find.text('Sin catálogo.'), findsOneWidget);

    h.catalog = const Success(_maritalStatuses);
    _select(tester, 'personal_data_marital_status').onRetry();
    await tester.pumpAndSettle();

    expect(h.catalogLoads, 2);
    expect(find.text('Sin catálogo.'), findsNothing);
  });
}
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/features/onboarding/presentation/personal_data_screen_test.dart`
Expected: FAIL de compilación (`personal_data_screen.dart` no existe).

- [ ] **Step 3: Implementar la pantalla**

`lib/features/onboarding/presentation/screens/personal_data_screen.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/onboarding/domain/entities/file_opening.dart';
import 'package:seniat/features/onboarding/domain/entities/new_taxpayer_applicant.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// "Confirma tus datos": lo que falta para abrir el expediente de "soy
/// nuevo".
///
/// Llega despues de la prueba de vida aprobada. Lo que SAIME informo se
/// muestra bloqueado, porque esta certificado, y lo que no se le pide a la
/// persona. Hoy SAIME no informa nada en dev (ver `docs/backend-api.md`),
/// asi que lo normal es que todo sea editable.
///
/// No navega sola: cada desenlace es un callback que resuelve el router.
class PersonalDataScreen extends StatefulWidget {
  /// Crea la pantalla.
  const PersonalDataScreen({
    required this.nationality,
    required this.idNumber,
    required this.email,
    required this.loadMaritalStatuses,
    required this.onSubmit,
    required this.onOpened,
    required this.onChangeEmail,
    required this.onGoToLogin,
    super.key,
    this.saimeIdentity,
    this.initialApplicant,
    this.onBack,
  });

  /// Letra de la cedula: `V` o `E`.
  final String nationality;

  /// Numero de la cedula, solo digitos.
  final String idNumber;

  /// Correo confirmado en el paso 2.
  final String email;

  /// Lo que informo SAIME, si informo algo.
  final SaimeIdentity? saimeIdentity;

  /// Lo que la persona ya habia confirmado, al volver de cambiar el correo.
  final NewTaxpayerApplicant? initialApplicant;

  /// Pide los estados civiles elegibles.
  final Future<Result<List<CatalogOption>>> Function() loadMaritalStatuses;

  /// Abre o retoma el expediente con los datos confirmados.
  final Future<Result<FileOpening>> Function(NewTaxpayerApplicant applicant)
  onSubmit;

  /// El expediente quedo abierto o retomado: seguir al telefono.
  final VoidCallback onOpened;

  /// El correo es de otro contribuyente: ir a cambiarlo.
  final VoidCallback onChangeEmail;

  /// La cedula ya esta inscrita: ir al camino "Ya tengo usuario".
  final VoidCallback onGoToLogin;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<PersonalDataScreen> createState() => _PersonalDataScreenState();
}

/// Desenlaces que dejan a la persona aca, con una salida propia.
enum _Blocker { alreadyRegistered, emailTaken }

const _saimeNote = 'Validado por SAIME';

const _foreignerMessage =
    'Por ahora el registro en la app está disponible solo para cédulas '
    'venezolanas (V). Acude a tu oficina SENIAT más cercana para '
    'inscribirte.';

const _before1980Message =
    'Por ahora el registro en la app está disponible para personas nacidas '
    'desde el 1 de enero de 1980. Acude a tu oficina SENIAT más cercana para '
    'inscribirte.';

const _alreadyRegisteredMessage =
    'Esta cédula ya está inscrita en el RIF. Inicia sesión con tu usuario '
    'SENIAT para completar tu perfil digital.';

const _emailTakenMessage =
    'Este correo electrónico ya está asociado a otro contribuyente. Usa otro '
    'correo para continuar.';

const _invalidDateMessage = 'Escribe una fecha válida, por ejemplo 14/05/1990.';

const _futureDateMessage = 'La fecha de nacimiento no puede ser futura.';

const _sexOptions = [
  CatalogOption(code: 'M', label: 'Masculino'),
  CatalogOption(code: 'F', label: 'Femenino'),
];

final _typedDate = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');

/// `DD/MM/AAAA` que ademas exista: `29/02/1990` da `null`.
DateTime? _parseTypedDate(String value) {
  final match = _typedDate.firstMatch(value.trim());
  if (match == null) return null;

  final day = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final year = int.parse(match[3]!);
  final date = DateTime(year, month, day);
  final exists = date.year == year && date.month == month && date.day == day;
  return exists ? date : null;
}

String _formatDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

class _PersonalDataScreenState extends State<PersonalDataScreen> {
  late final TextEditingController _document;
  late final TextEditingController _email;
  late final TextEditingController _givenNames;
  late final TextEditingController _surnames;
  late final TextEditingController _birthDate;
  Sex? _sex;
  String? _maritalCode;

  List<CatalogOption>? _maritalOptions;
  bool _maritalLoading = true;
  String? _maritalError;

  bool _submitting = false;
  _Blocker? _blocker;
  String? _errorMessage;

  SaimeIdentity get _saime => widget.saimeIdentity ?? const SaimeIdentity();

  @override
  void initState() {
    super.initState();
    final previous = widget.initialApplicant;
    final birthDate = _saime.birthDate ?? previous?.birthDate;

    _document = TextEditingController(
      text: '${widget.nationality.toUpperCase()}-${widget.idNumber}',
    );
    _email = TextEditingController(text: widget.email);
    _givenNames = TextEditingController(
      text: _saime.givenNames ?? previous?.givenNames ?? '',
    );
    _surnames = TextEditingController(
      text: _saime.surnames ?? previous?.surnames ?? '',
    );
    _birthDate = TextEditingController(
      text: birthDate == null ? '' : _formatDate(birthDate),
    );
    _sex = _saime.sex ?? previous?.sex;
    _maritalCode = _saime.maritalStatusCode ?? previous?.maritalStatusCode;

    // `_maritalLoading` arranca en `true`: aca no se puede llamar a
    // `setState`, el estado todavia no termino de crearse.
    unawaited(_loadMaritalStatuses());
  }

  @override
  void dispose() {
    _document.dispose();
    _email.dispose();
    _givenNames.dispose();
    _surnames.dispose();
    _birthDate.dispose();
    super.dispose();
  }

  Future<void> _loadMaritalStatuses() async {
    final result = await widget.loadMaritalStatuses();
    if (!mounted) return;
    setState(() {
      _maritalLoading = false;
      switch (result) {
        case Success(:final value):
          _maritalOptions = value;
          _maritalError = null;
        case Error(:final failure):
          _maritalError = failure.message;
      }
    });
  }

  void _retryMaritalStatuses() {
    setState(() {
      _maritalLoading = true;
      _maritalError = null;
    });
    unawaited(_loadMaritalStatuses());
  }

  bool get _namesLocked => _saime.givenNames != null;
  bool get _surnamesLocked => _saime.surnames != null;
  bool get _birthDateLocked => _saime.birthDate != null;
  bool get _sexLocked => _saime.sex != null;

  /// Solo se bloquea si el codigo de SAIME existe en el catalogo: un codigo
  /// que el selector no puede mostrar no se puede confirmar.
  bool get _maritalLocked =>
      _saime.maritalStatusCode != null &&
      _maritalOption?.code == _saime.maritalStatusCode;

  CatalogOption? get _maritalOption {
    for (final option in _maritalOptions ?? const <CatalogOption>[]) {
      if (option.code == _maritalCode) return option;
    }
    return null;
  }

  CatalogOption? get _sexOption {
    for (final option in _sexOptions) {
      if (option.code == _sex?.code) return option;
    }
    return null;
  }

  bool get _isForeigner => widget.nationality.trim().toUpperCase() != 'V';

  DateTime? get _birthDateValue => _parseTypedDate(_birthDate.text);

  String? get _birthDateError {
    // Mientras se escribe no se marca nada: `14/0` no es un error todavia.
    if (_birthDate.text.trim().length < 10) return null;
    final date = _birthDateValue;
    if (date == null) return _invalidDateMessage;
    final now = DateTime.now();
    if (date.isAfter(DateTime(now.year, now.month, now.day))) {
      return _futureDateMessage;
    }
    return null;
  }

  bool get _bornBeforeMinimum {
    final date = _birthDateValue;
    return date != null && !NewTaxpayerApplicant.acceptsBirthDate(date);
  }

  bool get _canSubmit =>
      !_submitting &&
      _givenNames.text.trim().isNotEmpty &&
      _surnames.text.trim().isNotEmpty &&
      _birthDateValue != null &&
      _birthDateError == null &&
      _sex != null &&
      _maritalOption != null;

  Future<void> _submit() async {
    final applicant = NewTaxpayerApplicant(
      nationalId: '${widget.nationality.trim().toUpperCase()}${widget.idNumber}',
      givenNames: _givenNames.text.trim(),
      surnames: _surnames.text.trim(),
      birthDate: _birthDateValue!,
      sex: _sex!,
      maritalStatusCode: _maritalOption!.code,
      email: widget.email.trim(),
    );

    setState(() {
      _submitting = true;
      _blocker = null;
      _errorMessage = null;
    });
    final result = await widget.onSubmit(applicant);
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (result) {
      case Success(value: FileOpened() || FileResumed()):
        widget.onOpened();
      case Success(value: AlreadyRegistered()):
        setState(() => _blocker = _Blocker.alreadyRegistered);
      case Success(value: EmailTaken()):
        setState(() => _blocker = _Blocker.emailTaken);
      case Error(:final failure):
        setState(() => _errorMessage = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocked = _isForeigner || _bornBeforeMinimum;

    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: OnboardingStep.liveness.indicatorWith('Datos personales'),
        title: 'Confirma tus datos',
      ),
      bottomBar: blocked
          ? null
          : BottomActionBar(
              children: [
                AppButton.primary(
                  key: const Key('personal_data_submit'),
                  label: 'Confirmar y continuar',
                  isLoading: _submitting,
                  onPressed: _canSubmit ? _submit : null,
                ),
              ],
            ),
      children: [
        Text(
          'Revisa que tus datos sean correctos. Con ellos abriremos tu '
          'expediente en el SENIAT.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Cédula',
          labelAbove: true,
          controller: _document,
          enabled: false,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          label: 'Correo electrónico',
          labelAbove: true,
          controller: _email,
          enabled: false,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const Key('personal_data_given_names'),
          label: 'Nombres',
          labelAbove: true,
          isRequired: true,
          controller: _givenNames,
          enabled: !_namesLocked,
          helperText: _namesLocked ? _saimeNote : null,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          key: const Key('personal_data_surnames'),
          label: 'Apellidos',
          labelAbove: true,
          isRequired: true,
          controller: _surnames,
          enabled: !_surnamesLocked,
          helperText: _surnamesLocked ? _saimeNote : null,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          key: const Key('personal_data_birth_date'),
          label: 'Fecha de nacimiento',
          labelAbove: true,
          isRequired: true,
          controller: _birthDate,
          enabled: !_birthDateLocked,
          hint: 'DD/MM/AAAA',
          helperText: _birthDateLocked ? _saimeNote : 'DD/MM/AAAA',
          errorText: _birthDateError,
          keyboardType: TextInputType.datetime,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9/]')),
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        CatalogSelectField(
          fieldKey: 'personal_data_sex',
          label: 'Sexo',
          placeholder: 'Selecciona',
          options: _sexOptions,
          value: _sexOption,
          onChanged: _sexLocked
              ? null
              : (option) => setState(
                  () => _sex = option.code == Sex.male.code
                      ? Sex.male
                      : Sex.female,
                ),
          onRetry: () {},
        ),
        if (_sexLocked) const _SaimeNote(),
        const SizedBox(height: AppSpacing.sm),
        CatalogSelectField(
          fieldKey: 'personal_data_marital_status',
          label: 'Estado civil',
          placeholder: 'Selecciona tu estado civil',
          options: _maritalOptions,
          value: _maritalOption,
          isLoading: _maritalLoading,
          errorMessage: _maritalError,
          onChanged: _maritalLocked
              ? null
              : (option) => setState(() => _maritalCode = option.code),
          onRetry: _retryMaritalStatuses,
        ),
        if (_maritalLocked) const _SaimeNote(),
        if (_isForeigner) ...[
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.warning(
            key: Key('personal_data_foreigner'),
            message: _foreignerMessage,
          ),
        ] else if (_bornBeforeMinimum) ...[
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.warning(
            key: Key('personal_data_before_1980'),
            message: _before1980Message,
          ),
        ],
        if (_blocker == _Blocker.alreadyRegistered) ...[
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.error(
            icon: Icons.error_outline_rounded,
            message: _alreadyRegisteredMessage,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('personal_data_go_to_login'),
            label: 'Ya tengo usuario SENIAT',
            icon: Icons.lock_outline_rounded,
            onPressed: widget.onGoToLogin,
          ),
        ],
        if (_blocker == _Blocker.emailTaken) ...[
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.error(
            icon: Icons.error_outline_rounded,
            message: _emailTakenMessage,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('personal_data_change_email'),
            label: 'Cambiar correo',
            icon: Icons.alternate_email_rounded,
            onPressed: widget.onChangeEmail,
          ),
        ],
        if (_errorMessage case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InfoBanner.error(
            icon: Icons.error_outline_rounded,
            message: message,
          ),
        ],
      ],
    );
  }
}

/// Marca de un dato que informo SAIME y por eso no se edita.
class _SaimeNote extends StatelessWidget {
  const _SaimeNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Text(
        _saimeNote,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}
```

> Si `AppTextField` no muestra `helperText` cuando está deshabilitado, o `CatalogSelectField` no dibuja el valor elegido con `onChanged: null`, el test "lo de SAIME llega bloqueado" lo va a marcar (cuenta 5 marcas "Validado por SAIME"). En ese caso, reemplazar `helperText: _saimeNote` por un `const _SaimeNote()` debajo del campo, igual que en los selectores. No cambiar los widgets de `core/`.

- [ ] **Step 4: Correr los tests de la pantalla**

Run: `fvm flutter test test/features/onboarding/presentation/personal_data_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Sumar la pantalla al test de accesibilidad**

En `onboarding_accessibility_test.dart`, importar `result.dart`, `catalog_option.dart` (si falta), `file_opening.dart` y `personal_data_screen.dart`, y agregar al mapa que devuelve `_screens()`:

```dart
    'PersonalDataScreen': PersonalDataScreen(
      nationality: 'V',
      idNumber: '12345678',
      email: 'correo@test.dev',
      loadMaritalStatuses: () async =>
          const Success([CatalogOption(code: '1', label: 'SOLTERO')]),
      onSubmit: (_) async => const Success(FileOpening.opened(1)),
      onOpened: () {},
      onChangeEmail: () {},
      onGoToLogin: () {},
    ),
```

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_accessibility_test.dart`
Expected: PASS (320 px, tipografía al 160 %).

- [ ] **Step 6: Commit**

```bash
fvm dart format lib/features/onboarding test/features/onboarding
git add lib/features/onboarding/presentation/screens/personal_data_screen.dart \
        test/features/onboarding/presentation/personal_data_screen_test.dart \
        test/features/onboarding/presentation/onboarding_accessibility_test.dart
git commit -m "feat(onboarding): add the confirm-your-data screen for new users

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

### Task 7: Conectar el router

**Files:**
- Modify: `lib/core/router/onboarding_routes.dart`
- Test: `test/core/router/onboarding_order_test.dart`

**Interfaces:**
- Consumes: `PersonalDataScreen` (Task 6), `Onboarding.setSaimeIdentity` y `.openPreregistration` (Task 5), `maritalStatusCatalogProvider` (Task 4), `LivenessCaptureScreen.onVerified` (Task 2).
- Produces: `OnboardingRoutes.personalData` (`'/activate/natural/:situation/personal-data'`); `returnTo=personal-data`.

- [ ] **Step 1: Escribir los tests que fallan**

En `test/core/router/onboarding_order_test.dart`:

1. Importar `dart:async`, `core/error/result.dart` (ya está), `core/taxpayer/catalog_option.dart`, `features/onboarding/domain/marital_status_catalog.dart`, `features/onboarding/presentation/inscription_providers.dart`, `features/onboarding/presentation/screens/contact_verification_screens.dart` y `features/onboarding/presentation/screens/personal_data_screen.dart`.

2. Antes de `_pumpApp`:

```dart
/// Catalogo en memoria: la pantalla de datos lo pide al montarse.
class _FakeMaritalCatalog implements MaritalStatusCatalog {
  @override
  Future<Result<List<CatalogOption>>> maritalStatuses() async =>
      const Success([CatalogOption(code: '1', label: 'SOLTERO')]);
}
```

3. En `_pumpApp`, sumar a `overrides`:

```dart
      maritalStatusCatalogProvider.overrideWithValue(_FakeMaritalCatalog()),
```

4. Reemplazar el test `'la prueba de vida aprobada lleva al teléfono'` por estos dos:

```dart
  testWidgets('con usuario, la prueba de vida aprobada lleva al teléfono', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setIdentity(OnboardingDemoSource.identity);

    await _go(
      tester,
      container,
      OnboardingRoutes.livenessResultPath(
        AccountSituation.existingUser,
        LivenessOutcome.success,
      ),
    );
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(_location(container), _path(OnboardingRoutes.phone));
    expect(find.text('Confirma tu teléfono móvil'), findsOneWidget);
  });

  testWidgets('en "soy nuevo", la prueba de vida lleva a confirmar datos', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      OnboardingRoutes.livenessResultPath(
        AccountSituation.newUser,
        LivenessOutcome.success,
      ),
    );
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.personalData, AccountSituation.newUser),
    );
    expect(find.text('Confirma tus datos'), findsOneWidget);
  });
```

5. Agregar al final de `main`:

```dart
  testWidgets('con el expediente abierto, los datos llevan al teléfono', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.personalData, AccountSituation.newUser),
    );
    tester.widget<PersonalDataScreen>(find.byType(PersonalDataScreen))
        .onOpened();
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.phone, AccountSituation.newUser),
    );
  });

  testWidgets('cambiar el correo vuelve a los datos sin repetir SAIME', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container
        .read(onboardingProvider.notifier)
        .setValidatedIdNumber(nationality: 'V', idNumber: '12345678');

    await _go(
      tester,
      container,
      _path(OnboardingRoutes.personalData, AccountSituation.newUser),
    );
    tester.widget<PersonalDataScreen>(find.byType(PersonalDataScreen))
        .onChangeEmail();
    await tester.pumpAndSettle();

    // El regreso tiene que sobrevivir a las tres pantallas del correo.
    tester
        .widget<ContactInputScreen>(find.byType(ContactInputScreen))
        .onCodeSent('nuevo@correo.test');
    await tester.pumpAndSettle();
    unawaited(
      tester
          .widget<OtpVerificationScreen>(find.byType(OtpVerificationScreen))
          .onVerified(),
    );
    // El guardado de demo del correo tarda 600 ms y `pumpAndSettle` no
    // adelanta el reloj si no hay frames pendientes.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver a tus datos'));
    await tester.pumpAndSettle();

    expect(
      _location(container),
      _path(OnboardingRoutes.personalData, AccountSituation.newUser),
    );
    expect(container.read(onboardingProvider).email.value, 'nuevo@correo.test');
  });
```

- [ ] **Step 2: Correr y verificar que falla**

Run: `fvm flutter test test/core/router/onboarding_order_test.dart`
Expected: FAIL de compilación (`OnboardingRoutes.personalData` no existe).

- [ ] **Step 3: Ruta y regreso**

En `lib/core/router/onboarding_routes.dart`:

1. Importar:

```dart
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/personal_data_screen.dart';
```

2. Después de `static const credentials = …`:

```dart
  /// "Confirma tus datos": solo en "soy nuevo", entre la prueba de vida y el
  /// telefono. Ahi se abre el expediente.
  static const personalData = '$_existing/personal-data';
```

3. En `build()`, después de `GoRoute(path: livenessResult, …)`:

```dart
    GoRoute(path: personalData, builder: _personalDataScreen),
```

4. Reemplazar `_route` y `_returnsToReview` por:

```dart
/// Pantallas a las que vuelve un tramo de edicion (`returnTo`).
const _returnToReview = 'review';
const _returnToPersonalData = 'personal-data';

String? _returnTo(GoRouterState state) {
  final value = state.uri.queryParameters['returnTo'];
  return value == _returnToReview || value == _returnToPersonalData
      ? value
      : null;
}

/// Resuelve un patron de ruta del wizard conservando el camino actual.
///
/// Todas las navegaciones internas pasan por aca: asi es imposible saltar sin
/// querer del camino "soy nuevo" al del usuario existente a mitad del flujo,
/// que era el riesgo real de tener las rutas parametrizadas. Tambien propaga
/// `returnTo`, para que el tramo de edicion sepa adonde volver al terminar.
String _route(GoRouterState state, String pattern) {
  final path = OnboardingRoutes.pathFor(pattern, _situationOf(state));
  final returnTo = _returnTo(state);
  if (returnTo == null ||
      pattern == OnboardingRoutes.review ||
      pattern == OnboardingRoutes.personalData) {
    return path;
  }
  return Uri(path: path, queryParameters: {'returnTo': returnTo}).toString();
}

bool _returnsToReview(GoRouterState state) =>
    _returnTo(state) == _returnToReview;

bool _returnsToPersonalData(GoRouterState state) =>
    _returnTo(state) == _returnToPersonalData;
```

En `_reviewEditPath`, reemplazar `const {'returnTo': 'review'}` por `const {'returnTo': _returnToReview}`. Con `grep -n "'review'" lib/core/router/onboarding_routes.dart` confirmar que no queda ningún literal suelto.

- [ ] **Step 4: La captura guarda la identidad SAIME**

En `_livenessCaptureScreen`, sumar a `LivenessCaptureScreen(...)`:

```dart
      onVerified: (verification) => ref
          .read(onboardingProvider.notifier)
          .setSaimeIdentity(verification.identity),
```

- [ ] **Step 5: "Identidad validada" decide por camino**

En `_livenessResultScreen`, reemplazar el `onAction` del caso `success` por:

```dart
      onAction: () {
        // "Soy nuevo" todavia no tiene expediente: se abre con los datos
        // confirmados. Con `go` la pila queda limpia y la flecha no vuelve
        // a una captura ya consumida.
        if (_situationOf(state) == AccountSituation.newUser) {
          context.go(_route(state, OnboardingRoutes.personalData));
          return;
        }
        unawaited(context.push(_route(state, OnboardingRoutes.phone)));
      },
```

- [ ] **Step 6: "Correo verificado" vuelve a los datos**

En `_emailVerifiedScreen`, reemplazar `actionLabel:` por:

```dart
      actionLabel: _returnsToPersonalData(state)
          ? 'Volver a tus datos'
          : _returnsToReview(state)
          ? 'Continuar al teléfono'
          : ContactChannel.email.nextLabel,
```

Y al principio del `onAction`, antes de `if (_returnsToReview(state)) {`:

```dart
        if (_returnsToPersonalData(state)) {
          context.go(
            OnboardingRoutes.pathFor(
              OnboardingRoutes.personalData,
              _situationOf(state),
            ),
          );
          return;
        }
```

- [ ] **Step 7: El constructor de la pantalla**

Después de `_livenessResultScreen`:

```dart
Widget _personalDataScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      return PersonalDataScreen(
        nationality: data.nationality,
        idNumber: data.idNumber,
        email: data.email.value,
        saimeIdentity: data.saimeIdentity,
        initialApplicant: data.applicant,
        loadMaritalStatuses: ref
            .read(maritalStatusCatalogProvider)
            .maritalStatuses,
        onSubmit: ref.read(onboardingProvider.notifier).openPreregistration,
        onBack: _pop(context),
        // `go` y no `push`: volver a esta pantalla con el expediente ya
        // abierto invitaria a abrir otro.
        onOpened: () => context.go(_route(state, OnboardingRoutes.phone)),
        onChangeEmail: () => unawaited(
          context.push(
            Uri(
              path: OnboardingRoutes.pathFor(
                OnboardingRoutes.email,
                _situationOf(state),
              ),
              queryParameters: const {'returnTo': _returnToPersonalData},
            ).toString(),
          ),
        ),
        // Igual que la cedula ocupada del paso 1: quien ya tiene RIF va al
        // login del otro camino.
        onGoToLogin: () => context.pushReplacement(
          OnboardingRoutes.pathFor(
            OnboardingRoutes.login,
            AccountSituation.existingUser,
          ),
        ),
      );
    },
  );
}
```

- [ ] **Step 8: Correr los tests del router**

Run: `fvm flutter test test/core/router/`
Expected: PASS, incluidos `onboarding_routes_test.dart` y `company_routes_test.dart` sin cambios.

- [ ] **Step 9: Cierre de fase 3**

Run: `fvm flutter analyze` → `No issues found!`
Run: `fvm flutter test test/features/onboarding test/core/router`
Mostrar la salida real y **parar hasta la revisión de Ezequiel**. Proponerle probar en el iPhone: cédula → correo → prueba de vida → "Confirma tus datos" (todo editable, porque hoy no llega `biographicData`). **No tocar "Confirmar y continuar" contra dev sin su autorización**: crea un expediente real en el padrón de dev.

- [ ] **Step 10: Commit**

```bash
fvm dart format lib/core/router test/core/router
git add lib/core/router/onboarding_routes.dart test/core/router/onboarding_order_test.dart
git commit -m "feat(router): confirm personal data before the phone for new users

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

## Fase 4 — Documentación y verificación

### Task 8: Docs y `make ci`

**Files:**
- Modify: `docs/features/onboarding.md`
- Modify: `docs/backend-api.md`
- Modify: `README.md` (fila de Onboarding en el índice de features)

- [ ] **Step 1: `docs/features/onboarding.md`**

1. En "Endpoints que consume", después de la tabla del camino existente, agregar:

```markdown
El camino **"Soy nuevo"** abre el expediente temporal después de la prueba de vida (2026-10-15):

| Método | Ruta | Para qué | Auth |
|---|---|---|---|
| POST | `/api/v1/inscripciones/busqueda` | ¿inscrito, preinscrito o puede inscribirse? No escribe | anónima |
| POST | `/api/v1/inscripciones` | abre el expediente temporal; devuelve `{id, ruta}` | anónima |
| GET | `/api/v1/catalogos/estados-civiles` | el selector de estado civil (`1`–`5`) | anónima |

El `id` queda en `OnboardingData.preregistrationId` y es la llave de los pasos siguientes.
```

2. Agregar una sección `### "Soy nuevo": el expediente se abre al confirmar los datos` dentro de "Decisiones de diseño", con estos puntos (redactados en prosa, como el resto del doc):
   - El orden: prueba de vida → "Confirma tus datos" → búsqueda → apertura → teléfono, y por qué `go` y no `push` en las dos transiciones.
   - Lo de SAIME se muestra bloqueado y lo que falta se pide; hoy en dev no llega nada (`biographicData` descartado por el backend).
   - La búsqueda va antes porque la apertura no detecta duplicados; `yaInscrito` gana sobre `yaPreinscrito`, al revés que en el usuario existente, y por qué.
   - El correo ocupado se reconoce por el texto del 400 y ofrece "Cambiar correo", que vuelve con `returnTo=personal-data` sin repetir SAIME; con el expediente ya abierto no se reabre.
   - La fecha se escribe `DD/MM/AAAA` (no calendario) y el tope de 1980 se valida antes de enviar.
   - Profesión omitida; `clasificacion` fija en `preregistration_mapper.dart`, a confirmar con backend.
   - Solo cédula `V` en esta fase.

3. En "Rutas", sumar a la tabla: `| …/new/personal-data | PersonalDataScreen (paso 3, solo new) | no |`, y cambiar "29 rutas" por "30 rutas".

4. En "Estados", sumar filas:

```markdown
| `saimeIdentity` | (precarga de "Confirma tus datos") | `setSaimeIdentity`, al aprobarse SAIME |
| `applicant` + `preregistrationId` | "Confirma tus datos" → teléfono | `openPreregistration`, solo con `opened`/`resumed`; con id ya guardado no reabre |
```

5. En "Fuera de alcance", reemplazar el punto "El envío del domicilio de un preinscrito y del camino "soy nuevo"…" para que diga que "soy nuevo" ya tiene expediente (`preregistrationId`) pero todavía no escribe teléfono, domicilio ni documentos en él, y que el cierre exige JWT y este camino no tiene sesión.

6. En "Tests", sumar `saime_dtos_test.dart`, `preregistration_repository_impl_test.dart`, `marital_status_catalog_impl_test.dart`, `new_taxpayer_applicant_test.dart`, `personal_data_screen_test.dart` y los casos nuevos de `onboarding_order_test.dart`, `onboarding_notifier_test.dart` y `liveness_integration_test.dart`, cada uno con una línea de qué cubre.

- [ ] **Step 2: `docs/backend-api.md`**

Al final de la sección `### \`tax-payer\``, antes de `### \`tax-account-service\``, agregar:

```markdown
**Canal asistido: abrir el expediente de "Soy nuevo"** (revisado contra `origin/develop` y dev el
2026-10-15). Anónimo en el borde. La app usa `POST /api/v1/inscripciones/busqueda` y
`POST /api/v1/inscripciones`. Lo que encontramos, **para el equipo de backend** (la app no lo
corrige en el servidor; lo rodea):

1. **La apertura no detecta duplicados.** La colección ("04 abrir expediente (natural)") promete
   un 409 con el id del expediente existente, pero `PreregistrationOpener` no lo comprueba: abrir
   dos veces crea dos expedientes temporales. La app consulta antes la búsqueda.
2. **La búsqueda sin `email` responde 400 "El correo electronico ya esta asociado a otro
   contribuyente."**, aunque no se mandó correo (`isEmailAvailable(null)`). La app siempre manda
   correo.
3. **`clasificacion` se lee sin chequear `null`** en `TemporaryTaxpayerBinding`: la app la manda
   siempre, con los valores del ejemplo (`VE`, `00`, `00`, `01`, `N`, `N`, `12`, `0001`). **A
   confirmar**, sobre todo `informationOrigin`, que podría distinguir el canal.
4. **Fechas de nacimiento anteriores al 01/01/1980 se rechazan** por un `CHECK` de
   `APPSTEMP.T_CONTRIBUYENTE`, y el rechazo llega como id de `LOG_ERROR`, no como mensaje. La app
   lo valida antes de enviar y explica que hay que ir a una oficina.
5. **El 400 del correo ocupado no tiene código**, solo texto sin acentos. La app lo reconoce por
   la palabra "correo".
```

Y en la sección de `external-bridge-service`, después del punto de **saime**, agregar:

```markdown
- **`biographicData` no llega a la app.** SAIME documenta un bloque `biographicData` (nombres,
  apellidos, sexo, fecha de nacimiento, estado civil) en la transacción cerrada, pero
  `SaimeTransaction` / `SaimeTransactionWireDto` no tienen ese campo en ninguna rama (revisado el
  2026-10-15): Jackson lo descarta. Solo llega `biographicDataResult`. La app lo lee si llega y,
  si no, se lo pide a la persona en "Confirma tus datos".
```

- [ ] **Step 3: `README.md`**

En la fila de Onboarding del índice de features, después de "…cada uno en su paso.", agregar: `En "Soy nuevo": tras la prueba de vida, "Confirma tus datos" y **apertura del expediente temporal en el padrón** (búsqueda + POST /inscripciones), con su id guardado para los pasos siguientes.`

- [ ] **Step 4: Verificación completa**

Run: `make ci`
Expected: formato, `analyze` con 0 issues, todos los tests en verde, codegen al día y build del APK dev. Si algo falla, arreglarlo antes de seguir.

Run: `grep -rnE "'[^']*(sesion|contrasena|conexion|cedula|telefono)" lib/features/onboarding/presentation/screens/personal_data_screen.dart`
Expected: sin resultados (texto visible con acentos).

- [ ] **Step 5: Commit**

```bash
git add docs/features/onboarding.md docs/backend-api.md README.md
git commit -m "docs(onboarding): document opening the new person's registry file

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 6: Cierre**

Mostrar a Ezequiel la salida real de `make ci` y el `git log --oneline` de la rama. No hacer push ni abrir PR sin que lo pida.

---

## Fase 3b — "Confirma tus datos" solo como respaldo en dev (ajuste del 2026-10-15)

Implementa la sección 10 de la spec. Mismo ciclo por tarea: test que falla → implementación →
test en verde → `analyze` sin issues → commit. Se cierra con la suite de onboarding y router.

### Task 9: `NewFileReadiness` (domain)

**Files:** Create `lib/features/onboarding/domain/entities/new_file_readiness.dart`; Modify
`new_taxpayer_applicant.dart` (`static const unknownMaritalStatusCode = '0'`); Test
`test/features/onboarding/domain/new_file_readiness_test.dart`.

**Produces:** `@freezed sealed class NewFileReadiness` con `.ready(NewTaxpayerApplicant)` =
`FileReady`, `.foreigner()` = `ForeignerNotSupported`, `.bornBeforeMinimum()` =
`BornBeforeMinimum`, `.missingData()` = `MissingSaimeData`; `factory NewFileReadiness.
evaluate({required String nationality, required String idNumber, required String email,
SaimeIdentity? saime})`.

**Tests:** completo → `ready` con el solicitante exacto; estado civil ausente → `ready` con `0`;
falta nombres, apellidos, fecha o sexo (o `saime` null) → `missingData`; `E` → `foreigner` aun
con datos completos; 31/12/1979 → `bornBeforeMinimum` y 01/01/1980 → `ready`; correo sin espacios.

### Task 10: El estado guarda la verificación y re-consulta SAIME

**Files:** Modify `onboarding_data.dart` (`String? saimeTransactionCode`) y
`onboarding_notifier.dart`; Test `onboarding_notifier_test.dart`.

**Produces:** `Onboarding.setSaimeVerification(FaceVerification)` (reemplaza a
`setSaimeIdentity`: guarda `code` e `identity`); `Onboarding.refreshSaimeIdentity() →
Future<Result<void>>` (sin `code` → `ValidationFailure`; con `code`, `status(code)` de
`identityVerificationRepositoryProvider` y, si la verificación sigue aprobada, reemplaza
`saimeIdentity`).

**Tests:** guarda code e identidad; refrescar trae la identidad nueva; un fallo devuelve el error
y conserva la anterior; sin code no llama al repositorio; `reset` limpia el code.

### Task 11: `FileOpeningScreen`

**Files:** Create `lib/features/onboarding/presentation/screens/file_opening_screen.dart` y
`lib/features/onboarding/presentation/widgets/new_file_messages.dart` (textos compartidos con
`PersonalDataScreen`); Modify `personal_data_screen.dart` para usarlos; Test
`test/features/onboarding/presentation/file_opening_screen_test.dart` + accesibilidad.

**Produces:** `FileOpeningScreen({required NewFileReadiness readiness, required Future<Result<FileOpening>> Function(NewTaxpayerApplicant) onOpen, required VoidCallback onOpened, required VoidCallback onGoToLogin, required VoidCallback onChangeEmail, required Future<String?> Function() onRetrySaime, VoidCallback? onBack})`.
Claves: `file_opening_loading`, `file_opening_blocked`, `file_opening_retry`,
`file_opening_go_to_login`, `file_opening_change_email`.

**Tests:** `ready` abre una sola vez después del primer frame y llama `onOpened` con abierto o
retomado; ya inscrito y correo ocupado muestran su salida; un fallo muestra el mensaje y
"Reintentar" vuelve a abrir; `foreigner`, `bornBeforeMinimum` y `missingData` no llaman a
`onOpen`; en `missingData`, "Reintentar" llama a `onRetrySaime` y, si la pantalla recibe luego
`ready`, abre sola; el error de la re-consulta se muestra.

### Task 12: Router

**Files:** Modify `lib/core/router/onboarding_routes.dart` e `inscription_providers.dart`
(`manualApplicantEntryEnabledProvider`); Test `test/core/router/onboarding_order_test.dart`.

**Produces:** `OnboardingRoutes.fileOpening` (`'$_existing/file'`); `returnTo=file`.

**Tests:** sin datos de SAIME y con el respaldo habilitado → "Confirma tus datos"; sin datos y sin
respaldo → "Abriendo tu expediente" bloqueado; con datos completos → abre y termina en el
teléfono; "Correo verificado" con `returnTo=file` vuelve a "Abriendo tu expediente"; la captura
guarda la verificación.
