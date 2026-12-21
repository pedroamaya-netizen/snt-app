# Identidad del contribuyente, Inicio por tipo, y Perfil y RIF desde `tax-payer` — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que cada tipo de contribuyente (natural, jurídico ordinario, jurídico especial) entre a su
Inicio, y que Inicio, Perfil y RIF muestren su identidad real del padrón.

**Architecture:** La identidad del contribuyente sale de `/api/auth/me` (ya se llama) y se publica
como estado de sesión en `core/profile/` mediante un override en `bootstrap.dart`; de ella depende el
perfil activo inicial. Un módulo nuevo `core/taxpayer/` consulta `/api/taxpayers/profile/me` con una
caché de sesión, y cada feature mapea ese DTO a su propia entity. Lo que el backend no da sigue
saliendo de los `DemoSource`, envuelto por implementaciones nuevas que **delegan en las de demo**
cuando no hay identidad de sesión.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3.2.1 + riverpod_generator 4.0.3, freezed 3.2.5,
json_serializable 6.13, retrofit 4.10, dio 5.11, mocktail.

**Spec:** `docs/superpowers/specs/2026-09-24-taxpayer-identity-design.md`

## Global Constraints

- Todo comando de Flutter/Dart va con `fvm` (`fvm flutter test`, `fvm dart format`) o por `make`.
- **No se agrega ningún paquete.** Todo lo necesario ya está en `pubspec.yaml`.
- **No correr `pub upgrade`.** Las versiones de codegen están clavadas (CLAUDE.md § 2).
- `freezed` 3.2.5 no soporta campos de colección: una clase con `List`/`Set` se escribe a mano con `@immutable`.
- `domain/` es Dart puro. Ningún `DioException` sale de `data/` (ni de `core/taxpayer/`).
- `core/` no importa `features/`, salvo `bootstrap.dart` y `core/router/app_router.dart`.
- Ninguna feature importa otra feature.
- Todo provider que haga I/O lleva `retry: _noAutoRetry`.
- Dartdoc (`///`) en todo miembro público; `lines_longer_than_80_chars` aplica también a los comentarios.
- Comentarios del código en español **sin acentos**; texto visible por el usuario **con acentos**.
- Ninguna línea de comentario empieza con la palabra "Todo" (la regla `flutter_style_todos` falla).
- Ningún color, tamaño de fuente o radio literal en widgets: `AppColors`, `AppSpacing`, `AppRadius`, `AppSizes`.
- `fvm flutter analyze` con **0 issues** al cerrar cada tarea.
- Después de tocar `@freezed`, `@JsonSerializable`, `@riverpod` o `@RestApi`: `make gen`, y se commitea lo generado.
- **Las respuestas reales y las credenciales de prueba no se versionan.** Los tests usan `test/support/taxpayer_fixtures.dart`, que copia la forma con datos ficticios.
- Texto de ausencia: `No registrado` (datos) y `No registrada` (fechas).
- Solo `tipoContribuyente == '10'` es especial.
- Personalidad `3`, `5`, `6` → jurídica; cualquier otra o ausente → natural.

## Review Focus

1. **Cerrar sesión y entrar con otra cuenta de otro tipo en el mismo proceso**: el perfil activo, el caché de `tax-payer` y la identidad tienen que ser los de la cuenta nueva. Lo cubren tests de las Tareas 2 y 5.
2. **`/api/taxpayers/profile/me` falla (404, 500, sin red)**: el Inicio igual se muestra con el nombre y el RIF de la sesión; Perfil muestra su error y "Reintentar" vuelve a pedir. Tests en las Tareas 5, 6 y 11.
3. **Centinelas del backend** (`"NO APLICA"`, `"NO INDICA"`, la cadena `"null"`, espacios dobles): se tratan como ausentes o se colapsan, nunca se muestran. Tests en las Tareas 3 y 4.
4. **Una cuenta jurídica abre el certificado electrónico o el RIF**: no puede aparecer "No encontramos esa empresa entre tus perfiles", porque el RIF propio no es el de la demo. Test en la Tarea 7.
5. **Pastilla "Contribuyente especial" con texto al 160 % y 320 px**: no desborda el encabezado de empresa. Test en la Tarea 10.

---

## Mapa de archivos

| Archivo | Acción | Responsabilidad |
|---|---|---|
| `lib/core/profile/taxpayer_identity.dart` | crear | `TaxpayerIdentity`, `Personhood`, `formatRif`, `personhoodFromCode` |
| `lib/core/profile/session_taxpayer.dart` | crear | `sessionTaxpayerProvider` (default `null`) |
| `lib/core/profile/active_profile_notifier.dart` | modificar | perfil inicial según la identidad |
| `lib/core/profile/profile_context.dart` | modificar | `ownProfileLabel(identity)` |
| `lib/core/config/app_config.dart` | modificar | `AppConfig.isDev` que no lanza |
| `lib/features/auth/data/dtos/auth_dtos.dart` | modificar | `MeResponseDto` ampliado, `toEntity()` con identidad |
| `lib/features/auth/domain/entities/user.dart` | modificar | `User.taxpayer` |
| `lib/features/auth/data/auth_remote_data_source.dart` | modificar | usuario del fake con identidad natural |
| `lib/features/auth/presentation/auth_identity_provider.dart` | crear | `authTaxpayerIdentityProvider` |
| `lib/bootstrap.dart` | modificar | override de `sessionTaxpayerProvider` |
| `lib/core/taxpayer/taxpayer_profile_dto.dart` | crear | DTOs de `/api/taxpayers/profile/me` |
| `lib/core/taxpayer/taxpayer_format.dart` | crear | formateo compartido (RIF, cédula, fechas, nombre, direcciones, centinelas) |
| `lib/core/taxpayer/taxpayer_api.dart` | crear | Retrofit |
| `lib/core/taxpayer/taxpayer_profile_source.dart` | crear | interfaz, implementación con caché, fake |
| `lib/core/taxpayer/taxpayer_providers.dart` | crear | providers |
| `lib/features/profile/domain/entities/user_profile.dart` | modificar | campos nullable |
| `lib/features/profile/data/taxpayer_user_profile_mapper.dart` | crear | DTO → `UserProfile` |
| `lib/features/profile/data/profile_repository_impl.dart` | modificar | `ProfileRepositoryImpl` junto a la demo |
| `lib/features/profile/presentation/profile_providers.dart` | modificar | provider real |
| `lib/features/profile/presentation/screens/profile_screen.dart` | modificar | piezas ocultas y rótulo por identidad |
| `lib/features/credentials/domain/entities/credentials.dart` | modificar | `activity` nullable |
| `lib/features/credentials/data/taxpayer_tax_id_mapper.dart` | crear | DTO → `TaxIdCard` |
| `lib/features/credentials/data/credentials_repository_impl.dart` | modificar | `CredentialsRepositoryImpl` junto a la demo |
| `lib/features/credentials/presentation/credentials_providers.dart` | modificar | provider real |
| `lib/features/home/domain/entities/company_dashboard.dart` | modificar | persona nullable, `isSpecial`, `regimeLabel` |
| `lib/features/home/data/contributor_types_api.dart` | crear | Retrofit del catálogo |
| `lib/features/home/data/contributor_types_source.dart` | crear | descripción por código, con caché |
| `lib/features/home/data/home_repository_impl.dart` | modificar | `HomeRepositoryImpl` con superposición |
| `lib/features/home/presentation/home_providers.dart` | modificar | providers reales |
| `lib/features/home/presentation/screens/home_screen.dart` | modificar | sin selector en cuenta jurídica |
| `lib/features/home/presentation/screens/company_home_view.dart` | modificar | callbacks opcionales, pastilla |
| `test/support/taxpayer_fixtures.dart` | crear | tres formas reales, anonimizadas |
| `test/live/taxpayer_profile_live_test.dart` | crear | 401 sin token |

---

## Fase 0 — Rama

### Task 0: Rama de trabajo y spec

- [ ] **Step 1: Crear la rama desde `dev`**

```bash
cd app-contribuyente-mobile
git switch dev && git pull --ff-only
git switch -c feat/taxpayer-identity
```

- [ ] **Step 2: Commitear spec y plan**

```bash
git add docs/superpowers/specs/2026-09-24-taxpayer-identity-design.md \
        docs/superpowers/plans/2026-09-24-taxpayer-identity.md
git commit -m "docs: spec and plan for taxpayer identity, home by type and profile"
```

---

## Fase 1 — Identidad de sesión

### Task 1: `TaxpayerIdentity` en `core/profile/`

**Files:**
- Create: `lib/core/profile/taxpayer_identity.dart`
- Test: `test/core/profile/taxpayer_identity_test.dart`

**Interfaces:**
- Produces:
  - `enum Personhood { natural, legal }`
  - `Personhood personhoodFromCode(String? code)`
  - `String formatRif(String raw)`
  - `final class TaxpayerIdentity` con `rif`, `displayName`, `personhood`, `regimeCode`, `withholdingAgent`, getters `isSpecial`, `isLegalEntity`, `displayRif`, y `static TaxpayerIdentity? tryParse({String? rif, String? displayName, String? personhoodCode, String? regimeCode, String? withholdingFlag})`. Igualdad por valor.

- [ ] **Step 1: Test que falla**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

void main() {
  group('formatRif', () {
    test('letra, ocho digitos y verificador', () {
      expect(formatRif('J313371661'), 'J-31337166-1');
      expect(formatRif(' v000000019 '), 'V-00000001-9');
    });

    test('una forma inesperada se devuelve tal cual, en mayusculas', () {
      expect(formatRif('J-31337166-1'), 'J-31337166-1');
      expect(formatRif('x12'), 'X12');
    });
  });

  group('personhoodFromCode', () {
    test('3, 5 y 6 son juridicas', () {
      for (final code in ['3', '5', '6']) {
        expect(personhoodFromCode(code), Personhood.legal, reason: code);
      }
    });

    test('1, 2, 4, desconocido y ausente son naturales', () {
      for (final code in ['1', '2', '4', '9', null]) {
        expect(personhoodFromCode(code), Personhood.natural, reason: '$code');
      }
    });
  });

  group('TaxpayerIdentity.tryParse', () {
    test('sin RIF no hay identidad', () {
      expect(TaxpayerIdentity.tryParse(displayName: 'X'), isNull);
      expect(TaxpayerIdentity.tryParse(rif: '  '), isNull);
    });

    test('solo el codigo 10 es especial', () {
      TaxpayerIdentity parse(String code) => TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        displayName: 'EMPRESA',
        personhoodCode: '3',
        regimeCode: code,
      )!;

      expect(parse('10').isSpecial, isTrue);
      for (final code in ['00', '11', '12', '99']) {
        expect(parse(code).isSpecial, isFalse, reason: code);
      }
    });

    test('agente de retencion solo con S', () {
      final yes = TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        withholdingFlag: 's',
      )!;
      final no = TaxpayerIdentity.tryParse(
        rif: 'J000000035',
        withholdingFlag: 'N',
      )!;

      expect(yes.withholdingAgent, isTrue);
      expect(no.withholdingAgent, isFalse);
    });

    test('sin nombre usa el RIF formateado', () {
      final identity = TaxpayerIdentity.tryParse(rif: 'J000000027')!;

      expect(identity.displayName, 'J-00000002-7');
      expect(identity.displayRif, 'J-00000002-7');
    });

    test('igualdad por valor', () {
      TaxpayerIdentity make() => TaxpayerIdentity.tryParse(
        rif: 'V000000019',
        displayName: 'JOSÉ',
        personhoodCode: '1',
        regimeCode: '00',
        withholdingFlag: 'N',
      )!;

      expect(make(), make());
      expect(make().hashCode, make().hashCode);
    });
  });
}
```

- [ ] **Step 2: Correrlo y ver que falla**

Run: `fvm flutter test test/core/profile/taxpayer_identity_test.dart`
Expected: FAIL, `Target of URI doesn't exist: 'package:seniat/core/profile/taxpayer_identity.dart'`.

- [ ] **Step 3: Implementar**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

/// Personalidad del contribuyente, reducida a lo que decide la app.
///
/// El padron distingue seis personalidades, pero la app solo necesita saber
/// si detras de la cuenta hay una persona o una entidad: eso decide con que
/// Inicio arranca y si existe un perfil personal al cual volver.
enum Personhood {
  /// Persona natural (personalidades 1, 2 y 4).
  natural,

  /// Persona juridica, organismo o sucesion (personalidades 3, 5 y 6).
  legal,
}

/// Traduce el codigo de personalidad del backend.
///
/// Un codigo desconocido o ausente cuenta como [Personhood.natural], que es
/// el comportamiento que la app tenia antes de conocer la personalidad.
Personhood personhoodFromCode(String? code) => switch (code?.trim()) {
  '3' || '5' || '6' => Personhood.legal,
  _ => Personhood.natural,
};

final _rifPattern = RegExp(r'^([VEJPGC])(\d{8})(\d)$');

/// Formatea un RIF crudo (`J313371661`) como `J-31337166-1`.
///
/// Si no tiene la forma letra + nueve digitos se devuelve tal cual, recortado
/// y en mayusculas: mostrar lo que mando el backend es mejor que inventar un
/// formato sobre un dato que no se entiende.
String formatRif(String raw) {
  final value = raw.trim().toUpperCase();
  final match = _rifPattern.firstMatch(value);
  if (match == null) return value;
  return '${match[1]}-${match[2]}-${match[3]}';
}

/// Quien es el contribuyente de la sesion.
///
/// Es estado de sesion, del mismo rango que `SessionController`: la cuenta es
/// **del contribuyente**, y el contribuyente puede ser una empresa. De aca
/// sale con que perfil arranca la app y que Inicio se muestra.
///
/// Lo produce la feature de auth desde `GET /api/auth/me` y se inyecta en
/// `sessionTaxpayerProvider` desde `bootstrap.dart`.
@immutable
final class TaxpayerIdentity {
  /// Crea la identidad.
  const TaxpayerIdentity({
    required this.rif,
    required this.displayName,
    required this.personhood,
    this.regimeCode,
    this.withholdingAgent = false,
  });

  /// Arma la identidad desde los valores crudos del backend.
  ///
  /// Devuelve `null` sin RIF: sin RIF no hay contribuyente que identificar, y
  /// la app se comporta como antes de conocer la identidad.
  static TaxpayerIdentity? tryParse({
    String? rif,
    String? displayName,
    String? personhoodCode,
    String? regimeCode,
    String? withholdingFlag,
  }) {
    final cleanRif = rif?.trim().toUpperCase();
    if (cleanRif == null || cleanRif.isEmpty) return null;

    final name = displayName?.trim();
    return TaxpayerIdentity(
      rif: cleanRif,
      displayName: name == null || name.isEmpty ? formatRif(cleanRif) : name,
      personhood: personhoodFromCode(personhoodCode),
      regimeCode: regimeCode?.trim(),
      withholdingAgent: withholdingFlag?.trim().toUpperCase() == 'S',
    );
  }

  /// Codigo de `tipoContribuyente` del contribuyente especial.
  ///
  /// Es el unico que cuenta como especial. El `12` ("especiales/ordinarios")
  /// no, a proposito: nadie tiene que verse como especial sin serlo.
  static const specialRegimeCode = '10';

  /// RIF crudo, sin guiones (`J313371661`).
  final String rif;

  /// Nombre completo o razon social (`nombreCompleto`).
  final String displayName;

  /// Persona o entidad.
  final Personhood personhood;

  /// Codigo de `tipoContribuyente`, o `null` si no vino.
  final String? regimeCode;

  /// `true` si es agente de retencion (`indAgenteRet == 'S'`).
  final bool withholdingAgent;

  /// `true` si es contribuyente especial.
  bool get isSpecial => regimeCode == specialRegimeCode;

  /// `true` si detras de la cuenta no hay una persona natural.
  bool get isLegalEntity => personhood == Personhood.legal;

  /// RIF formateado. Es la clave de `CompanyProfileSelection`.
  String get displayRif => formatRif(rif);

  @override
  bool operator ==(Object other) =>
      other is TaxpayerIdentity &&
      other.rif == rif &&
      other.displayName == displayName &&
      other.personhood == personhood &&
      other.regimeCode == regimeCode &&
      other.withholdingAgent == withholdingAgent;

  @override
  int get hashCode =>
      Object.hash(rif, displayName, personhood, regimeCode, withholdingAgent);

  @override
  String toString() =>
      'TaxpayerIdentity($rif, $personhood, regime: $regimeCode)';
}
```

- [ ] **Step 4: Correrlo y ver que pasa**

Run: `fvm flutter test test/core/profile/taxpayer_identity_test.dart`
Expected: PASS (9 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/core/profile/taxpayer_identity.dart test/core/profile/taxpayer_identity_test.dart
git commit -m "feat(profile): taxpayer identity value object"
```

---

### Task 2: `sessionTaxpayerProvider` y perfil inicial por identidad

**Files:**
- Create: `lib/core/profile/session_taxpayer.dart`
- Modify: `lib/core/profile/active_profile_notifier.dart`
- Modify: `lib/core/profile/profile_context.dart`
- Test: `test/core/profile/active_profile_notifier_test.dart`
- Test: `test/core/profile/profile_context_test.dart` (crear)

