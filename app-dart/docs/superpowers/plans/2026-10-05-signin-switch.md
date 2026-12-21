# Cambio de perfil con `signin-switch` / `signin-back` — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que elegir una empresa en el selector de perfiles cambie de verdad la identidad de la
sesión (JWT nuevo vía `POST /api/auth/signin/switch`) y que "volver" la restaure con
`POST /api/auth/signin/back`, con todo lo que cuelga de la sesión recargándose como la nueva
identidad.

**Architecture:** La identidad de sesión (`/me`) pasa a traer las empresas relacionadas y el
origen del switch, publicados en `core` como `SessionLinks`. `ActiveProfile` se **deriva** de la
identidad en vez de seleccionarse a mano. Un `ProfileSwitchNotifier` en `core/profile` orquesta el
cambio contra una abstracción `ProfileSwitcher` que implementa la feature de auth y se inyecta desde
`bootstrap.dart`. `SessionController.switchIdentity` guarda el token sin pasar por
`unauthenticated` y sube una época que limpia la caché del padrón. Un overlay global bloquea la UI
durante el cambio y muestra los errores.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit + dio, freezed 3.2.5,
mocktail, go_router 17.

**Spec:** `docs/superpowers/specs/2026-10-05-signin-switch-design.md`

## Ajustes respecto del spec (descubiertos al planificar)

Al leer el código aparecieron cinco simplificaciones. La Task 9 actualiza el spec para que no
mienta:

1. **No hay `sessionIdentityEpochProvider`.** Todos los repositorios de las features ya observan
   `sessionTaxpayerProvider` y se reconstruyen solos cuando cambia la identidad. La única caché que
   sobrevive a un cambio de identidad es `ApiTaxpayerProfileSource`, y esa escucha al
   `SessionController` directamente. La época vive en `SessionController.identityEpoch` y nada más.
2. **El switch es un notifier aparte (`ProfileSwitchNotifier`), no métodos de
   `ActiveProfileNotifier`.** `ActiveProfile` es un `sealed` que leen veinte pantallas, y meterle
   un estado "cambiando" obligaría a tocarlas todas.
3. **`/me` se pide con el token nuevo *antes* de guardarlo** (`GET /api/auth/me` con
   `Authorization` explícito y `skipAuth`). Si falla, no se guardó nada y el usuario sigue donde
   estaba. Es más simple y más seguro que el estado `failed` que preveía el spec.
4. **Navegación:** tras el cambio se hace `go(Routes.home)`. Las pilas de las otras pestañas no se
   descartan, pero todas sus pantallas observan la identidad y se recargan con la nueva.
5. **Fin del onboarding desde una empresa:** antes elegía la empresa a mano. Ahora pide el switch
   por `ProfileSwitchNotifier.select`, igual que el resto de los puntos de entrada.

## Global Constraints

- Siempre `fvm flutter` / `fvm dart`, nunca pelados. Codegen con `make gen`.
- Versiones de paquetes clavadas: **no** correr `pub upgrade` ni agregar paquetes.
- `domain` es Dart puro. Los DTO viven solo en `data`. El mapeo DTO → entity ocurre en `data`.
- `core/` no importa `features/`. Excepciones: `bootstrap.dart` y `core/router/app_router.dart`.
- Ningún `DioException` sale de `data`. La traducción a `Failure` pasa por `failureFrom`.
- Todo miembro público lleva `///` (`public_member_api_docs`). Las líneas tienen 80 columnas como
  máximo, dartdoc incluido.
- Comentarios en español sin acentos (ASCII). El texto visible al usuario va **con** acentos.
- Clases con `List`/`Set` se escriben a mano con `@immutable`: freezed 3.2.5 no compila con
  colecciones.
- Todo provider que haga I/O lleva `retry: _noAutoRetry`.
- Los POST de switch/back **no** se marcan idempotentes: el `RetryInterceptor` no los reintenta.
- Widgets: colores y medidas solo desde `AppColors`, `AppSpacing`, `AppRadius` y `AppSizes`;
  botones con `AppButton`.
- `fvm flutter analyze` debe dar 0 issues; `make test` en verde.
- Commits en inglés, con `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
  **Se commitea solo si Ezequiel lo autoriza** al cierre de cada fase.
- Al cierre de cada task: correr los comandos, pegar la salida real y **detenerse**.

## Review Focus

1. **Doble toque en una empresa mientras un switch está en vuelo**: el segundo pedido se ignora,
   sin un segundo POST. Test en Task 4.
2. **El token vence justo durante el switch (401)**: el `AuthInterceptor` hace `forceLogout`. El
   overlay se cierra sin mostrar error, porque el router ya lleva a bienvenida. Test en Task 4.
3. **La app reabre dentro de una empresa sin snapshot del origen** (switch hecho desde otro
   cliente): el rótulo cae en "Mi cuenta (usuario)" y volver sigue funcionando. Test en Task 5.
4. **El RIF llega con guiones desde la UI** (`J-40108440-0`): se manda `J401084400` al backend.
   Test en Task 3.
5. **`empresas` trae una entrada con `rifRelacion` nulo, vacío o `"null"`**: se descarta sin
   romper el parseo de `/me`. Test en Task 1.

---

## Mapa de archivos

| Archivo | Responsabilidad |
|---|---|
| `lib/core/profile/taxpayer_identity.dart` (mod) | + `rawRif()` |
| `lib/core/profile/session_links.dart` (nuevo) | `SessionCompany`, `SessionOrigin`, `SessionLinks`: empresas del claim y origen del switch |
| `lib/core/profile/session_taxpayer.dart` (mod) | + provider `sessionLinks` (default `SessionLinks.none`) |
| `lib/core/session/session_origin_store.dart` (nuevo) | Snapshot del origen en secure storage |
| `lib/core/session/session_controller.dart` (mod) | `switchIdentity`, `identityEpoch`, limpia el origen en logout |
| `lib/core/providers.dart` (mod) | + `sessionOriginStore`; `sessionController` lo recibe |
| `lib/core/taxpayer/taxpayer_profile_source.dart` (mod) | Vacía la caché al cambiar la época |
| `lib/features/auth/data/dtos/auth_dtos.dart` (mod) | `EmpresaDto`, campos nuevos de `MeResponseDto`, `SwitchSessionRequestDto` |
| `lib/features/auth/domain/entities/user.dart` (mod) | + `links` |
| `lib/features/auth/data/auth_api.dart` (mod) | `switchSession`, `restoreSession`, `meWith` |
| `lib/features/auth/data/auth_remote_data_source.dart` (mod) | Los tres métodos, en la implementación real y en el fake |
| `lib/features/auth/domain/auth_repository.dart` + `data/auth_repository_impl.dart` (mod) | `switchTo`, `back`, `userFor` |
| `lib/core/profile/profile_switcher.dart` (nuevo) | Abstracción `ProfileSwitcher` + provider sin cablear |
| `lib/core/profile/profile_switch_notifier.dart` (nuevo) | Estado del cambio y `select(ActiveProfile)` |
| `lib/core/profile/active_profile_notifier.dart` (mod) | Derivado de la identidad; `debugSelect` solo para tests |
| `lib/features/auth/presentation/auth_notifier.dart` (mod) | `switchTo`, `back` y snapshot del origen |
| `lib/features/auth/presentation/auth_identity_provider.dart` (mod) | + `authSessionLinks` |
| `lib/features/auth/presentation/auth_profile_switcher.dart` (nuevo) | Implementación de `ProfileSwitcher` |
| `lib/bootstrap.dart` (mod) | Overrides nuevos + overlay en el `builder` |
| `lib/core/widgets/profile_switch_overlay.dart` (nuevo) | Bloqueo durante el cambio y errores |
| `lib/features/home/...` (mod) | Empresas reales, origen, selector y botón de volver |
| `lib/core/router/app_router.dart`, `onboarding_routes.dart`, `notification_center_screen.dart` (mod) | Puntos de entrada |
| Docs | `auth.md`, `home.md`, `backend-api.md`, CLAUDE.md y el spec |

---

### Task 0: Verificar el contrato desplegado en dev

Requiere confirmación de Ezequiel antes de correr: es un login real contra dev, con el usuario de
prueba `exicol` / `User123*` que publica la colección Bruno. El captcha lo lee el agente desde el
PNG.

**Files:**
- Modify: `docs/backend-api.md` (sección de auth, agregar lo verificado)

- [ ] **Step 1: Pedir captcha y bajar la imagen**

```bash
S=/private/tmp/claude-501/-Users-ezequielfrias-Documents-Desarrollo-3DLINK-SENIAT/63bdcd44-70a7-4747-b6ac-08144b8aae2e/scratchpad
U=https://d3jucipic6395b.cloudfront.net
T=$(curl -s $U/api/captcha/token | tr -d '[:space:]'); echo $T > $S/ct
curl -s "$U/api/captcha?token=$T" -o $S/captcha.png
```
Leer `$S/captcha.png` con la herramienta Read y anotar los 6 caracteres en mayúscula.

- [ ] **Step 2: Verificar el captcha, iniciar sesión y leer `/me`**

```bash
C=XXXXXX   # codigo leido
curl -s -X POST $U/api/captcha -H 'Content-Type: application/json' \
  -d "{\"token\":\"$(cat $S/ct)\",\"code\":\"$C\"}"
curl -s -X POST $U/api/auth/signin -H 'Content-Type: application/json' \
  -d "{\"user\":\"exicol\",\"password\":\"User123*\",\"captchaToken\":\"$(cat $S/ct)\"}" \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])' > $S/jwt
curl -s $U/api/auth/me -H "Authorization: Bearer $(cat $S/jwt)" | python3 -m json.tool \
  | grep -E '"(username|userRif|personalidad|origen|origenUsername)"|empresas|rifRelacion|tipoRelacion'
```
Esperado: `"empresas"` con objetos `{razonSocial, tipoRelacion, rifRelacion, relacionRazonSocial}`,
y `origen`/`origenUsername` en `null`.

- [ ] **Step 3: Switch, `/me` con el token nuevo y back**

```bash
R=J401084400   # un rifRelacion J de la lista anterior
curl -s -X POST $U/api/auth/signin/switch -H 'Content-Type: application/json' \
  -H "Authorization: Bearer $(cat $S/jwt)" -d "{\"rif\":\"$R\"}" \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])' > $S/jwt2
curl -s $U/api/auth/me -H "Authorization: Bearer $(cat $S/jwt2)" | python3 -m json.tool \
  | grep -E '"(username|userRif|personalidad|origen|origenUsername)"'
curl -s -o /dev/null -w '%{http_code}\n' -X POST $U/api/auth/signin/back \
  -H 'Content-Type: application/json' -H "Authorization: Bearer $(cat $S/jwt2)"
curl -s -X POST $U/api/auth/signin/switch -H 'Content-Type: application/json' \
  -H "Authorization: Bearer $(cat $S/jwt)" -d '{"rif":"J000000000"}'
```
Esperado: `/me` con `username` = RIF de la empresa, `origen` numérico y `origenUsername: "exicol"`.
`back` responde `200`. El switch a un RIF ajeno responde 403 con el mensaje de la doc.

- [ ] **Step 4: Registrar lo verificado**

En `docs/backend-api.md`, en la tabla de rutas verificadas, agregar las filas
`POST /api/auth/signin/switch` y `POST /api/auth/signin/back` con fecha 2026-10-05 y el resultado
real. En la sección de `/me`, agregar que trae `empresas`, `origen` y `origenUsername`. **Si algo
difiere del spec, detenerse y avisar antes de seguir con la Task 1.**

- [ ] **Step 5: Pegar la salida real y detenerse.**

---

### Task 1: Modelo de vínculos de sesión en `core/profile`

**Files:**
- Modify: `lib/core/profile/taxpayer_identity.dart` (agregar `rawRif` debajo de `formatRif`)
- Create: `lib/core/profile/session_links.dart`
- Modify: `lib/core/profile/session_taxpayer.dart` (provider `sessionLinks`)
- Test: `test/core/profile/session_links_test.dart`

**Interfaces:**
- Produces:
  - `String rawRif(String value)`
  - `typedef CompanyRelation = ({String? rif, String? legalName, String? relation});`
  - `SessionCompany({required String rif, required String legalName, required List<String> relations})`
    con `displayRif`, `relationsLabel` y `static List<SessionCompany> fromRelations(Iterable<CompanyRelation>)`.
  - `SessionOrigin({required String username, String? displayName, String? rif, bool isLegalEntity = false})`
    con `label`, `toJson()`, `static SessionOrigin? tryParse(Object? json)` y
    `SessionOrigin mergedWith(SessionOrigin? snapshot)`.
  - `SessionLinks({List<SessionCompany> companies = const [], SessionOrigin? origin})` con
    `static const none`, `isSwitched`, `selectable({required String? homeRif})`,
    `nameOf(String rawRif)` y `withOrigin(SessionOrigin?)`.
  - `sessionLinksProvider` (`keepAlive`, devuelve `SessionLinks.none`).

- [ ] **Step 1: Escribir los tests que fallan**

```dart
// test/core/profile/session_links_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