**Interfaces:**
- Consumes: `TaxpayerIdentity`, `Personhood` (Task 1).
- Produces:
  - `sessionTaxpayerProvider` → `TaxpayerIdentity?`, `keepAlive`, default `null`.
  - `String ownProfileLabel(TaxpayerIdentity? identity)`.
  - `ActiveProfileNotifier` arranca en `CompanyProfileSelection(identity.displayRif)` si la identidad es jurídica.

- [ ] **Step 1: Tests que fallan**

Agregar a `test/core/profile/active_profile_notifier_test.dart`, cambiando `_container` para aceptar la identidad:

```dart
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

const _natural = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
  regimeCode: '00',
);

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
  withholdingAgent: true,
);

/// Identidad cambiable desde el test, para simular otra cuenta.
class _IdentityHolder extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => _special;

  void set(TaxpayerIdentity? identity) => state = identity;
}

final _identityHolder =
    NotifierProvider<_IdentityHolder, TaxpayerIdentity?>(_IdentityHolder.new);

ProviderContainer _container({TaxpayerIdentity? identity}) {
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      sessionTaxpayerProvider.overrideWithValue(identity),
    ],
  );
  addTearDown(container.dispose);
  return container;
}
```

Y los tests nuevos dentro de `main()`:

```dart
  group('perfil inicial por identidad', () {
    test('una persona natural arranca en su perfil personal', () {
      final container = _container(identity: _natural);

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });

    test('una empresa arranca en su propia empresa', () {
      // La cuenta es de la empresa: no hay persona detras a la cual volver.
      final container = _container(identity: _special);

      expect(
        container.read(activeProfileProvider),
        const CompanyProfileSelection('J-00000003-5'),
      );
    });

    test('entrar con otra cuenta recalcula el perfil inicial', () {
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          sessionTaxpayerProvider.overrideWith(
            (ref) => ref.watch(_identityHolder),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(activeProfileProvider, (_, _) {});
      expect(
        container.read(activeProfileProvider),
        const CompanyProfileSelection('J-00000003-5'),
      );

      container.read(_identityHolder.notifier).set(_natural);

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });
  });
```

Crear `test/core/profile/profile_context_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

void main() {
  test('sin identidad o natural: perfil personal', () {
    expect(ownProfileLabel(null), 'Perfil personal');
    expect(
      ownProfileLabel(
        const TaxpayerIdentity(
          rif: 'V000000019',
          displayName: 'X',
          personhood: Personhood.natural,
        ),
      ),
      'Perfil personal',
    );
  });

  test('juridica ordinaria y especial', () {
    const ordinary = TaxpayerIdentity(
      rif: 'J000000027',
      displayName: 'X',
      personhood: Personhood.legal,
      regimeCode: '00',
    );
    const special = TaxpayerIdentity(
      rif: 'J000000035',
      displayName: 'X',
      personhood: Personhood.legal,
      regimeCode: '10',
    );

    expect(ownProfileLabel(ordinary), 'Persona jurídica');
    expect(ownProfileLabel(special), 'Contribuyente especial');
  });
}
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/profile/`
Expected: FAIL, `session_taxpayer.dart` no existe y `ownProfileLabel` no está definida.

- [ ] **Step 3: Implementar**

`lib/core/profile/session_taxpayer.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

part 'session_taxpayer.g.dart';

/// Contribuyente de la sesion activa, o `null` si no hay sesion.
///
/// **`core` declara, `bootstrap.dart` implementa.** La identidad sale de
/// `GET /api/auth/me`, que es de la feature de auth, y `core` no puede
/// importarla (regla 7 de CLAUDE.md). Es el mismo patron que
/// `tokenRefresherProvider`: aca vive el contrato con un default inofensivo, y
/// la raiz de composicion lo sobreescribe con el valor real.
///
/// El default `null` es exactamente "la app todavia no sabe quien es el
/// contribuyente": todo lo que depende de esto se comporta como antes de que
/// existiera. Es lo que ven los tests que no lo sobreescriben.
@Riverpod(keepAlive: true)
TaxpayerIdentity? sessionTaxpayer(Ref ref) => null;
```

`lib/core/profile/active_profile_notifier.dart`: reemplazar `build()` y el dartdoc de la clase por:

```dart
/// Con que perfil esta operando el usuario.
///
/// **Arranca segun quien sea el contribuyente de la sesion.** Una persona
/// natural arranca en [PersonalProfile]; una empresa que inicia sesion con su
/// propia cuenta arranca en su empresa, porque no hay persona detras a la cual
/// volver. Sin identidad conocida arranca en personal, como siempre.
///
/// **Vive en `core/` y no en la feature del Inicio.** Lo leen la Cartelera, los
/// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
/// 6 de CLAUDE.md prohibe que una feature importe a otra.
///
/// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion:
/// con autoDispose, el instante entre cambiar de pestaña y montar la siguiente
/// lo dejaria sin oyentes y el perfil volveria al inicial solo.
@Riverpod(keepAlive: true)
class ActiveProfileNotifier extends _$ActiveProfileNotifier {
  /// Perfil inicial, segun la identidad de la sesion.
  ///
  /// Observa `sessionTaxpayerProvider`, asi que entrar con otra cuenta en el
  /// mismo proceso vuelve a calcularlo. Ademas se suscribe al
  /// [SessionController] con `addListener`: el provider devuelve el
  /// `ChangeNotifier` en si, asi que observarlo no reconstruye nada cuando
  /// notifica, y sin la suscripcion un perfil de empresa elegido a mano
  /// sobreviviria al logout.
  @override
  ActiveProfile build() {
    final session = ref.watch(sessionControllerProvider);
    final identity = ref.watch(sessionTaxpayerProvider);

    void handleSessionChange() {
      if (session.status == SessionStatus.unauthenticated) {
        state = const PersonalProfile();
      }
    }

    session.addListener(handleSessionChange);
    ref.onDispose(() => session.removeListener(handleSessionChange));

    return _initialFor(identity);
  }

  static ActiveProfile _initialFor(TaxpayerIdentity? identity) =>
      switch (identity) {
        TaxpayerIdentity(isLegalEntity: true, :final displayRif) =>
          CompanyProfileSelection(displayRif),
        _ => const PersonalProfile(),
      };

  /// Vuelve al perfil de persona natural.
  void selectPersonal() => state = const PersonalProfile();

  /// Pasa a operar en nombre de la empresa con este [rif].
  void selectCompany(String rif) => state = CompanyProfileSelection(rif);
}
```

y agregar los imports:

```dart
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
```

`lib/core/profile/profile_context.dart`: agregar el import de `taxpayer_identity.dart` y la función:

```dart
/// Como se rotula el perfil **propio** de la cuenta, en el encabezado de
/// Perfil.
///
/// Distinto de [profileContextLabel], que habla del perfil activo: una empresa
/// que entra con su propia cuenta no tiene "perfil personal", y rotularla asi
/// seria decirle que es una persona.
String ownProfileLabel(TaxpayerIdentity? identity) => switch (identity) {
  TaxpayerIdentity(isLegalEntity: true, isSpecial: true) =>
    'Contribuyente especial',
  TaxpayerIdentity(isLegalEntity: true) => 'Persona jurídica',
  _ => 'Perfil personal',
};
```

- [ ] **Step 4: Generar y correr**

Run: `make gen && fvm flutter test test/core/profile/`
Expected: PASS. Los cinco tests viejos de `active_profile_notifier_test.dart` siguen en verde: sin identidad el perfil inicial es el mismo de antes.

- [ ] **Step 5: Commit**

```bash
git add lib/core/profile/ test/core/profile/
git commit -m "feat(profile): initial active profile follows the session taxpayer"
```

---

### Task 3: Identidad desde `/api/auth/me` e inyección en `bootstrap`

**Files:**
- Modify: `lib/features/auth/data/dtos/auth_dtos.dart` (`MeResponseDto`, `MeResponseDtoMapper`)
- Modify: `lib/features/auth/domain/entities/user.dart`
- Modify: `lib/features/auth/data/auth_remote_data_source.dart` (`_demoUser`)
- Create: `lib/features/auth/presentation/auth_identity_provider.dart`
- Modify: `lib/bootstrap.dart`
- Create: `test/support/taxpayer_fixtures.dart`
- Test: `test/features/auth/data/me_response_dto_test.dart` (crear)
- Test: `test/features/auth/presentation/auth_identity_provider_test.dart` (crear)

**Interfaces:**
- Consumes: `TaxpayerIdentity.tryParse` (Task 1), `sessionTaxpayerProvider` (Task 2).
- Produces:
  - `MeResponseDto` con `userRif`, `nombreCompleto`, `personalidad`, `tipoContribuyente`, `indAgenteRet` (`String?`).
  - `User.taxpayer` (`TaxpayerIdentity?`, parámetro opcional).
  - `authTaxpayerIdentityProvider` → `TaxpayerIdentity?`.
  - Fixtures: `naturalMeJson`, `ordinaryMeJson`, `specialMeJson`, `naturalProfileJson`, `ordinaryProfileJson`, `specialProfileJson`.

- [ ] **Step 1: Crear los fixtures**

`test/support/taxpayer_fixtures.dart`. Reproducen **la forma exacta** de las respuestas de dev del 2026-09-24, con datos ficticios:

```dart
/// Respuestas de `GET /api/auth/me` y `GET /api/taxpayers/profile/me` con la
/// forma exacta de las capturadas en dev el 2026-09-24, una por tipo de
/// cuenta: natural, juridica ordinaria y juridica especial.
///
/// **Los datos son ficticios.** Las respuestas reales traen nombre, correo,
/// telefono y domicilio de contribuyentes existentes y no se versionan. Lo que
/// se conserva es lo que importa para los tests: que campos vienen, cuales
/// faltan, los centinelas (`NO APLICA`, `NO INDICA`, la cadena `"null"`) y los
/// espacios dobles.
library;

const naturalMeJson = <String, dynamic>{
  'apellidoContribuyente': 'PÉREZ GÓMEZ',
  'codDependencia': 202060000,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'emailUsuario': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'N',
  'name': 'pnatural',
  'nombreCompleto': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  'nombreContribuyente': 'JOSÉ ÁNGEL',
  'personalidad': '1',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000001',
  'tipoContribuyente': '00',
  'userId': 1000001,
  'userRif': 'V000000019',
  'username': 'pnatural',
};

const ordinaryMeJson = <String, dynamic>{
  'apellidoContribuyente': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'codDependencia': 202060000,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'ORDINARIA@EJEMPLO.TEST',
  'emailUsuario': 'ORDINARIA@EJEMPLO.TEST',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'N',
  'name': 'eordinaria',
  'nombreCompleto': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'nombreContribuyente': null,
  'personalidad': '3',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000002',
  'tipoContribuyente': '00',
  'userId': 1000002,
  'userRif': 'J000000027',
  'username': 'eordinaria',
};

const specialMeJson = <String, dynamic>{
  'apellidoContribuyente': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'codDependencia': 202030800,
  'codDependenciaFunc': null,
  'codPerfil': null,
  'emailContribuyente': 'ESPECIAL@EJEMPLO.TEST',
  // Asi llega en dev: la cadena "null", no el valor null.
  'emailUsuario': 'null',
  'esRepresentante': null,
  'idContribuyenteRelacion': null,
  'indAgenteRet': 'S',
  'name': 'eespecial',
  'nombreCompleto': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'nombreContribuyente': null,
  'personalidad': '3',
  'roles': ['CONTRIBUYENTE'],
  'subject': '1000003',
  'tipoContribuyente': '10',
  'userId': 1000003,
  'userRif': 'J000000035',
  'username': 'eespecial',
};

const naturalProfileJson = <String, dynamic>{
  'rif': 'V000000019',
  'nationalId': '00000001',
  'firstName': 'JOSÉ ÁNGEL',
  'lastName': 'PÉREZ GÓMEZ',
  'personhood': {'code': '1', 'description': 'PERSONA NATURAL VENEZOLANA'},
  'email': 'PERSONA.NATURAL@EJEMPLO.TEST',
  'fiscalYearEnd': '2024-12-31',
  'certificateIssuedOn': '2024-03-16',
  'certificateExpiry': '2027-03-16',
  'companyClass': 'NO APLICA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '01', 'description': 'CALLE  1'},
    'buildingType': {'code': '04', 'description': 'NRO 10'},
    'premisesType': {'code': null, 'description': 'NO APLICA'},
    'sectorType': {'code': '03', 'description': 'SECTOR DE PRUEBA'},
    'city': {'code': '001', 'description': 'CARACAS'},
    'parish': {'code': '10', 'description': 'EL VALLE'},
    'municipality': {'code': '01', 'description': 'LIBERTADOR'},
    'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
    'reference': 'NO INDICA',
    'postalCode': '1010',
    'primaryPhone': '0212-0000001',
    'secondaryPhone': '0416-0000001',
  },
  'shareholders': <Object>[],
  'personalSignatures': <Object>[],
  'taxObligations': <Object>[],
};

const ordinaryProfileJson = <String, dynamic>{
  'rif': 'J000000027',
  'lastName': 'EMPRESA ORDINARIA DE PRUEBA C.A',
  'personhood': {'code': '3', 'description': 'PERSONA JURIDICA'},
  'email': 'ORDINARIA@EJEMPLO.TEST',
  'fiscalYearEnd': '2022-12-31',
  'certificateIssuedOn': '2026-07-09',
  'certificateExpiry': '2029-07-09',
  'companyClass': 'PRIVADA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '02', 'description': 'AV DE PRUEBA'},
    'buildingType': {'code': '01', 'description': 'TORRE 1 PISO 6'},
    'premisesType': {'code': '01', 'description': '6-2'},
    'sectorType': {'code': '04', 'description': 'SECTOR UNO'},
    'city': {'code': '001', 'description': 'CARACAS'},
    'parish': {'code': '21', 'description': 'SUCRE'},
    'municipality': {'code': '01', 'description': 'LIBERTADOR'},
    'state': {'code': '01', 'description': 'DISTRITO CAPITAL'},
    'reference': 'FRENTE A LA PLAZA',
    'postalCode': '1030',
    'primaryPhone': '0212-0000002',
    'secondaryPhone': '0414-0000002',
  },
  'shareholders': [
    {
      'rif': 'V000000043',
      'nationalId': '00000004',
      'firstName': 'PERSONA',
      'lastName': 'AUTORIZADA',
      'relationDescription': 'AUTORIZADO USO INTERNET',
    },
  ],
  'personalSignatures': <Object>[],
  'taxObligations': [
    {
      'code': '30',
      'description': '30-IMPUESTO AL VALOR AGREGADO',
      'startDate': '2022-12-07',
    },
  ],
};

const specialProfileJson = <String, dynamic>{
  'rif': 'J000000035',
  'lastName': 'EMPRESA ESPECIAL DE PRUEBA C.A',
  'personhood': {'code': '3', 'description': 'PERSONA JURIDICA'},
  'email': 'ESPECIAL@EJEMPLO.TEST',
  'fiscalYearEnd': '2005-12-31',
  'certificateIssuedOn': '2024-11-27',
  'certificateExpiry': '2027-11-27',
  'companyClass': 'PRIVADA',
  'fiscalAddress': {
    'addressType': {'code': '00', 'description': 'DOMICILIO FISCAL'},
    'roadType': {'code': '06', 'description': '19 CRUCE CON CALLE 13'},
    'buildingType': {'code': '01', 'description': 'EDIFICIO UNO PISO  MEZZANINA'},
    'premisesType': {'code': '02', 'description': 'M-1'},
    'sectorType': {'code': '03', 'description': 'CENTRO'},
    'city': {'code': '001', 'description': 'BARQUISIMETO'},
    'parish': {'code': '01', 'description': 'CATEDRAL'},
    'municipality': {'code': '03', 'description': 'IRIBARREN'},
    'state': {'code': '13', 'description': 'LARA'},
    'reference': 'FRENTE AL PARQUE',
    'postalCode': '3001',
    'primaryPhone': '0251-0000003',
    'secondaryPhone': '0424-0000003',
  },
  'shareholders': [
    {
      'rif': 'E000000051',
      'nationalId': '00000005',
      'firstName': 'OTRA PERSONA',
      'lastName': 'AUTORIZADA',
      'relationDescription': 'AUTORIZADO USO INTERNET',
    },
  ],
  'personalSignatures': <Object>[],
  'taxObligations': [
    {
      'code': '26',
      'description': '26-IMPUESTO SOBRE LA RENTA A PERSONAS JURÍDICAS',
      'startDate': '2005-05-10',
    },
  ],
};
```

- [ ] **Step 2: Tests que fallan**

`test/features/auth/data/me_response_dto_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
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
    final identity = MeResponseDto.fromJson(ordinaryMeJson).toEntity().taxpayer!;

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
}
```

`test/features/auth/presentation/auth_identity_provider_test.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/presentation/auth_identity_provider.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/taxpayer_fixtures.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
    when(repository.currentUser).thenAnswer(
      (_) async => Success<User>(
        MeResponseDto.fromJson(specialMeJson).toEntity(),
      ),
    );
  });

  Future<ProviderContainer> container({required bool withSession}) async {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        authRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(c.dispose);
    if (withSession) {
      await c
          .read(tokenStoreProvider)
          .save(const AuthTokens(accessToken: 'jwt'));
    }
    await c.read(sessionControllerProvider).restore();
    return c;
  }

  test('sin sesion no hay identidad', () async {
    final c = await container(withSession: false);
    await c.read(authProvider.future);

    expect(c.read(authTaxpayerIdentityProvider), isNull);
  });

  test('con sesion expone la identidad del usuario', () async {
    final c = await container(withSession: true);
    c.listen(authTaxpayerIdentityProvider, (_, _) {});
    await c.read(authProvider.future);

    final identity = c.read(authTaxpayerIdentityProvider);
    expect(identity?.rif, 'J000000035');
    expect(identity?.isSpecial, isTrue);
  });
}
```

- [ ] **Step 3: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/auth/`
Expected: FAIL, `The getter 'taxpayer' isn't defined for the type 'User'` y `auth_identity_provider.dart` no existe.

- [ ] **Step 4: Implementar**

`lib/features/auth/domain/entities/user.dart`: agregar el import de `package:seniat/core/profile/taxpayer_identity.dart`, el parámetro opcional y la igualdad. Reemplazar el párrafo "**No tiene nombre ni correo...**" del dartdoc de la clase por:

```dart
/// **La identidad del contribuyente viaja en [taxpayer].** `GET /api/auth/me`
/// devuelve ademas RIF, nombre, personalidad y tipo de contribuyente; la app
/// los agrupa en un `TaxpayerIdentity` de `core`, que es lo que publica como
/// estado de sesion.
```

Constructor y campo:

```dart
  const User({
    required this.id,
    required this.username,
    required this.roles,
    this.taxpayer,
  });

  /// Contribuyente de la cuenta, o `null` si `/api/auth/me` no trajo RIF.
  final TaxpayerIdentity? taxpayer;
```

`==`, `hashCode` y `toString`:

```dart
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          other.id == id &&
          other.username == username &&
          other.taxpayer == taxpayer &&
          _sameRoles(other.roles);

  @override
  int get hashCode =>
      Object.hash(id, username, taxpayer, Object.hashAll(roles));

  @override
  String toString() => 'User($id, $username, $roles, $taxpayer)';
```

`lib/features/auth/data/dtos/auth_dtos.dart`: reemplazar `MeResponseDto` y `MeResponseDtoMapper`:

```dart
/// Respuesta de `GET /api/auth/me`.
///
/// Ademas de `userId`, `username` y `roles`, trae la identidad del
/// contribuyente: RIF, nombre, personalidad, tipo y si es agente de
/// retencion. Solo se modela lo que la app usa; el resto de los campos se
/// ignora.
///
/// **Escrito a mano y no con freezed**: `roles` es una coleccion, y freezed
/// 3.2.5 genera para ese caso un constructor que no compila (ver la seccion de
/// trampas de CLAUDE.md).
@immutable
class MeResponseDto {
  /// Crea el DTO.
  const MeResponseDto({
    required this.userId,
    required this.username,
    required this.roles,
    this.userRif,
    this.nombreCompleto,
    this.personalidad,
    this.tipoContribuyente,
    this.indAgenteRet,
  });

  /// Deserializa desde JSON.
  ///
  /// `roles` se recorre elemento por elemento en vez de castear la lista
  /// entera: un `as List<String>` sobre la `List<dynamic>` que devuelve
  /// `jsonDecode` lanza en runtime aunque los elementos sean todos strings.
  factory MeResponseDto.fromJson(Map<String, dynamic> json) => MeResponseDto(
    userId: (json['userId'] as num).toInt(),
    username: json['username'] as String,
    roles: (json['roles'] as List<dynamic>? ?? const [])
        .map((role) => role.toString())
        .toList(growable: false),
    userRif: _text(json['userRif']),
    nombreCompleto: _text(json['nombreCompleto']),
    personalidad: _text(json['personalidad']),
    tipoContribuyente: _text(json['tipoContribuyente']),
    indAgenteRet: _text(json['indAgenteRet']),
  );

  /// Lee un campo de texto opcional.
  ///
  /// El backend a veces manda la **cadena** `"null"` en vez del valor `null`
  /// (pasa con `emailUsuario`). Se trata igual que la ausencia.
  static String? _text(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
  }

  /// Identificador numerico del usuario.
  final int userId;

  /// Nombre de usuario (claim `sub`).
  final String username;

  /// Roles crudos, tal como los nombra el backend.
  final List<String> roles;

  /// RIF del contribuyente, sin guiones.
  final String? userRif;

  /// Nombre completo o razon social.
  final String? nombreCompleto;

  /// Codigo de personalidad (`1` natural venezolana, `3` juridica...).
  final String? personalidad;

  /// Codigo de tipo de contribuyente (`00` ordinario, `10` especial...).
  final String? tipoContribuyente;

  /// `S` si es agente de retencion.
  final String? indAgenteRet;
}

/// Conversion de [MeResponseDto] al modelo de negocio.
///
/// El mapeo DTO -> entity vive en `data`, nunca en la UI ni en un notifier.
extension MeResponseDtoMapper on MeResponseDto {
  /// Devuelve la entity equivalente.
  ///
  /// Los roles que esta app no conoce se mapean a [UserRole.unknown] en vez de
  /// lanzar: un rol nuevo del lado del servidor no puede dejar sin entrar a
  /// alguien cuyo token es valido.
  User toEntity() => User(
    id: userId,
    username: username,
    roles: roles.map(UserRole.fromName).toList(growable: false),
    taxpayer: TaxpayerIdentity.tryParse(
      rif: userRif,
      displayName: nombreCompleto,
      personhoodCode: personalidad,
      regimeCode: tipoContribuyente,
      withholdingFlag: indAgenteRet,
    ),
  );
}
```

Agregar `import 'package:seniat/core/profile/taxpayer_identity.dart';` al archivo. Actualizar el dartdoc de `SignInResponseDto.token`: `/// JWT RS256 con vigencia de 24 horas.`

`lib/features/auth/data/auth_remote_data_source.dart`: reemplazar `_demoUser`:

```dart
  /// Usuario que devuelve el fake.
  ///
  /// Imita lo que responde `GET /api/auth/me` para una persona natural
  /// ordinaria, con RIF y nombre coherentes con los datos de demostracion de
  /// Inicio y Perfil: asi `dev` sin backend sigue entrando al Inicio personal.
  static const _demoUser = MeResponseDto(
    userId: 1,
    username: demoUsername,
    roles: ['CONTRIBUYENTE'],
    userRif: 'V000000010',
    nombreCompleto: 'MARIANA SALAS',
    personalidad: '1',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
  );
```

`lib/features/auth/presentation/auth_identity_provider.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';

part 'auth_identity_provider.g.dart';

/// Contribuyente de la sesion, derivado del estado de auth.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerProvider` con este. Vive en su
/// propio archivo y no en `auth_providers.dart` porque observa
/// `authProvider`, y `auth_notifier.dart` ya importa `auth_providers.dart`:
/// ponerlo alli armaria un import circular.
///
/// Mientras `authProvider` recarga conserva el ultimo valor (`.value` del
/// `AsyncValue`), asi que un refresco de `/api/auth/me` no hace parpadear la
/// identidad.
@Riverpod(keepAlive: true)
TaxpayerIdentity? authTaxpayerIdentity(Ref ref) =>
    switch (ref.watch(authProvider).value) {
      AuthAuthenticated(:final user) => user.taxpayer,
      _ => null,
    };
```

`lib/bootstrap.dart`: agregar los imports de `core/profile/session_taxpayer.dart` y `features/auth/presentation/auth_identity_provider.dart`, y el override:

```dart
  final container = ProviderContainer(
    overrides: [
      tokenRefresherProvider.overrideWith(
        (ref) => ref.watch(authTokenRefresherProvider),
      ),
      // Misma direccion que el refresher: `core/profile` declara que necesita
      // saber quien es el contribuyente, y auth, que lo sabe, se lo da desde
      // aca.
      sessionTaxpayerProvider.overrideWith(
        (ref) => ref.watch(authTaxpayerIdentityProvider),
      ),
    ],
  );
```

- [ ] **Step 5: Generar y correr**

Run: `make gen && fvm flutter test test/features/auth/ test/core/profile/ test/bootstrap_test.dart`
Expected: PASS. Si algún test existente construye `MeResponseDto` o `User` con los tres parámetros de siempre, sigue compilando porque los nuevos son opcionales.

- [ ] **Step 6: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/features/auth/ lib/bootstrap.dart test/support/taxpayer_fixtures.dart test/features/auth/
git commit -m "feat(auth): publish the session taxpayer from /api/auth/me"
```

**Parada de revisión de la Fase 1.** Mostrar la salida real de `make test`.

---

## Fase 2 — `core/taxpayer/`

### Task 4: DTOs y formateo

**Files:**
- Create: `lib/core/taxpayer/taxpayer_profile_dto.dart`
- Create: `lib/core/taxpayer/taxpayer_format.dart`
- Test: `test/core/taxpayer/taxpayer_profile_dto_test.dart`
- Test: `test/core/taxpayer/taxpayer_format_test.dart`

**Interfaces:**
- Consumes: `formatRif` (Task 1), fixtures (Task 3).
- Produces:
  - `TaxpayerProfileDto`, `CodeDescriptionDto`, `FiscalAddressDto`, `CommercialRegistryDto` (freezed, todos los campos `String?`/DTO opcionales, con `fromJson`).
  - `abstract final class TaxpayerFormat` con: `notRegistered`, `notRegisteredDate`, `String? clean(String?)`, `String rif(String?)`, `String? nationalId(String?, {required String? rif})`, `String? date(String?)`, `String name(TaxpayerProfileDto)`, `String? shortAddress(FiscalAddressDto?)`, `String? fullAddress(FiscalAddressDto?)`, `String? givenName(String?)`.

- [ ] **Step 1: Tests que fallan**

`test/core/taxpayer/taxpayer_profile_dto_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

import '../../support/taxpayer_fixtures.dart';

void main() {
  test('natural: trae nombre de pila, cedula y domicilio', () {
    final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

    expect(dto.rif, 'V000000019');
    expect(dto.nationalId, '00000001');
    expect(dto.firstName, 'JOSÉ ÁNGEL');
    expect(dto.personhood?.code, '1');
    expect(dto.fiscalAddress?.city?.description, 'CARACAS');
    expect(dto.fiscalAddress?.premisesType?.code, isNull);
    expect(dto.certificateExpiry, '2027-03-16');
  });

  test('juridica: sin firstName, sin cedula, sin registro mercantil', () {
    final dto = TaxpayerProfileDto.fromJson(specialProfileJson);

    expect(dto.firstName, isNull);
    expect(dto.nationalId, isNull);
    expect(dto.lastName, 'EMPRESA ESPECIAL DE PRUEBA C.A');
    expect(dto.commercialRegistry, isNull);
  });

  test('las listas del backend no rompen el parseo', () {
    // `shareholders` y `taxObligations` no se modelan: el DTO tiene que
    // ignorarlas sin fallar.
    expect(
      () => TaxpayerProfileDto.fromJson(ordinaryProfileJson),
      returnsNormally,
    );
  });

  test('un cuerpo vacio produce un DTO vacio', () {
    final dto = TaxpayerProfileDto.fromJson(const {});

    expect(dto.rif, isNull);
    expect(dto.fiscalAddress, isNull);
  });
}
```

`test/core/taxpayer/taxpayer_format_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

import '../../support/taxpayer_fixtures.dart';

void main() {
  final natural = TaxpayerProfileDto.fromJson(naturalProfileJson);
  final special = TaxpayerProfileDto.fromJson(specialProfileJson);

  group('clean', () {
    test('centinelas y vacios cuentan como ausentes', () {
      for (final value in [null, '', '  ', 'NO APLICA', 'no indica', 'null']) {
        expect(TaxpayerFormat.clean(value), isNull, reason: '$value');
      }
    });

    test('colapsa espacios repetidos', () {
      expect(TaxpayerFormat.clean('  CALLE   1 '), 'CALLE 1');
    });
  });

  test('rif: formateado, o No registrado', () {
    expect(TaxpayerFormat.rif('J000000035'), 'J-00000003-5');
    expect(TaxpayerFormat.rif(null), 'No registrado');
  });

  test('cedula con la letra del RIF y puntos de miles', () {
    expect(
      TaxpayerFormat.nationalId('00000001', rif: 'V000000019'),
      'V-00.000.001',
    );
    expect(
      TaxpayerFormat.nationalId('17855550', rif: 'E178555509'),
      'E-17.855.550',
    );
    expect(TaxpayerFormat.nationalId(null, rif: 'V000000019'), isNull);
  });

  test('fecha ISO a dd/MM/yyyy', () {
    expect(TaxpayerFormat.date('2027-03-16'), '16/03/2027');
    expect(TaxpayerFormat.date('16/03/2027'), isNull);
    expect(TaxpayerFormat.date(null), isNull);
  });

  test('nombre: natural une nombre y apellido; juridica solo razon social', () {
    expect(TaxpayerFormat.name(natural), 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    expect(TaxpayerFormat.name(special), 'EMPRESA ESPECIAL DE PRUEBA C.A');
    expect(
      TaxpayerFormat.name(const TaxpayerProfileDto(rif: 'J000000027')),
      'J-00000002-7',
    );
  });

  test('direccion corta', () {
    expect(
      TaxpayerFormat.shortAddress(natural.fiscalAddress),
      'CARACAS, Municipio LIBERTADOR',
    );
    expect(
      TaxpayerFormat.shortAddress(
        const FiscalAddressDto(
          state: CodeDescriptionDto(description: 'LARA'),
        ),
      ),
      'LARA',
    );
    expect(TaxpayerFormat.shortAddress(null), isNull);
  });

  test('direccion completa, sin centinelas y sin espacios dobles', () {
    expect(
      TaxpayerFormat.fullAddress(natural.fiscalAddress),
      'CALLE 1, NRO 10, SECTOR DE PRUEBA, CARACAS, DISTRITO CAPITAL',
    );
    expect(
      TaxpayerFormat.fullAddress(special.fiscalAddress),
      '19 CRUCE CON CALLE 13, EDIFICIO UNO PISO MEZZANINA, M-1, CENTRO, '
      'BARQUISIMETO, LARA',
    );
  });

  test('nombre de pila para el saludo', () {
    expect(TaxpayerFormat.givenName('JOSÉ ÁNGEL'), 'José');
    expect(TaxpayerFormat.givenName(null), isNull);
  });
}
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/taxpayer/`
Expected: FAIL, los archivos de `core/taxpayer/` no existen.

- [ ] **Step 3: Implementar los DTOs**

`lib/core/taxpayer/taxpayer_profile_dto.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'taxpayer_profile_dto.freezed.dart';
part 'taxpayer_profile_dto.g.dart';

/// Respuesta de `GET /api/taxpayers/profile/me`.
///
/// **Modela solo lo que la app mapea**, y todo es opcional: el backend omite
/// las secciones que no tiene (una persona juridica no trae `firstName` ni
/// `nationalId`, y ninguna de las cuentas de prueba trae registro mercantil).
///
/// Quedan afuera `shareholders`, `personalSignatures`, `taxObligations`,
/// `legalRepresentative`, `companyClass`, `fiscalYearEnd` y `secondaryPhone`.
/// Aparte de no usarse, asi ningun DTO tiene colecciones y freezed 3.2.5
/// genera codigo valido (ver la seccion de trampas de CLAUDE.md).
@freezed
abstract class TaxpayerProfileDto with _$TaxpayerProfileDto {
  /// Crea el DTO.
  const factory TaxpayerProfileDto({
    /// RIF sin guiones.
    String? rif,

    /// Cedula, solo en personas naturales.
    String? nationalId,

    /// Nombres, solo en personas naturales.
    String? firstName,

    /// Apellidos, o la razon social en una persona juridica.
    String? lastName,

    /// Personalidad (`1` natural venezolana, `3` juridica...).
    CodeDescriptionDto? personhood,

    /// Correo del contribuyente.
    String? email,

    /// Emision del certificado de RIF, ISO-8601.
    String? certificateIssuedOn,

    /// Vencimiento del certificado de RIF, ISO-8601.
    String? certificateExpiry,

    /// Domicilio fiscal.
    FiscalAddressDto? fiscalAddress,

    /// Registro mercantil, solo en personalidades 3, 5 y 6.
    CommercialRegistryDto? commercialRegistry,
  }) = _TaxpayerProfileDto;

  /// Deserializa desde JSON.
  factory TaxpayerProfileDto.fromJson(Map<String, dynamic> json) =>
      _$TaxpayerProfileDtoFromJson(json);
}

/// Par codigo / descripcion de los catalogos del padron.
///
/// **El valor util esta en [description]**: `roadType.description` es
/// `"19 CRUCE CON CALLE 13"`, no el nombre del tipo de via.
@freezed
abstract class CodeDescriptionDto with _$CodeDescriptionDto {
  /// Crea el par.
  const factory CodeDescriptionDto({
    /// Codigo del catalogo. Puede venir `null` con `NO APLICA`.
    String? code,

    /// Texto del catalogo, o el valor en los campos de direccion.
    String? description,
  }) = _CodeDescriptionDto;

  /// Deserializa desde JSON.
  factory CodeDescriptionDto.fromJson(Map<String, dynamic> json) =>
      _$CodeDescriptionDtoFromJson(json);
}

/// Domicilio fiscal, en partes.
@freezed
abstract class FiscalAddressDto with _$FiscalAddressDto {
  /// Crea el domicilio.
  const factory FiscalAddressDto({
    /// Via ("19 CRUCE CON CALLE 13").
    CodeDescriptionDto? roadType,

    /// Edificacion ("TORRE 7 PISO 6").
    CodeDescriptionDto? buildingType,

    /// Local ("6-2"), o `NO APLICA`.
    CodeDescriptionDto? premisesType,

    /// Sector ("CENTRO").
    CodeDescriptionDto? sectorType,

    /// Ciudad.
    CodeDescriptionDto? city,

    /// Municipio.
    CodeDescriptionDto? municipality,

    /// Estado.
    CodeDescriptionDto? state,

    /// Telefono principal.
    String? primaryPhone,
  }) = _FiscalAddressDto;

  /// Deserializa desde JSON.
  factory FiscalAddressDto.fromJson(Map<String, dynamic> json) =>
      _$FiscalAddressDtoFromJson(json);
}

/// Registro mercantil de una persona juridica.
@freezed
abstract class CommercialRegistryDto with _$CommercialRegistryDto {
  /// Crea el registro.
  const factory CommercialRegistryDto({
    /// Oficina de registro.
    String? registryOffice,

    /// Numero de documento.
    String? documentNumber,
  }) = _CommercialRegistryDto;

  /// Deserializa desde JSON.
  factory CommercialRegistryDto.fromJson(Map<String, dynamic> json) =>
      _$CommercialRegistryDtoFromJson(json);
}
```