/// Relaciones del JWT de ejemplo de la coleccion Bruno (`exicol`).
const _exicolRelations = <CompanyRelation>[
  (
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A ',
    relation: 'DIRECTIVO',
  ),
  (
    rif: 'E831941548',
    legalName: 'ECHEVERRY CANO DIANA PATRICIA',
    relation: 'PAGADOR AUTORIZADO',
  ),
  (
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A ',
    relation: 'SOCIO',
  ),
  (rif: 'J313371661', legalName: 'EXICOL C.A ', relation: 'PAGADOR AUTORIZADO'),
  (rif: 'V138546221', legalName: 'CANO PIRA FABIOLA', relation: 'PAGADOR AUTORIZADO'),
];

void main() {
  test('rawRif quita guiones y espacios y pasa a mayuscula', () {
    expect(rawRif(' j-40108440-0 '), 'J401084400');
    expect(rawRif('J401084400'), 'J401084400');
  });

  group('SessionCompany.fromRelations', () {
    final companies = SessionCompany.fromRelations(_exicolRelations);

    test('solo empresas J y G, una fila por RIF, en orden de llegada', () {
      expect(companies.map((c) => c.rif), ['J401084400', 'J313371661']);
    });

    test('agrupa las relaciones de la misma empresa', () {
      expect(companies.first.relations, ['Directivo', 'Socio']);
      expect(companies.first.relationsLabel, 'Directivo · Socio');
    });

    test('limpia la razon social y formatea el RIF', () {
      expect(companies.first.legalName, 'MEDICAL & SAFETY GROUP, C.A');
      expect(companies.first.displayRif, 'J-40108440-0');
    });

    test('descarta entradas sin RIF o con la cadena "null"', () {
      final result = SessionCompany.fromRelations(const [
        (rif: null, legalName: 'X', relation: 'SOCIO'),
        (rif: '', legalName: 'X', relation: 'SOCIO'),
        (rif: 'null', legalName: 'X', relation: 'SOCIO'),
        (rif: 'G200000001', legalName: null, relation: null),
      ]);
      expect(result.single.rif, 'G200000001');
      expect(result.single.legalName, 'G-20000000-1');
      expect(result.single.relations, isEmpty);
    });
  });

  group('SessionLinks', () {
    final links = SessionLinks(
      companies: SessionCompany.fromRelations(_exicolRelations),
    );

    test('selectable excluye el RIF de la cuenta de origen', () {
      expect(
        links.selectable(homeRif: 'J313371661').map((c) => c.rif),
        ['J401084400'],
      );
    });

    test('nameOf busca por RIF crudo', () {
      expect(links.nameOf('J401084400'), 'MEDICAL & SAFETY GROUP, C.A');
      expect(links.nameOf('J999999999'), isNull);
    });

    test('none no tiene origen ni empresas', () {
      expect(SessionLinks.none.isSwitched, isFalse);
      expect(SessionLinks.none.companies, isEmpty);
    });
  });

  group('SessionOrigin', () {
    test('label usa el nombre o cae en el usuario', () {
      expect(
        const SessionOrigin(username: 'exicol', displayName: 'EXICOL C.A').label,
        'EXICOL C.A',
      );
      expect(const SessionOrigin(username: 'exicol').label, 'Mi cuenta (exicol)');
    });

    test('ida y vuelta por JSON', () {
      const origin = SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      );
      expect(SessionOrigin.tryParse(origin.toJson()), origin);
    });

    test('tryParse devuelve null ante basura', () {
      expect(SessionOrigin.tryParse('x'), isNull);
      expect(SessionOrigin.tryParse(const {'displayName': 'sin usuario'}), isNull);
    });

    test('mergedWith solo toma el snapshot del mismo usuario', () {
      const fromToken = SessionOrigin(username: 'exicol');
      const snapshot = SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      );
      const other = SessionOrigin(username: 'otro', displayName: 'OTRO');
      expect(fromToken.mergedWith(snapshot), snapshot);
      expect(fromToken.mergedWith(other), fromToken);
      expect(fromToken.mergedWith(null), fromToken);
    });
  });
}
```

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/core/profile/session_links_test.dart`
Esperado: FAIL de compilación (`session_links.dart` no existe).

- [ ] **Step 3: Implementar**

En `lib/core/profile/taxpayer_identity.dart`, debajo de `formatRif`:

```dart
/// RIF sin guiones ni espacios y en mayusculas (`J-40108440-0` ->
/// `J401084400`).
///
/// Es la forma que exige el backend en `POST /api/auth/signin/switch`. La UI
/// trabaja con el RIF formateado, que es la clave de `CompanyProfileSelection`,
/// asi que la conversion se hace en un solo lugar.
String rawRif(String value) => value.replaceAll('-', '').trim().toUpperCase();
```

```dart
// lib/core/profile/session_links.dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

/// Una fila del claim `empresas` de `/api/auth/me`, ya sin la forma del DTO.
///
/// Es un record y no una clase porque solo viaja de `data` a
/// [SessionCompany.fromRelations]: nadie mas lo guarda.
typedef CompanyRelation = ({String? rif, String? legalName, String? relation});

final _companyRif = RegExp(r'^[JG]\d{9}$');

/// Empresa a la que la sesion puede cambiarse con `signin-switch`.
///
/// Escrita a mano y no con freezed: [relations] es una coleccion (ver trampas
/// de CLAUDE.md).
@immutable
final class SessionCompany {
  /// Crea la empresa.
  const SessionCompany({
    required this.rif,
    required this.legalName,
    required this.relations,
  });

  /// Agrupa las relaciones del claim en una empresa por RIF.
  ///
  /// El backend manda una fila por relacion: la misma empresa aparece como
  /// DIRECTIVO y como SOCIO, y mezcla personas naturales (V/E) que no tienen
  /// panel de empresa. Se quedan solo los RIF `J` y `G`, en el orden en que
  /// llegan, con sus relaciones sin repetir y con mayuscula inicial.
  static List<SessionCompany> fromRelations(
    Iterable<CompanyRelation> relations,
  ) {
    final byRif = <String, ({String name, List<String> relations})>{};
    for (final row in relations) {
      final rif = rawRif(row.rif ?? '');
      if (!_companyRif.hasMatch(rif)) continue;

      final entry = byRif.putIfAbsent(
        rif,
        () => (name: _clean(row.legalName) ?? formatRif(rif), relations: []),
      );
      final relation = _sentenceCase(_clean(row.relation));
      if (relation != null && !entry.relations.contains(relation)) {
        entry.relations.add(relation);
      }
    }
    return [
      for (final MapEntry(:key, :value) in byRif.entries)
        SessionCompany(
          rif: key,
          legalName: value.name,
          relations: List.unmodifiable(value.relations),
        ),
    ];
  }

  static String? _clean(String? value) {
    final text = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text == null || text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }
    return text;
  }

  static String? _sentenceCase(String? value) {
    if (value == null) return null;
    final lower = value.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  /// RIF crudo (`J401084400`).
  final String rif;

  /// Razon social.
  final String legalName;

  /// Relaciones del usuario de origen con la empresa ("Directivo").
  final List<String> relations;

  /// RIF formateado (`J-40108440-0`). Es la clave de
  /// `CompanyProfileSelection`.
  String get displayRif => formatRif(rif);

  /// Relaciones en una linea ("Directivo · Socio").
  String get relationsLabel => relations.join(' · ');

  @override
  bool operator ==(Object other) =>
      other is SessionCompany &&
      other.rif == rif &&
      other.legalName == legalName &&
      _sameList(other.relations, relations);

  @override
  int get hashCode => Object.hash(rif, legalName, Object.hashAll(relations));

  @override
  String toString() => 'SessionCompany($rif, $relations)';
}

/// Cuenta desde la que se hizo el switch, a la que vuelve `signin-back`.
///
/// `/api/auth/me` en modo empresa solo trae `origenUsername`. El nombre, el
/// RIF y si es una empresa salen del snapshot que guarda la app al hacer el
/// primer switch (`SessionOriginStore`).
@immutable
final class SessionOrigin {
  /// Crea el origen.
  const SessionOrigin({
    required this.username,
    this.displayName,
    this.rif,
    this.isLegalEntity = false,
  });

  /// Lee el snapshot guardado. Devuelve `null` si no tiene la forma esperada.
  static SessionOrigin? tryParse(Object? json) {
    if (json is! Map) return null;
    final username = json['username'];
    if (username is! String || username.isEmpty) return null;
    final displayName = json['displayName'];
    final rif = json['rif'];
    return SessionOrigin(
      username: username,
      displayName: displayName is String ? displayName : null,
      rif: rif is String ? rif : null,
      isLegalEntity: json['isLegalEntity'] == true,
    );
  }

  /// Usuario del portal (`origenUsername`).
  final String username;

  /// Nombre o razon social, si se conoce.
  final String? displayName;

  /// RIF crudo, si se conoce.
  final String? rif;

  /// `true` si el origen es una empresa (su "perfil" no es personal).
  final bool isLegalEntity;

  /// Como se nombra el origen en "Volver a ...".
  String get label => displayName ?? 'Mi cuenta ($username)';

  /// Completa este origen con [snapshot] si es del mismo usuario.
  ///
  /// Un snapshot de otro usuario es residuo de otra sesion y se ignora.
  SessionOrigin mergedWith(SessionOrigin? snapshot) =>
      snapshot != null && snapshot.username == username ? snapshot : this;

  /// Forma en la que se guarda.
  Map<String, Object?> toJson() => {
    'username': username,
    'displayName': displayName,
    'rif': rif,
    'isLegalEntity': isLegalEntity,
  };

  @override
  bool operator ==(Object other) =>
      other is SessionOrigin &&
      other.username == username &&
      other.displayName == displayName &&
      other.rif == rif &&
      other.isLegalEntity == isLegalEntity;

  @override
  int get hashCode => Object.hash(username, displayName, rif, isLegalEntity);

  @override
  String toString() => 'SessionOrigin($username)';
}

/// Lo que la sesion sabe de sus empresas y de su origen.
///
/// Vive aparte de `TaxpayerIdentity` a proposito: la identidad dice quien es
/// el contribuyente; esto dice a donde puede ir y de donde vino.
@immutable
final class SessionLinks {
  /// Crea los vinculos.
  const SessionLinks({this.companies = const [], this.origin});

  /// Sin empresas ni origen. Es el default sin sesion.
  static const none = SessionLinks();

  /// Empresas del usuario de **origen** (en un token de switch, siguen siendo
  /// las de quien hizo el cambio).
  final List<SessionCompany> companies;

  /// Cuenta a la que se vuelve, o `null` si la sesion no viene de un switch.
  final SessionOrigin? origin;

  /// `true` si la sesion actual es un switch.
  bool get isSwitched => origin != null;

  /// Empresas que ofrece el selector: todas menos la cuenta de origen.
  List<SessionCompany> selectable({required String? homeRif}) => [
    for (final company in companies)
      if (company.rif != homeRif) company,
  ];

  /// Razon social de la empresa con este RIF crudo, si esta en la lista.
  String? nameOf(String rawRif) {
    for (final company in companies) {
      if (company.rif == rawRif) return company.legalName;
    }
    return null;
  }

  /// Copia con otro [origin].
  SessionLinks withOrigin(SessionOrigin? origin) =>
      SessionLinks(companies: companies, origin: origin);

  @override
  bool operator ==(Object other) =>
      other is SessionLinks &&
      other.origin == origin &&
      _sameList(other.companies, companies);

  @override
  int get hashCode => Object.hash(origin, Object.hashAll(companies));
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
```

En `lib/core/profile/session_taxpayer.dart` agregar el import de `session_links.dart` y, al
final:

```dart
/// Empresas y origen de la sesion activa.
///
/// Mismo patron que [sessionTaxpayer]: `core` declara un default inofensivo y
/// `bootstrap.dart` lo sobreescribe con lo que dice `GET /api/auth/me`.
@Riverpod(keepAlive: true)
SessionLinks sessionLinks(Ref ref) => SessionLinks.none;
```