- [ ] **Step 4: Implementar el formateo**

`lib/core/taxpayer/taxpayer_format.dart`:

```dart
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

/// Formateo de los datos del padron, compartido por Inicio, Perfil y RIF.
///
/// Vive en `core` porque las tres features lo necesitan igual, y tres copias
/// de "como se escribe un RIF" terminan discrepando. Las features mapean a sus
/// entities en su propio `data/`, pero con estas piezas.
///
/// Los textos quedan en la caja del backend (mayusculas), como en los
/// documentos del SENIAT: pasar "EXICOL C.A" a formato titulo rompe siglas. La
/// unica excepcion es [givenName], que es un saludo.
abstract final class TaxpayerFormat {
  /// Dato que el contrato modela pero no vino para este contribuyente.
  static const notRegistered = 'No registrado';

  /// Fecha que el contrato modela pero no vino o no se pudo leer.
  static const notRegisteredDate = 'No registrada';

  /// Valores con los que el padron dice "no hay dato".
  static const _sentinels = {'NO APLICA', 'NO INDICA', 'NULL'};

  static final _spaces = RegExp(r'\s+');
  static final _digits = RegExp(r'^\d+$');

  /// Recorta, colapsa espacios repetidos, y devuelve `null` si queda vacio o
  /// es un centinela del padron.
  static String? clean(String? value) {
    if (value == null) return null;
    final text = value.trim().replaceAll(_spaces, ' ');
    if (text.isEmpty || _sentinels.contains(text.toUpperCase())) return null;
    return text;
  }

  /// RIF formateado, o [notRegistered].
  static String rif(String? raw) {
    final value = clean(raw);
    return value == null ? notRegistered : formatRif(value);
  }

  /// Cedula con la letra del RIF y puntos de miles (`V-17.855.550`).
  ///
  /// La letra sale del RIF porque la cedula viaja sin ella. Si la cedula no son
  /// solo digitos, se devuelve tal cual.
  static String? nationalId(String? id, {required String? rif}) {
    final digits = clean(id);
    if (digits == null) return null;
    if (!_digits.hasMatch(digits)) return digits;

    final letter = clean(rif)?.substring(0, 1).toUpperCase() ?? 'V';
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
      grouped.write(digits[i]);
    }
    return '$letter-$grouped';
  }

  /// Fecha ISO-8601 (`2027-03-16`) como `16/03/2027`, o `null` si no parsea.
  static String? date(String? iso) {
    final value = clean(iso);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;

    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}';
  }

  /// Nombre para mostrar.
  ///
  /// En una persona juridica el backend manda la razon social en `lastName` y
  /// nada en `firstName`, asi que la misma regla sirve para las dos. Sin
  /// ninguno de los dos, el RIF formateado.
  static String name(TaxpayerProfileDto dto) {
    final parts = [clean(dto.firstName), clean(dto.lastName)].nonNulls;
    return parts.isEmpty ? rif(dto.rif) : parts.join(' ');
  }

  /// Direccion corta para una fila de menu: `CARACAS, Municipio LIBERTADOR`.
  ///
  /// Sin ciudad ni municipio, el estado. Sin nada, `null`.
  static String? shortAddress(FiscalAddressDto? address) {
    if (address == null) return null;
    final city = clean(address.city?.description);
    final municipality = clean(address.municipality?.description);
    final parts = [
      city,
      if (municipality != null) 'Municipio $municipality',
    ].nonNulls;
    if (parts.isNotEmpty) return parts.join(', ');
    return clean(address.state?.description);
  }

  /// Direccion completa: via, edificacion, local, sector, ciudad y estado.
  static String? fullAddress(FiscalAddressDto? address) {
    if (address == null) return null;
    final parts = [
      address.roadType,
      address.buildingType,
      address.premisesType,
      address.sectorType,
      address.city,
      address.state,
    ].map((part) => clean(part?.description)).nonNulls;
    return parts.isEmpty ? null : parts.join(', ');
  }

  /// Primer nombre con mayuscula inicial, para el saludo del Inicio.
  ///
  /// "VÍCTOR JOSÉ" -> "Víctor". Es la unica pieza que no respeta la caja del
  /// backend: "Hola, VÍCTOR" se lee como un grito.
  static String? givenName(String? firstName) {
    final value = clean(firstName);
    if (value == null) return null;
    final first = value.split(' ').first;
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }
}
```

- [ ] **Step 5: Generar y correr**

Run: `make gen && fvm flutter test test/core/taxpayer/`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/core/taxpayer/taxpayer_profile_dto*.dart lib/core/taxpayer/taxpayer_format.dart test/core/taxpayer/
git commit -m "feat(taxpayer): profile DTOs and shared formatting"
```

---

### Task 5: API, fuente con caché de sesión, fake y providers

**Files:**
- Create: `lib/core/taxpayer/taxpayer_api.dart`
- Create: `lib/core/taxpayer/taxpayer_profile_source.dart`
- Create: `lib/core/taxpayer/taxpayer_providers.dart`
- Test: `test/core/taxpayer/taxpayer_profile_source_test.dart`

**Interfaces:**
- Consumes: `TaxpayerProfileDto` (Task 4), `SessionController`, `dioProvider`, `sessionControllerProvider`, `failureFrom`.
- Produces:
  - `abstract interface class TaxpayerProfileSource { Future<Result<TaxpayerProfileDto>> me(); }`
  - `ApiTaxpayerProfileSource(TaxpayerApi api, SessionController session)` con `dispose()`.
  - `FakeTaxpayerProfileSource({Duration latency})` con `static const demoProfile`.
  - `taxpayerProfileSourceProvider` → `TaxpayerProfileSource`, `keepAlive`.

- [ ] **Step 1: Test que falla**

`test/core/taxpayer/taxpayer_profile_source_test.dart`:

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';

import '../../support/in_memory_secure_storage.dart';
import '../../support/taxpayer_fixtures.dart';

class _MockApi extends Mock implements TaxpayerApi {}

void main() {
  late _MockApi api;
  late SessionController session;
  late ApiTaxpayerProfileSource source;

  final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

  setUp(() async {
    api = _MockApi();
    session = SessionController(TokenStore(InMemorySecureStorage()));
    await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
    source = ApiTaxpayerProfileSource(api, session);
    addTearDown(source.dispose);
  });

  DioException serverError() {
    final options = RequestOptions(path: '/api/taxpayers/profile/me');
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(requestOptions: options, statusCode: 500),
    );
  }

  test('dos consumidores simultaneos comparten una sola request', () async {
    final completer = Completer<TaxpayerProfileDto>();
    when(api.profileMe).thenAnswer((_) => completer.future);

    final first = source.me();
    final second = source.me();
    completer.complete(dto);

    expect((await first as Success).value, dto);
    expect((await second as Success).value, dto);
    verify(api.profileMe).called(1);
  });

  test('un exito queda cacheado', () async {
    when(api.profileMe).thenAnswer((_) async => dto);

    await source.me();
    await source.me();

    verify(api.profileMe).called(1);
  });

  test('un error no se cachea: el reintento vuelve a pedir', () async {
    var calls = 0;
    when(api.profileMe).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw serverError();
      return dto;
    });

    final failed = await source.me();
    final retried = await source.me();

    expect(failed, isA<Error<TaxpayerProfileDto>>());
    expect((failed as Error).failure, isA<ServerFailure>());
    expect(retried, isA<Success<TaxpayerProfileDto>>());
    verify(api.profileMe).called(2);
  });

  test('cerrar sesion limpia la cache', () async {
    // Sin esto, entrar con otra cuenta en el mismo proceso mostraria el
    // perfil de la anterior.
    when(api.profileMe).thenAnswer((_) async => dto);
    await source.me();

    await session.logout();
    await session.onAuthenticated(const AuthTokens(accessToken: 'otro'));
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('una respuesta vieja no repuebla la cache tras el logout', () async {
    final slow = Completer<TaxpayerProfileDto>();
    when(api.profileMe).thenAnswer((_) => slow.future);

    final pending = source.me();
    await session.logout();
    slow.complete(dto);
    await pending;

    when(api.profileMe).thenAnswer((_) async => dto);
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('un cuerpo que no encaja es un UnknownFailure, no un crash', () async {
    when(api.profileMe).thenThrow(TypeError());

    final result = await source.me();

    expect((result as Error).failure, isA<UnknownFailure>());
  });

  test('el fake devuelve a la persona natural de la demo', () async {
    const fake = FakeTaxpayerProfileSource(latency: Duration.zero);

    final result = await fake.me();

    expect((result as Success).value.personhood?.code, '1');
  });
}
```

- [ ] **Step 2: Correrlo y ver que falla**

Run: `fvm flutter test test/core/taxpayer/taxpayer_profile_source_test.dart`
Expected: FAIL, `taxpayer_api.dart` no existe.

- [ ] **Step 3: Implementar**

`lib/core/taxpayer/taxpayer_api.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

part 'taxpayer_api.g.dart';

/// Cliente REST del servicio `ve.gov.seniat.taxpayer`.
///
/// Solo expone `profile/me`. `GET /api/taxpayers/profile?identifier=` existe,
/// pero es **solo para funcionarios**: a un contribuyente le responde 403, asi
/// que no tiene sentido declararlo aca. Ver `docs/backend-api.md`.
@RestApi()
abstract class TaxpayerApi {
  /// Crea el cliente sobre [dio].
  factory TaxpayerApi(Dio dio, {String? baseUrl}) = _TaxpayerApi;

  /// Perfil del padron de quien inicio sesion.
  ///
  /// El contribuyente sale del token, no de la peticion. `Accept-Language` va
  /// explicito para que los mensajes de error lleguen en español aunque el
  /// servidor cambie su idioma por defecto.
  @GET('/api/taxpayers/profile/me')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<TaxpayerProfileDto> profileMe();
}
```

`lib/core/taxpayer/taxpayer_profile_source.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';

/// Perfil del padron de quien inicio sesion.
///
/// Lo consumen Inicio, Perfil y RIF, y por eso vive en `core` (regla 6 de
/// CLAUDE.md). Devuelve el DTO dentro de un [Result]: **aca muere el
/// `DioException`**, y cada feature mapea el DTO a su entity en su `data/`.
abstract interface class TaxpayerProfileSource {
  /// `GET /api/taxpayers/profile/me`. Nunca lanza.
  Future<Result<TaxpayerProfileDto>> me();
}

/// Implementacion real, con una cache que dura lo que la sesion.
///
/// - **Una sola request aunque la pidan varias pantallas a la vez**: se
///   comparte el `Future` en vuelo.
/// - **Un error no se guarda**, asi el "Reintentar" de cada pantalla vuelve a
///   pedir.
/// - **Se limpia cuando la sesion deja de estar autenticada.** Sin esto, entrar
///   con otra cuenta en el mismo proceso mostraria el perfil de la anterior.
///
/// No hay expiracion por tiempo: el dato del padron no cambia de forma
/// relevante durante una sesion de 24 h.
class ApiTaxpayerProfileSource implements TaxpayerProfileSource {
  /// Crea la fuente y se suscribe a [session].
  ApiTaxpayerProfileSource(this._api, this._session) {
    _session.addListener(_handleSessionChange);
  }

  final TaxpayerApi _api;
  final SessionController _session;
  Future<Result<TaxpayerProfileDto>>? _cached;

  @override
  Future<Result<TaxpayerProfileDto>> me() {
    final cached = _cached;
    if (cached != null) return cached;

    final request = _fetch();
    _cached = request;
    // Se descarta solo si sigue siendo la request vigente: si hubo logout
    // mientras volaba, la cache ya se limpio y no hay que tocarla.
    request.then((result) {
      if (result is Error && identical(_cached, request)) _cached = null;
    });
    return request;
  }

  Future<Result<TaxpayerProfileDto>> _fetch() async {
    try {
      return Success(await _api.profileMe());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un cambio de contrato revienta en el `fromJson` generado con un
      // `TypeError`, no con un `DioException`. Dejarlo escapar seria un crash.
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }

  void _handleSessionChange() {
    if (_session.status != SessionStatus.authenticated) _cached = null;
  }

  /// Quita la suscripcion a la sesion.
  void dispose() => _session.removeListener(_handleSessionChange);
}

/// Implementacion en memoria para `USE_FAKE_AUTH`.
///
/// Devuelve a Mariana Salas, persona natural, coherente con el usuario del
/// `FakeAuthRemoteDataSource` y con los datos de demostracion del resto de la
/// app. Nada de lo que hay aca es un dato real.
class FakeTaxpayerProfileSource implements TaxpayerProfileSource {
  /// Crea el fake.
  const FakeTaxpayerProfileSource({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  /// Perfil que devuelve.
  static const demoProfile = TaxpayerProfileDto(
    rif: 'V000000010',
    nationalId: '00000001',
    firstName: 'MARIANA',
    lastName: 'SALAS',
    personhood: CodeDescriptionDto(
      code: '1',
      description: 'PERSONA NATURAL VENEZOLANA',
    ),
    email: 'mariana.salas@ejemplo.test',
    certificateIssuedOn: '2024-03-12',
    certificateExpiry: '2027-03-12',
    fiscalAddress: FiscalAddressDto(
      roadType: CodeDescriptionDto(description: 'AV. PRINCIPAL'),
      sectorType: CodeDescriptionDto(description: 'CENTRO'),
      city: CodeDescriptionDto(description: 'CARACAS'),
      municipality: CodeDescriptionDto(description: 'LIBERTADOR'),
      state: CodeDescriptionDto(description: 'DISTRITO CAPITAL'),
      primaryPhone: '0412-000-0001',
    ),
  );

  @override
  Future<Result<TaxpayerProfileDto>> me() async {
    await Future<void>.delayed(latency);
    return const Success(demoProfile);
  }
}
```

`lib/core/taxpayer/taxpayer_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';

part 'taxpayer_providers.g.dart';

/// Cliente REST de `tax-payer` sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
TaxpayerApi taxpayerApi(Ref ref) => TaxpayerApi(ref.watch(dioProvider));

/// Fuente activa del perfil del padron, real o falsa segun el flavor.
///
/// `keepAlive` porque la cache es justamente lo que evita pedir el perfil una
/// vez por pantalla. `AppConfig.useFakeAuth` ya cruza la bandera con el
/// flavor, asi que el fake no puede colarse fuera de `dev`.
@Riverpod(keepAlive: true)
TaxpayerProfileSource taxpayerProfileSource(Ref ref) {
  if (AppConfig.useFakeAuth) return const FakeTaxpayerProfileSource();

  final source = ApiTaxpayerProfileSource(
    ref.watch(taxpayerApiProvider),
    ref.watch(sessionControllerProvider),
  );
  ref.onDispose(source.dispose);
  return source;
}
```

- [ ] **Step 4: Generar y correr**

Run: `make gen && fvm flutter test test/core/taxpayer/`
Expected: PASS.

- [ ] **Step 5: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/core/taxpayer/ test/core/taxpayer/
git commit -m "feat(taxpayer): shared profile source with a session cache"
```

**Parada de revisión de la Fase 2.** Mostrar la salida real de `make test`.

---

## Fase 3 — Perfil y RIF

### Task 6: Perfil desde `tax-payer`

**Files:**
- Modify: `lib/core/config/app_config.dart` (agregar `isDev`)
- Modify: `lib/features/profile/domain/entities/user_profile.dart`
- Create: `lib/features/profile/data/taxpayer_user_profile_mapper.dart`
- Modify: `lib/features/profile/data/profile_repository_impl.dart`
- Modify: `lib/features/profile/presentation/profile_providers.dart`
- Modify: `lib/features/profile/presentation/screens/profile_screen.dart`
- Modify: `lib/features/profile/domain/profile_repository.dart` (dartdoc del contrato)
- Test: `test/features/profile/data/profile_repository_impl_test.dart`
- Test: `test/features/profile/presentation/profile_screens_test.dart`

**Interfaces:**
- Consumes: `TaxpayerProfileSource` (Task 5), `TaxpayerFormat` (Task 4), `TaxpayerIdentity`, `sessionTaxpayerProvider`, `ownProfileLabel` (Tasks 1-2).
- Produces:
  - `AppConfig.isDev` (`bool`, no lanza).
  - `UserProfile` con `identityVerified` (`bool?`), `completeness` (`int?`), `lastPasswordChange` (`String?`), `linkedCompanies` (`int?`), `certificate` (`String?`).
  - `extension TaxpayerUserProfileMapper on TaxpayerProfileDto { UserProfile toUserProfile({required bool includePlaceholders}); }`
  - `ProfileRepositoryImpl({required TaxpayerProfileSource source, required TaxpayerIdentity? identity, required bool includePlaceholders, ProfileRepository demo})`.

- [ ] **Step 1: Tests que fallan**

Agregar a `test/features/profile/data/profile_repository_impl_test.dart` (imports y un grupo nuevo; los tests existentes de `DemoProfileRepository` se quedan):

```dart
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';

import '../../../support/taxpayer_fixtures.dart';

class _MockSource extends Mock implements TaxpayerProfileSource {}

const _identity = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
);
```

```dart
  group('ProfileRepositoryImpl', () {
    late _MockSource source;

    setUp(() {
      source = _MockSource();
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );
    });

    ProfileRepositoryImpl repo({
      TaxpayerIdentity? identity = _identity,
      bool includePlaceholders = false,
    }) => ProfileRepositoryImpl(
      source: source,
      identity: identity,
      includePlaceholders: includePlaceholders,
      demo: _repository,
    );

    test('mapea la identidad real del padron', () async {
      final profile = (await repo().profile() as Success<UserProfile>).value;

      expect(profile.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(profile.taxId, 'V-00000001-9');
      expect(profile.email, 'PERSONA.NATURAL@EJEMPLO.TEST');
      expect(profile.phone, '0212-0000001');
      expect(profile.address, 'CARACAS, Municipio LIBERTADOR');
    });

    test('fuera de dev, lo que el backend no modela queda en null', () async {
      final profile = (await repo().profile() as Success<UserProfile>).value;

      expect(profile.identityVerified, isNull);
      expect(profile.completeness, isNull);
      expect(profile.lastPasswordChange, isNull);
      expect(profile.linkedCompanies, isNull);
      expect(profile.certificate, isNull);
    });

    test('en dev se rellena con la demo', () async {
      final profile =
          (await repo(includePlaceholders: true).profile()
                  as Success<UserProfile>)
              .value;

      expect(profile.identityVerified, isTrue);
      expect(profile.completeness, 87);
      expect(profile.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    });

    test('lo que no vino es "No registrado", tambien en dev', () async {
      when(source.me).thenAnswer(
        (_) async => const Success(TaxpayerProfileDto(rif: 'J000000027')),
      );

      final profile =
          (await repo(includePlaceholders: true).profile()
                  as Success<UserProfile>)
              .value;

      expect(profile.email, 'No registrado');
      expect(profile.phone, 'No registrado');
      expect(profile.address, 'No registrado');
    });

    test('propaga el error de la fuente', () async {
      when(source.me).thenAnswer(
        (_) async => const Error(
          UnknownFailure(
            message: 'El contribuyente solicitado no existe en nuestra '
                'Base de Datos.',
          ),
        ),
      );

      final result = await repo().profile();

      expect(
        (result as Error).failure.message,
        contains('no existe en nuestra Base de Datos'),
      );
    });

    test('sin identidad de sesion delega en la demo', () async {
      final profile =
          (await repo(identity: null).profile() as Success<UserProfile>).value;

      expect(profile.fullName, 'Mariana Salas');
      verifyNever(source.me);
    });
  });
```

Agregar a `test/features/profile/presentation/profile_screens_test.dart` un test que monte `ProfileScreen` con un repositorio que devuelva un perfil con los campos nullable en `null`, y la identidad especial (ajustar al helper de montaje que ya usa el archivo; el provider del repositorio se sobreescribe con `overrideWithValue` y `sessionTaxpayerProvider.overrideWithValue(...)`):

```dart
  testWidgets(
    'sin datos de relleno oculta las metricas y los detalles inventados',
    (tester) async {
      const bare = UserProfile(
        fullName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
        taxId: 'J-00000003-5',
        email: 'ESPECIAL@EJEMPLO.TEST',
        phone: '0251-0000003',
        address: 'BARQUISIMETO, Municipio IRIBARREN',
      );
      // Montar ProfileScreen con profileRepositoryProvider devolviendo `bare`
      // (mock con `when(repository.profile).thenAnswer(...)`) y
      // sessionTaxpayerProvider con la identidad juridica especial.

      expect(find.text('Completitud'), findsNothing);
      expect(find.text('Identidad'), findsNothing);
      expect(find.text('Empresas vinculadas'), findsOneWidget);
      expect(find.text('1 empresa'), findsNothing);
      expect(find.text('Validada con el SAIME'), findsNothing);
      expect(find.text('Contribuyente especial'), findsOneWidget);
      expect(find.text('Perfil personal'), findsNothing);
    },
  );
```

Para escribir este test hay que abrir `profile_screens_test.dart`, reutilizar su función de montaje (hoy sobreescribe `profileRepositoryProvider` con `DemoProfileRepository`) y agregarle dos parámetros opcionales: `ProfileRepository? repository` y `TaxpayerIdentity? identity`.

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/profile/`
Expected: FAIL, `ProfileRepositoryImpl` no existe y el constructor de `UserProfile` exige los campos.

- [ ] **Step 3: `AppConfig.isDev`**

En `lib/core/config/app_config.dart`, junto a `useFakeAuth`:

```dart
  /// `true` solo en el flavor `dev`.
  ///
  /// A diferencia de [flavor], **no lanza** con un `FLAVOR` vacio o
  /// desconocido: devuelve `false`. Lo usan los providers que eligen si
  /// rellenar datos de demostracion, y esos providers tambien se construyen
  /// en los tests, que corren sin dart-define.
  static bool get isDev => _flavorName == Flavor.dev.name;
```

- [ ] **Step 4: Entity nullable**

En `lib/features/profile/domain/entities/user_profile.dart`, los cinco campos pasan a opcionales:

```dart
    /// `true` si la identidad esta validada con el SAIME.
    ///
    /// `null` si no se sabe: el backend todavia no lo expone.
    bool? identityVerified,

    /// Que tan completo esta el expediente, de 0 a 100. `null` si no se sabe.
    int? completeness,
```

```dart
    /// Estado del certificado electronico ("Vigente · vence 10/01/2027").
    /// `null` si no se sabe.
    String? certificate,

    /// Cuando se cambio la clave por ultima vez. `null` si no se sabe.
    String? lastPasswordChange,

    /// Cuantas empresas tiene vinculadas. `null` si no se sabe.
    int? linkedCompanies,
```

Los otros cinco campos siguen `required`. Actualizar el dartdoc de la clase: "Es **siempre la cuenta que inicio sesion**: la persona, o la empresa cuando la cuenta es de una empresa."

- [ ] **Step 5: Mapper**

`lib/features/profile/data/taxpayer_user_profile_mapper.dart`:

```dart
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';

/// Mapeo del perfil del padron a la identidad que muestra Perfil.
extension TaxpayerUserProfileMapper on TaxpayerProfileDto {
  /// Devuelve el [UserProfile] de este contribuyente.
  ///
  /// Lo que el contrato modela y no vino se muestra como "No registrado":
  /// es un hecho real sobre el contribuyente. Lo que el contrato **no**
  /// modela —validacion de identidad, completitud, ultimo cambio de clave,
  /// empresas vinculadas, certificado— se rellena con la demo solo si
  /// [includePlaceholders], que el provider enciende unicamente en `dev`.
  UserProfile toUserProfile({required bool includePlaceholders}) {
    // Valores de relleno. Cada uno espera un dato de backend:
    // identityVerified <- estado de la verificacion SAIME de la cuenta;
    // completeness <- expediente; lastPasswordChange <- auth-service;
    // linkedCompanies <- relaciones del contribuyente; certificate <-
    // servicio de certificados.
    const demo = ProfileDemoSource.profile;

    return UserProfile(
      fullName: TaxpayerFormat.name(this),
      taxId: TaxpayerFormat.rif(rif),
      email: TaxpayerFormat.clean(email) ?? TaxpayerFormat.notRegistered,
      phone:
          TaxpayerFormat.clean(fiscalAddress?.primaryPhone) ??
          TaxpayerFormat.notRegistered,
      address:
          TaxpayerFormat.shortAddress(fiscalAddress) ??
          TaxpayerFormat.notRegistered,
      identityVerified: includePlaceholders ? demo.identityVerified : null,
      completeness: includePlaceholders ? demo.completeness : null,
      certificate: includePlaceholders ? demo.certificate : null,
      lastPasswordChange: includePlaceholders ? demo.lastPasswordChange : null,
      linkedCompanies: includePlaceholders ? demo.linkedCompanies : null,
    );
  }
}
```

- [ ] **Step 6: Repositorio y provider**

Agregar al final de `lib/features/profile/data/profile_repository_impl.dart` (con los imports de `core/profile/taxpayer_identity.dart`, `core/taxpayer/taxpayer_profile_source.dart` y el mapper):

```dart
/// Implementacion de [ProfileRepository] sobre el padron.
///
/// Solo [profile] sale del backend (`GET /api/taxpayers/profile/me`).
/// [security] y [companies] no tienen endpoint y siguen en la demo.
///
/// **Sin identidad de sesion delega todo en la demo**, que es el
/// comportamiento que la app tenia antes de conocer al contribuyente. Es lo
/// que ven los tests que no sobreescriben la identidad.
class ProfileRepositoryImpl implements ProfileRepository {
  /// Crea el repositorio.
  const ProfileRepositoryImpl({
    required TaxpayerProfileSource source,
    required TaxpayerIdentity? identity,
    required bool includePlaceholders,
    ProfileRepository demo = const DemoProfileRepository(),
  }) : _source = source,
       _identity = identity,
       _includePlaceholders = includePlaceholders,
       _demo = demo;

  final TaxpayerProfileSource _source;
  final TaxpayerIdentity? _identity;
  final bool _includePlaceholders;
  final ProfileRepository _demo;

  @override
  Future<Result<UserProfile>> profile() async {
    if (_identity == null) return _demo.profile();

    return switch (await _source.me()) {
      Success(:final value) => Success(
        value.toUserProfile(includePlaceholders: _includePlaceholders),
      ),
      Error(:final failure) => Error<UserProfile>(failure),
    };
  }

  @override
  Future<Result<SecuritySettings>> security() => _demo.security();

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() => _demo.companies();
}
```

`lib/features/profile/presentation/profile_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';

part 'profile_providers.g.dart';

/// Repositorio de Perfil.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo. El relleno de demo se enciende solo en `dev`.
@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) => ProfileRepositoryImpl(
  source: ref.watch(taxpayerProfileSourceProvider),
  identity: ref.watch(sessionTaxpayerProvider),
  includePlaceholders: AppConfig.isDev,
);
```

En `lib/features/profile/domain/profile_repository.dart`, reemplazar la tabla "Contrato previsto" del dartdoc por:

```dart
/// Contrato:
///
/// | Metodo | Path |
/// |---|---|
/// | [profile] | `GET /api/taxpayers/profile/me` |
/// | [security] | sin endpoint todavia |
/// | [companies] | sin endpoint todavia |
```

- [ ] **Step 7: Pantalla**

En `lib/features/profile/presentation/screens/profile_screen.dart`:

1. `_Loaded` pasa a leer la identidad para el rótulo. Convertirlo en `ConsumerWidget` y usar:

```dart
    final identity = ref.watch(sessionTaxpayerProvider);
    final stats = _HeaderStats.of(profile);
```

```dart
        DetailHeader(
          title: profile.fullName,
          contextLine: ownProfileLabel(identity),
          subtitle: profile.taxId,
          trailing: _Avatar(initials: profile.initials),
          bottom: stats,
        ),
```

Con los imports `core/profile/profile_context.dart` y `core/profile/session_taxpayer.dart`.

2. Los tres detalles inventados pasan a opcionales:

```dart
                  _MenuItem(
                    label: 'Empresas vinculadas',
                    detail: switch (profile.linkedCompanies) {
                      null => null,
                      1 => '1 empresa',
                      final n => '$n empresas',
                    },
                    icon: Icons.business_outlined,
                    destination: ProfileDestination.companies,
                  ),
                  _MenuItem(
                    label: 'Certificado electrónico',
                    detail: profile.certificate,
                    icon: Icons.verified_user_outlined,
                    destination: ProfileDestination.certificate,
                  ),
```

```dart
                  _MenuItem(
                    label: 'Verificar identidad',
                    detail: switch (profile.identityVerified) {
                      null => null,
                      true => 'Validada con el SAIME',
                      false => 'Pendiente de validar',
                    },
                    icon: Icons.badge_outlined,
                    destination: ProfileDestination.identity,
                  ),
```

3. `_MenuItem.detail` pasa a `String?`. En `_MenuRow`:

```dart
      label: item.detail == null
          ? item.label
          : '${item.label}. ${item.detail}',
```

```dart
                    if (item.detail case final detail?)
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
```

4. `_HeaderStats` arma solo las métricas conocidas, y devuelve `null` si no queda ninguna:

```dart
/// Las metricas del encabezado que se conocen.
///
/// Una metrica en `null` no se inventa ni se rotula "No disponible": se
/// omite. Sin ninguna, no hay fila (ver `of`).
class _HeaderStats extends StatelessWidget {
  const _HeaderStats({required this.stats});

  /// Devuelve la fila, o `null` si no hay ninguna metrica que mostrar.
  static _HeaderStats? of(UserProfile profile) {
    final stats = [
      if (profile.completeness case final completeness?)
        _Stat(label: 'Completitud', value: '$completeness%'),
      if (profile.identityVerified case final verified?)
        _Stat(
          label: 'Identidad',
          value: verified ? 'Verificada' : 'Pendiente',
        ),
    ];
    return stats.isEmpty ? null : _HeaderStats(stats: stats);
  }

  final List<_Stat> stats;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: stats,
    );
  }
}
```

- [ ] **Step 8: Generar y correr**

Run: `make gen && fvm flutter test test/features/profile/`
Expected: PASS. El test existente "el perfil trae la identidad de la demo" sigue en verde: `DemoProfileRepository` no cambió.

- [ ] **Step 9: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/core/config/app_config.dart lib/features/profile/ test/features/profile/
git commit -m "feat(profile): profile from the taxpayer registry"
```

---

### Task 7: RIF digital desde `tax-payer`

**Files:**
- Modify: `lib/features/credentials/domain/entities/credentials.dart` (`TaxIdCard.activity`)
- Create: `lib/features/credentials/data/taxpayer_tax_id_mapper.dart`
- Modify: `lib/features/credentials/data/credentials_repository_impl.dart`
- Modify: `lib/features/credentials/presentation/credentials_providers.dart`
- Modify: `lib/features/credentials/domain/credentials_repository.dart` (dartdoc)
- Test: `test/features/credentials/data/credentials_repository_impl_test.dart`

**Interfaces:**
- Consumes: `TaxpayerProfileSource`, `TaxpayerFormat`, `TaxpayerIdentity`, `personhoodFromCode`, `AppConfig.isDev`, `sessionTaxpayerProvider`.
- Produces:
  - `TaxIdCard.activity` → `String?`.
  - `extension TaxpayerTaxIdMapper on TaxpayerProfileDto { TaxIdCard toTaxIdCard({required DateTime now, required bool includePlaceholders}); }`
  - `CredentialStatus credentialStatusFor(String? expiryIso, DateTime now)`.
  - `CredentialsRepositoryImpl({required TaxpayerProfileSource source, required TaxpayerIdentity? identity, required bool includePlaceholders, DateTime Function() now, CredentialsRepository demo})`.

**Nota de planificación:** la pantalla del RIF (`tax_id_card_screen.dart`) **no pinta** `activity`, `address`, `issuedAt` ni `expiresAt`. Que `activity` quede en `null` no requiere cambios de UI. El spec (§ 3.7) decía "se oculta la fila Actividad": esa fila no existe.

**Nota de planificación:** el certificado electrónico de demo rechaza cualquier RIF que no sea el de la demo. Para una cuenta jurídica (RIF propio desconocido para la demo), `certificate()` devolvería "No encontramos esa empresa". Para el **perfil propio**, se superpone la identidad real (titular y RIF) sobre la plantilla de demo que corresponde a la personalidad, con la misma regla que el Inicio (spec § 3.5): pantalla sin endpoint, identidad real.

- [ ] **Step 1: Tests que fallan**

Agregar a `test/features/credentials/data/credentials_repository_impl_test.dart`:

```dart
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/credentials/data/taxpayer_tax_id_mapper.dart';

import '../../../support/taxpayer_fixtures.dart';

class _MockSource extends Mock implements TaxpayerProfileSource {}

const _naturalIdentity = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
);

const _specialIdentity = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
);