- [ ] **Step 4: Codegen y tests**

Run: `make gen && fvm flutter test test/core/profile/session_links_test.dart`
Esperado: PASS.

- [ ] **Step 5: Analyze, pegar la salida y detenerse**

Run: `fvm flutter analyze`. Esperado: `No issues found!`. Commit si Ezequiel lo autoriza:
`git add lib/core/profile test/core/profile && git commit -m "feat(profile): add session links model for company switching"`.

---

### Task 2: Sesión — `switchIdentity`, época y snapshot del origen

**Files:**
- Create: `lib/core/session/session_origin_store.dart`
- Modify: `lib/core/session/session_controller.dart`
- Modify: `lib/core/providers.dart`
- Modify: `lib/core/taxpayer/taxpayer_profile_source.dart:37-91`
- Test: `test/core/session/session_origin_store_test.dart`,
  `test/core/session/session_controller_test.dart`,
  `test/core/taxpayer/taxpayer_profile_source_test.dart`

**Interfaces:**
- Consumes: `SessionOrigin` (Task 1).
- Produces:
  - `SessionOriginStore(SecureStorage)` con `Future<SessionOrigin?> read()`,
    `Future<void> save(SessionOrigin)` y `Future<void> clear()`.
  - `SessionController(TokenStore, {SessionOriginStore? originStore})`, `int get identityEpoch` y
    `Future<void> switchIdentity(AuthTokens tokens, {void Function()? onPersisted})`.
  - `sessionOriginStoreProvider`.

- [ ] **Step 1: Tests que fallan**

```dart
// test/core/session/session_origin_store_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/session/session_origin_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late SessionOriginStore store;

  setUp(() {
    storage = InMemorySecureStorage();
    store = SessionOriginStore(storage);
  });

  test('guarda, lee y borra', () async {
    const origin = SessionOrigin(username: 'u', displayName: 'U', rif: 'V1');
    await store.save(origin);
    expect(await store.read(), origin);
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('un valor corrupto se lee como ausente', () async {
    await storage.write('auth.session_origin', '{no es json');
    expect(await store.read(), isNull);
  });
}
```

Agregar a `test/core/session/session_controller_test.dart`, dentro de `main()`:

```dart
  group('switchIdentity', () {
    test('guarda el token, sube la epoca y nunca pasa por unauthenticated',
        () async {
      await controller.onAuthenticated(const AuthTokens(accessToken: 'a'));
      final epoch = controller.identityEpoch;
      final seen = <SessionStatus>[];
      controller.addListener(() => seen.add(controller.status));

      await controller.switchIdentity(const AuthTokens(accessToken: 'b'));

      expect(await tokenStore.readAccessToken(), 'b');
      expect(controller.identityEpoch, epoch + 1);
      expect(seen, [SessionStatus.authenticated]);
    });

    test('onPersisted corre despues de guardar y antes de notificar',
        () async {
      await controller.onAuthenticated(const AuthTokens(accessToken: 'a'));
      final order = <String>[];
      controller.addListener(() => order.add('notify'));

      await controller.switchIdentity(
        const AuthTokens(accessToken: 'b'),
        // Lectura sincronica del storage en memoria: un callback async
        // cederia el turno y el notify llegaria antes, falseando el orden.
        onPersisted: () =>
            order.add('persisted:${storage.values['auth.access_token']}'),
      );

      expect(order, ['persisted:b', 'notify']);
    });

    test('logout borra tambien el snapshot del origen', () async {
      final originStore = SessionOriginStore(storage);
      final withOrigin = SessionController(tokenStore, originStore: originStore);
      await originStore.save(const SessionOrigin(username: 'u'));

      await withOrigin.logout();

      expect(await originStore.read(), isNull);
    });
  });
```
(Agregar los imports de `session_links.dart` y `session_origin_store.dart`.) El contrato es que
`onPersisted` se llama **después** del `await save` y **antes** de `notifyListeners`.

En `test/core/taxpayer/taxpayer_profile_source_test.dart`, siguiendo el armado de los tests que ya
existen para el logout, agregar:

```dart
  test('un cambio de identidad vacia la cache', () async {
    // Mismo armado que el test de logout de este archivo: api mockeada que
    // cuenta llamadas y un SessionController autenticado.
    await source.me();
    await session.switchIdentity(const AuthTokens(accessToken: 'empresa'));
    await source.me();

    verify(() => api.profileMe()).called(2);
  });
```

- [ ] **Step 2: Correr y ver que fallan**

Run: `fvm flutter test test/core/session test/core/taxpayer`
Esperado: FAIL de compilación (`SessionOriginStore`, `switchIdentity` e `identityEpoch` no
existen).

- [ ] **Step 3: Implementar**

```dart
// lib/core/session/session_origin_store.dart
import 'dart:convert';

import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/storage/secure_storage.dart';

/// Snapshot de la cuenta desde la que se hizo `signin-switch`.
///
/// Existe porque `/api/auth/me` en modo empresa solo trae `origenUsername`:
/// sin guardar el nombre al hacer el switch, "Volver a ..." no tendria que
/// decir, sobre todo despues de reabrir la app. No es un secreto, pero vive en
/// el almacenamiento seguro junto al token porque es estado de la misma
/// sesion y se borra con ella.
class SessionOriginStore {
  /// Crea el store sobre un [SecureStorage].
  const SessionOriginStore(this._storage);

  static const _key = 'auth.session_origin';

  final SecureStorage _storage;

  /// Lee el snapshot, o `null` si no hay o esta corrupto.
  Future<SessionOrigin?> read() async {
    final raw = await _storage.read(_key);
    if (raw == null) return null;
    try {
      return SessionOrigin.tryParse(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Guarda [origin].
  Future<void> save(SessionOrigin origin) =>
      _storage.write(_key, jsonEncode(origin.toJson()));

  /// Borra el snapshot.
  Future<void> clear() => _storage.delete(_key);
}
```

En `session_controller.dart`:

```dart
  /// Crea el controlador sobre un [TokenStore].
  ///
  /// [originStore] se borra junto con el token en [logout]: un snapshot de
  /// origen sin sesion es residuo y podria rotular la sesion siguiente.
  SessionController(this._tokenStore, {SessionOriginStore? originStore})
    : _originStore = originStore;

  final TokenStore _tokenStore;
  final SessionOriginStore? _originStore;

  int _identityEpoch = 0;

  /// Cuantas veces cambio la identidad de la sesion en este proceso.
  ///
  /// Sube con cada login, logout y [switchIdentity]. Lo usan las caches que
  /// sobreviven a la sesion para saber que lo que guardan es de otra persona:
  /// un switch deja la sesion `authenticated`, asi que mirar solo [status] no
  /// alcanza.
  int get identityEpoch => _identityEpoch;
```

- `onAuthenticated`: agregar `_identityEpoch++;` antes de `_setStatus`.
- `logout`: después de `await _tokenStore.clear();` agregar `await _originStore?.clear();` y
  `_identityEpoch++;` antes de `_setStatus`.
- Método nuevo:

```dart
  /// Reemplaza el token por el de otra identidad sin cerrar la sesion.
  ///
  /// Es el camino de `signin-switch` y `signin-back`. **No pasa por
  /// `unauthenticated`**: si pasara, el router mandaria a la bienvenida por un
  /// frame y el perfil activo se reiniciaria.
  ///
  /// [onPersisted] corre con el token ya guardado y antes de notificar. Ahi es
  /// donde auth publica el usuario nuevo, para que quien se reconstruya con la
  /// notificacion ya vea token e identidad del mismo lado.
  Future<void> switchIdentity(
    AuthTokens tokens, {
    void Function()? onPersisted,
  }) async {
    await _tokenStore.save(tokens);
    debugLogSessionToken(
      event: 'identidad cambiada',
      accessToken: tokens.accessToken,
    );
    onPersisted?.call();
    _identityEpoch++;
    notifyListeners();
  }
```

En `lib/core/providers.dart`:

```dart
/// Snapshot del origen de un switch. Ver [SessionOriginStore].
@Riverpod(keepAlive: true)
SessionOriginStore sessionOriginStore(Ref ref) =>
    SessionOriginStore(ref.watch(secureStorageProvider));
```
y en `sessionController`:
`SessionController(ref.watch(tokenStoreProvider), originStore: ref.watch(sessionOriginStoreProvider))`.

En `ApiTaxpayerProfileSource`:

```dart
  ApiTaxpayerProfileSource(this._api, this._session)
    : _epoch = _session.identityEpoch {
    _session.addListener(_handleSessionChange);
  }

  int _epoch;

  void _handleSessionChange() {
    // Un switch deja la sesion autenticada pero con otra persona: la epoca es
    // lo que lo delata.
    if (_session.status != SessionStatus.authenticated ||
        _session.identityEpoch != _epoch) {
      _cached = null;
      _epoch = _session.identityEpoch;
    }
  }
```
Actualizar el dartdoc de la clase: "Se limpia cuando la sesión deja de estar autenticada **o
cambia de identidad**".

- [ ] **Step 4: Codegen y tests**

Run: `make gen && fvm flutter test test/core`
Esperado: PASS.

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(session): switch identity without logging out`.

---

### Task 3: Capa de datos de auth (DTO, API, datasource, repositorio)

**Files:**
- Modify: `lib/features/auth/data/dtos/auth_dtos.dart`
- Modify: `lib/features/auth/domain/entities/user.dart`
- Modify: `lib/features/auth/data/auth_api.dart`
- Modify: `lib/features/auth/data/auth_remote_data_source.dart`
- Modify: `lib/features/auth/domain/auth_repository.dart`, `lib/features/auth/data/auth_repository_impl.dart`
- Test: `test/features/auth/data/me_response_dto_test.dart`,
  `test/features/auth/data/auth_repository_impl_test.dart`,
  `test/features/auth/data/fake_auth_remote_data_source_test.dart`,
  `test/support/taxpayer_fixtures.dart`

**Interfaces:**
- Consumes: `SessionLinks`, `SessionCompany.fromRelations`, `SessionOrigin` y `rawRif` (Task 1).
- Produces:
  - `User({..., SessionLinks links = SessionLinks.none})` y `User withLinks(SessionLinks links)`.
  - `AuthRepository.switchTo(String rif) -> Future<Result<AuthTokens>>`.
  - `AuthRepository.back() -> Future<Result<AuthTokens>>`.
  - `AuthRepository.userFor(AuthTokens tokens) -> Future<Result<User>>`.
  - `AuthRemoteDataSource.switchSession(String rif)`, `.restoreSession()` y
    `.meWith(String accessToken)`.
  - `FakeAuthRemoteDataSource.demoCompanyRif = 'J000000022'`.

- [ ] **Step 1: Fixture y tests que fallan**

En `test/support/taxpayer_fixtures.dart` agregar:

```dart
/// `GET /api/auth/me` de una persona con empresas relacionadas, con la forma
/// del claim `empresas` del JWT de ejemplo de la coleccion Bruno
/// (2026-10-05). Datos ficticios.
const linkedMeJson = <String, dynamic>{
  ...naturalMeJson,
  'empresas': [
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'DIRECTIVO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'SOCIO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'PAGADOR AUTORIZADO',
      'rifRelacion': 'V138546221',
      'relacionRazonSocial': 'CANO PIRA FABIOLA',
    },
  ],
  'origen': null,
  'origenUsername': null,
};

/// El mismo usuario despues de `signin-switch` a `J401084400`.
const switchedMeJson = <String, dynamic>{
  ...ordinaryMeJson,
  'username': 'J401084400',
  'userRif': 'J401084400',
  'nombreCompleto': 'MEDICAL & SAFETY GROUP, C.A',
  'empresas': [
    {
      'razonSocial': 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
      'tipoRelacion': 'DIRECTIVO',
      'rifRelacion': 'J401084400',
      'relacionRazonSocial': 'MEDICAL & SAFETY GROUP, C.A ',
    },
  ],
  'origen': 1000001,
  'origenUsername': 'pnatural',
};
```

Agregar a `me_response_dto_test.dart`:

```dart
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
      'empresas': ['x', null, {'rifRelacion': 'null'}],
      'origen': 'no-numero',
    });
    expect(dto.toEntity().links, SessionLinks.none);
  });