final _today = DateTime(2026, 9, 24);
```

```dart
  group('estado por vencimiento', () {
    test('vigente, vence pronto, vencido', () {
      expect(credentialStatusFor('2027-03-16', _today), CredentialStatus.valid);
      expect(
        credentialStatusFor('2027-03-16', DateTime(2027, 3, 1)),
        CredentialStatus.expiringSoon,
      );
      expect(
        credentialStatusFor('2027-03-16', DateTime(2027, 3, 16)),
        CredentialStatus.expiringSoon,
      );
      expect(
        credentialStatusFor('2027-03-16', DateTime(2027, 3, 17)),
        CredentialStatus.expired,
      );
      expect(credentialStatusFor(null, _today), CredentialStatus.valid);
    });
  });

  group('CredentialsRepositoryImpl', () {
    late _MockSource source;

    CredentialsRepositoryImpl repo(
      TaxpayerIdentity? identity, {
      bool includePlaceholders = false,
    }) => CredentialsRepositoryImpl(
      source: source,
      identity: identity,
      includePlaceholders: includePlaceholders,
      now: () => _today,
      demo: _repository,
    );

    setUp(() => source = _MockSource());

    test('persona natural: su RIF real, con cedula', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final card =
          (await repo(_naturalIdentity).taxIdCard(const PersonalProfile())
                  as Success<TaxIdCard>)
              .value;

      expect(card.holderName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(card.taxId, 'V-00000001-9');
      expect(card.contributorType, 'Natural');
      expect(card.backingDocumentLabel, 'Cédula');
      expect(card.backingDocument, 'V-00.000.001');
      expect(card.issuedAt, '16/03/2024');
      expect(card.expiresAt, '16/03/2027');
      expect(card.status, CredentialStatus.valid);
      expect(card.activity, isNull);
      expect(
        card.address,
        'CALLE 1, NRO 10, SECTOR DE PRUEBA, CARACAS, DISTRITO CAPITAL',
      );
    });

    test('empresa en su propio perfil: RIF real, registro No registrado',
        () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(specialProfileJson)),
      );

      final card =
          (await repo(_specialIdentity).taxIdCard(
                    const CompanyProfileSelection('J-00000003-5'),
                  )
                  as Success<TaxIdCard>)
              .value;

      expect(card.taxId, 'J-00000003-5');
      expect(card.contributorType, 'Jurídica');
      expect(card.backingDocumentLabel, 'Registro Mercantil');
      expect(card.backingDocument, 'No registrado');
    });

    test('en dev la actividad se rellena', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final card =
          (await repo(
                    _naturalIdentity,
                    includePlaceholders: true,
                  ).taxIdCard(const PersonalProfile())
                  as Success<TaxIdCard>)
              .value;

      expect(card.activity, isNotNull);
    });

    test('la empresa de demo de una persona sigue en demo', () async {
      final card =
          (await repo(_naturalIdentity).taxIdCard(_company)
                  as Success<TaxIdCard>)
              .value;

      expect(card.holderName, 'Inversiones Orinoco Digital, C.A.');
      verifyNever(source.me);
    });

    test('una empresa abre su certificado sin "no encontramos"', () async {
      final certificate =
          (await repo(_specialIdentity).certificate(
                    const CompanyProfileSelection('J-00000003-5'),
                  )
                  as Success<ElectronicCertificate>)
              .value;

      expect(certificate.holderName, 'EMPRESA ESPECIAL DE PRUEBA C.A');
      expect(certificate.taxId, 'J-00000003-5');
    });

    test('sin identidad delega en la demo', () async {
      final card =
          (await repo(null).taxIdCard(const PersonalProfile())
                  as Success<TaxIdCard>)
              .value;

      expect(card.holderName, 'Mariana Salas');
      verifyNever(source.me);
    });
  });
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/credentials/data/`
Expected: FAIL, `taxpayer_tax_id_mapper.dart` y `CredentialsRepositoryImpl` no existen.

- [ ] **Step 3: Entity**

En `lib/features/credentials/domain/entities/credentials.dart`, dentro de `TaxIdCard`:

```dart
    /// Actividad economica declarada. `null` si no se sabe: el padron no la
    /// expone todavia.
    String? activity,
```

(sin `required`).

- [ ] **Step 4: Mapper**

`lib/features/credentials/data/taxpayer_tax_id_mapper.dart`:

```dart
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/domain/entities/credentials.dart';

/// Dias antes del vencimiento en que el RIF pasa a "Vence pronto".
const _expiringSoonDays = 30;

/// Vigencia del RIF segun su fecha de vencimiento ISO-8601.
///
/// Se compara por dia calendario: el dia del vencimiento todavia es vigente
/// ("Vence pronto"), el siguiente ya no. Sin fecha legible, vigente: marcar
/// vencido un RIF porque el padron no mando la fecha seria alarmar sin motivo.
CredentialStatus credentialStatusFor(String? expiryIso, DateTime now) {
  final value = TaxpayerFormat.clean(expiryIso);
  final expiry = value == null ? null : DateTime.tryParse(value);
  if (expiry == null) return CredentialStatus.valid;

  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(expiry.year, expiry.month, expiry.day);
  if (day.isBefore(today)) return CredentialStatus.expired;
  if (day.difference(today).inDays <= _expiringSoonDays) {
    return CredentialStatus.expiringSoon;
  }
  return CredentialStatus.valid;
}

/// Mapeo del perfil del padron a la tarjeta del RIF.
extension TaxpayerTaxIdMapper on TaxpayerProfileDto {
  /// Devuelve la [TaxIdCard] de este contribuyente.
  ///
  /// **Supuesto:** `certificateExpiry` es la vigencia del RIF (regla de tres
  /// años, validacion V-13 del backend), no la del certificado electronico.
  TaxIdCard toTaxIdCard({
    required DateTime now,
    required bool includePlaceholders,
  }) {
    final legal =
        personhoodFromCode(TaxpayerFormat.clean(personhood?.code)) ==
        Personhood.legal;

    return TaxIdCard(
      holderName: TaxpayerFormat.name(this),
      taxId: TaxpayerFormat.rif(rif),
      backingDocumentLabel: legal ? 'Registro Mercantil' : 'Cédula',
      backingDocument:
          (legal ? _registry() : TaxpayerFormat.nationalId(nationalId, rif: rif)) ??
          TaxpayerFormat.notRegistered,
      contributorType: _contributorType(),
      // Relleno: espera la actividad economica del padron.
      activity: includePlaceholders
          ? (legal
                ? CredentialsDemoSource.companyTaxId.activity
                : CredentialsDemoSource.personalTaxId.activity)
          : null,
      address:
          TaxpayerFormat.fullAddress(fiscalAddress) ??
          TaxpayerFormat.notRegistered,
      status: credentialStatusFor(certificateExpiry, now),
      issuedAt:
          TaxpayerFormat.date(certificateIssuedOn) ??
          TaxpayerFormat.notRegisteredDate,
      expiresAt:
          TaxpayerFormat.date(certificateExpiry) ??
          TaxpayerFormat.notRegisteredDate,
    );
  }

  String? _registry() {
    final parts = [
      TaxpayerFormat.clean(commercialRegistry?.registryOffice),
      TaxpayerFormat.clean(commercialRegistry?.documentNumber),
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String _contributorType() =>
      switch (TaxpayerFormat.clean(personhood?.code)) {
        '1' || '2' || '4' => 'Natural',
        '3' => 'Jurídica',
        '5' => 'Gubernamental',
        '6' => 'Sucesión',
        _ =>
          TaxpayerFormat.clean(personhood?.description) ??
              TaxpayerFormat.notRegistered,
      };
}
```

Si `fvm dart format` deja una línea de más de 80 columnas en `backingDocument`, extraer la expresión a una variable local `document` antes del `return`.

- [ ] **Step 5: Repositorio y provider**

Agregar al final de `lib/features/credentials/data/credentials_repository_impl.dart`, con los imports de `core/profile/taxpayer_identity.dart`, `core/taxpayer/taxpayer_profile_source.dart`, `credentials_demo_source.dart` (ya está) y el mapper:

```dart
/// Implementacion de [CredentialsRepository] sobre el padron.
///
/// El RIF del **perfil propio** —el personal de una persona natural, o la
/// empresa de una cuenta de empresa— sale de `GET /api/taxpayers/profile/me`.
/// El de otra empresa sigue en la demo: el endpoint para terceros es solo de
/// funcionarios.
///
/// El certificado electronico no tiene endpoint. Para el perfil propio se
/// superpone la identidad real sobre la plantilla de demo, igual que el
/// Inicio; sin eso, una cuenta de empresa recibiria "No encontramos esa
/// empresa" porque su RIF no es el de la demo.
///
/// **Sin identidad de sesion delega todo en la demo.**
class CredentialsRepositoryImpl implements CredentialsRepository {
  /// Crea el repositorio.
  CredentialsRepositoryImpl({
    required TaxpayerProfileSource source,
    required TaxpayerIdentity? identity,
    required bool includePlaceholders,
    DateTime Function()? now,
    CredentialsRepository demo = const DemoCredentialsRepository(),
  }) : _source = source,
       _identity = identity,
       _includePlaceholders = includePlaceholders,
       _now = now ?? DateTime.now,
       _demo = demo;

  final TaxpayerProfileSource _source;
  final TaxpayerIdentity? _identity;
  final bool _includePlaceholders;
  final DateTime Function() _now;
  final CredentialsRepository _demo;

  @override
  Future<Result<TaxIdCard>> taxIdCard(ActiveProfile profile) async {
    final identity = _identity;
    if (identity == null || !_isOwn(profile, identity)) {
      return _demo.taxIdCard(profile);
    }

    return switch (await _source.me()) {
      Success(:final value) => Success(
        value.toTaxIdCard(
          now: _now(),
          includePlaceholders: _includePlaceholders,
        ),
      ),
      Error(:final failure) => Error<TaxIdCard>(failure),
    };
  }

  @override
  Future<Result<ElectronicCertificate>> certificate(
    ActiveProfile profile,
  ) async {
    final identity = _identity;
    if (identity == null || !_isOwn(profile, identity)) {
      return _demo.certificate(profile);
    }

    final template = identity.isLegalEntity
        ? CredentialsDemoSource.companyCertificate
        : CredentialsDemoSource.personalCertificate;
    return Success(
      ElectronicCertificate(
        holderName: identity.displayName,
        taxId: identity.displayRif,
        number: template.number,
        issuer: template.issuer,
        algorithm: template.algorithm,
        status: template.status,
        issuedAt: template.issuedAt,
        expiresAt: template.expiresAt,
        recentUses: template.recentUses,
      ),
    );
  }

  bool _isOwn(ActiveProfile profile, TaxpayerIdentity identity) =>
      switch (profile) {
        PersonalProfile() => true,
        CompanyProfileSelection(:final rif) => rif == identity.displayRif,
      };
}
```

`lib/features/credentials/presentation/credentials_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/credentials/data/credentials_repository_impl.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';

part 'credentials_providers.g.dart';

/// Repositorio de credenciales.
///
/// Observa la identidad de sesion; el relleno de demo solo en `dev`.
@Riverpod(keepAlive: true)
CredentialsRepository credentialsRepository(Ref ref) =>
    CredentialsRepositoryImpl(
      source: ref.watch(taxpayerProfileSourceProvider),
      identity: ref.watch(sessionTaxpayerProvider),
      includePlaceholders: AppConfig.isDev,
    );
```

En `lib/features/credentials/domain/credentials_repository.dart`, reemplazar "Contrato previsto: ..." por:

```dart
/// Contrato: el RIF propio sale de `GET /api/taxpayers/profile/me`. El RIF de
/// otra empresa y el certificado no tienen endpoint todavia.
```

- [ ] **Step 6: Generar y correr**

Run: `make gen && fvm flutter test test/features/credentials/`
Expected: PASS, incluidos los tests viejos de `DemoCredentialsRepository` y de las pantallas.

- [ ] **Step 7: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/features/credentials/ test/features/credentials/
git commit -m "feat(credentials): own tax id card from the taxpayer registry"
```

**Parada de revisión de la Fase 3.** Mostrar la salida real de `make test`.

---

## Fase 4 — Inicio

### Task 8: `CompanyDashboard` y vista de empresa para cuentas jurídicas

**Files:**
- Modify: `lib/features/home/domain/entities/company_dashboard.dart`
- Modify: `lib/features/home/presentation/screens/company_home_view.dart`
- Modify: `lib/features/home/presentation/screens/home_screen.dart`
- Test: `test/features/home/presentation/home_screens_test.dart`

**Interfaces:**
- Consumes: `sessionTaxpayerProvider`, `TaxpayerIdentity` (Tasks 1-2), `AppChip.onDark` (existe en `core/widgets/app_icon_badge.dart`).
- Produces:
  - `CompanyDashboard.personName` / `personRole` → `String?` (siguen en el constructor como `required`, pero nullable), `isSpecial` (`bool`, default `false`), `regimeLabel` (`String?`, default `null`).
  - `CompanyHomeView.onSwitchProfile` y `onBackToPersonal` → `VoidCallback?`. Con `null` no se pintan el botón de volver ni el chip de perfil.

- [ ] **Step 1: Tests que fallan**

En `test/features/home/presentation/home_screens_test.dart`, agregar un parámetro `TaxpayerIdentity? identity` a `pumpHome` que agregue `sessionTaxpayerProvider.overrideWithValue(identity)` a los overrides, y los tests:

```dart
  group('cuenta de empresa', () {
    const special = TaxpayerIdentity(
      rif: 'J000000035',
      displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
      personhood: Personhood.legal,
      regimeCode: '10',
      withholdingAgent: true,
    );

    const specialDashboard = CompanyDashboard(
      legalName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
      rif: 'J-00000003-5',
      status: 'Activa',
      personName: null,
      personRole: null,
      todayLabel: '28/07',
      summary: [
        StatusLine(text: 'Agente de retención', tone: StatusTone.ok),
      ],
      obligationsPending: 3,
      documentsUpToDate: 8,
      documentsTotal: 10,
      tasks: [],
      deadlines: [],
      unreadNotifications: 0,
      isSpecial: true,
      regimeLabel: 'Contribuyente especial',
    );

    setUp(() {
      when(() => repository.companyDashboard(any()))
          .thenAnswer((_) async => const Success(specialDashboard));
    });

    testWidgets('arranca en su empresa, sin selector ni volver', (
      tester,
    ) async {
      await pumpHome(tester, identity: special);

      expect(find.text('EMPRESA ESPECIAL DE PRUEBA C.A'), findsWidgets);
      expect(_profileChip, findsNothing);
      expect(find.byTooltip('Volver'), findsNothing);
    });

    testWidgets('muestra la pastilla de especial', (tester) async {
      await pumpHome(tester, identity: special);

      expect(find.byKey(const Key('home_regime_chip')), findsOneWidget);
      expect(find.text('Contribuyente especial'), findsOneWidget);
      expect(find.text('Agente de retención'), findsOneWidget);
    });

    testWidgets('la pastilla aguanta texto al 160 % en 320 px', (tester) async {
      await pumpHome(
        tester,
        identity: special,
        textScale: 1.6,
        surfaceSize: const Size(320, 640),
      );

      expect(tester.takeException(), isNull);
    });
  });
```

Imports a agregar: `core/profile/session_taxpayer.dart`, `core/profile/taxpayer_identity.dart`, `features/home/domain/entities/company_dashboard.dart`, `features/home/domain/entities/dashboard_shared.dart` (si no están).

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/home/presentation/home_screens_test.dart`
Expected: FAIL, `personName: null` no compila y `isSpecial` no existe.

- [ ] **Step 3: Entity**

En `lib/features/home/domain/entities/company_dashboard.dart`:

```dart
    required this.personName,
    required this.personRole,
```

se quedan, y se agregan al final de los opcionales:

```dart
    this.isSpecial = false,
    this.regimeLabel,
```

Campos:

```dart
  /// Persona que esta operando la cuenta, o `null` si la cuenta es de la
  /// propia empresa: ahi no hay persona detras, y la fila no se muestra.
  final String? personName;

  /// Su rol en la empresa ("Accionista"). `null` junto con [personName].
  final String? personRole;
```

```dart
  /// `true` si la empresa es contribuyente especial.
  final bool isSpecial;

  /// Rotulo de la pastilla de regimen ("Contribuyente especial"), o `null`
  /// si no hay que mostrarla.
  final String? regimeLabel;
```

- [ ] **Step 4: Vista de empresa**

En `lib/features/home/presentation/screens/company_home_view.dart`:

- `onSwitchProfile` y `onBackToPersonal` pasan a `final VoidCallback?` y salen del bloque `required` del constructor. Dartdoc:

```dart
  /// Abre la hoja de seleccion de perfil. `null` en una cuenta de empresa:
  /// no hay otro perfil al cual cambiar, y el chip no se pinta.
  final VoidCallback? onSwitchProfile;

  /// Vuelve al perfil personal. `null` en una cuenta de empresa: no hay
  /// perfil personal, y el boton de volver no se pinta.
  final VoidCallback? onBackToPersonal;
```

- `_CompanyHeader.onBack` y `onSwitchProfile` pasan a `VoidCallback?`.
- En la fila superior del header:

```dart
          Row(
            children: [
              if (onBack case final back?)
                HeroIconButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Volver',
                  onPressed: back,
                ),
              const Spacer(),
              for (final action in actions) ...[
                const SizedBox(width: AppSpacing.xs),
                action,
              ],
            ],
          ),
```

- Debajo del `Text.rich` del RIF, dentro de la misma `Column`:

```dart
                    if (data.regimeLabel case final label?) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      AppChip.onDark(
                        key: const Key('home_regime_chip'),
                        label: label,
                        icon: Icons.workspace_premium_outlined,
                      ),
                    ],