```

Agregar a `auth_repository_impl_test.dart` (usa `MockAuthRemoteDataSource remote` y `repository`
como los tests existentes):

```dart
  group('switch', () {
    test('switchTo manda el RIF crudo y devuelve los tokens', () async {
      when(() => remote.switchSession(any()))
          .thenAnswer((_) async => const SignInResponseDto(token: 'jwt-e'));

      final result = await repository.switchTo('j-40108440-0');

      expect(result.valueOrNull?.accessToken, 'jwt-e');
      verify(() => remote.switchSession('J401084400')).called(1);
    });

    test('switchTo traduce el 403 del backend a Failure', () async {
      when(() => remote.switchSession(any())).thenThrow(
        _dioError(403, 'La empresa seleccionada no está asociada a su usuario.'),
      );

      final failure = (await repository.switchTo('J1')).failureOrNull;

      expect(
        failure?.message,
        'La empresa seleccionada no está asociada a su usuario.',
      );
    });

    test('back devuelve los tokens', () async {
      when(() => remote.restoreSession())
          .thenAnswer((_) async => const SignInResponseDto(token: 'jwt-p'));

      expect((await repository.back()).valueOrNull?.accessToken, 'jwt-p');
    });

    test('userFor pide /me con el token dado', () async {
      when(() => remote.meWith(any()))
          .thenAnswer((_) async => MeResponseDto.fromJson(switchedMeJson));

      final user = await repository.userFor(
        const AuthTokens(accessToken: 'jwt-e'),
      );

      expect(user.valueOrNull?.links.isSwitched, isTrue);
      verify(() => remote.meWith('jwt-e')).called(1);
    });
  });
```
Si el archivo no tiene ya un helper `_dioError(status, message)`, agregarlo: un `DioException`
`badResponse` cuyo `response.data` es `{'message': message, 'status': status}`, igual al
`_unauthorized` del fake. Confirmar mirando `mapDioException` que con un 403 el `message` del
cuerpo llega al `Failure`. Si no llega, ajustar la expectativa a lo que `mapDioException` produce
de verdad y anotarlo en el reporte de la task. El overlay muestra `failure.message`.

Agregar a `fake_auth_remote_data_source_test.dart`:

```dart
  test('switch a la empresa demo y back vuelven a la persona', () async {
    final fake = FakeAuthRemoteDataSource(latency: Duration.zero);

    await fake.switchSession(FakeAuthRemoteDataSource.demoCompanyRif);
    final company = await fake.meWith('x');
    expect(company.origenUsername, FakeAuthRemoteDataSource.demoUsername);

    await fake.restoreSession();
    final person = await fake.meWith('x');
    expect(person.origenUsername, isNull);
    expect(person.empresas, isNotEmpty);
  });

  test('switch a un RIF ajeno responde 403', () async {
    final fake = FakeAuthRemoteDataSource(latency: Duration.zero);
    await expectLater(
      fake.switchSession('J999999999'),
      throwsA(isA<DioException>().having(
        (e) => e.response?.statusCode, 'status', 403,
      )),
    );
  });
```

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/features/auth/data`. Esperado: FAIL de compilación.

- [ ] **Step 3: Implementar**

`auth_dtos.dart`, agregar los imports de `core/profile/session_links.dart` y las clases nuevas:

```dart
/// Cuerpo de `POST /api/auth/signin/switch`.
@freezed
abstract class SwitchSessionRequestDto with _$SwitchSessionRequestDto {
  /// Crea el request.
  const factory SwitchSessionRequestDto({
    /// RIF de la empresa, sin guiones y en mayusculas (`J401084400`).
    required String rif,
  }) = _SwitchSessionRequestDto;

  /// Deserializa desde JSON.
  factory SwitchSessionRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SwitchSessionRequestDtoFromJson(json);
}

/// Una fila del claim `empresas` de `GET /api/auth/me`.
///
/// Escrita a mano para leer con `MeResponseDto._text`, que trata la cadena
/// `"null"` como ausencia.
@immutable
class EmpresaDto {
  /// Crea el DTO.
  const EmpresaDto({
    this.razonSocial,
    this.tipoRelacion,
    this.rifRelacion,
    this.relacionRazonSocial,
  });

  /// Deserializa desde JSON.
  factory EmpresaDto.fromJson(Map<String, dynamic> json) => EmpresaDto(
    razonSocial: MeResponseDto._text(json['razonSocial']),
    tipoRelacion: MeResponseDto._text(json['tipoRelacion']),
    rifRelacion: MeResponseDto._text(json['rifRelacion']),
    relacionRazonSocial: MeResponseDto._text(json['relacionRazonSocial']),
  );

  /// Nombre del usuario de origen (no se usa: es el propio usuario).
  final String? razonSocial;

  /// Tipo de relacion ("DIRECTIVO", "SOCIO"...).
  final String? tipoRelacion;

  /// RIF del otro contribuyente. Es el que acepta `signin-switch`.
  final String? rifRelacion;

  /// Nombre o razon social del otro contribuyente.
  final String? relacionRazonSocial;
}
```

En `MeResponseDto`: campos nuevos `this.empresas = const []`, `this.origen` y
`this.origenUsername`, con su dartdoc. En `fromJson`:

```dart
    empresas: [
      for (final item in json['empresas'] as List<dynamic>? ?? const [])
        if (item is Map<String, dynamic>) EmpresaDto.fromJson(item),
    ],
    origen: switch (json['origen']) {
      final num value => value.toInt(),
      _ => null,
    },
    origenUsername: _text(json['origenUsername']),
```
Y en `toEntity()`:

```dart
    links: SessionLinks(
      companies: SessionCompany.fromRelations([
        for (final empresa in empresas)
          (
            rif: empresa.rifRelacion,
            legalName: empresa.relacionRazonSocial,
            relation: empresa.tipoRelacion,
          ),
      ]),
      origin: origen != null && origenUsername != null
          ? SessionOrigin(username: origenUsername!)
          : null,
    ),
```

`User`: campo `final SessionLinks links;` (default `SessionLinks.none` en el constructor), sumarlo a
`==`, `hashCode` y `toString`, y:

```dart
  /// Copia con otros [links]. Auth la usa para completar el origen con el
  /// snapshot guardado.
  User withLinks(SessionLinks links) => User(
    id: id,
    username: username,
    roles: roles,
    taxpayer: taxpayer,
    links: links,
  );
```

`AuthApi`:

```dart
  /// Cambia la sesion a una empresa asociada. Devuelve un JWT a nombre de
  /// la empresa, con `origen` y `origenUsername`.
  ///
  /// **No** se marca idempotente: cada intento se audita
  /// (`session.switch`) y el `RetryInterceptor` no reintenta POST.
  @POST('/api/auth/signin/switch')
  Future<SignInResponseDto> switchSession(
    @Body() SwitchSessionRequestDto body,
  );

  /// Vuelve al usuario de origen. Solo sirve con un token de switch.
  @POST('/api/auth/signin/back')
  Future<SignInResponseDto> restoreSession();

  /// `GET /api/auth/me` con un token que **todavia no** esta guardado.
  ///
  /// Va con `skipAuth` y el header explicito: asi el switch puede confirmar
  /// quien es la identidad nueva antes de reemplazar la sesion, y un 401 aca
  /// no dispara la expulsion del `AuthInterceptor`.
  @GET('/api/auth/me')
  @Extra({AuthInterceptor.skipAuthFlag: true})
  Future<MeResponseDto> meWith(@Header('Authorization') String authorization);
```

`AuthRemoteDataSource`: declarar los tres métodos con su `///`. En `ApiAuthRemoteDataSource`:

```dart
  @override
  Future<SignInResponseDto> switchSession(String rif) =>
      _api.switchSession(SwitchSessionRequestDto(rif: rif));

  @override
  Future<SignInResponseDto> restoreSession() => _api.restoreSession();

  @override
  Future<MeResponseDto> meWith(String accessToken) =>
      _api.meWith('Bearer $accessToken');
```

En `FakeAuthRemoteDataSource`:

```dart
  /// RIF de la empresa demo. Formateado es `HomeDemoSource.companyRif`
  /// (`J-00000002-2`), asi el Inicio empresarial de demo sigue apareciendo.
  static const demoCompanyRif = 'J000000022';

  static const _demoEmpresas = [
    EmpresaDto(
      razonSocial: 'MARIANA SALAS',
      tipoRelacion: 'ACCIONISTA',
      rifRelacion: demoCompanyRif,
      relacionRazonSocial: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    ),
  ];
```
Sumar `empresas: _demoEmpresas` a `_demoUser` y agregar:

```dart
  static const _demoCompanyUser = MeResponseDto(
    userId: 2,
    username: demoCompanyRif,
    roles: ['CONTRIBUYENTE'],
    userRif: demoCompanyRif,
    nombreCompleto: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personalidad: '3',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
    empresas: _demoEmpresas,
    origen: 1,
    origenUsername: demoUsername,
  );

  @override
  Future<SignInResponseDto> switchSession(String rif) async {
    await Future<void>.delayed(latency);
    if (rif != demoCompanyRif) {
      throw _error(
        '/api/auth/signin/switch',
        status: 403,
        message: 'La empresa seleccionada no está asociada a su usuario.',
      );
    }
    _currentUser = _demoCompanyUser;
    return SignInResponseDto(token: 'fake-jwt-${++_tokenCounter}');
  }

  @override
  Future<SignInResponseDto> restoreSession() async {
    await Future<void>.delayed(latency);
    if (_currentUser?.origenUsername == null) {
      throw _error(
        '/api/auth/signin/back',
        status: 400,
        message: 'La sesión actual no proviene de un cambio de empresa.',
      );
    }
    _currentUser = _demoUser;
    return SignInResponseDto(token: 'fake-jwt-${++_tokenCounter}');
  }

  /// Igual que [me]: el fake no ve tokens, responde por la sesion en memoria.
  @override
  Future<MeResponseDto> meWith(String accessToken) => me();
```
Renombrar `_unauthorized(path, message:)` a `_error(path, status:, message:)`, con `'status'` y
`'error'` según el código, y actualizar su único uso en `signIn`
(`_error('/api/auth/signin', status: 401, message: ...)`).

`AuthRepository` (con `///` en cada uno) y su implementación:

```dart
  @override
  Future<Result<AuthTokens>> switchTo(String rif) => _guard(
    () async => (await _remote.switchSession(rawRif(rif))).toTokens(),
  );

  @override
  Future<Result<AuthTokens>> back() =>
      _guard(() async => (await _remote.restoreSession()).toTokens());

  @override
  Future<Result<User>> userFor(AuthTokens tokens) => _guard(
    () async => (await _remote.meWith(tokens.accessToken)).toEntity(),
  );
```

- [ ] **Step 4: Codegen y tests**

Run: `make gen && fvm flutter test test/features/auth`. Esperado: PASS (los tests viejos del
fake siguen pasando: `_demoUser` solo sumó `empresas`).

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(auth): add signin switch and back endpoints`.

---

### Task 4: `ProfileSwitcher`, `ProfileSwitchNotifier` y perfil activo derivado

**Files:**
- Create: `lib/core/profile/profile_switcher.dart`
- Create: `lib/core/profile/profile_switch_notifier.dart`
- Modify: `lib/core/profile/active_profile_notifier.dart`
- Modify: los 17 tests que llaman `selectCompany`/`selectPersonal` (lista abajo)
- Test: `test/core/profile/profile_switch_notifier_test.dart`,
  `test/core/profile/active_profile_notifier_test.dart`

**Interfaces:**
- Consumes: `sessionLinksProvider`, `SessionLinks`, `rawRif` y `formatRif` (Task 1).
- Produces:
  - `abstract interface class ProfileSwitcher { Future<Result<void>> switchTo(String rif); Future<Result<void>> back(); }`
  - `profileSwitcherProvider` (default sin cablear, devuelve `Error(UnknownFailure)`).
  - `sealed class ProfileSwitchState`: `ProfileSwitchIdle`, `ProfileSwitchInProgress(String label)`,
    `ProfileSwitchSucceeded`, `ProfileSwitchFailed(Failure failure, ActiveProfile target)`.
  - `profileSwitchProvider` → `ProfileSwitchNotifier` con
    `Future<bool> select(ActiveProfile target)`, `Future<bool> retry()` y `void dismiss()`.
  - `ActiveProfileNotifier.debugSelect(ActiveProfile)` (`@visibleForTesting`). **Se eliminan**
    `selectPersonal` y `selectCompany`.

- [ ] **Step 1: Tests que fallan**

```dart
// test/core/profile/profile_switch_notifier_test.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

class _RecordingSwitcher implements ProfileSwitcher {
  final calls = <String>[];
  Result<void> next = const Success(null);
  Completer<void>? gate;

  @override
  Future<Result<void>> switchTo(String rif) async {
    calls.add('switch:$rif');
    await gate?.future;
    return next;
  }

  @override
  Future<Result<void>> back() async {
    calls.add('back');
    await gate?.future;
    return next;
  }
}

const _person = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ PÉREZ',
  personhood: Personhood.natural,
);
const _company = TaxpayerIdentity(
  rif: 'J401084400',
  displayName: 'MEDICAL & SAFETY GROUP, C.A',
  personhood: Personhood.legal,
);
const _companies = [
  SessionCompany(
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A',
    relations: ['Directivo'],
  ),
];

ProviderContainer _container(
  _RecordingSwitcher switcher, {
  TaxpayerIdentity identity = _person,
  SessionOrigin? origin,
}) {
  final container = ProviderContainer(
    overrides: [
      profileSwitcherProvider.overrideWithValue(switcher),
      sessionTaxpayerProvider.overrideWithValue(identity),
      sessionLinksProvider.overrideWithValue(
        SessionLinks(companies: _companies, origin: origin),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('elegir una empresa pide switch con el RIF crudo', () async {
    final switcher = _RecordingSwitcher();
    final c = _container(switcher);

    final ok = await c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J-40108440-0'));

    expect(ok, isTrue);
    expect(switcher.calls, ['switch:J401084400']);
    expect(c.read(profileSwitchProvider), isA<ProfileSwitchSucceeded>());
  });

  test('mientras vuela muestra a donde va', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = _container(switcher);

    final pending = c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J-40108440-0'));

    expect(
      c.read(profileSwitchProvider),
      const ProfileSwitchInProgress(
        'Cambiando a MEDICAL & SAFETY GROUP, C.A…',
      ),
    );
    switcher.gate!.complete();
    await pending;
  });

  test('un segundo pedido en vuelo se ignora', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = _container(switcher);
    final notifier = c.read(profileSwitchProvider.notifier);

    final first = notifier.select(const CompanyProfileSelection('J-40108440-0'));
    final second = await notifier.select(
      const CompanyProfileSelection('J-40108440-0'),
    );
    switcher.gate!.complete();
    await first;

    expect(second, isFalse);
    expect(switcher.calls, hasLength(1));
  });

  test('el perfil actual no dispara nada', () async {
    final switcher = _RecordingSwitcher();
    final c = _container(switcher);

    expect(
      await c.read(profileSwitchProvider.notifier).select(const PersonalProfile()),
      isTrue,
    );
    expect(switcher.calls, isEmpty);
  });

  test('desde una empresa, elegir el perfil personal vuelve', () async {
    final switcher = _RecordingSwitcher();
    final c = _container(
      switcher,
      identity: _company,
      origin: const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'),
    );

    await c.read(profileSwitchProvider.notifier).select(const PersonalProfile());

    expect(switcher.calls, ['back']);
  });

  test('origen empresa: elegir su RIF tambien vuelve', () async {
    final switcher = _RecordingSwitcher();
    final c = _container(
      switcher,
      identity: _company,
      origin: const SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      ),
    );

    await c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J-31337166-1'));

    expect(switcher.calls, ['back']);
  });

  test('un 403 queda como fallo con su mensaje y se puede reintentar',
      () async {
    const failure = ValidationFailure(
      message: 'La empresa seleccionada no tiene un usuario habilitado.',
    );
    final switcher = _RecordingSwitcher()..next = const Error(failure);
    final c = _container(switcher);
    final notifier = c.read(profileSwitchProvider.notifier);

    expect(
      await notifier.select(const CompanyProfileSelection('J-40108440-0')),
      isFalse,
    );
    expect(c.read(profileSwitchProvider), isA<ProfileSwitchFailed>());

    switcher.next = const Success(null);
    expect(await notifier.retry(), isTrue);
    expect(switcher.calls, hasLength(2));
  });

  test('un 401 cierra en silencio: el logout ya lo maneja el router',
      () async {
    final switcher = _RecordingSwitcher()
      ..next = const Error(UnauthorizedFailure());
    final c = _container(switcher);

    await c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J-40108440-0'));

    expect(c.read(profileSwitchProvider), const ProfileSwitchIdle());
  });
}
```
Antes de escribirlos, revisar en `lib/core/error/failure.dart` qué constructores tienen
`ValidationFailure` y `UnauthorizedFailure` y ajustar los argumentos a la firma real.

Reescribir `test/core/profile/active_profile_notifier_test.dart`: conservar los tests de perfil
inicial por identidad (natural → personal, jurídica → su empresa, cambio de cuenta vía
`_IdentityHolder`) y borrar los que prueban `selectCompany`/`selectPersonal` y las guardas de
cuenta jurídica. Agregar:

```dart
  test('una identidad nueva rehace el perfil, aunque se haya elegido otro',
      () {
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

    container
        .read(activeProfileProvider.notifier)
        .debugSelect(const PersonalProfile());
    container.read(_identityHolder.notifier).identity = _natural;

    expect(container.read(activeProfileProvider), const PersonalProfile());
    container.read(_identityHolder.notifier).identity = _special;
    expect(
      container.read(activeProfileProvider),
      CompanyProfileSelection(_special.displayRif),
    );
  });
```

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/core/profile`. Esperado: FAIL de compilación.

- [ ] **Step 3: Implementar**

```dart
// lib/core/profile/profile_switcher.dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

part 'profile_switcher.g.dart';

/// Cambia la identidad de la sesion a una empresa y la devuelve al origen.
///
/// **`core` declara, auth implementa.** Los endpoints son de la feature de
/// auth y `core` no puede importarla (regla 7 de CLAUDE.md): `bootstrap.dart`
/// sobreescribe [profileSwitcherProvider] con la implementacion real.
///
/// Contrato: un `Success` significa que el token nuevo ya esta guardado y la
/// identidad publicada. Un `Error` significa que **no cambio nada**.
abstract interface class ProfileSwitcher {
  /// `signin-switch` a la empresa con este RIF crudo (`J401084400`).
  Future<Result<void>> switchTo(String rif);

  /// `signin-back` al usuario de origen.
  Future<Result<void>> back();
}

/// Implementacion por defecto, sin cablear.
///
/// Falla en vez de no hacer nada: un test o un arranque que se olvide del
/// override tiene que notarlo.
class UnwiredProfileSwitcher implements ProfileSwitcher {
  /// Crea la implementacion sin cablear.
  const UnwiredProfileSwitcher();

  static const _failure = UnknownFailure(
    message: 'No es posible cambiar de perfil en este momento.',
  );

  @override
  Future<Result<void>> switchTo(String rif) async => const Error(_failure);

  @override
  Future<Result<void>> back() async => const Error(_failure);
}

/// Implementacion activa. La sobreescribe `bootstrap.dart`.
@Riverpod(keepAlive: true)
ProfileSwitcher profileSwitcher(Ref ref) => const UnwiredProfileSwitcher();
```
(Ajustar el constructor de `UnknownFailure` a su firma real.)

```dart
// lib/core/profile/profile_switch_notifier.dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

part 'profile_switch_notifier.g.dart';

/// En que punto esta un cambio de perfil.
sealed class ProfileSwitchState {
  const ProfileSwitchState();
}

/// Nada en curso.
@immutable
final class ProfileSwitchIdle extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchIdle();

  @override
  bool operator ==(Object other) => other is ProfileSwitchIdle;

  @override
  int get hashCode => (ProfileSwitchIdle).hashCode;
}

/// Cambio en vuelo. [label] es lo que muestra el overlay.
@immutable
final class ProfileSwitchInProgress extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchInProgress(this.label);

  /// "Cambiando a EXICOL C.A…" o "Volviendo a José Pérez…".
  final String label;

  @override
  bool operator ==(Object other) =>
      other is ProfileSwitchInProgress && other.label == label;

  @override
  int get hashCode => label.hashCode;
}

/// El cambio termino bien. El overlay navega al Inicio y vuelve a
/// [ProfileSwitchIdle] con `dismiss`.
@immutable
final class ProfileSwitchSucceeded extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchSucceeded();

  @override
  bool operator ==(Object other) => other is ProfileSwitchSucceeded;

  @override
  int get hashCode => (ProfileSwitchSucceeded).hashCode;
}

/// El cambio fallo y **no cambio nada**: el usuario sigue donde estaba.
final class ProfileSwitchFailed extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchFailed(this.failure, this.target);

  /// Por que fallo. Su `message` es lo que se muestra.
  final Failure failure;

  /// A donde se queria ir, para reintentar.
  final ActiveProfile target;
}

/// Orquesta el cambio de perfil desde cualquier punto de la app.
///
/// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
/// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
/// [select]. El perfil activo no se elige, se deriva de la identidad: este
/// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.
@Riverpod(keepAlive: true)
class ProfileSwitchNotifier extends _$ProfileSwitchNotifier {
  @override
  ProfileSwitchState build() => const ProfileSwitchIdle();

  /// Lleva la sesion a [target].
  ///
  /// - Si [target] es el perfil actual, no hace nada.
  /// - Si [target] es la cuenta de origen —el perfil personal, o el RIF de
  ///   una cuenta juridica de origen—, pide `signin-back`.
  /// - Si es otra empresa, pide `signin-switch`.
  ///
  /// Devuelve `true` si al terminar la sesion esta en [target]. Mientras hay
  /// un cambio en vuelo, ignora pedidos nuevos y devuelve `false`.
  Future<bool> select(ActiveProfile target) async {
    if (state is ProfileSwitchInProgress) return false;
    if (target == ref.read(activeProfileProvider)) return true;

    final identity = ref.read(sessionTaxpayerProvider);
    final links = ref.read(sessionLinksProvider);
    final origin = links.origin;
    final homeRif = origin?.rif ?? identity?.rif;

    final goesHome = switch (target) {
      PersonalProfile() => true,
      CompanyProfileSelection(:final rif) => rawRif(rif) == homeRif,
    };
    if (goesHome && origin == null) return true;

    final switcher = ref.read(profileSwitcherProvider);
    final Future<Result<void>> Function() action;
    if (goesHome) {
      state = ProfileSwitchInProgress('Volviendo a ${origin!.label}…');
      action = switcher.back;
    } else {
      final rif = rawRif((target as CompanyProfileSelection).rif);
      final name = links.nameOf(rif) ?? formatRif(rif);
      state = ProfileSwitchInProgress('Cambiando a $name…');
      action = () => switcher.switchTo(rif);
    }

    switch (await action()) {
      case Success():
        state = const ProfileSwitchSucceeded();
        return true;
      case Error(failure: UnauthorizedFailure()):
        // El AuthInterceptor ya cerro la sesion y el router va a la
        // bienvenida: un aviso encima seria ruido.
        state = const ProfileSwitchIdle();
        return false;
      case Error(:final failure):
        state = ProfileSwitchFailed(failure, target);
        return false;
    }
  }

  /// Repite el ultimo cambio que fallo.
  Future<bool> retry() async {
    final current = state;
    if (current is! ProfileSwitchFailed) return false;
    state = const ProfileSwitchIdle();
    return select(current.target);
  }

  /// Vuelve a [ProfileSwitchIdle] (cerrar el aviso o tras navegar).
  void dismiss() => state = const ProfileSwitchIdle();
}
```

`active_profile_notifier.dart`: borrar `selectPersonal`, `selectCompany`, `_isCompanyAccount` y
la suscripción `addListener` al `SessionController` (junto con sus imports). `build()` queda:

```dart
  @override
  ActiveProfile build() => _initialFor(ref.watch(sessionTaxpayerProvider));

  /// Fuerza un perfil sin pasar por la identidad. **Solo para tests.**
  ///
  /// En la app el perfil sale de la identidad de sesion y se cambia con
  /// `profileSwitchProvider`. Los tests de pantallas lo usan para montar una
  /// vista de empresa sin armar una sesion entera.
  @visibleForTesting
  void debugSelect(ActiveProfile profile) => state = profile;
```
Importar `package:flutter/foundation.dart` con `show visibleForTesting`. Reescribir el dartdoc de
la clase: el perfil **es** la identidad (jurídica → su empresa, natural → personal). Un switch
cambia la identidad y con ella el perfil. El logout lo devuelve a personal porque la identidad
pasa a `null`.