```

  (agregar `import 'package:seniat/core/widgets/app_icon_badge.dart';` si no está).

- El chip de perfil:

```dart
              if ((onSwitchProfile, data.personName)
                  case (final onTap?, final name?)) ...[
                const SizedBox(width: AppSpacing.sm),
                HeroProfileChip(
                  key: const Key('home_profile_chip'),
                  initials: initialsOf(name),
                  title: name,
                  subtitle: data.personRole ?? '',
                  onTap: onTap,
                ),
              ],
```

  reemplazando el `const SizedBox(width: AppSpacing.sm)` + `HeroProfileChip(...)` actuales.

- [ ] **Step 5: `HomeScreen`**

En `lib/features/home/presentation/screens/home_screen.dart`, `_Body.build`:

```dart
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Una cuenta de empresa no tiene perfil personal ni empresas vinculadas:
    // no hay a donde cambiar ni a donde volver.
    final ownCompany =
        ref.watch(sessionTaxpayerProvider)?.isLegalEntity ?? false;

    return switch (data) {
```

y en la rama de empresa:

```dart
      CompanyHomeData(data: final dashboard, :final companies) =>
        CompanyHomeView(
          data: dashboard,
          onSwitchProfile: ownCompany
              ? null
              : () => _switchProfile(
                  context,
                  ref,
                  personName: dashboard.personName ?? dashboard.legalName,
                  companies: companies,
                ),
          onBackToPersonal: ownCompany
              ? null
              : () => ref.read(activeProfileProvider.notifier).selectPersonal(),
```

Import: `package:seniat/core/profile/session_taxpayer.dart`.

Correr `grep -rn "personName\|personRole" lib/features/company lib/core/router` y corregir cualquier uso de `CompanyDashboard.personName` que ahora sea nullable (el compilador lo va a señalar).

- [ ] **Step 6: Correr**

Run: `fvm flutter test test/features/home/ test/core/router/`
Expected: PASS.

- [ ] **Step 7: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/features/home/ test/features/home/
git commit -m "feat(home): company accounts open their own workspace"
```

---

### Task 9: Catálogo de tipos de contribuyente

**Files:**
- Create: `lib/features/home/data/contributor_types_api.dart`
- Create: `lib/features/home/data/contributor_types_source.dart`
- Test: `test/features/home/data/contributor_types_source_test.dart`

**Interfaces:**
- Produces:
  - `ContributorTypeDto` (freezed: `codigoTipoContribuyente`, `descripcionTipoContribuyente`, `String?`).
  - `ContributorTypesApi.contributorTypes()` → `Future<List<ContributorTypeDto>>`.
  - `abstract interface class ContributorTypesSource { Future<String?> descriptionFor(String code); }`
  - `ApiContributorTypesSource(ContributorTypesApi api)`, `FakeContributorTypesSource()`.

**Nota de planificación:** el spec (§ 3.4 y § 5) preveía un `AsyncNotifier` para el catálogo. Alcanza con resolver el rótulo dentro de `HomeRepositoryImpl` (Task 10), con una fuente que cachea la tabla y nunca lanza: una pieza menos, mismo comportamiento. El spec se actualiza en la Task 11.

- [ ] **Step 1: Test que falla**

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/home/data/contributor_types_api.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';

class _MockApi extends Mock implements ContributorTypesApi {}

void main() {
  late _MockApi api;

  const table = [
    ContributorTypeDto(
      codigoTipoContribuyente: '00',
      descripcionTipoContribuyente: 'CONTRIBUYENTE ORDINARIO',
    ),
    ContributorTypeDto(
      codigoTipoContribuyente: '10',
      descripcionTipoContribuyente: 'CONTRIBUYENTE ESPECIAL',
    ),
  ];

  setUp(() => api = _MockApi());

  test('devuelve la descripcion del codigo y cachea la tabla', () async {
    when(api.contributorTypes).thenAnswer((_) async => table);
    final source = ApiContributorTypesSource(api);

    expect(await source.descriptionFor('10'), 'CONTRIBUYENTE ESPECIAL');
    expect(await source.descriptionFor('00'), 'CONTRIBUYENTE ORDINARIO');
    verify(api.contributorTypes).called(1);
  });

  test('codigo desconocido o catalogo caido: null, sin lanzar', () async {
    when(api.contributorTypes).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/x')),
    );
    final source = ApiContributorTypesSource(api);

    expect(await source.descriptionFor('10'), isNull);
  });

  test('un error no se cachea', () async {
    var calls = 0;
    when(api.contributorTypes).thenAnswer((_) async {
      if (++calls == 1) {
        throw DioException(requestOptions: RequestOptions(path: '/x'));
      }
      return table;
    });
    final source = ApiContributorTypesSource(api);

    await source.descriptionFor('10');

    expect(await source.descriptionFor('10'), 'CONTRIBUYENTE ESPECIAL');
  });
}
```

- [ ] **Step 2: Correrlo y ver que falla**

Run: `fvm flutter test test/features/home/data/contributor_types_source_test.dart`
Expected: FAIL, los archivos no existen.

- [ ] **Step 3: Implementar**

`lib/features/home/data/contributor_types_api.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:retrofit/retrofit.dart';

part 'contributor_types_api.freezed.dart';
part 'contributor_types_api.g.dart';

/// Una fila de `GET /api/types/contribuitor`.
@freezed
abstract class ContributorTypeDto with _$ContributorTypeDto {
  /// Crea la fila.
  const factory ContributorTypeDto({
    /// Codigo (`00`, `10`, `11`, `12`).
    String? codigoTipoContribuyente,

    /// Descripcion en mayusculas ("CONTRIBUYENTE ESPECIAL").
    String? descripcionTipoContribuyente,
  }) = _ContributorTypeDto;

  /// Deserializa desde JSON.
  factory ContributorTypeDto.fromJson(Map<String, dynamic> json) =>
      _$ContributorTypeDtoFromJson(json);
}

/// Catalogo de tipos de contribuyente de `auth-service`.
///
/// Ojo con la ruta: es `contribuitor`, asi esta mapeada en el backend.
@RestApi()
abstract class ContributorTypesApi {
  /// Crea el cliente sobre [dio].
  factory ContributorTypesApi(Dio dio, {String? baseUrl}) =
      _ContributorTypesApi;

  /// Tabla completa, sin filtros.
  @GET('/api/types/contribuitor')
  Future<List<ContributorTypeDto>> contributorTypes();
}
```

`lib/features/home/data/contributor_types_source.dart`:

```dart
import 'package:seniat/features/home/data/contributor_types_api.dart';

/// Descripcion de un tipo de contribuyente, para el rotulo del Inicio.
///
/// **Nunca decide que Inicio se muestra**: eso lo decide el codigo del token.
/// Por eso nunca lanza ni bloquea; si no hay descripcion, el llamador usa un
/// texto fijo.
abstract interface class ContributorTypesSource {
  /// Descripcion del [code], o `null` si no se pudo obtener.
  Future<String?> descriptionFor(String code);
}

/// Implementacion real. Guarda la tabla la primera vez que la obtiene.
class ApiContributorTypesSource implements ContributorTypesSource {
  /// Crea la fuente.
  ApiContributorTypesSource(this._api);

  final ContributorTypesApi _api;
  Map<String, String>? _table;

  @override
  Future<String?> descriptionFor(String code) async {
    try {
      final table = _table ??= {
        for (final row in await _api.contributorTypes())
          if ((row.codigoTipoContribuyente, row.descripcionTipoContribuyente)
              case (final c?, final d?))
            c.trim(): d.trim(),
      };
      return table[code];
    } on Object {
      // El catalogo es decorativo: un fallo aca no puede tumbar el Inicio.
      // No se guarda nada, asi la proxima carga lo vuelve a intentar.
      return null;
    }
  }
}

/// Implementacion en memoria para `USE_FAKE_AUTH`, con la tabla de dev.
class FakeContributorTypesSource implements ContributorTypesSource {
  /// Crea el fake.
  const FakeContributorTypesSource();

  static const _table = {
    '00': 'CONTRIBUYENTE ORDINARIO',
    '10': 'CONTRIBUYENTE ESPECIAL',
    '11': 'CONTRIBUYENTE DE RÉGIMEN SIMPLIFICADO',
    '12': 'CONTRIBUYENTES ESPECIALES/ORDINARIOS',
  };

  @override
  Future<String?> descriptionFor(String code) async => _table[code];
}
```

- [ ] **Step 4: Generar y correr**

Run: `make gen && fvm flutter test test/features/home/data/contributor_types_source_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/home/data/contributor_types_* test/features/home/data/contributor_types_source_test.dart
git commit -m "feat(home): contributor types catalog for the regime label"
```

---

### Task 10: `HomeRepositoryImpl` con la identidad real

**Files:**
- Modify: `lib/features/home/data/home_repository_impl.dart`
- Modify: `lib/features/home/presentation/home_providers.dart`
- Modify: `lib/features/home/domain/home_repository.dart` (dartdoc)
- Test: `test/features/home/data/home_repository_impl_test.dart`

**Interfaces:**
- Consumes: `TaxpayerIdentity`, `TaxpayerProfileSource`, `TaxpayerFormat`, `ContributorTypesSource` (Task 9), `CompanyDashboard.isSpecial/regimeLabel` (Task 8).
- Produces: `HomeRepositoryImpl({required TaxpayerIdentity? identity, required TaxpayerProfileSource taxpayer, required ContributorTypesSource contributorTypes, HomeRepository demo})`; providers `contributorTypesSourceProvider` y `homeRepositoryProvider` reales.

- [ ] **Step 1: Tests que fallan**

Agregar a `test/features/home/data/home_repository_impl_test.dart`:

```dart
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';

import '../../../support/taxpayer_fixtures.dart';

class _MockSource extends Mock implements TaxpayerProfileSource {}

class _MockTypes extends Mock implements ContributorTypesSource {}

const _natural = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
  regimeCode: '00',
);