**Migrar los tests.** En cada archivo de esta lista, reemplazar
`.selectCompany(X)` por `.debugSelect(CompanyProfileSelection(X))` y
`.selectPersonal()` por `.debugSelect(const PersonalProfile())`, agregando el import de
`core/profile/active_profile.dart` donde falte:

`test/core/router/app_router_test.dart`, `test/features/home/presentation/home_notifier_test.dart`,
`test/features/home/presentation/home_screens_test.dart`,
`test/features/payments/presentation/payments_notifier_test.dart`,
`test/features/profile/presentation/profile_notifier_test.dart`,
`test/features/support/presentation/support_screens_test.dart`,
`test/features/portfolio/presentation/portfolio_screens_test.dart`,
`test/features/portfolio/presentation/portfolio_notifier_test.dart`,
`test/features/documents/presentation/documents_notifier_test.dart`,
`test/features/documents/presentation/documents_screens_test.dart`,
`test/features/invoicing/presentation/invoicing_screen_test.dart`,
`test/features/notifications/presentation/notification_center_test.dart`,
`test/features/company/presentation/company_screens_test.dart`,
`test/features/credentials/presentation/credentials_screens_test.dart`.

Los tests del selector del Inicio, del botón de volver y del centro de notificaciones que esperan
que el perfil cambie al tocar algo se reescriben en las Tasks 7 y 8. Si en esta task fallan solo
por eso, marcarlos `skip: 'se reescribe en Task 7/8'` y listarlos en el reporte.

- [ ] **Step 4: Codegen y tests**

Run: `make gen && fvm flutter test`. Esperado: PASS, salvo los `skip` listados.

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(profile): derive active profile from identity and add switch notifier`.

---

### Task 5: Auth orquesta el switch y lo cablea `bootstrap`

**Files:**
- Modify: `lib/features/auth/presentation/auth_notifier.dart`
- Modify: `lib/features/auth/presentation/auth_identity_provider.dart`
- Create: `lib/features/auth/presentation/auth_profile_switcher.dart`
- Modify: `lib/bootstrap.dart` (overrides)
- Test: `test/features/auth/presentation/auth_notifier_test.dart`,
  `test/features/auth/presentation/auth_identity_provider_test.dart`, `test/bootstrap_test.dart`

**Interfaces:**
- Consumes: `AuthRepository.switchTo/back/userFor` (Task 3), `SessionController.switchIdentity`,
  `sessionOriginStoreProvider` (Task 2), `ProfileSwitcher` y `profileSwitcherProvider` (Task 4),
  `sessionLinksProvider` (Task 1).
- Produces: `AuthNotifier.switchTo(String rif) -> Future<Result<void>>`,
  `AuthNotifier.back() -> Future<Result<void>>`, `authSessionLinksProvider` y
  `authProfileSwitcherProvider`.

- [ ] **Step 1: Tests que fallan**

En `auth_notifier_test.dart`, con el `makeContainer(withSession: true)` existente:

```dart
  group('switch de identidad', () {
    final person = MeResponseDto.fromJson(linkedMeJson).toEntity();
    final company = MeResponseDto.fromJson(switchedMeJson).toEntity();
    const companyTokens = AuthTokens(accessToken: 'jwt-empresa');

    test('switch exitoso: token, snapshot y usuario nuevo', () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(person));
      when(() => repository.switchTo(any()))
          .thenAnswer((_) async => const Success(companyTokens));
      when(() => repository.userFor(companyTokens))
          .thenAnswer((_) async => Success(company));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      final result =
          await container.read(authProvider.notifier).switchTo('J401084400');

      expect(result.isSuccess, isTrue);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-empresa',
      );
      final origin = await container.read(sessionOriginStoreProvider).read();
      expect(origin?.username, 'pnatural');
      expect(origin?.displayName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(origin?.isLegalEntity, isFalse);
      final state = container.read(authProvider).value! as AuthAuthenticated;
      expect(state.user.links.origin?.displayName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    });

    test('un 403 no toca nada', () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(person));
      when(() => repository.switchTo(any())).thenAnswer(
        (_) async => const Error(ValidationFailure(message: 'no asociada')),
      );
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      final result =
          await container.read(authProvider.notifier).switchTo('J401084400');

      expect(result.isSuccess, isFalse);
      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
    });

    test('si /me con el token nuevo falla, no se guarda el token', () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(person));
      when(() => repository.switchTo(any()))
          .thenAnswer((_) async => const Success(companyTokens));
      when(() => repository.userFor(companyTokens))
          .thenAnswer((_) async => const Error(NetworkFailure()));
      final container = await makeContainer(withSession: true);
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).switchTo('J401084400');

      expect(
        await container.read(tokenStoreProvider).readAccessToken(),
        'jwt-1',
      );
    });

    test('back borra el snapshot y publica al usuario de origen', () async {
      const personTokens = AuthTokens(accessToken: 'jwt-persona');
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(company));
      when(() => repository.back())
          .thenAnswer((_) async => const Success(personTokens));
      when(() => repository.userFor(personTokens))
          .thenAnswer((_) async => Success(person));
      final container = await makeContainer(withSession: true);
      await container
          .read(sessionOriginStoreProvider)
          .save(const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'));
      await container.read(authProvider.future);

      await container.read(authProvider.notifier).back();

      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
      final state = container.read(authProvider).value! as AuthAuthenticated;
      expect(state.user.links.isSwitched, isFalse);
    });

    test('al reabrir dentro de una empresa, el origen sale del snapshot',
        () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(company));
      final container = await makeContainer(withSession: true);
      await container
          .read(sessionOriginStoreProvider)
          .save(const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'));
      container.invalidate(authProvider);

      final state = await container.read(authProvider.future);

      expect(
        (state as AuthAuthenticated).user.links.origin?.label,
        'JOSÉ',
      );
    });

    test('sin snapshot, el rotulo cae en el usuario', () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(company));
      final container = await makeContainer(withSession: true);

      final state = await container.read(authProvider.future);

      expect(
        (state as AuthAuthenticated).user.links.origin?.label,
        'Mi cuenta (pnatural)',
      );
    });

    test('un token sin origen borra un snapshot viejo', () async {
      when(() => repository.currentUser())
          .thenAnswer((_) async => Success(person));
      final container = await makeContainer(withSession: true);
      await container
          .read(sessionOriginStoreProvider)
          .save(const SessionOrigin(username: 'otro'));
      container.invalidate(authProvider);

      await container.read(authProvider.future);

      expect(await container.read(sessionOriginStoreProvider).read(), isNull);
    });
  });
```
Registrar `registerFallbackValue(const AuthTokens(accessToken: 'x'))` en el `setUpAll` del
archivo si mocktail lo pide. Agregar los imports de `auth_dtos.dart`, `taxpayer_fixtures.dart` y
`session_links.dart`.

En `auth_identity_provider_test.dart` agregar: con sesión `ready` y un usuario con links,
`authSessionLinksProvider` devuelve esos links. Con sesión `resolving` devuelve
`SessionLinks.none`. Mismo armado que los tests de `authTaxpayerIdentity` del archivo.

En `test/bootstrap_test.dart`, si arma el container de `bootstrap`, agregar que
`profileSwitcherProvider` no es un `UnwiredProfileSwitcher`. Si ese archivo no arma el
container, saltear este punto y anotarlo en el reporte.

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/features/auth/presentation`. Esperado: FAIL de compilación.

- [ ] **Step 3: Implementar**

En `AuthNotifier`:

```dart
  /// Pide `/me` y completa el origen con el snapshot guardado.
  ///
  /// Si el token no viene de un switch, borra un snapshot que haya quedado
  /// de antes: es residuo de otra sesion.
  Future<Result<User>> _loadUser() async {
    final result = await _repository.currentUser();
    if (result case Success(:final value)) {
      return Success(await _withOrigin(value));
    }
    return result;
  }

  Future<User> _withOrigin(User user) async {
    final store = ref.read(sessionOriginStoreProvider);
    final origin = user.links.origin;
    if (origin == null) {
      await store.clear();
      return user;
    }
    return user.withLinks(
      user.links.withOrigin(origin.mergedWith(await store.read())),
    );
  }
```
Reemplazar las tres llamadas a `_repository.currentUser()` (`build`, `_completeLogin` y
`loginWithBiometrics`) por `_loadUser()`.

```dart
  /// Cambia la sesion a la empresa [rif] con `signin-switch`.
  ///
  /// El orden es el que hace que un fallo no deje nada a medias:
  /// 1. `signin-switch` con el token actual.
  /// 2. `/me` con el token **nuevo, todavia sin guardar** (`userFor`).
  /// 3. Si se sale de la cuenta de origen, se guarda su snapshot.
  /// 4. `SessionController.switchIdentity` guarda el token y, antes de
  ///    notificar, se publica el usuario nuevo.
  ///
  /// Un `Error` en 1 o 2 no toca nada.
  Future<Result<void>> switchTo(String rif) async {
    final current = state.value;
    if (current is! AuthAuthenticated) return const Error(_noSession);

    final tokens = await _repository.switchTo(rif);
    if (tokens case Error(:final failure)) return Error(failure);
    final newTokens = (tokens as Success<AuthTokens>).value;

    final user = await _repository.userFor(newTokens);
    if (user case Error(:final failure)) return Error(failure);

    if (!current.user.links.isSwitched) {
      final me = current.user;
      await ref.read(sessionOriginStoreProvider).save(
        SessionOrigin(
          username: me.username,
          displayName: me.taxpayer?.displayName,
          rif: me.taxpayer?.rif,
          isLegalEntity: me.taxpayer?.isLegalEntity ?? false,
        ),
      );
    }
    final published = await _withOrigin((user as Success<User>).value);
    await _session.switchIdentity(
      newTokens,
      onPersisted: () =>
          state = AsyncValue.data(AuthState.authenticated(published)),
    );
    return const Success(null);
  }

  /// Vuelve al usuario de origen con `signin-back`. Mismo orden que
  /// [switchTo]; al final se borra el snapshot.
  ///
  /// Si el backend dice que la sesion no viene de un switch, el estado local
  /// estaba desfasado: se vuelve a pedir `/me` para alinearlo.
  Future<Result<void>> back() async {
    final tokens = await _repository.back();
    if (tokens case Error(:final failure)) {
      if (failure is ValidationFailure) ref.invalidateSelf();
      return Error(failure);
    }
    final newTokens = (tokens as Success<AuthTokens>).value;

    final user = await _repository.userFor(newTokens);
    if (user case Error(:final failure)) return Error(failure);

    await ref.read(sessionOriginStoreProvider).clear();
    final published = (user as Success<User>).value;
    await _session.switchIdentity(
      newTokens,
      onPersisted: () =>
          state = AsyncValue.data(AuthState.authenticated(published)),
    );
    return const Success(null);
  }

  static const _noSession = UnauthorizedFailure(
    message: 'No hay una sesión activa.',
  );
```
(Ajustar `UnauthorizedFailure` a su firma real.)

En `auth_identity_provider.dart`:

```dart
/// Empresas y origen de la sesion, o [SessionLinks.none] si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionLinksProvider` con este. Mismo criterio
/// que [authTaxpayerIdentity]: fuera de `ready`, el `.value` de auth puede ser
/// el de la cuenta anterior.
@Riverpod(keepAlive: true)
SessionLinks authSessionLinks(Ref ref) {
  if (ref.watch(authTaxpayerStatusProvider) != SessionTaxpayerStatus.ready) {
    return SessionLinks.none;
  }
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final user) => user.links,
    _ => SessionLinks.none,
  };
}
```

```dart
// lib/features/auth/presentation/auth_profile_switcher.dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';

part 'auth_profile_switcher.g.dart';

/// [ProfileSwitcher] sobre `AuthNotifier`.
///
/// Lee el notifier en cada llamada y no lo guarda: `authProvider` se puede
/// invalidar (reintento de `/me`), y una referencia guardada apuntaria a una
/// instancia descartada.
class AuthProfileSwitcher implements ProfileSwitcher {
  /// Crea el switcher sobre [_ref].
  const AuthProfileSwitcher(this._ref);

  final Ref _ref;

  @override
  Future<Result<void>> switchTo(String rif) =>
      _ref.read(authProvider.notifier).switchTo(rif);

  @override
  Future<Result<void>> back() => _ref.read(authProvider.notifier).back();
}

/// Implementacion que `bootstrap()` inyecta en `profileSwitcherProvider`.
@Riverpod(keepAlive: true)
ProfileSwitcher authProfileSwitcher(Ref ref) => AuthProfileSwitcher(ref);
```

En `bootstrap.dart`, sumar a los overrides:

```dart
      sessionLinksProvider.overrideWith(
        (ref) => ref.watch(authSessionLinksProvider),
      ),
      profileSwitcherProvider.overrideWith(
        (ref) => ref.watch(authProfileSwitcherProvider),
      ),
```
con sus imports (`core/profile/profile_switcher.dart` y
`features/auth/presentation/auth_profile_switcher.dart`).

- [ ] **Step 4: Codegen y tests**

Run: `make gen && fvm flutter test`. Esperado: PASS, salvo los `skip` de la Task 4.

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(auth): orchestrate company switch and wire it in bootstrap`.

---

### Task 6: Overlay global del cambio y navegación al Inicio

**Files:**
- Create: `lib/core/widgets/profile_switch_overlay.dart`
- Modify: `lib/bootstrap.dart` (`SeniatApp.builder`)
- Test: `test/core/widgets/profile_switch_overlay_test.dart`

**Interfaces:**
- Consumes: `profileSwitchProvider` y los estados (Task 4).
- Produces: `ProfileSwitchOverlay({required Widget child, required VoidCallback onSwitched})`.
  Keys: `profile_switch_progress`, `profile_switch_error`, `profile_switch_retry` y
  `profile_switch_dismiss`.

- [ ] **Step 1: Test que falla**

```dart
// test/core/widgets/profile_switch_overlay_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/widgets/profile_switch_overlay.dart';

/// Notifier con el estado que pide cada test.
class _Fixed extends ProfileSwitchNotifier {
  _Fixed(this.initial);
  final ProfileSwitchState initial;
  int retries = 0;

  @override
  ProfileSwitchState build() => initial;

  @override
  Future<bool> retry() async {
    retries++;
    return true;
  }
}

Future<(ProviderContainer, List<int>)> _pump(
  WidgetTester tester,
  ProfileSwitchState state,
) async {
  final switched = <int>[];
  final container = ProviderContainer(
    overrides: [profileSwitchProvider.overrideWith(() => _Fixed(state))],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        builder: (context, child) => ProfileSwitchOverlay(
          onSwitched: () => switched.add(1),
          child: child!,
        ),
        home: const Scaffold(body: Text('debajo')),
      ),
    ),
  );
  return (container, switched);
}

void main() {
  testWidgets('en vuelo bloquea y dice a donde va', (tester) async {
    await _pump(tester, const ProfileSwitchInProgress('Cambiando a EXICOL…'));

    expect(find.byKey(const Key('profile_switch_progress')), findsOneWidget);
    expect(find.text('Cambiando a EXICOL…'), findsOneWidget);
  });

  testWidgets('el fallo muestra el mensaje y se descarta', (tester) async {
    final (container, _) = await _pump(
      tester,
      const ProfileSwitchFailed(
        ValidationFailure(message: 'La empresa no tiene usuario.'),
        CompanyProfileSelection('J-1'),
      ),
    );

    expect(find.text('La empresa no tiene usuario.'), findsOneWidget);
    expect(find.byKey(const Key('profile_switch_retry')), findsNothing);
    await tester.tap(find.byKey(const Key('profile_switch_dismiss')));
    await tester.pump();
    expect(container.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  testWidgets('sin red ofrece reintentar', (tester) async {
    final (container, _) = await _pump(
      tester,
      const ProfileSwitchFailed(NetworkFailure(), CompanyProfileSelection('J-1')),
    );

    await tester.tap(find.byKey(const Key('profile_switch_retry')));
    await tester.pump();
    expect(
      (container.read(profileSwitchProvider.notifier) as _Fixed).retries,
      1,
    );
  });

  testWidgets('al terminar bien navega una vez y vuelve a reposo',
      (tester) async {
    final (container, switched) =
        await _pump(tester, const ProfileSwitchIdle());

    container
        .read(profileSwitchProvider.notifier)
        .state = const ProfileSwitchSucceeded();
    await tester.pump();

    expect(switched, [1]);
    expect(container.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  testWidgets('320px al 160 % no desborda', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      const ProfileSwitchFailed(NetworkFailure(), CompanyProfileSelection('J-1')),
    );

    expect(tester.takeException(), isNull);
  });
}
```
`state = ...` desde afuera no compila porque `state` es protegido. En ese test, agregarle a
`_Fixed` un setter `set forced(ProfileSwitchState s) => state = s;` y usarlo, como hace
`_IdentityHolder`. Si `NetworkFailure()` exige argumentos, ajustar a su firma real.

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/core/widgets/profile_switch_overlay_test.dart`. Esperado: FAIL de
compilación.

- [ ] **Step 3: Implementar**

```dart
// lib/core/widgets/profile_switch_overlay.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_radius.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// Bloquea la app mientras cambia la identidad y muestra por que fallo.
///
/// Va **una sola vez**, en el `builder` de `MaterialApp`, por encima del
/// `Navigator`: asi cubre tambien hojas y dialogos (el cambio se puede pedir
/// desde la hoja de perfiles o desde un dialogo del Centro de
/// notificaciones), y ninguna pantalla tiene que acordarse de pintarlo.
///
/// Mientras el cambio vuela, el token esta por reemplazarse: dejar tocar algo
/// dispararia requests con una identidad a medio cambiar.
class ProfileSwitchOverlay extends ConsumerWidget {
  /// Crea el overlay sobre [child].
  const ProfileSwitchOverlay({
    required this.child,
    required this.onSwitched,
    super.key,
  });

  /// La app.
  final Widget child;

  /// Se llama una vez por cada cambio exitoso. El router lo usa para ir al
  /// Inicio: quedarse en un detalle de la identidad anterior mostraria datos
  /// ajenos.
  final VoidCallback onSwitched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(profileSwitchProvider, (previous, next) {
      if (next is ProfileSwitchSucceeded) {
        onSwitched();
        ref.read(profileSwitchProvider.notifier).dismiss();
      }
    });

    final state = ref.watch(profileSwitchProvider);
    final notifier = ref.read(profileSwitchProvider.notifier);