const _ordinary = TaxpayerIdentity(
  rif: 'J000000027',
  displayName: 'EMPRESA ORDINARIA DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '00',
);

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
  withholdingAgent: true,
);
```

```dart
  group('HomeRepositoryImpl', () {
    late _MockSource source;
    late _MockTypes types;

    setUp(() {
      source = _MockSource();
      types = _MockTypes();
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );
      when(() => types.descriptionFor(any()))
          .thenAnswer((_) async => 'CONTRIBUYENTE ESPECIAL');
    });

    HomeRepositoryImpl repo(TaxpayerIdentity? identity) => HomeRepositoryImpl(
      identity: identity,
      taxpayer: source,
      contributorTypes: types,
      demo: repository,
    );

    test('natural: identidad real sobre el panel de demo', () async {
      final data =
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      expect(data.firstName, 'José');
      expect(data.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(data.taxId, 'V-00000001-9');
      expect(data.email, 'PERSONA.NATURAL@EJEMPLO.TEST');
      expect(data.phone, '0212-0000001');
      expect(
        data.situation.first.text,
        'RIF V-00000001-9 vigente',
        reason: 'la linea de demo nombraba el RIF de Mariana',
      );
      expect(data.deadlines, HomeDemoSource.personal.deadlines);
    });

    test('natural sin tax-payer: igual se muestra con la sesion', () async {
      when(source.me).thenAnswer(
        (_) async => const Error(ServerFailure(statusCode: 500)),
      );

      final data =
          (await repo(_natural).personalDashboard()
                  as Success<PersonalDashboard>)
              .value;

      expect(data.fullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(data.firstName, 'José');
      expect(data.email, 'No registrado');
    });

    test('ordinaria: su empresa, sin persona ni pastilla', () async {
      final data =
          (await repo(_ordinary).companyDashboard('J-00000002-7')
                  as Success<CompanyDashboard>)
              .value;

      expect(data.legalName, 'EMPRESA ORDINARIA DE PRUEBA C.A');
      expect(data.rif, 'J-00000002-7');
      expect(data.personName, isNull);
      expect(data.isSpecial, isFalse);
      expect(data.regimeLabel, isNull);
      expect(
        data.summary.map((l) => l.text),
        isNot(contains('Agente de retención')),
      );
    });

    test('especial: pastilla del catalogo y agente de retencion', () async {
      final data =
          (await repo(_special).companyDashboard('J-00000003-5')
                  as Success<CompanyDashboard>)
              .value;

      expect(data.isSpecial, isTrue);
      expect(data.regimeLabel, 'Contribuyente especial');
      expect(data.summary.map((l) => l.text), contains('Agente de retención'));
    });

    test('especial con el catalogo caido: rotulo fijo', () async {
      when(() => types.descriptionFor(any())).thenAnswer((_) async => null);

      final data =
          (await repo(_special).companyDashboard('J-00000003-5')
                  as Success<CompanyDashboard>)
              .value;

      expect(data.regimeLabel, 'Contribuyente especial');
    });

    test('la empresa de demo de una persona sigue en demo', () async {
      final result = await repo(_natural).companyDashboard(
        HomeDemoSource.companyRif,
      );

      expect(
        (result as Success<CompanyDashboard>).value.legalName,
        HomeDemoSource.company.legalName,
      );
    });

    test('sin identidad delega en la demo', () async {
      final data =
          (await repo(null).personalDashboard() as Success<PersonalDashboard>)
              .value;

      expect(data.fullName, 'Mariana Salas');
      verifyNever(source.me);
    });
  });
```

(`repository` es el `const DemoHomeRepository(latency: Duration.zero)` que el archivo ya declara en `main()`; si está declarado dentro de un `group`, subirlo a `main()`.)

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/home/data/home_repository_impl_test.dart`
Expected: FAIL, `HomeRepositoryImpl` no existe.

- [ ] **Step 3: Implementar**

Agregar al final de `lib/features/home/data/home_repository_impl.dart`, con los imports de `core/profile/taxpayer_identity.dart`, `core/taxpayer/taxpayer_format.dart`, `core/taxpayer/taxpayer_profile_dto.dart`, `core/taxpayer/taxpayer_profile_source.dart`, `features/home/data/contributor_types_source.dart` y `features/home/domain/entities/dashboard_shared.dart`:

```dart
/// Implementacion de [HomeRepository] que pone la identidad real sobre los
/// paneles de demostracion.
///
/// El Inicio no tiene endpoints de dashboard: vencimientos, tareas, situacion
/// y fiscalizacion siguen en la demo **en todos los flavors**, como antes. Lo
/// que es real es de quien es el panel: nombre, RIF, correo y telefono.
///
/// **El Inicio no depende de `tax-payer` para aparecer.** Si esa consulta
/// falla, el nombre y el RIF salen de la identidad de sesion, y correo y
/// telefono quedan "No registrado".
///
/// **Sin identidad de sesion delega todo en la demo.**
class HomeRepositoryImpl implements HomeRepository {
  /// Crea el repositorio.
  const HomeRepositoryImpl({
    required TaxpayerIdentity? identity,
    required TaxpayerProfileSource taxpayer,
    required ContributorTypesSource contributorTypes,
    HomeRepository demo = const DemoHomeRepository(),
  }) : _identity = identity,
       _taxpayer = taxpayer,
       _contributorTypes = contributorTypes,
       _demo = demo;

  /// Rotulo de la pastilla cuando el catalogo no responde.
  static const specialFallbackLabel = 'Contribuyente especial';

  final TaxpayerIdentity? _identity;
  final TaxpayerProfileSource _taxpayer;
  final ContributorTypesSource _contributorTypes;
  final HomeRepository _demo;

  @override
  Future<Result<PersonalDashboard>> personalDashboard() async {
    final identity = _identity;
    final template = await _demo.personalDashboard();
    if (identity == null) return template;

    if (template case Error(:final failure)) return Error(failure);
    final base = (template as Success<PersonalDashboard>).value;
    final profile = (await _taxpayer.me()).valueOrNull;

    final taxId = identity.displayRif;
    final fullName = profile == null
        ? identity.displayName
        : TaxpayerFormat.name(profile);

    return Success(
      PersonalDashboard(
        firstName:
            TaxpayerFormat.givenName(profile?.firstName) ??
            TaxpayerFormat.givenName(identity.displayName) ??
            fullName,
        fullName: fullName,
        taxId: taxId,
        accountStatus: base.accountStatus,
        // La linea de demo nombra el RIF de la demo; se cambia por el real.
        situation: [
          for (final line in base.situation)
            line.copyWith(text: line.text.replaceAll(base.taxId, taxId)),
        ],
        documentsUpToDate: base.documentsUpToDate,
        documentsTotal: base.documentsTotal,
        email:
            TaxpayerFormat.clean(profile?.email) ??
            TaxpayerFormat.notRegistered,
        phone:
            TaxpayerFormat.clean(profile?.fiscalAddress?.primaryPhone) ??
            TaxpayerFormat.notRegistered,
        companies: base.companies,
        deadlines: base.deadlines,
        filings: base.filings,
        portfolioNotices: base.portfolioNotices,
        activeAudit: base.activeAudit,
        unreadNotifications: base.unreadNotifications,
      ),
    );
  }

  @override
  Future<Result<CompanyDashboard>> companyDashboard(String rif) async {
    final identity = _identity;
    if (identity == null || rif != identity.displayRif) {
      return _demo.companyDashboard(rif);
    }

    const base = HomeDemoSource.company;
    return Success(
      CompanyDashboard(
        legalName: identity.displayName,
        rif: identity.displayRif,
        status: base.status,
        personName: null,
        personRole: null,
        todayLabel: base.todayLabel,
        summary: [
          ...base.summary,
          if (identity.withholdingAgent)
            const StatusLine(
              text: 'Agente de retención',
              tone: StatusTone.ok,
            ),
        ],
        obligationsPending: base.obligationsPending,
        documentsUpToDate: base.documentsUpToDate,
        documentsTotal: base.documentsTotal,
        tasks: base.tasks,
        deadlines: base.deadlines,
        unreadNotifications: base.unreadNotifications,
        portfolioNotices: base.portfolioNotices,
        legalRelations: base.legalRelations,
        activeOperators: base.activeOperators,
        pendingOnboarding: base.pendingOnboarding,
        invitations: base.invitations,
        recentActivity: base.recentActivity,
        isSpecial: identity.isSpecial,
        regimeLabel: identity.isSpecial ? await _regimeLabel(identity) : null,
      ),
    );
  }

  /// Rotulo de la pastilla, con mayuscula inicial.
  ///
  /// El catalogo manda "CONTRIBUYENTE ESPECIAL"; la pastilla es un rotulo de
  /// la app, no un dato de documento, y va como "Contribuyente especial".
  Future<String> _regimeLabel(TaxpayerIdentity identity) async {
    final code = identity.regimeCode;
    final description = code == null
        ? null
        : await _contributorTypes.descriptionFor(code);
    if (description == null || description.trim().isEmpty) {
      return specialFallbackLabel;
    }
    final lower = description.trim().toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }
}
```

`lib/features/home/presentation/home_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/home/data/contributor_types_api.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/domain/home_repository.dart';

part 'home_providers.g.dart';

/// Catalogo de tipos de contribuyente, real o falso segun el flavor.
///
/// `keepAlive`: la tabla es la misma para todas las sesiones y se pide una
/// vez por proceso.
@Riverpod(keepAlive: true)
ContributorTypesSource contributorTypesSource(Ref ref) {
  if (AppConfig.useFakeAuth) return const FakeContributorTypesSource();
  return ApiContributorTypesSource(ContributorTypesApi(ref.watch(dioProvider)));
}

/// Repositorio del Inicio.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo, y el Inicio —que observa este provider— se recarga.
@Riverpod(keepAlive: true)
HomeRepository homeRepository(Ref ref) => HomeRepositoryImpl(
  identity: ref.watch(sessionTaxpayerProvider),
  taxpayer: ref.watch(taxpayerProfileSourceProvider),
  contributorTypes: ref.watch(contributorTypesSourceProvider),
);
```

En `lib/features/home/domain/home_repository.dart`, reemplazar la tabla "Contrato previsto" por:

```dart
/// No hay endpoints de dashboard: el contenido es de demostracion y la
/// identidad (nombre, RIF, correo, telefono) sale de
/// `GET /api/taxpayers/profile/me` y de la sesion.
```

- [ ] **Step 4: Generar y correr**

Run: `make gen && fvm flutter test test/features/home/ test/core/router/`
Expected: PASS.

- [ ] **Step 5: Analizar y commitear**

Run: `make analyze`
Expected: `No issues found!`

```bash
git add lib/features/home/ test/features/home/
git commit -m "feat(home): real taxpayer identity on the home dashboards"
```

**Parada de revisión de la Fase 4.** Mostrar la salida real de `make test`.

---

## Fase 5 — Cierre

### Task 11: Test live y documentación

**Files:**
- Create: `test/live/taxpayer_profile_live_test.dart`
- Modify: `docs/backend-api.md`
- Modify: `docs/features/home.md`, `docs/features/profile.md`, `docs/features/credentials.md`, `docs/features/auth.md`
- Modify: `docs/superpowers/specs/2026-09-24-taxpayer-identity-design.md` (desvíos del plan)
- Modify: `README.md` (solo si cambia algún título del índice)

- [ ] **Step 1: Test live**

```dart
@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/network/dio_client.dart';

/// Comprobacion contra el ambiente de desarrollo real.
///
/// **No corre con `make test`**: va detras del tag `live`. Se corre con
/// `make test-live`.
///
/// Prueba solo el borde: que las dos rutas nuevas existen en el gateway y
/// exigen token. El 200 no se automatiza porque exige resolver un captcha.
void main() {
  const baseUrl = 'https://d3jucipic6395b.cloudfront.net';
  final dio = buildBareDio(baseUrl: baseUrl);

  for (final path in [
    '/api/taxpayers/profile/me',
    '/api/types/contribuitor',
  ]) {
    test('$path sin token responde 401', () async {
      await expectLater(
        dio.get<dynamic>(path),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
    });
  }
}
```

Run: `make test-live`
Expected: PASS de los tests live, incluidos los dos nuevos.

- [ ] **Step 2: `docs/backend-api.md`**

- Fecha de la última verificación: **2026-09-24**.
- § 1: nota de que el export publicado es del 2026-09-23 e incluye `tax-account-service` y `tax-payer`.
- § 2, tabla de rutas: `GET /api/taxpayers/profile/me` (401 sin token; 200 con token de contribuyente), `GET /api/taxpayers/profile?identifier=` (403 a contribuyentes), `GET /api/types/contribuitor` (200 con token, 4 códigos).
- § 3: nuevo apartado **3.6 La respuesta real de `tax-payer` no es la del ejemplo**, con los puntos 1 a 6 de la § 2.4 del spec; y **3.7 `tipoContribuyente` solo viene en auth**, con la tabla de la § 2.1 del spec y el catálogo de la § 2.2.
- § 4, `auth-service`: el JWT es **RS256** (`kid: auth-service-rsa`) con `iss`, `aud`, `scope` y los claims nuevos; `/api/auth/me` trae la identidad del contribuyente; `emailUsuario` puede venir como la cadena `"null"`.
- § 4: sección nueva **`tax-payer` (`ve.gov.seniat.taxpayer`)**, con los dos endpoints, quién puede llamar a cada uno, el formato de errores y el `NO_STORE` del borde.
- § 5: sale la fila "Nombre y correo del usuario". Entran: "Perfil de otro contribuyente para contribuyentes (hoy solo funcionarios)", "Empresas vinculadas a una persona", "Significado de los códigos `11` y `12` de `tipoContribuyente`", "Actividad económica, verificación de identidad, completitud y certificado electrónico".

- [ ] **Step 3: Docs de features**

Por cada una (`home.md`, `profile.md`, `credentials.md`, `auth.md`), siguiendo `docs/features/_template.md`: endpoints que consume ahora, mapeo, qué quedó en demo, relleno solo en `dev` (Perfil y RIF), y en `home.md` el perfil inicial por personalidad, la pastilla de especial y el Inicio sin selector en cuentas de empresa. En `profile.md`, el rótulo por identidad.

- [ ] **Step 4: Desvíos en el spec**

En `docs/superpowers/specs/2026-09-24-taxpayer-identity-design.md`:
- § 3.4 y § 5: el rótulo del catálogo se resuelve dentro de `HomeRepositoryImpl`, sin `AsyncNotifier` propio.
- § 3.6: el certificado del perfil propio superpone la identidad sobre la plantilla de demo.
- § 3.7: la pantalla del RIF no pinta `activity`, así que no hay fila que ocultar.
- § 3.7: la bandera sale de `AppConfig.isDev`, que no lanza, en vez de `AppConfig.flavor == Flavor.dev`.

- [ ] **Step 5: Commit**

```bash
git add test/live/taxpayer_profile_live_test.dart docs/ README.md
git commit -m "docs: taxpayer service, session identity and home by taxpayer type"
```

---

### Task 12: `make ci` y verificación con las tres cuentas

- [ ] **Step 1: CI local**

Run: `make ci`
Expected: formato, análisis (0 issues), tests, codegen al día y build de APK `dev`, todo en verde. Pegar la salida real.

- [ ] **Step 2: Correr la app contra dev**

Con un emulador Android levantado (se prefiere Android porque `adb shell input` permite escribir en el login):

```bash
make run-dev
```

`config/dev.json` debe tener `USE_FAKE_AUTH: false`.

- [ ] **Step 3: Entrar con cada cuenta y capturar**

Por cada una de las tres cuentas de prueba (natural, ordinaria y especial; las credenciales las tiene Ezequiel y **no se escriben en ningún archivo del repo**):

1. `adb exec-out screencap -p > <scratchpad>/captcha.png` para leer el captcha.
2. Completar usuario, clave y código con `adb shell input text '...'`.
3. Capturar Inicio, Perfil y RIF (`adb exec-out screencap -p > <scratchpad>/<cuenta>-<pantalla>.png`).
4. Cerrar sesión desde Perfil antes de la siguiente cuenta. Eso ejercita el punto 1 de Review Focus.

Si no hay emulador Android disponible: simulador iOS con `xcrun simctl io booted screenshot`, y Ezequiel escribe las credenciales.

Lo esperado:

| Cuenta | Inicio | Perfil | RIF |
|---|---|---|---|
| Natural | personal, "Hola, Víctor", RIF real, con selector | "Perfil personal", datos reales | "Mi RIF digital", cédula |
| Ordinaria | empresa, razón social real, sin volver ni chip, sin pastilla | "Persona jurídica" | "RIF de la empresa", registro "No registrado" |
| Especial | empresa, pastilla "Contribuyente especial", línea "Agente de retención" | "Contribuyente especial" | igual que ordinaria |

- [ ] **Step 4: Reportar**

Mostrar las nueve capturas y cualquier diferencia con la tabla.

---

## Fase 6 — Inicio de empresa rediseñado y pestañas con el RIF propio

Spec: § 12 del spec. Reglas globales: las mismas. Se agrega a Review Focus:

6. **Arranque con sesión de empresa guardada**: nunca se pinta el Inicio personal de demo mientras
   `/api/auth/me` resuelve.

### Task 13: Identidad "todavía no conocida"

**Files:** create `lib/core/profile/session_taxpayer.dart` (agregar provider),
`lib/features/auth/presentation/auth_identity_provider.dart` (agregar provider),
`lib/bootstrap.dart`, `lib/features/home/presentation/screens/home_screen.dart`;
tests `test/features/auth/presentation/auth_identity_provider_test.dart`,
`test/features/home/presentation/home_screens_test.dart`.

**Interfaces — Produces:** `sessionTaxpayerResolvingProvider` → `bool` (`keepAlive`, default
`false`); `authTaxpayerResolvingProvider` → `bool` = sesión `authenticated` y `authProvider` sin
valor todavía.

- [ ] Test: con sesión y `currentUser` que nunca completa, `authTaxpayerResolvingProvider` es
  `true`; tras completar, `false`; sin sesión, `false`.
- [ ] Test: `HomeScreen` con `sessionTaxpayerResolvingProvider` en `true` no muestra `'Hola,'` y
  muestra el indicador de carga (avanzar con `pump`, no `pumpAndSettle`: hay spinner).
- [ ] Implementar:

```dart
// core/profile/session_taxpayer.dart
@Riverpod(keepAlive: true)
bool sessionTaxpayerResolving(Ref ref) => false;

// features/auth/presentation/auth_identity_provider.dart
@Riverpod(keepAlive: true)
bool authTaxpayerResolving(Ref ref) {
  final session = ref.watch(sessionControllerProvider);
  final auth = ref.watch(authProvider);
  return session.status == SessionStatus.authenticated && !auth.hasValue;
}

// home_screen.dart, al inicio de build()
if (ref.watch(sessionTaxpayerResolvingProvider)) {
  return const Center(child: CircularProgressIndicator());
}
```

  `session` es un `ChangeNotifier`: el provider se suscribe con `addListener` e invalida con
  `ref.invalidateSelf()`, igual que hace `ActiveProfileNotifier`.
- [ ] Override en `bootstrap.dart`. `make gen`, tests, analyze, commit
  `feat(home): hold the home while the session taxpayer resolves`.

### Task 14: Variante de `FilingRow` con enlace de acción

**Files:** `lib/features/home/presentation/widgets/filing_row.dart`; test en
`test/features/home/presentation/home_screens_test.dart` (grupo `FilingRow`).

- [ ] Test: con `actionLabel: 'Revisar y firmar'` se ve el texto, no la pastilla de estado ni la
  fecha, y tocarlo llama a `onTap`. Sin `actionLabel`, igual que hoy.
- [ ] Implementar `final String? actionLabel;` y, en la columna derecha, si viene, un
  `Text(actionLabel, style: labelMedium con AppColors.blue y w700)` en lugar de pastilla + fecha.
- [ ] Tests, analyze, commit `feat(home): filing row with an action link`.

### Task 15: `CompanyHomeView` según el diseño nuevo

**Files:** `company_dashboard.dart` (`filings`), `home_demo_source.dart` (textos del diseño),
`home_repository_impl.dart` (pasar `filings`), `company_home_view.dart`, `home_screen.dart`;
tests `home_screens_test.dart`, `home_repository_impl_test.dart`.

- [ ] Tests de pantalla (empresa): el título es la razón social; aparecen en orden `¿Qué necesitas
  hacer?`, `Mis tareas en esta empresa`, `Próximas fechas`, `Declaraciones`, `Cartelera Fiscal`,
  `Personas y accesos`, `Actividad reciente`; los cuatro accesos `tax_id`, `portfolio`, `calendar`,
  `payments`; "Ver obligaciones urgentes"; no existen `home_stat_obligations`,
  `home_logout_button`, ni el tooltip `Volver`; persona natural operando la empresa ve
  `home_profile_chip`; cuenta de empresa no; especial muestra `home_regime_chip`; 320 px al 160 %.
- [ ] Test de repositorio: la empresa propia conserva `filings` de la plantilla.
- [ ] Implementar la vista con `DashboardHero` (sin `greeting`, `eyebrow` = pastilla de régimen),
  `SituationCard(label: 'Tu empresa hoy', actionLabel: 'Ver obligaciones urgentes')`, y el cuerpo
  en el orden del diseño. `DeadlineRow` para las fechas, `FilingRow(actionLabel: ...)` para las
  declaraciones más `AppButton.secondary` "Nueva declaración", `PortfolioCard` con
  `taxId: 'RIF ${data.rif}'`. Se quitan `onBackToPersonal`, `onBriefcase` y `onLogout` de la vista.
- [ ] Plantilla de demo: situación ("IVA julio vence el 05/08/2026" warning, "Cartelera: 8 de 10
  documentos al día" ok, "Firma pendiente — declaración IVA" pending); fechas (Declaración IVA
  05/08/2026 "Por presentar" pending, Licencia municipal 10/08/2026 "Vence pronto" warning,
  Retención IVA julio 15/08/2026 "Pendiente" pending); declaraciones (IVA Julio 2026 · "Ana Pérez ·
  Contadora" · "Revisar y firmar"; ISLR Est. 2026 · "Por preparar" · "Preparar"; Ret. IVA Jun 2026 ·
  "Carlos Rivas · Rep." · "Ver").
- [ ] Tests, analyze, commit `feat(home): company home redesign reusing the personal pieces`.

### Task 16: Barra de empresa igual a la personal

**Files:** `lib/features/home/presentation/widgets/home_shell.dart`; tests
`test/core/router/app_router_test.dart`, `test/features/home/presentation/home_screens_test.dart`.

- [ ] Test: `HomeShell.tabsFor(CompanyProfileSelection(...))` da ramas `[0, 4, 1, 3]` con rótulos
  Inicio, Calendario, Cartelera, Perfil. Ajustar los tests de router que esperaban cinco pestañas.
- [ ] Implementar: una sola lista de pestañas para los dos perfiles; actualizar la tabla del
  dartdoc de `HomeShell`.
- [ ] Tests, analyze, commit `feat(home): company accounts share the personal tab bar`.

### Task 17: RIF propio en portfolio, company, invoicing y documents

**Files:** por feature, `data/<f>_repository_impl.dart` (agregar `<F>RepositoryImpl`) y
`presentation/<f>_providers.dart`; tests en `test/features/<f>/data/`.

**Interfaces — Produces:** `PortfolioRepositoryImpl`, `CompanyRepositoryImpl`,
`InvoicingRepositoryImpl`, `DocumentsRepositoryImpl`, todos con
`({required TaxpayerIdentity? identity, <F>Repository demo})`.

- [ ] Tests por feature: con la identidad jurídica y el RIF propio (`J-00000003-5`), devuelve la
  plantilla de empresa con el nombre y el RIF reales (`TaxPortfolio.ownerName/ownerTaxId`,
  `CompanyWorkspace.legalName/taxId`, emisor de facturación, dueño del wallet); con otro RIF o sin
  identidad, lo mismo que la demo.
- [ ] Implementar: si `profile` es `CompanyProfileSelection(rif)` y `rif == identity.displayRif`,
  pedir a la demo la empresa conocida (`CompanyProfileSelection(Demo.knownCompanyRif)`) y
  reconstruir el agregado con los campos de identidad cambiados. Providers observan
  `sessionTaxpayerProvider`.
- [ ] Tests de las cuatro features, analyze, commit
  `feat(workspace): company tabs accept the account's own tax id`.

### Task 18: Documentación y verificación

- [ ] `docs/features/home.md`, `portfolio.md`, `company.md`, `invoicing.md`, `documents.md`.
- [ ] `make test`, `make analyze`, `make build-apk-dev`.
- [ ] Verificación manual con las tres cuentas (Task 12, pasos 2 a 4), incluida la navegación por
  las cuatro pestañas de empresa.