    return Stack(
      children: [
        child,
        if (state case ProfileSwitchInProgress(:final label))
          _Blocker(
            child: Column(
              key: const Key('profile_switch_progress'),
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        if (state case ProfileSwitchFailed(:final failure))
          _Blocker(
            child: Column(
              key: const Key('profile_switch_error'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No pudimos cambiar de perfil',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  failure.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                if (failure is NetworkFailure || failure is ServerFailure) ...[
                  AppButton.primary(
                    key: const Key('profile_switch_retry'),
                    label: 'Reintentar',
                    icon: Icons.refresh_rounded,
                    onPressed: notifier.retry,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                AppButton.ghost(
                  key: const Key('profile_switch_dismiss'),
                  label: 'Entendido',
                  onPressed: notifier.dismiss,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Barrera modal con una tarjeta centrada que scrollea si no entra.
class _Blocker extends StatelessWidget {
  const _Blocker({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.scrim,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Material(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```
Antes de escribir, verificar los nombres reales en `lib/core/theme/` y `lib/core/widgets/`:
`AppColors.scrim` (si no existe, usar el color de barrera que ya use el proyecto o agregar
`scrim` a `AppColors`), `AppRadius.xl`, `AppSpacing.lg/xl` y la ruta de `AppButton`. Que
`onPressed: notifier.retry` compile depende de que `onPressed` acepte un `Future` como tipo de
retorno; si no, usar `() => notifier.retry()`.

En `bootstrap.dart`, en `SeniatApp.build`:

```dart
      builder: (context, child) => KeyboardDismissArea(
        child: ProfileSwitchOverlay(
          // Tras cambiar de identidad se vuelve al Inicio: las pestanas se
          // recargan solas, pero un detalle abierto seguiria siendo de la
          // identidad anterior.
          onSwitched: () => ref.read(goRouterProvider).go(Routes.home),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
```
(Imports: `core/widgets/profile_switch_overlay.dart` y `core/router/routes.dart`.)

- [ ] **Step 4: Tests**

Run: `fvm flutter test test/core/widgets test/bootstrap_test.dart`. Esperado: PASS.

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(profile): block the app while switching and go home after`.

---

### Task 7: Inicio — empresas reales, origen y selector

**Files:**
- Modify: `lib/features/home/domain/home_repository.dart`
- Modify: `lib/features/home/data/home_repository_impl.dart`
- Modify: `lib/features/home/presentation/home_providers.dart:27-33`
- Modify: `lib/features/home/presentation/home_notifier.dart`
- Modify: `lib/features/home/presentation/screens/home_screen.dart`
- Modify: `lib/features/home/presentation/widgets/profile_switcher_sheet.dart`
- Test: `test/features/home/data/home_repository_impl_test.dart`,
  `test/features/home/presentation/home_notifier_test.dart`,
  `test/features/home/presentation/home_screens_test.dart`

**Interfaces:**
- Consumes: `SessionLinks`, `SessionCompany` y `sessionLinksProvider` (Task 1);
  `profileSwitchProvider` (Task 4).
- Produces: `HomeRepository.linkedCompanies() -> List<LinkedCompany>`;
  `HomeRepositoryImpl({..., SessionLinks links = SessionLinks.none})` (se elimina
  `includeDemoCompanies`); `ProfileSwitcherSheet(personSubtitle: String = 'Perfil personal')`.

- [ ] **Step 1: Tests que fallan**

En `home_repository_impl_test.dart`, reemplazar los usos de `includeDemoCompanies` por `links` y
agregar:

```dart
  test('las empresas vinculadas salen de la sesion, sin la cuenta propia',
      () async {
    final repository = HomeRepositoryImpl(
      identity: _natural, // la identidad natural del archivo
      taxpayer: taxpayer,
      contributorTypes: contributorTypes,
      links: SessionLinks(
        companies: SessionCompany.fromRelations(const [
          (rif: 'J401084400', legalName: 'MEDICAL', relation: 'DIRECTIVO'),
          (rif: 'J401084400', legalName: 'MEDICAL', relation: 'SOCIO'),
          (rif: 'V000000019', legalName: 'YO', relation: 'SOCIO'),
        ]),
      ),
    );

    final dashboard =
        (await repository.personalDashboard()).valueOrNull!;

    expect(dashboard.companies.single.rif, 'J-40108440-0');
    expect(dashboard.companies.single.personRole, 'Directivo · Socio');
  });
```
(Usar los nombres reales de las variables `taxpayer`/`contributorTypes`/identidad natural del
archivo.)

En `home_notifier_test.dart`, reemplazar el test "selectCompany y selectPersonal alternan el
perfil" (ya no existe) y agregar:

```dart
  test('empresa tras un switch: selector con las empresas y nombre del origen',
      () async {
    // Container del archivo + overrides:
    //   sessionTaxpayerProvider -> identidad juridica J401084400
    //   sessionLinksProvider -> SessionLinks(
    //     companies: [MEDICAL J401084400],
    //     origin: SessionOrigin(username: 'pnatural',
    //       displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ'))
    // Repositorio mockeado: companyDashboard -> Success(dashboard),
    //   linkedCompanies -> [LinkedCompany(rif: 'J-40108440-0', ...)]
    final data = await container.read(homeProvider.future) as CompanyHomeData;

    expect(data.companies.single.rif, 'J-40108440-0');
    expect(data.personFullName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
    expect(data.personName, 'José Ángel');
    verifyNever(() => repository.personalDashboard());
  });
```
El valor exacto de `personName` lo da `TaxpayerFormat.givenName`. Mirar su test y copiar la forma
que produce para "JOSÉ ÁNGEL PÉREZ GÓMEZ".

En `home_screens_test.dart`, reescribir los tests de la hoja y del botón de volver (los que
quedaron con `skip` en la Task 4) con un `ProfileSwitchNotifier` falso que registra los
`select`:

```dart
class _SpySwitch extends ProfileSwitchNotifier {
  final selected = <ActiveProfile>[];
  @override
  ProfileSwitchState build() => const ProfileSwitchIdle();
  @override
  Future<bool> select(ActiveProfile target) async {
    selected.add(target);
    return true;
  }
}
```
Casos:
- (a) Inicio personal: tocar la empresa en la hoja → `selected == [CompanyProfileSelection(rif)]`.
- (b) Inicio de empresa con origen natural: la hoja muestra primero al origen con el subtítulo
  "Volver a tu perfil personal"; tocarlo → `[PersonalProfile()]`.
- (c) Cuenta jurídica propia sin origen: la hoja ofrece su empresa como "Cuenta principal" y no
  ofrece perfil personal.
- (d) Error del panel de empresa con origen: `home_back_to_personal_button` dice
  "Volver a JOSÉ ÁNGEL PÉREZ GÓMEZ" y al tocarlo → `[PersonalProfile()]`.
- (e) Error del panel sin origen: el botón no aparece.

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/features/home`. Esperado: FAIL.

- [ ] **Step 3: Implementar**

`HomeRepository`:

```dart
  /// Empresas a las que el perfil puede cambiarse, para el selector.
  ///
  /// Salen de la sesion (claim `empresas`), no de un endpoint: es sincrono.
  List<LinkedCompany> linkedCompanies();
```
`DemoHomeRepository.linkedCompanies()` devuelve `HomeDemoSource.personal.companies`.

`HomeRepositoryImpl`: borrar `_includeDemoCompanies`, agregar `this._links = SessionLinks.none` y:

```dart
  @override
  List<LinkedCompany> linkedCompanies() {
    final identity = _identity;
    if (identity == null) return _demo.linkedCompanies();
    final homeRif = _links.origin?.rif ?? identity.rif;
    return [
      for (final company in _links.selectable(homeRif: homeRif))
        LinkedCompany(
          rif: company.displayRif,
          legalName: company.legalName,
          status: 'Vinculada',
          personRole: company.relationsLabel,
        ),
    ];
  }
```
y en `personalDashboard` cambiar a `companies: linkedCompanies(),`. Actualizar el dartdoc de la
clase: las empresas ahora son reales y salen de `/me`.

`home_providers.dart`: `links: ref.watch(sessionLinksProvider),` en lugar de
`includeDemoCompanies`.

`HomeNotifier.build`:

```dart
  @override
  Future<HomeDashboard> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(homeRepositoryProvider);
    final origin = ref.watch(sessionLinksProvider).origin;

    return switch (profile) {
      PersonalProfile() => switch (await repository.personalDashboard()) {
        Success(:final value) => PersonalHomeData(value),
        Error(:final failure) => throw FailureException(failure),
      },
      CompanyProfileSelection(:final rif) =>
        switch (await repository.companyDashboard(rif)) {
          Success(:final value) => CompanyHomeData(
            data: value,
            companies: repository.linkedCompanies(),
            // Quien opera es el origen del switch. Sin origen es la propia
            // empresa, y la vista usa la razon social.
            personName: origin == null || origin.isLegalEntity
                ? null
                : TaxpayerFormat.givenName(origin.displayName) ?? origin.label,
            personFullName: origin?.label,
          ),
          Error(:final failure) => throw FailureException(failure),
        },
    };
  }
```
Borrar `_companyData` y su comentario de "dos consultas". Imports: `session_taxpayer.dart` (por
`sessionLinksProvider`) y `core/taxpayer/taxpayer_format.dart`.

`ProfileSwitcherSheet`: parámetro `personSubtitle` (default `'Perfil personal'`), pasado por
`show(...)` y usado en el `_ProfileOption` personal en lugar del literal.

`HomeScreen`:
- `_switchProfile(...)` recibe además `String personSubtitle = 'Perfil personal'` y, después de
  la hoja: `if (selected == null) return;` seguido de
  `await ref.read(profileSwitchProvider.notifier).select(selected);`.
- `_companyHome` reemplaza el cálculo de `isCompanyAccount`/`selectableCompanies` por:

```dart
    final origin = ref.watch(sessionLinksProvider).origin;
    // La "cuenta de casa" es a donde se vuelve: el origen del switch, o la
    // propia empresa si entro con su cuenta.
    final homeCompany = origin == null
        ? LinkedCompany(
            rif: dashboard.rif,
            legalName: dashboard.legalName,
            status: dashboard.status,
            personRole: 'Cuenta principal',
          )
        : origin.isLegalEntity && origin.rif != null
        ? LinkedCompany(
            rif: formatRif(origin.rif!),
            legalName: origin.label,
            status: 'Activa',
            personRole: 'Cuenta principal',
          )
        : null;
    final homeIsPerson = origin != null && !origin.isLegalEntity;

    return CompanyHomeView(
      data: dashboard,
      personName: personName ?? dashboard.legalName,
      onSwitchProfile: () => _switchProfile(
        context,
        ref,
        personName: personFullName ?? 'Perfil personal',
        personSubtitle: 'Volver a tu perfil personal',
        companies: [if (homeCompany != null) homeCompany, ...companies],
        showPersonalProfile: homeIsPerson,
      ),
      // ...el resto de callbacks queda igual
    );
```
- En el `_LoadError` del estado de error: sumar el parámetro `backLabel` (String?) y usarlo como
  `label` del botón `home_back_to_personal_button`. Pasar:

```dart
        backLabel: switch (ref.watch(sessionLinksProvider).origin) {
          final origin? => 'Volver a ${origin.label}',
          null => null,
        },
        onBackToPersonal: ref.watch(sessionLinksProvider).isSwitched
            ? () => ref
                  .read(profileSwitchProvider.notifier)
                  .select(const PersonalProfile())
            : null,
```
Borrar las referencias a `isLegalEntity` que quedan sin uso y los imports huérfanos.

- [ ] **Step 4: Tests**

Run: `make gen && fvm flutter test test/features/home test/core/router/app_router_test.dart`.
Esperado: PASS (sin los `skip` del Inicio).

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(home): real linked companies and switch through the profile notifier`.

---

### Task 8: Los otros puntos de entrada

**Files:**
- Modify: `lib/core/router/app_router.dart:145-148`
- Modify: `lib/features/notifications/presentation/screens/notification_center_screen.dart:102-120`
- Modify: `lib/core/router/onboarding_routes.dart:937-985`
- Test: `test/features/notifications/presentation/notification_center_test.dart`,
  `test/core/router/company_routes_test.dart`, `test/core/router/app_router_test.dart`

**Interfaces:**
- Consumes: `profileSwitchProvider.select` (Task 4).

- [ ] **Step 1: Tests que fallan**

- `notification_center_test.dart`: con `_SpySwitch` (copiar la clase de la Task 7), abrir un
  aviso de otra empresa y confirmar el diálogo → `selected == [CompanyProfileSelection(rif)]`.
  Si `select` devuelve `false`, el aviso no se abre (no se marca leído).
- `company_routes_test.dart` línea ~345 ("Entro por la credencial de la empresa…"): en vez de
  esperar `CompanyProfileSelection(...)` en `activeProfileProvider`, esperar que el
  `_SpySwitch.selected` contenga `CompanyProfileSelection(CompanyDemoSource.existingCompany.rif)`.
- `app_router_test.dart`: si hay un test de Perfil → "Empresas vinculadas" → cambiar, que espere
  el `select`. Si no lo hay, agregar uno.

- [ ] **Step 2: Correr y ver que falla**

Run: `fvm flutter test test/features/notifications test/core/router`. Esperado: FAIL.

- [ ] **Step 3: Implementar**

`app_router.dart`:

```dart
      ...ProfileRoutes.build(
        onSwitchProfile: (rif) => unawaited(
          ref
              .read(profileSwitchProvider.notifier)
              .select(CompanyProfileSelection(rif)),
        ),
      ),
```

`notification_center_screen.dart`, en `_open`:

```dart
    if (!notification.owner.matches(active)) {
      final confirmed = await _confirmProfileSwitch(notification.owner);
      if (!confirmed || !mounted) return;

      final switched = await ref
          .read(profileSwitchProvider.notifier)
          .select(notification.owner.profile);
      // Si el cambio fallo, el overlay ya lo explico; abrir el aviso desde el
      // perfil equivocado seria peor.
      if (!switched || !mounted) return;
    }
```

`onboarding_routes.dart`, en `_successScreen.onGoHome`: reemplazar el bloque `final profile = ...`
por

```dart
          ref.read(onboardingProvider.notifier).reset();
          ref.read(companyOnboardingProvider.notifier).reset();
          context.go(Routes.home);

          // Quien entro por la credencial de una empresa vino a operar en su
          // nombre: se pide el cambio real de identidad. Si la empresa todavia
          // no tiene usuario habilitado, el overlay lo explica y el usuario
          // queda en su Inicio.
          if (companyRif != null) {
            unawaited(
              ref
                  .read(profileSwitchProvider.notifier)
                  .select(CompanyProfileSelection(companyRif)),
            );
          }
```
(y actualizar el comentario de arriba, que hablaba de "termina en el Inicio empresarial").

- [ ] **Step 4: Toda la suite**

Run: `make gen && make test`. Esperado: PASS y **ningún `skip`** de los que agregó la Task 4
(`grep -rn "se reescribe en Task" test` sin resultados).

- [ ] **Step 5: Analyze, pegar la salida y detenerse.** Commit:
`feat(profile): switch identity from profile, notifications and onboarding`.

---

### Task 9: Documentación y verificación final

**Files:**
- Modify: `docs/features/auth.md`, `docs/features/home.md`, `docs/backend-api.md`, `CLAUDE.md`
  (§7) y `docs/superpowers/specs/2026-10-05-signin-switch-design.md`
- Modify: `README.md` solo si el índice de features necesita una línea nueva (no hay feature
  nueva, así que en principio no hace falta)

- [ ] **Step 1: `docs/features/auth.md`**

En "Endpoints que consume", agregar `POST /api/auth/signin/switch`, `POST /api/auth/signin/back`
y `GET /api/auth/me` con token explícito (`meWith`), con request/response y la tabla de errores
del spec §4. En "Estados", agregar `switchTo`/`back` de `AuthNotifier` y el orden switch →
`userFor` → snapshot → `switchIdentity`. En "Decisiones", explicar por qué `/me` va antes de
guardar el token y por qué el snapshot del origen existe.

- [ ] **Step 2: `docs/features/home.md`**

- "Endpoints": `/api/auth/me` ahora también da `empresas` y `origen`.
- Reescribir el párrafo de "El tipo de cuenta decide el Inicio": el perfil se **deriva** de la
  identidad; un switch cambia la identidad. El selector lista empresas J/G sin la cuenta de
  origen; el origen aparece primero ("Volver a…").
- En "Fuera de alcance", **quitar** "Empresas vinculadas reales" y "Persistencia del perfil
  activo" (ahora la sesión reabre dentro de la empresa).
- Tabla de tests: sumar `session_links_test`, `profile_switch_notifier_test` y
  `profile_switch_overlay_test`, y actualizar lo que cubre `active_profile_notifier_test`.

- [ ] **Step 3: `docs/backend-api.md`** — completar con lo verificado en la Task 0 si no se hizo
  ahí.

- [ ] **Step 4: `CLAUDE.md` §7, nueva trampa**

```markdown
- **Un cambio de identidad (`signin-switch`/`signin-back`) no pasa por `unauthenticated`.**
  `SessionController.switchIdentity` guarda el token nuevo y notifica con la sesion todavia
  `authenticated`, asi que el router no redirige. Lo que se recarga lo hace porque observa la
  identidad (`sessionTaxpayerProvider`): todo repositorio que dependa de quien es el
  contribuyente tiene que observarla. Una cache que viva fuera de Riverpod (como
  `ApiTaxpayerProfileSource`) tiene que mirar `SessionController.identityEpoch`, no solo
  `status`. Y el perfil activo **no se elige**: se cambia con `profileSwitchProvider.select`.
```

- [ ] **Step 5: Actualizar el spec**

En `docs/superpowers/specs/2026-10-05-signin-switch-design.md`, cambiar el estado a "aprobado,
implementado". Reflejar los cinco ajustes de la cabecera de este plan en §3.3 (sin provider de
época), §3.4 (`ProfileSwitchNotifier` aparte), §4 (fila de "/me falla": ahora no cambia nada) y
§4 (navegación con `go(Routes.home)`).

- [ ] **Step 6: Verificación completa**

Run: `make ci`
Esperado: formato, `No issues found!`, tests en verde, codegen al día y build de APK dev OK. Pegar
la salida real.

- [ ] **Step 7: Prueba manual en dev (fake)**

Run: `make run-dev` con `USE_FAKE_AUTH: true`. Recorrido: entrar con `vgonzalez12345678`,
abrir el selector, elegir "Inversiones Orinoco Digital", ver el overlay y caer en el Inicio de
empresa, cerrar y reabrir la app (sigue en la empresa), volver al perfil personal. Informar lo
observado. Si no hay simulador disponible, decirlo explícitamente en vez de darlo por probado.

- [ ] **Step 8: Detenerse.** Commit: `docs: document company switching`.
