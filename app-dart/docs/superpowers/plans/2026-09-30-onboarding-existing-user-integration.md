# Onboarding "Ya tengo usuario SENIAT" — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Conectar el camino "Ya tengo usuario SENIAT" a tax-payer: búsqueda en el padrón por RIF,
formulario de domicilio con catálogos reales en cascada, envío del domicilio detrás de un
repositorio (demo hasta que backend indique el endpoint), reingreso con huella desde el paso 9, y la
pantalla final sin "Ver mi perfil".

**Architecture:** Todo vive en `features/onboarding`. Una API retrofit (`InscriptionApi`) cubre
`/api/v1/catalogos/{tipo}` y `/api/v1/inscripciones/busqueda`. Dos repositorios de dominio la
envuelven (`AddressCatalogRepository`, `RegistryRepository`) y un tercero
(`FiscalAddressRepository`) abstrae el envío, con implementación demo. El formulario recibe el
repositorio de catálogos por constructor y maneja la cascada en su propio estado. El router sigue
siendo el único que navega y el que cablea la biometría.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, freezed 3.2.5, json_serializable,
retrofit, dio, mocktail.

**Spec:** `docs/superpowers/specs/2026-09-30-onboarding-existing-user-integration-design.md`

## Global Constraints

- Comandos siempre con `fvm` o por `make` (`make gen`, `make analyze`, `make test`, `make ci`).
- No agregar paquetes. No correr `pub upgrade`.
- `domain/` es Dart puro: nada de `package:flutter`, `dio` ni Riverpod.
- Los DTO reflejan el JSON tal cual (`codigo`, `descripcion`, `puedeInscribir`…). El mapeo a entity
  vive en `data/`.
- `DioException` no sale de `data/`; se traduce con `failureFrom(e)` de
  `core/network/error_interceptor.dart`.
- Clases freezed **sin** campos `List`/`Set` (freezed 3.2.5 genera código que no compila).
- Todo miembro público lleva `///`. Líneas ≤ 80 caracteres, también en dartdoc.
- Comentarios en español ASCII; el texto que ve el usuario lleva acentos.
- Ninguna línea de comentario empieza con la palabra "Todo".
- `Result` tiene `Error<T>`: importar `package:seniat/core/error/result.dart` explícitamente.
- `retrofit` + dio: importar `package:dio/dio.dart' hide Headers`.
- Las pantallas no navegan: reciben callbacks.
- Pantallas con spinner: en tests avanzar el reloj con `pump(Duration)`, nunca `pumpAndSettle`
  mientras haya un `CircularProgressIndicator`.
- **Commits:** sólo cuando Ezequiel lo pida. El árbol de `dev` tiene cambios suyos sin commitear;
  nunca `git add -A`. Cada fase termina con `make gen`, `make analyze` y `make test` corridos y su
  salida real, y se para para revisión.

## Review Focus

1. **Respuesta tardía de un catálogo:** cambiar el estado mientras los municipios del anterior
   siguen cargando no debe poblar el selector con municipios del estado viejo → test en Task 5.
2. **Volver a editar desde el resumen:** "Editar domicilio" abre el formulario con los valores
   elegidos y sus listas cargadas, no vacío → test en Task 5.
3. **Un catálogo caído:** el selector muestra el error y "Reintentar"; los demás siguen usables →
   test en Task 5.
4. **Doble toque en "Confirmar actualización":** un solo envío → test en Task 6.
5. **Biometría sin sesión real** (camino "soy nuevo") o sin token guardado: no se guarda nada →
   test en Task 7.

## Fases y tareas

| Fase | Tareas |
|---|---|
| 1. Datos | 1, 2 |
| 2. Búsqueda en el login del flujo | 3 |
| 3. Formulario de domicilio | 4, 5 |
| 4. Envío y comprobante | 6 |
| 5. Biometría y pantalla final | 7 |
| 6. Documentación y CI | 8 |

---

### Task 1: Entities, DTO y mapeo de catálogos y búsqueda

**Files:**
- Create: `lib/features/onboarding/domain/entities/catalog_option.dart`
- Create: `lib/features/onboarding/domain/entities/registry_status.dart`
- Create: `lib/features/onboarding/data/dtos/inscription_dtos.dart`
- Create: `lib/features/onboarding/data/inscription_mapper.dart`
- Test: `test/features/onboarding/data/inscription_mapper_test.dart`

**Interfaces:**
- Produces: `CatalogOption({required String code, required String label})`,
  `CatalogOption.premisesNotApplicable`; `RegistryStatus.registered({required int taxpayerId})`
  (`RegisteredTaxpayer`), `RegistryStatus.preregistered({required int fileId, String? situation})`
  (`PreregisteredTaxpayer`), `RegistryStatus.notFound()` (`UnregisteredTaxpayer`);
  `CatalogEntryDto`, `PreregistrationSearchDto`; extensiones `CatalogEntryDto.toEntity() →
  CatalogOption?` y `PreregistrationSearchDto.toEntity() → RegistryStatus`.

- [ ] **Step 1: Escribir las entities**

`lib/features/onboarding/domain/entities/catalog_option.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog_option.freezed.dart';

/// Una opcion de un catalogo del padron: el codigo que viaja al backend y el
/// texto que lee la persona.
///
/// Guarda los dos y no solo el codigo porque la revision y el resumen muestran
/// el texto, y volver a pedir el catalogo para traducir un codigo seria una
/// request por pantalla.
@freezed
abstract class CatalogOption with _$CatalogOption {
  /// Crea la opcion.
  const factory CatalogOption({
    required String code,
    required String label,
  }) = _CatalogOption;

  /// "No aplica" del tipo de local.
  ///
  /// El padron lo usa —es el `00` que el legado escribe para un inmueble sin
  /// local— pero `tipos-local` no lo publica, asi que lo agrega el
  /// repositorio.
  static const premisesNotApplicable = CatalogOption(
    code: '00',
    label: 'NO APLICA',
  );
}
```

`lib/features/onboarding/domain/entities/registry_status.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'registry_status.freezed.dart';

/// Donde esta el contribuyente de la sesion segun el padron.
///
/// Es una union y no tres booleanos como el JSON: el backend puede contestar
/// "inscrito" y "preinscrito" a la vez, y quien consume esto necesita una sola
/// respuesta sobre donde se escribe.
@freezed
sealed class RegistryStatus with _$RegistryStatus {
  /// Inscrito en el padron definitivo, sin expediente a medias.
  const factory RegistryStatus.registered({required int taxpayerId}) =
      RegisteredTaxpayer;

  /// Con un expediente temporal abierto.
  const factory RegistryStatus.preregistered({
    required int fileId,
    String? situation,
  }) = PreregisteredTaxpayer;

  /// Ni inscrito ni preinscrito.
  const factory RegistryStatus.notFound() = UnregisteredTaxpayer;
}
```

- [ ] **Step 2: Escribir los DTO**

`lib/features/onboarding/data/dtos/inscription_dtos.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'inscription_dtos.freezed.dart';
part 'inscription_dtos.g.dart';

/// Una entrada de `GET /api/v1/catalogos/{tipo}`, tal como la manda tax-payer.
@freezed
abstract class CatalogEntryDto with _$CatalogEntryDto {
  /// Crea la entrada.
  const factory CatalogEntryDto({
    /// Codigo que se envia al padron. Relativo al padre en los geograficos.
    String? codigo,

    /// Texto para mostrar.
    String? descripcion,

    /// Si el codigo ya sirve para el expediente. Siempre `true` en los planos.
    bool? terminal,
  }) = _CatalogEntryDto;

  /// Lee la entrada del JSON.
  factory CatalogEntryDto.fromJson(Map<String, dynamic> json) =>
      _$CatalogEntryDtoFromJson(json);
}

/// Respuesta de `GET /api/v1/inscripciones/busqueda`.
@freezed
abstract class PreregistrationSearchDto with _$PreregistrationSearchDto {
  /// Crea la respuesta.
  const factory PreregistrationSearchDto({
    /// Ni inscrito ni preinscrito.
    @Default(false) bool puedeInscribir,

    /// Existe en el padron definitivo.
    @Default(false) bool yaInscrito,

    /// Id del contribuyente definitivo, si [yaInscrito].
    int? contribuyenteId,

    /// Tiene un expediente temporal.
    @Default(false) bool yaPreinscrito,

    /// Id del expediente temporal, si [yaPreinscrito].
    int? expedienteId,

    /// Ruta del expediente temporal.
    String? expedienteUrl,

    /// Situacion del expediente temporal, por ejemplo `91`.
    String? situacionExpediente,
  }) = _PreregistrationSearchDto;

  /// Lee la respuesta del JSON.
  factory PreregistrationSearchDto.fromJson(Map<String, dynamic> json) =>
      _$PreregistrationSearchDtoFromJson(json);
}
```

- [ ] **Step 3: Escribir el test de mapeo (falla: no existe el mapper)**

`test/features/onboarding/data/inscription_mapper_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

void main() {
  group('CatalogEntryDto.toEntity', () {
    test('lee codigo y descripcion del JSON real de dev', () {
      final dto = CatalogEntryDto.fromJson(const {
        'codigo': '01',
        'descripcion': 'LIBERTADOR',
        'terminal': true,
      });

      expect(
        dto.toEntity(),
        const CatalogOption(code: '01', label: 'LIBERTADOR'),
      );
    });

    test('recorta espacios del CHAR del padron', () {
      const dto = CatalogEntryDto(codigo: ' 001 ', descripcion: ' CARACAS ');

      expect(
        dto.toEntity(),
        const CatalogOption(code: '001', label: 'CARACAS'),
      );
    });

    test('sin codigo no hay opcion', () {
      expect(const CatalogEntryDto(descripcion: 'X').toEntity(), isNull);
      expect(const CatalogEntryDto(codigo: '  ').toEntity(), isNull);
    });

    test('sin descripcion muestra el codigo', () {
      // Las zonas postales vienen asi: el codigo es lo que se lee.
      expect(
        const CatalogEntryDto(codigo: '1010').toEntity(),
        const CatalogOption(code: '1010', label: '1010'),
      );
    });
  });

  group('PreregistrationSearchDto.toEntity', () {
    test('inscrito: la respuesta real de vriverov en dev', () {
      final dto = PreregistrationSearchDto.fromJson(const {
        'puedeInscribir': false,
        'yaInscrito': true,
        'contribuyenteId': 32436195,
        'yaPreinscrito': false,
      });

      expect(
        dto.toEntity(),
        const RegistryStatus.registered(taxpayerId: 32436195),
      );
    });

    test('preinscrito trae expediente y situacion', () {
      const dto = PreregistrationSearchDto(
        yaPreinscrito: true,
        expedienteId: 77,
        situacionExpediente: '91',
      );

      expect(
        dto.toEntity(),
        const RegistryStatus.preregistered(fileId: 77, situation: '91'),
      );
    });

    test('inscrito y preinscrito a la vez gana el expediente', () {
      // Es el unico que trae donde escribir.
      const dto = PreregistrationSearchDto(
        yaInscrito: true,
        contribuyenteId: 1,
        yaPreinscrito: true,
        expedienteId: 2,
      );

      expect(dto.toEntity(), isA<PreregisteredTaxpayer>());
    });

    test('un flag sin su id no se toma por bueno', () {
      expect(
        const PreregistrationSearchDto(yaInscrito: true).toEntity(),
        const RegistryStatus.notFound(),
      );
    });

    test('puedeInscribir es notFound', () {
      expect(
        const PreregistrationSearchDto(puedeInscribir: true).toEntity(),
        const RegistryStatus.notFound(),
      );
    });
  });
}
```

- [ ] **Step 4: Escribir el mapper**

`lib/features/onboarding/data/inscription_mapper.dart`:

```dart
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

/// Traduce una entrada de catalogo a la opcion que muestra un selector.
extension CatalogEntryDtoMapper on CatalogEntryDto {
  /// La opcion, o `null` si la entrada no trae codigo.
  ///
  /// Sin codigo no hay nada que enviar, y ofrecerla seria dejar elegir algo
  /// que el padron no puede guardar. Sin descripcion se muestra el codigo:
  /// las zonas postales llegan asi.
  CatalogOption? toEntity() {
    final code = codigo?.trim() ?? '';
    if (code.isEmpty) return null;
    final label = descripcion?.trim() ?? '';
    return CatalogOption(code: code, label: label.isEmpty ? code : label);
  }
}

/// Traduce la busqueda del padron a una sola respuesta.
extension PreregistrationSearchDtoMapper on PreregistrationSearchDto {
  /// Donde esta el contribuyente.
  ///
  /// El expediente gana sobre el padron definitivo porque es el unico que
  /// trae donde escribir. Un flag sin su id no se cree: seria un "inscrito"
  /// sin a quien apuntar.
  RegistryStatus toEntity() {
    final fileId = expedienteId;
    if (yaPreinscrito && fileId != null) {
      return RegistryStatus.preregistered(
        fileId: fileId,
        situation: situacionExpediente,
      );
    }
    final taxpayerId = contribuyenteId;
    if (yaInscrito && taxpayerId != null) {
      return RegistryStatus.registered(taxpayerId: taxpayerId);
    }
    return const RegistryStatus.notFound();
  }
}
```

- [ ] **Step 5: Generar y correr el test**

Run: `make gen && fvm flutter test test/features/onboarding/data/inscription_mapper_test.dart`
Expected: 10 tests PASS.

---

### Task 2: `InscriptionApi`, repositorios de catálogos y padrón, providers

**Files:**
- Create: `lib/features/onboarding/data/inscription_api.dart`
- Create: `lib/features/onboarding/domain/address_catalog_repository.dart`
- Create: `lib/features/onboarding/domain/registry_repository.dart`
- Create: `lib/features/onboarding/data/address_catalog_repository_impl.dart`
- Create: `lib/features/onboarding/data/registry_repository_impl.dart`
- Create: `lib/features/onboarding/presentation/inscription_providers.dart`
- Test: `test/features/onboarding/data/address_catalog_repository_impl_test.dart`
- Test: `test/features/onboarding/data/registry_repository_impl_test.dart`

**Interfaces:**
- Consumes: Task 1 (DTO, mapper, entities).
- Produces:
  - `InscriptionApi.catalog(String type, Map<String, dynamic> parents) → Future<List<CatalogEntryDto>>`
  - `InscriptionApi.searchByPreviousRif(String rif) → Future<PreregistrationSearchDto>`
  - `AddressCatalogRepository`: `states()`, `municipalities({required String state})`,
    `parishes({required String state, required String municipality})`,
    `cities({required String state, required String municipality, required String parish})`,
    `postalZones({required String state})`, `roadTypes()`, `buildingTypes()`,
    `premisesTypes()`, `sectorTypes()`; todos `Future<Result<List<CatalogOption>>>`.
  - `RegistryRepository.searchByRif(String rif) → Future<Result<RegistryStatus>>`
  - Providers: `inscriptionApiProvider`, `addressCatalogRepositoryProvider`,
    `registryRepositoryProvider`. Impl: `ApiAddressCatalogRepository`, `ApiRegistryRepository`,
    `FakeRegistryRepository`.

- [ ] **Step 1: API retrofit**

`lib/features/onboarding/data/inscription_api.dart`:

```dart
import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';

part 'inscription_api.g.dart';

/// Rutas de tax-payer que usa el onboarding: catalogos y busqueda en el
/// padron. Las dos son anonimas en el borde.
@RestApi()
abstract class InscriptionApi {
  /// Crea el cliente sobre [dio].
  factory InscriptionApi(Dio dio, {String? baseUrl}) = _InscriptionApi;

  /// `GET /api/v1/catalogos/{tipo}`. [parents] lleva los codigos padre que
  /// exigen los catalogos geograficos; faltar uno es 400.
  @GET('/api/v1/catalogos/{tipo}')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<List<CatalogEntryDto>> catalog(
    @Path('tipo') String type,
    @Queries() Map<String, dynamic> parents,
  );

  /// `GET /api/v1/inscripciones/busqueda?rifPrevio=`.
  @GET('/api/v1/inscripciones/busqueda')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  Future<PreregistrationSearchDto> searchByPreviousRif(
    @Query('rifPrevio') String rif,
  );
}
```

- [ ] **Step 2: Contratos de dominio**

`lib/features/onboarding/domain/address_catalog_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';

/// Catalogos del formulario de domicilio fiscal.
///
/// Los geograficos reciben los codigos de sus padres porque el padron los
/// numera relativos a ellos: la parroquia `01` existe en cada municipio.
abstract interface class AddressCatalogRepository {
  /// Estados.
  Future<Result<List<CatalogOption>>> states();

  /// Municipios de [state].
  Future<Result<List<CatalogOption>>> municipalities({required String state});

  /// Parroquias de [municipality] en [state].
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  });

  /// Ciudades de [parish].
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  });

  /// Zonas postales de [state]. El padron no las filtra por mas niveles.
  Future<Result<List<CatalogOption>>> postalZones({required String state});

  /// Tipos de vialidad: calle, avenida...
  Future<Result<List<CatalogOption>>> roadTypes();

  /// Tipos de edificacion: edificio, casa...
  Future<Result<List<CatalogOption>>> buildingTypes();

  /// Tipos de local, con "No aplica" primero.
  Future<Result<List<CatalogOption>>> premisesTypes();

  /// Tipos de sector: urbanizacion, barrio...
  Future<Result<List<CatalogOption>>> sectorTypes();
}
```

`lib/features/onboarding/domain/registry_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

// Un solo metodo a proposito: la interfaz existe para cambiar la fuente real
// por la de `USE_FAKE_AUTH` y por mocks en los tests.
// ignore: one_member_abstracts
abstract interface class RegistryRepository {
  /// Busca en el padron al contribuyente de [rif].
  Future<Result<RegistryStatus>> searchByRif(String rif);
}
```

- [ ] **Step 3: Tests de los repositorios (fallan: no hay impl)**

`test/features/onboarding/data/address_catalog_repository_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/address_catalog_repository_impl.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';

class _MockApi extends Mock implements InscriptionApi {}

void main() {
  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  late _MockApi api;
  late ApiAddressCatalogRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiAddressCatalogRepository(api);
  });

  test('pide parroquias con estado y municipio', () async {
    when(() => api.catalog('parroquias', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '10', descripcion: 'EL VALLE'),
      ],
    );

    final result = await repository.parishes(state: '01', municipality: '01');

    expect(result.valueOrNull, const [
      CatalogOption(code: '10', label: 'EL VALLE'),
    ]);
    final parents =
        verify(() => api.catalog('parroquias', captureAny())).captured.single;
    expect(parents, {'estado': '01', 'municipio': '01'});
  });

  test('ciudades llevan los tres padres', () async {
    when(() => api.catalog('ciudades', any())).thenAnswer((_) async => []);

    await repository.cities(state: '01', municipality: '01', parish: '10');

    final parents =
        verify(() => api.catalog('ciudades', captureAny())).captured.single;
    expect(parents, {'estado': '01', 'municipio': '01', 'parroquia': '10'});
  });

  test('zonas postales solo con estado', () async {
    when(
      () => api.catalog('zonas-postales', any()),
    ).thenAnswer((_) async => []);

    await repository.postalZones(state: '01');

    final parents = verify(
      () => api.catalog('zonas-postales', captureAny()),
    ).captured.single;
    expect(parents, {'estado': '01'});
  });

  test('tipos de local agrega "No aplica" primero', () async {
    when(() => api.catalog('tipos-local', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '01', descripcion: 'APARTAMENTO'),
      ],
    );

    final result = await repository.premisesTypes();

    expect(result.valueOrNull, const [
      CatalogOption.premisesNotApplicable,
      CatalogOption(code: '01', label: 'APARTAMENTO'),
    ]);
  });

  test('no duplica "No aplica" si el backend empieza a mandarlo', () async {
    when(() => api.catalog('tipos-local', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(codigo: '00', descripcion: 'NO APLICA'),
      ],
    );

    final result = await repository.premisesTypes();

    expect(result.valueOrNull, const [CatalogOption.premisesNotApplicable]);
  });

  test('cachea una consulta exitosa', () async {
    when(() => api.catalog('estados', any())).thenAnswer((_) async => []);

    await repository.states();
    await repository.states();

    verify(() => api.catalog('estados', any())).called(1);
  });

  test('no cachea una consulta fallida', () async {
    when(() => api.catalog('estados', any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/catalogos/estados'),
        type: DioExceptionType.connectionError,
      ),
    );

    final first = await repository.states();
    await repository.states();

    expect(first.failureOrNull, isA<NetworkFailure>());
    verify(() => api.catalog('estados', any())).called(2);
  });

  test('un JSON con otra forma es UnknownFailure, no un crash', () async {
    when(
      () => api.catalog('estados', any()),
    ).thenThrow(TypeError());

    final result = await repository.states();

    expect(result, isA<Error<List<CatalogOption>>>());
    expect(result.failureOrNull, isA<UnknownFailure>());
  });
}
```

`test/features/onboarding/data/registry_repository_impl_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

class _MockApi extends Mock implements InscriptionApi {}

void main() {
  late _MockApi api;

  setUp(() => api = _MockApi());

  test('busca por el RIF en mayusculas y sin espacios', () async {
    when(() => api.searchByPreviousRif('V178555509')).thenAnswer(
      (_) async => const PreregistrationSearchDto(
        yaInscrito: true,
        contribuyenteId: 32436195,
      ),
    );

    final result = await ApiRegistryRepository(
      api,
    ).searchByRif(' v178555509 ');

    expect(
      result.valueOrNull,
      const RegistryStatus.registered(taxpayerId: 32436195),
    );
  });

  test('un 400 del backend sale como Failure', () async {
    when(() => api.searchByPreviousRif(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/inscripciones/busqueda'),
        response: Response(
          requestOptions: RequestOptions(
            path: '/api/v1/inscripciones/busqueda',
          ),
          statusCode: 400,
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await ApiRegistryRepository(api).searchByRif('V1');

    expect(result.failureOrNull, isA<Failure>());
  });

  test('la fuente de demo responde inscrito', () async {
    final result = await const FakeRegistryRepository(
      latency: Duration.zero,
    ).searchByRif('V000000010');

    expect(result.valueOrNull, isA<RegisteredTaxpayer>());
  });
}
```

Run: `make gen` y luego
`fvm flutter test test/features/onboarding/data/address_catalog_repository_impl_test.dart test/features/onboarding/data/registry_repository_impl_test.dart`
Expected: FAIL de compilación (`ApiAddressCatalogRepository` no definido).

- [ ] **Step 4: Implementaciones**

`lib/features/onboarding/data/address_catalog_repository_impl.dart`:

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/inscription_mapper.dart';
import 'package:seniat/features/onboarding/domain/address_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';

/// Catalogos de domicilio contra tax-payer, con cache en memoria.
///
/// Los catalogos no cambian durante un tramite, y volver al formulario desde
/// el resumen pediria otra vez la lista de estados. Se cachea la request y no
/// el resultado, asi dos selectores que piden lo mismo a la vez comparten una
/// sola llamada. Una request fallida se descarta para que "Reintentar" pegue
/// de nuevo a la red.
class ApiAddressCatalogRepository implements AddressCatalogRepository {
  /// Crea el repositorio sobre [_api].
  ApiAddressCatalogRepository(this._api);

  final InscriptionApi _api;
  final _cache = <String, Future<Result<List<CatalogOption>>>>{};

  @override
  Future<Result<List<CatalogOption>>> states() => _load('estados');

  @override
  Future<Result<List<CatalogOption>>> municipalities({
    required String state,
  }) => _load('municipios', {'estado': state});

  @override
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  }) => _load('parroquias', {'estado': state, 'municipio': municipality});

  @override
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  }) => _load('ciudades', {
    'estado': state,
    'municipio': municipality,
    'parroquia': parish,
  });

  @override
  Future<Result<List<CatalogOption>>> postalZones({required String state}) =>
      _load('zonas-postales', {'estado': state});

  @override
  Future<Result<List<CatalogOption>>> roadTypes() => _load('tipos-vialidad');

  @override
  Future<Result<List<CatalogOption>>> buildingTypes() =>
      _load('tipos-edificacion');

  @override
  Future<Result<List<CatalogOption>>> sectorTypes() => _load('tipos-sector');

  @override
  Future<Result<List<CatalogOption>>> premisesTypes() async {
    final result = await _load('tipos-local');
    return switch (result) {
      Success(:final value) => Success([
        CatalogOption.premisesNotApplicable,
        ...value.where(
          (option) => option.code != CatalogOption.premisesNotApplicable.code,
        ),
      ]),
      Error() => result,
    };
  }

  Future<Result<List<CatalogOption>>> _load(
    String type, [
    Map<String, String> parents = const {},
  ]) {
    final key = Uri(
      path: type,
      queryParameters: parents.isEmpty ? null : parents,
    ).toString();
    final cached = _cache[key];
    if (cached != null) return cached;

    final request = _fetch(type, parents);
    _cache[key] = request;
    unawaited(
      request.then((result) {
        if (result is Error && identical(_cache[key], request)) {
          _cache.remove(key);
        }
      }),
    );
    return request;
  }

  Future<Result<List<CatalogOption>>> _fetch(
    String type,
    Map<String, String> parents,
  ) async {
    try {
      final entries = await _api.catalog(type, parents);
      return Success(
        entries
            .map((entry) => entry.toEntity())
            .whereType<CatalogOption>()
            .toList(growable: false),
      );
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      // Un cambio de contrato revienta en el `fromJson` generado con un
      // `TypeError`, no con un `DioException`.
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

`lib/features/onboarding/data/registry_repository_impl.dart`:

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/inscription_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';

/// Busqueda en el padron por `rifPrevio`.
///
/// Se busca por RIF y no por los datos de la persona: el RIF viene en la
/// sesion, y la otra busqueda pide la fecha de nacimiento, que ni el token ni
/// `/api/auth/me` traen.
class ApiRegistryRepository implements RegistryRepository {
  /// Crea el repositorio sobre [_api].
  const ApiRegistryRepository(this._api);

  final InscriptionApi _api;

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    try {
      final dto = await _api.searchByPreviousRif(rif.trim().toUpperCase());
      return Success(dto.toEntity());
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

/// Padron de demo para `USE_FAKE_AUTH`: el perfil falso no existe en dev.
class FakeRegistryRepository implements RegistryRepository {
  /// Crea la fuente con [latency] simulada.
  const FakeRegistryRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada de la red.
  final Duration latency;

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    await Future<void>.delayed(latency);
    return const Success(RegistryStatus.registered(taxpayerId: 1));
  }
}
```

- [ ] **Step 5: Providers**

`lib/features/onboarding/presentation/inscription_providers.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/onboarding/data/address_catalog_repository_impl.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/address_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';

part 'inscription_providers.g.dart';

/// Cliente de las rutas de tax-payer del onboarding.
@Riverpod(keepAlive: true)
InscriptionApi inscriptionApi(Ref ref) => InscriptionApi(ref.watch(dioProvider));

/// Catalogos del domicilio.
///
/// Siempre los reales, tambien con `USE_FAKE_AUTH`: son anonimos y existen en
/// dev, y un catalogo inventado probaria un formulario que no es el de la app.
/// `keepAlive` porque la cache del repositorio es lo que evita repetirlos.
@Riverpod(keepAlive: true)
AddressCatalogRepository addressCatalogRepository(Ref ref) =>
    ApiAddressCatalogRepository(ref.watch(inscriptionApiProvider));

/// Busqueda en el padron, real o de demo segun el flavor.
@Riverpod(keepAlive: true)
RegistryRepository registryRepository(Ref ref) => AppConfig.useFakeAuth
    ? const FakeRegistryRepository()
    : ApiRegistryRepository(ref.watch(inscriptionApiProvider));
```

- [ ] **Step 6: Generar, analizar y correr**

Run: `make gen && make analyze && fvm flutter test test/features/onboarding/data/`
Expected: `No issues found!` y todos PASS. Si `retrofit_generator` no acepta el `@Queries()` posicional,
el error sale en `make gen`: corregir el método, no editar el `.g.dart`.

- [ ] **Step 7: Cierre de la fase 1** — pegar la salida real de `make analyze` y `make test` y parar
para revisión.

---

### Task 3: Búsqueda en el padrón dentro de `loadAccountIdentity`

**Files:**
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart` (campo `registryStatus`)
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart:59-84`
- Modify: `test/features/onboarding/presentation/onboarding_notifier_test.dart` (grupo
  `loadAccountIdentity`)
- Modify: `test/core/router/app_router_test.dart` (`_pumpApp` overrides)

**Interfaces:**
- Consumes: `registryRepositoryProvider`, `RegistryStatus` (Task 1–2).
- Produces: `OnboardingData.registryStatus` (`RegistryStatus?`),
  `Onboarding.missingRifMessage`.

- [ ] **Step 1: Agregar el campo al agregado**

En `OnboardingData` (después de `addressReceiptNumber`), con su import
`package:seniat/features/onboarding/domain/entities/registry_status.dart`:

```dart
    /// Donde esta la persona en el padron, segun la busqueda por RIF que se
    /// hace al cargar la cuenta. `null` en el camino "soy nuevo" y antes de
    /// buscar. Es lo que decide, cuando exista el endpoint, a donde se envia
    /// el domicilio.
    RegistryStatus? registryStatus,
```

- [ ] **Step 2: Tests nuevos (fallan)**

En el grupo `loadAccountIdentity` de `onboarding_notifier_test.dart`, agregar la fuente fake y
sumarla a los overrides del `setUp`:

```dart
/// Padron que responde lo que el test le pida y recuerda que se busco.
class _Registry implements RegistryRepository {
  Result<RegistryStatus> response =
      const Success(RegistryStatus.registered(taxpayerId: 32436195));
  final searched = <String>[];

  @override
  Future<Result<RegistryStatus>> searchByRif(String rif) async {
    searched.add(rif);
    return response;
  }
}
```

```dart
    late _Registry registry;

    setUp(() {
      registry = _Registry();
      source = _ProfileSource(/* el Success actual, sin cambios */);
      container = ProviderContainer(
        overrides: [
          taxpayerProfileSourceProvider.overrideWithValue(source),
          registryRepositoryProvider.overrideWithValue(registry),
        ],
      );
      addTearDown(container.dispose);
    });

    test('busca en el padron por el RIF del perfil', () async {
      await notifier().loadAccountIdentity(username: 'efrias');

      expect(registry.searched, ['V268486930']);
      expect(
        data().registryStatus,
        const RegistryStatus.registered(taxpayerId: 32436195),
      );
    });

    test('si la busqueda falla, no queda identidad', () async {
      registry.response = const Error(NetworkFailure());

      final result = await notifier().loadAccountIdentity(username: 'efrias');

      expect(result, isA<Error<IdentitySummary>>());
      expect(data().identity, isNull);
      expect(data().registryStatus, isNull);
    });

    test('un perfil sin RIF no busca y explica por que', () async {
      source.response = const Success(
        TaxpayerProfileDto(
          nationalId: '26848693',
          firstName: 'EZEQUIEL',
          lastName: 'FRIAS',
        ),
      );

      final result = await notifier().loadAccountIdentity(username: 'efrias');

      expect(
        (result as Error<IdentitySummary>).failure.message,
        Onboarding.missingRifMessage,
      );
      expect(registry.searched, isEmpty);
    });
```

Imports a sumar: `registry_repository.dart`, `registry_status.dart`,
`presentation/inscription_providers.dart`.

Run: `make gen && fvm flutter test test/features/onboarding/presentation/onboarding_notifier_test.dart`
Expected: FAIL (`registryStatus` nunca se escribe; `missingRifMessage` no existe).

- [ ] **Step 3: Implementación**

Reemplazar `loadAccountIdentity` en `onboarding_notifier.dart` (import
`presentation/inscription_providers.dart`):

```dart
  /// Mensaje cuando el perfil de la cuenta no trae RIF.
  static const missingRifMessage =
      'Tu cuenta no tiene un RIF asociado. Comunícate con el SENIAT para '
      'actualizarla.';

  /// Pide el perfil de la cuenta que inicio sesion, busca su RIF en el padron
  /// y guarda las dos cosas.
  ///
  /// Es el unico metodo de este notifier con I/O de lectura. El `build` sigue
  /// siendo sincronico, asi que el reintento automatico de Riverpod 3 no
  /// aplica: el reintento es el boton de la pantalla que lo llama.
  ///
  /// La identidad se guarda recien cuando las dos consultas salieron bien: si
  /// la busqueda falla, ninguna pantalla debe seguir con una cuenta a medias.
  ///
  /// [username] es el usuario con el que se inicio sesion; el padron no lo
  /// conoce.
  Future<Result<IdentitySummary>> loadAccountIdentity({
    required String username,
  }) async {
    state = state.copyWith(identity: null, registryStatus: null);

    final TaxpayerProfileDto value;
    switch (await ref.read(taxpayerProfileSourceProvider).me()) {
      case Error(:final failure):
        return Error(failure);
      case Success(value: final profile):
        value = profile;
    }

    final identity = value.toIdentitySummary(username: username);
    if (identity == null) {
      return const Error(ValidationFailure(message: missingIdNumberMessage));
    }
    final rif = value.rif?.trim() ?? '';
    if (rif.isEmpty) {
      return const Error(ValidationFailure(message: missingRifMessage));
    }

    final search = await ref.read(registryRepositoryProvider).searchByRif(rif);
    switch (search) {
      case Error(:final failure):
        return Error(failure);
      case Success(value: final registryStatus):
        state = state.copyWith(
          identity: identity,
          registryStatus: registryStatus,
          email: value.toUnverifiedEmail(),
          phone: value.toUnverifiedPhone(),
          registeredFiscalAddress: value.toRegisteredFiscalAddress(),
        );
        return Success(identity);
    }
  }
```

Import a sumar: `package:seniat/core/taxpayer/taxpayer_profile_dto.dart`.

- [ ] **Step 4: Override en el test del router**

En `test/core/router/app_router_test.dart`, dentro de `_pumpApp`, sumar a `overrides` (import
`registry_repository_impl.dart` e `inscription_providers.dart`):

```dart
      // La busqueda por RIF del flujo "ya tengo usuario": sin latencia, por
      // el mismo motivo que los repositorios de demo de abajo.
      registryRepositoryProvider.overrideWithValue(
        const FakeRegistryRepository(latency: Duration.zero),
      ),
```

- [ ] **Step 5: Correr y cerrar la fase 2**

Run: `make gen && make analyze && make test`
Expected: `No issues found!` y todos PASS. Pegar salida real y parar para revisión.

---

### Task 4: `FiscalAddress` con la forma del contrato

**Files:**
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart` (`FiscalAddress`, quitar
  `selectedLocation`)
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart` (quitar
  `selectLocation`/`clearLocation`)
- Modify: `lib/features/onboarding/presentation/screens/address_review_screen.dart:105-118`
- Modify: `lib/features/onboarding/presentation/screens/onboarding_success_screen.dart` (`_addressSummary`)
- Modify: tests con fixtures de `FiscalAddress`: `onboarding_accessibility_test.dart`,
  `onboarding_screens_test.dart`, `onboarding_notifier_test.dart`
- Test: `test/features/onboarding/domain/fiscal_address_test.dart`

**Interfaces:**
- Consumes: `CatalogOption` (Task 1).
- Produces: `FiscalAddress({CatalogOption? state, municipality, parish, city, postalZone,
  sectorType, roadType, buildingType, premisesType, String sectorName, roadName, buildingName,
  premisesName, floor, reference})`, getters `hasRequiredFields`, `oneLine`, `hasPremises`.

- [ ] **Step 1: Test del entity (falla)**

`test/features/onboarding/domain/fiscal_address_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

const _complete = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'EL VALLE'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1010', label: '1010'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'Los Jardines',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: '9 Corta',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'Nro 278',
  premisesType: CatalogOption.premisesNotApplicable,
);

void main() {
  test('completo con "No aplica" y sin nombre de local', () {
    expect(_complete.hasRequiredFields, isTrue);
    expect(_complete.hasPremises, isFalse);
  });

  test('un local real exige su nombre', () {
    final address = _complete.copyWith(
      premisesType: const CatalogOption(code: '01', label: 'APARTAMENTO'),
    );

    expect(address.hasRequiredFields, isFalse);
    expect(address.copyWith(premisesName: '8-B').hasRequiredFields, isTrue);
  });

  test('sin ciudad no esta completo', () {
    expect(_complete.copyWith(city: null).hasRequiredFields, isFalse);
  });

  test('un nombre en blanco no cuenta', () {
    expect(_complete.copyWith(roadName: '  ').hasRequiredFields, isFalse);
  });

  test('oneLine arma la direccion sin "No aplica" ni comas dobles', () {
    expect(
      _complete.oneLine,
      'CALLE 9 Corta, CASA Nro 278, URBANIZACION Los Jardines, EL VALLE, '
      'LIBERTADOR, CARACAS, DISTRITO CAPITAL, CP 1010',
    );
  });

  test('oneLine incluye piso y local cuando estan', () {
    final address = _complete.copyWith(
      floor: '4',
      premisesType: const CatalogOption(code: '01', label: 'APARTAMENTO'),
      premisesName: '4-B',
    );

    expect(address.oneLine, contains('Piso 4'));
    expect(address.oneLine, contains('APARTAMENTO 4-B'));
  });

  test('vacio no tiene direccion', () {
    expect(const FiscalAddress().oneLine, isEmpty);
    expect(const FiscalAddress().hasRequiredFields, isFalse);
  });
}
```

- [ ] **Step 2: Reemplazar `FiscalAddress`**

En `onboarding_data.dart`, sumar el import de `catalog_option.dart` y reemplazar la clase entera:

```dart
/// El domicilio fiscal tal como lo pide el padron.
///
/// Cada parte de la direccion es un par tipo + nombre ("CALLE" + "9 Corta")
/// porque asi la guarda `T_DIRECCION_CONTRIBUYENTE`, y la geografia son cinco
/// selectores encadenados con su codigo. Los obligatorios los impone
/// [hasRequiredFields], no el tipo: un domicilio a medio llenar tiene que
/// poder existir mientras el usuario elige.
@freezed
abstract class FiscalAddress with _$FiscalAddress {
  /// Crea el domicilio.
  const factory FiscalAddress({
    CatalogOption? state,
    CatalogOption? municipality,
    CatalogOption? parish,
    CatalogOption? city,
    CatalogOption? postalZone,
    CatalogOption? sectorType,
    @Default('') String sectorName,
    CatalogOption? roadType,
    @Default('') String roadName,
    CatalogOption? buildingType,
    @Default('') String buildingName,
    CatalogOption? premisesType,
    @Default('') String premisesName,
    @Default('') String floor,
    @Default('') String reference,
  }) = _FiscalAddress;

  const FiscalAddress._();

  /// `true` si el local no es "No aplica", y entonces lleva nombre.
  bool get hasPremises =>
      premisesType != null &&
      premisesType!.code != CatalogOption.premisesNotApplicable.code;

  /// `true` cuando estan todos los datos que exige `RN-DIR-04`.
  bool get hasRequiredFields =>
      state != null &&
      municipality != null &&
      parish != null &&
      city != null &&
      postalZone != null &&
      sectorType != null &&
      sectorName.trim().isNotEmpty &&
      roadType != null &&
      roadName.trim().isNotEmpty &&
      buildingType != null &&
      buildingName.trim().isNotEmpty &&
      premisesType != null &&
      (!hasPremises || premisesName.trim().isNotEmpty);

  /// Direccion en una linea, para la revision y el resumen.
  ///
  /// Las partes vacias se descartan en vez de dejar comas seguidas, y
  /// "No aplica" no se escribe: es la ausencia de local, no un local.
  String get oneLine => [
    _pair(roadType, roadName),
    _pair(buildingType, buildingName),
    if (floor.trim().isNotEmpty) 'Piso ${floor.trim()}',
    if (hasPremises) _pair(premisesType, premisesName),
    _pair(sectorType, sectorName),
    parish?.label ?? '',
    municipality?.label ?? '',
    city?.label ?? '',
    state?.label ?? '',
    if (postalZone != null) 'CP ${postalZone!.label}',
  ].where((part) => part.trim().isNotEmpty).join(', ');

  static String _pair(CatalogOption? type, String name) =>
      [type?.label ?? '', name.trim()]
          .where((part) => part.isNotEmpty)
          .join(' ');
}
```

Y en `OnboardingData` borrar `RegisteredLocation? selectedLocation,` (se conservan
`RegisteredLocation` y `registeredFiscalAddress`: el mapa queda oculto, no borrado).

- [ ] **Step 3: Notifier y pantallas que leían los campos viejos**

- `onboarding_notifier.dart`: borrar `selectLocation` y `clearLocation` con su dartdoc.
- `address_review_screen.dart`: el bloque `if (address.postalCode.isNotEmpty) ...[` pasa a
  `if (address.postalZone != null) ...[` y el texto a `Text(address.postalZone!.label, ...)`.
- `onboarding_success_screen.dart`, `_addressSummary`:

```dart
  String get _addressSummary {
    final address = data.address;
    final parts = [
      address.roadName,
      address.buildingName,
      address.municipality?.label ?? '',
    ].where((part) => part.trim().isNotEmpty).toList();
    return parts.isEmpty ? 'Domicilio fiscal actualizado' : parts.join(', ');
  }
```

- `onboarding_routes.dart` `_addressPickerScreen`: queda sin uso en la Task 5; en esta tarea sólo
  quitar las referencias a `selectedLocation`, `selectLocation` y `clearLocation` reemplazándolas
  por `selected: null`, `onSelect: (_) {}`, `onClearSelection: () {}`, y en `_addressFormScreen`
  `locationTitle: 'Domicilio fiscal'`. La Task 5 borra los dos builders.

- [ ] **Step 4: Fixtures de tests**

- `onboarding_accessibility_test.dart`: la constante local `address` pasa a la forma nueva, con el
  mismo valor que `_complete` del Step 1.
- `onboarding_screens_test.dart`: agregar arriba de `main()` una constante `const _address =
  FiscalAddress(...)` con ese mismo valor y usarla en los `FiscalAddress(...)` con strings de hoy
  (resumen de informacion). La Task 6 la reutiliza.
- `onboarding_notifier_test.dart`: borrar los tests `elegir una ubicacion precarga el formulario de
  domicilio` y el que hace `..selectLocation(...)..clearLocation()`.
- Los tests de `AddressFormScreen` en `onboarding_screens_test.dart` se reescriben en la Task 5;
  aquí se marcan con `skip: 'Se reescribe con el formulario de catalogos (Task 5)'` para que la fase
  compile.

- [ ] **Step 5: Correr**

Run: `make gen && make analyze && fvm flutter test test/features/onboarding/`
Expected: `No issues found!`; los tests nuevos de `fiscal_address_test.dart` PASS; los de
`AddressFormScreen` SKIP.

---

### Task 5: Formulario de domicilio con catálogos y salto del mapa

**Files:**
- Rewrite: `lib/features/onboarding/presentation/screens/address_form_screen.dart`
- Create: `lib/features/onboarding/presentation/widgets/catalog_select_field.dart`
- Modify: `lib/core/router/onboarding_routes.dart` (face → form, resumen → form, sin ruta `address`)
- Modify: `test/features/onboarding/presentation/onboarding_screens_test.dart` (grupo
  `AddressFormScreen`)
- Modify: `test/features/onboarding/presentation/onboarding_accessibility_test.dart`
- Modify: `test/core/router/onboarding_routes_test.dart`, `test/core/router/app_router_test.dart`
- Create: `test/support/fake_address_catalogs.dart`

**Interfaces:**
- Consumes: `AddressCatalogRepository`, `addressCatalogRepositoryProvider`, `FiscalAddress`.
- Produces: `AddressFormScreen({required FiscalAddress address, required AddressCatalogRepository
  catalogs, required ValueChanged<FiscalAddress> onReview, VoidCallback? onBack})`;
  `CatalogSelectField`; `FakeAddressCatalogs` (test support). Keys:
  `address_select_<campo>` (campo = `state`, `municipality`, `parish`, `city`, `postalZone`,
  `sectorType`, `roadType`, `buildingType`, `premisesType`), `address_field_<campo>` (campo =
  `sectorName`, `roadName`, `buildingName`, `premisesName`, `floor`, `reference`),
  `address_form_review`.

- [ ] **Step 1: Fake de catálogos para tests**

`test/support/fake_address_catalogs.dart`:

```dart
import 'dart:async';

import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/address_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';

/// Catalogos en memoria con dos estados, para los tests del formulario.
///
/// [hold] deja pendiente cualquier consulta de ese tipo hasta que el test
/// llame [release]: es como se prueba una respuesta tardia. [failing] hace
/// fallar un tipo hasta que se lo quite del set.
class FakeAddressCatalogs implements AddressCatalogRepository {
  /// Tipos que responden con error.
  final Set<String> failing = {};

  /// Tipos cuya respuesta se retiene.
  final Set<String> hold = {};

  final _pending = <String, List<Completer<void>>>{};

  /// Cuantas veces se pidio cada tipo.
  final Map<String, int> calls = {};

  /// Libera las respuestas retenidas de [type].
  void release(String type) {
    hold.remove(type);
    for (final completer in _pending.remove(type) ?? const <Completer<void>>[]) {
      completer.complete();
    }
  }

  Future<Result<List<CatalogOption>>> _answer(
    String type,
    List<CatalogOption> options,
  ) async {
    calls.update(type, (count) => count + 1, ifAbsent: () => 1);
    if (hold.contains(type)) {
      final completer = Completer<void>();
      _pending.putIfAbsent(type, () => []).add(completer);
      await completer.future;
    }
    if (failing.contains(type)) {
      return const Error(NetworkFailure());
    }
    return Success(options);
  }

  @override
  Future<Result<List<CatalogOption>>> states() => _answer('estados', const [
    CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    CatalogOption(code: '15', label: 'MIRANDA'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> municipalities({required String state}) =>
      _answer('municipios', switch (state) {
        '01' => const [CatalogOption(code: '01', label: 'LIBERTADOR')],
        _ => const [CatalogOption(code: '07', label: 'CHACAO')],
      });

  @override
  Future<Result<List<CatalogOption>>> parishes({
    required String state,
    required String municipality,
  }) => _answer('parroquias', [CatalogOption(code: '10', label: 'PARROQUIA $state')]);

  @override
  Future<Result<List<CatalogOption>>> cities({
    required String state,
    required String municipality,
    required String parish,
  }) => _answer('ciudades', [CatalogOption(code: '001', label: 'CIUDAD $state')]);

  @override
  Future<Result<List<CatalogOption>>> postalZones({required String state}) =>
      _answer('zonas-postales', [CatalogOption(code: '10$state', label: '10$state')]);

  @override
  Future<Result<List<CatalogOption>>> roadTypes() => _answer(
    'tipos-vialidad',
    const [CatalogOption(code: '01', label: 'CALLE')],
  );

  @override
  Future<Result<List<CatalogOption>>> buildingTypes() => _answer(
    'tipos-edificacion',
    const [CatalogOption(code: '04', label: 'CASA')],
  );

  @override
  Future<Result<List<CatalogOption>>> premisesTypes() => _answer(
    'tipos-local',
    const [
      CatalogOption.premisesNotApplicable,
      CatalogOption(code: '01', label: 'APARTAMENTO'),
    ],
  );

  @override
  Future<Result<List<CatalogOption>>> sectorTypes() => _answer(
    'tipos-sector',
    const [CatalogOption(code: '01', label: 'URBANIZACION')],
  );
}
```


- [ ] **Step 2: Tests del formulario (fallan)**

Reemplazar el grupo `AddressFormScreen` de `onboarding_screens_test.dart` (quitar los `skip` de la
Task 4). Helpers locales del grupo:

```dart
  group('AddressFormScreen', () {
    late FakeAddressCatalogs catalogs;

    setUp(() => catalogs = FakeAddressCatalogs());

    Future<void> pumpForm(
      WidgetTester tester, {
      FiscalAddress address = const FiscalAddress(),
      ValueChanged<FiscalAddress>? onReview,
    }) => _pump(
      tester,
      AddressFormScreen(
        address: address,
        catalogs: catalogs,
        onReview: onReview ?? (_) {},
      ),
    );

    // El dropdown se busca dentro del bloque del campo: su propia clave es un
    // ValueKey compuesto que cambia con las opciones, a proposito.
    Finder dropdown(String field) => find.descendant(
      of: find.byKey(Key('address_select_$field')),
      matching: find.byType(DropdownButtonFormField<String>),
    );

    Future<void> choose(WidgetTester tester, String field, String label) async {
      await tester.ensureVisible(dropdown(field));
      await tester.tap(dropdown(field));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    String? selected(WidgetTester tester, String field) => tester
        .widget<DropdownButtonFormField<String>>(dropdown(field))
        .initialValue;

    testWidgets('los selectores arrancan vacios', (tester) async {
      await pumpForm(tester);

      for (final field in const [
        'state', 'municipality', 'parish', 'city', 'postalZone',
        'sectorType', 'roadType', 'buildingType', 'premisesType',
      ]) {
        expect(selected(tester, field), isNull, reason: field);
      }
    });

    testWidgets('sin estado, municipio no se puede abrir', (tester) async {
      await pumpForm(tester);

      final municipality = tester.widget<DropdownButtonFormField<String>>(
        dropdown('municipality'),
      );
      expect(municipality.onChanged, isNull);
      expect(catalogs.calls['municipios'], isNull);
    });

    testWidgets('cambiar el estado vacia todo lo que depende de el', (
      tester,
    ) async {
      await pumpForm(tester);
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'municipality', 'LIBERTADOR');
      await choose(tester, 'parish', 'PARROQUIA 01');
      await choose(tester, 'city', 'CIUDAD 01');
      await choose(tester, 'postalZone', '1001');

      await choose(tester, 'state', 'MIRANDA');

      expect(selected(tester, 'state'), '15');
      for (final field in const ['municipality', 'parish', 'city',
          'postalZone']) {
        expect(selected(tester, field), isNull, reason: field);
      }
      // Y las listas nuevas son las de Miranda.
      await tester.tap(dropdown('municipality'));
      await tester.pumpAndSettle();
      expect(find.text('CHACAO'), findsWidgets);
      expect(find.text('LIBERTADOR'), findsNothing);
    });

    testWidgets('una respuesta tardia del estado viejo se descarta', (
      tester,
    ) async {
      await pumpForm(tester);
      catalogs.hold.add('municipios');
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'state', 'MIRANDA');

      catalogs.release('municipios');
      await tester.pumpAndSettle();

      await tester.tap(dropdown('municipality'));
      await tester.pumpAndSettle();
      expect(find.text('LIBERTADOR'), findsNothing);
      expect(find.text('CHACAO'), findsWidgets);
    });

    testWidgets('un catalogo caido ofrece reintentar y no bloquea el resto', (
      tester,
    ) async {
      catalogs.failing.add('tipos-vialidad');
      await pumpForm(tester);

      final retry = find.byKey(const Key('address_select_roadType_retry'));
      expect(retry, findsOneWidget);
      // El resto sigue usable.
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      expect(selected(tester, 'state'), '01');

      catalogs.failing.remove('tipos-vialidad');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(retry, findsNothing);
      await choose(tester, 'roadType', 'CALLE');
      expect(selected(tester, 'roadType'), '01');
    });

    testWidgets('no avanza sin los obligatorios', (tester) async {
      FiscalAddress? reviewed;
      await pumpForm(tester, onReview: (address) => reviewed = address);

      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pumpAndSettle();

      expect(reviewed, isNull);
      expect(find.text('Selecciona una opción.'), findsWidgets);
    });

    testWidgets('con "No aplica" no pide el nombre del local', (tester) async {
      await pumpForm(tester);

      await choose(tester, 'premisesType', 'NO APLICA');
      expect(find.byKey(const Key('address_field_premisesName')), findsNothing);

      await choose(tester, 'premisesType', 'APARTAMENTO');
      expect(
        find.byKey(const Key('address_field_premisesName')),
        findsOneWidget,
      );
    });

    testWidgets('al volver a editar conserva lo elegido y sus listas', (
      tester,
    ) async {
      const address = FiscalAddress(
        state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
        municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
        parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
        city: CatalogOption(code: '001', label: 'CIUDAD 01'),
        postalZone: CatalogOption(code: '1001', label: '1001'),
        roadName: '9 Corta',
      );
      await pumpForm(tester, address: address);

      expect(selected(tester, 'state'), '01');
      expect(selected(tester, 'municipality'), '01');
      expect(selected(tester, 'parish'), '10');
      expect(selected(tester, 'city'), '001');
      expect(selected(tester, 'postalZone'), '1001');
      expect(find.text('9 Corta'), findsOneWidget);
    });

    testWidgets('completo, entrega el domicilio con codigos', (tester) async {
      FiscalAddress? reviewed;
      await pumpForm(tester, onReview: (address) => reviewed = address);

      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'municipality', 'LIBERTADOR');
      await choose(tester, 'parish', 'PARROQUIA 01');
      await choose(tester, 'city', 'CIUDAD 01');
      await choose(tester, 'postalZone', '1001');
      await choose(tester, 'sectorType', 'URBANIZACION');
      await choose(tester, 'roadType', 'CALLE');
      await choose(tester, 'buildingType', 'CASA');
      await choose(tester, 'premisesType', 'NO APLICA');
      for (final (field, text) in const [
        ('sectorName', 'Los Jardines'),
        ('roadName', '9 Corta'),
        ('buildingName', 'Nro 278'),
      ]) {
        final finder = find.byKey(Key('address_field_$field'));
        await tester.ensureVisible(finder);
        await tester.enterText(
          find.descendant(of: finder, matching: find.byType(TextFormField)),
          text,
        );
      }
      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pumpAndSettle();

      expect(reviewed?.hasRequiredFields, isTrue);
      expect(reviewed?.city?.code, '001');
      expect(reviewed?.postalZone?.code, '1001');
      expect(reviewed?.roadName, '9 Corta');
    });
  });
```

Imports: `support/fake_address_catalogs.dart`, `catalog_option.dart`.

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_screens_test.dart`
Expected: FAIL de compilación (`catalogs` no es parámetro de `AddressFormScreen`).

- [ ] **Step 3: Widget del selector**

`lib/features/onboarding/presentation/widgets/catalog_select_field.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';

/// Selector de un catalogo del padron, con la etiqueta superior de
/// `AppTextField` y sus estados de carga y error.
///
/// Vive en la feature y no en `core/widgets`: hoy solo lo usa el formulario
/// de domicilio.
class CatalogSelectField extends StatelessWidget {
  /// Crea el selector.
  const CatalogSelectField({
    required this.fieldKey,
    required this.label,
    required this.placeholder,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.onRetry,
    super.key,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Base de las claves de test: `<fieldKey>`, `<fieldKey>_input`,
  /// `<fieldKey>_retry`.
  final String fieldKey;

  /// Etiqueta superior.
  final String label;

  /// Texto cuando no hay nada elegido.
  final String placeholder;

  /// Opciones cargadas, o `null` si todavia no se pueden pedir.
  final List<CatalogOption>? options;

  /// Opcion elegida.
  final CatalogOption? value;

  /// Se llama al elegir. `null` deshabilita el selector.
  final ValueChanged<CatalogOption>? onChanged;

  /// Vuelve a pedir el catalogo tras un error.
  final VoidCallback onRetry;

  /// `true` mientras se piden las opciones.
  final bool isLoading;

  /// Error de la ultima carga.
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelLarge?.copyWith(
      color: AppColors.textPrimary,
    );
    final available = options ?? const <CatalogOption>[];
    // El valor solo se pasa si esta entre las opciones: el dropdown exige que
    // exista exactamente un item con ese valor y si no, revienta.
    final initialCode = available.any((o) => o.code == value?.code)
        ? value!.code
        : null;
    final enabled = onChanged != null && !isLoading && available.isNotEmpty;

    return Column(
      key: Key(fieldKey),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: label),
              TextSpan(
                text: ' *',
                style: labelStyle?.copyWith(color: AppColors.error),
              ),
            ],
          ),
          style: labelStyle,
          semanticsLabel: '$label, obligatorio',
        ),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          // La clave incluye las opciones: si cambian (otro padre), el
          // FormField se rearma y suelta el valor viejo.
          key: ValueKey('${fieldKey}_input_${available.length}_$initialCode'),
          initialValue: initialCode,
          isExpanded: true,
          icon: isLoading
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.keyboard_arrow_down_rounded),
          hint: Text(isLoading ? 'Cargando…' : placeholder),
          decoration: const InputDecoration(),
          validator: (code) => code == null ? 'Selecciona una opción.' : null,
          items: [
            for (final option in available)
              DropdownMenuItem(
                value: option.code,
                child: Text(option.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: enabled
              ? (code) {
                  final picked = available.where((o) => o.code == code);
                  if (picked.isNotEmpty) onChanged!(picked.first);
                }
              : null,
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
              AppButton.ghost(
                key: Key('${fieldKey}_retry'),
                label: 'Reintentar',
                onPressed: onRetry,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
```


- [ ] **Step 4: Reescribir `address_form_screen.dart`**

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/onboarding/domain/address_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/presentation/widgets/catalog_select_field.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Paso 7: completar el domicilio fiscal con los catalogos del padron.
///
/// La geografia es una cascada —estado, municipio, parroquia, ciudad— y el
/// codigo postal cuelga del estado, porque es lo unico por lo que el padron
/// filtra las zonas. Cambiar un nivel vacia todo lo que depende de el: una
/// parroquia de otro municipio es una direccion que el backend no rechaza y
/// que nadie puede encontrar.
///
/// Recibe el repositorio por constructor y lleva el estado de cada selector
/// el mismo. Asi se monta en un test sin `ProviderScope`, y el reintento es un
/// boton y no el reintento automatico de Riverpod.
class AddressFormScreen extends StatefulWidget {
  /// Crea la pantalla.
  const AddressFormScreen({
    required this.address,
    required this.catalogs,
    required this.onReview,
    super.key,
    this.onBack,
  });

  /// Valores iniciales: vacios la primera vez, los elegidos al volver a
  /// editar desde el resumen.
  final FiscalAddress address;

  /// Fuente de los catalogos.
  final AddressCatalogRepository catalogs;

  /// Se llama con el domicilio completo al pasar a la revision.
  final ValueChanged<FiscalAddress> onReview;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

/// Los nueve selectores, con lo que los distingue.
enum _Select {
  state('Estado', 'Selecciona un estado'),
  municipality('Municipio', 'Selecciona un municipio'),
  parish('Parroquia', 'Selecciona una parroquia'),
  city('Ciudad', 'Selecciona una ciudad'),
  postalZone('Código postal', 'Selecciona un código postal'),
  sectorType('Tipo de sector', 'Urbanización, barrio…'),
  roadType('Tipo de vía', 'Calle, avenida…'),
  buildingType('Tipo de edificación', 'Edificio, casa…'),
  premisesType('Tipo de local', 'Apartamento, oficina…');

  const _Select(this.label, this.placeholder);

  final String label;
  final String placeholder;

  /// Los que se vacian al cambiar este.
  List<_Select> get dependents => switch (this) {
    state => const [municipality, parish, city, postalZone],
    municipality => const [parish, city],
    parish => const [city],
    _ => const [],
  };

  /// Los que se piden al elegir este.
  List<_Select> get children => switch (this) {
    state => const [municipality, postalZone],
    municipality => const [parish],
    parish => const [city],
    _ => const [],
  };
}

/// Estado de un selector.
class _Slot {
  CatalogOption? value;
  List<CatalogOption>? options;
  bool isLoading = false;
  String? error;

  /// Sube cada vez que el selector se vacia: una respuesta que llega con un
  /// numero viejo es de un padre que ya no esta elegido y se descarta.
  int generation = 0;

  void reset() {
    value = null;
    options = null;
    isLoading = false;
    error = null;
    generation++;
  }
}

/// Los campos de texto, en el orden del formulario.
enum _Text {
  sectorName('Nombre del sector', isRequired: true),
  roadName('Nombre de la vía', isRequired: true),
  buildingName('Nombre o número de la edificación', isRequired: true),
  premisesName('Número o nombre del local', isRequired: true, hint: 'Ej. 8-B'),
  floor('Piso'),
  reference(
    'Punto de referencia',
    hint: 'Ej. Frente al parque, al lado del banco',
  );

  const _Text(this.label, {this.isRequired = false, this.hint});

  final String label;
  final bool isRequired;
  final String? hint;
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<_Select, _Slot> _slots = {
    for (final select in _Select.values) select: _Slot(),
  };
  late final Map<_Text, TextEditingController> _texts = {
    _Text.sectorName: TextEditingController(text: widget.address.sectorName),
    _Text.roadName: TextEditingController(text: widget.address.roadName),
    _Text.buildingName: TextEditingController(
      text: widget.address.buildingName,
    ),
    _Text.premisesName: TextEditingController(
      text: widget.address.premisesName,
    ),
    _Text.floor: TextEditingController(text: widget.address.floor),
    _Text.reference: TextEditingController(text: widget.address.reference),
  };

  @override
  void initState() {
    super.initState();
    final initial = widget.address;
    _slots[_Select.state]!.value = initial.state;
    _slots[_Select.municipality]!.value = initial.municipality;
    _slots[_Select.parish]!.value = initial.parish;
    _slots[_Select.city]!.value = initial.city;
    _slots[_Select.postalZone]!.value = initial.postalZone;
    _slots[_Select.sectorType]!.value = initial.sectorType;
    _slots[_Select.roadType]!.value = initial.roadType;
    _slots[_Select.buildingType]!.value = initial.buildingType;
    _slots[_Select.premisesType]!.value = initial.premisesType;

    // Se pide todo lo que ya tiene sus padres elegidos: los cinco planos
    // siempre, y la geografia hasta donde llegue lo que venia elegido.
    for (final select in _Select.values) {
      if (_request(select) != null) unawaited(_load(select));
    }
  }

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _code(_Select select) => _slots[select]!.value?.code;

  /// La consulta de [select], o `null` si falta algun padre.
  Future<Result<List<CatalogOption>>>? _request(_Select select) {
    final catalogs = widget.catalogs;
    final state = _code(_Select.state);
    final municipality = _code(_Select.municipality);
    final parish = _code(_Select.parish);
    return switch (select) {
      _Select.state => catalogs.states(),
      _Select.municipality =>
        state == null ? null : catalogs.municipalities(state: state),
      _Select.parish => state == null || municipality == null
          ? null
          : catalogs.parishes(state: state, municipality: municipality),
      _Select.city => state == null || municipality == null || parish == null
          ? null
          : catalogs.cities(
              state: state,
              municipality: municipality,
              parish: parish,
            ),
      _Select.postalZone =>
        state == null ? null : catalogs.postalZones(state: state),
      _Select.sectorType => catalogs.sectorTypes(),
      _Select.roadType => catalogs.roadTypes(),
      _Select.buildingType => catalogs.buildingTypes(),
      _Select.premisesType => catalogs.premisesTypes(),
    };
  }

  Future<void> _load(_Select select) async {
    final request = _request(select);
    if (request == null) return;
    final slot = _slots[select]!;
    final generation = slot.generation;
    setState(() {
      slot
        ..isLoading = true
        ..error = null;
    });

    final result = await request;
    if (!mounted || slot.generation != generation) return;
    setState(() {
      slot.isLoading = false;
      switch (result) {
        case Success(:final value):
          slot.options = value;
        case Error(:final failure):
          slot.error = failure.message;
      }
    });
  }

  void _choose(_Select select, CatalogOption option) {
    if (_slots[select]!.value == option) return;
    setState(() {
      _slots[select]!.value = option;
      for (final dependent in select.dependents) {
        _slots[dependent]!.reset();
      }
    });
    for (final child in select.children) {
      unawaited(_load(child));
    }
  }

  bool get _hasPremises {
    final premises = _slots[_Select.premisesType]!.value;
    return premises != null &&
        premises.code != CatalogOption.premisesNotApplicable.code;
  }

  String _text(_Text field) => _texts[field]!.text.trim();

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    widget.onReview(
      FiscalAddress(
        state: _slots[_Select.state]!.value,
        municipality: _slots[_Select.municipality]!.value,
        parish: _slots[_Select.parish]!.value,
        city: _slots[_Select.city]!.value,
        postalZone: _slots[_Select.postalZone]!.value,
        sectorType: _slots[_Select.sectorType]!.value,
        sectorName: _text(_Text.sectorName),
        roadType: _slots[_Select.roadType]!.value,
        roadName: _text(_Text.roadName),
        buildingType: _slots[_Select.buildingType]!.value,
        buildingName: _text(_Text.buildingName),
        premisesType: _slots[_Select.premisesType]!.value,
        premisesName: _hasPremises ? _text(_Text.premisesName) : '',
        floor: _text(_Text.floor),
        reference: _text(_Text.reference),
      ),
    );
  }

  String? _requiredValidator(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'Este campo es obligatorio.'
      : null;

  Widget _select(_Select select) {
    final slot = _slots[select]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CatalogSelectField(
        fieldKey: 'address_select_${select.name}',
        label: select.label,
        placeholder: select.placeholder,
        options: slot.options,
        value: slot.value,
        isLoading: slot.isLoading,
        errorMessage: slot.error,
        onChanged: _request(select) == null
            ? null
            : (option) => _choose(select, option),
        onRetry: () => unawaited(_load(select)),
      ),
    );
  }

  Widget _field(_Text field) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppTextField(
      key: Key('address_field_${field.name}'),
      label: field.label,
      controller: _texts[field],
      labelAbove: true,
      isRequired: field.isRequired,
      hint: field.hint,
      textInputAction: field == _Text.reference
          ? TextInputAction.done
          : TextInputAction.next,
      validator: field.isRequired ? _requiredValidator : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: OnboardingStep.address.indicator,
        title: 'Datos del domicilio',
        subtitle: 'Completa los campos de dirección',
      ),
      bottomBar: BottomActionBar(
        children: [
          AppButton.primary(
            key: const Key('address_form_review'),
            label: 'Revisar y confirmar',
            icon: Icons.arrow_forward_rounded,
            iconPosition: AppButtonIconPosition.trailing,
            onPressed: _submit,
          ),
        ],
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _select(_Select.state),
              _select(_Select.municipality),
              _select(_Select.parish),
              _select(_Select.city),
              _select(_Select.postalZone),
              _select(_Select.sectorType),
              _field(_Text.sectorName),
              _select(_Select.roadType),
              _field(_Text.roadName),
              _select(_Select.buildingType),
              _field(_Text.buildingName),
              _select(_Select.premisesType),
              if (_hasPremises) _field(_Text.premisesName),
              _field(_Text.floor),
              _field(_Text.reference),
              const InfoBanner.warning(
                message:
                    'Los campos con * son obligatorios para actualizar el '
                    'domicilio fiscal ante el SENIAT.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
```

Nota: el `contentPadding: EdgeInsets.zero` y la cinta `_ContextRibbon` del archivo viejo se
eliminan (sin mapa no hay dirección elegida que recordar); el padding lo pone `OnboardingScaffold`.

- [ ] **Step 5: Router**

En `lib/core/router/onboarding_routes.dart`:
1. Borrar la constante `address` y su `GoRoute`, el builder `_addressPickerScreen` y el import de
   `address_picker_screen.dart`.
2. `_faceScreen` → `onConfirm: () => unawaited(context.push(_route(state, OnboardingRoutes.addressForm))),`
3. `_informationReviewScreen` → `onEditAddress: () => unawaited(context.push(_reviewEditPath(state, OnboardingRoutes.addressForm))),`
4. `_addressFormScreen`:

```dart
Widget _addressFormScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => AddressFormScreen(
      address: ref.watch(onboardingProvider).address,
      catalogs: ref.read(addressCatalogRepositoryProvider),
      onBack: _pop(context),
      onReview: (address) {
        ref.read(onboardingProvider.notifier).setAddress(address);
        unawaited(context.push(_route(state, OnboardingRoutes.addressReview)));
      },
    ),
  );
}
```

5. Actualizar el dartdoc de `addressForm`: `/// Paso 7: formulario del domicilio.`

- [ ] **Step 6: Tests del router y de accesibilidad**

- `onboarding_routes_test.dart`: quitar `OnboardingRoutes.address` de `_wizardPathsFor`.
- `app_router_test.dart`: borrar el test `muestra en el listado la direccion del perfil
  autenticado` (el mapa salió del recorrido) y sumar a `_pumpApp`:
  `addressCatalogRepositoryProvider.overrideWithValue(FakeAddressCatalogs()),`.
- `onboarding_accessibility_test.dart`: `'AddressFormScreen': AddressFormScreen(address: address,
  catalogs: FakeAddressCatalogs(), onReview: (_) {}),`. `AddressPickerScreen` se queda: la
  pantalla existe aunque esté oculta.

- [ ] **Step 7: Correr y cerrar la fase 3**

Run: `make gen && make analyze && make test`
Expected: `No issues found!` y todos PASS (incluido `onboarding_accessibility_test` a 320 px y
1.6). Pegar salida real y parar para revisión.

---

### Task 6: Envío del domicilio (demo) y número de solicitud

**Files:**
- Create: `lib/features/onboarding/domain/entities/fiscal_address_update.dart`
- Create: `lib/features/onboarding/domain/fiscal_address_repository.dart`
- Create: `lib/features/onboarding/data/demo_fiscal_address_repository.dart`
- Modify: `lib/features/onboarding/presentation/inscription_providers.dart`
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart` (`confirmAddress` →
  `submitAddress`)
- Modify: `lib/features/onboarding/presentation/screens/address_review_screen.dart`
- Modify: `lib/core/router/onboarding_routes.dart` (`_addressReviewScreen`, `_addressDoneScreen`)
- Test: `test/features/onboarding/presentation/onboarding_notifier_test.dart`,
  `test/features/onboarding/presentation/onboarding_screens_test.dart`

**Interfaces:**
- Consumes: `FiscalAddress`, `RegistryStatus`, `OnboardingData.email/phone/registryStatus`.
- Produces: `FiscalAddressUpdate({required FiscalAddress address, required String email,
  required String phone, RegistryStatus? registryStatus})`;
  `FiscalAddressRepository.submit(FiscalAddressUpdate) → Future<Result<String>>`;
  `DemoFiscalAddressRepository({Duration latency})`; `fiscalAddressRepositoryProvider`;
  `Onboarding.submitAddress() → Future<Result<String>>`;
  `AddressReviewScreen.onConfirm: Future<String?> Function()` + `onConfirmed: VoidCallback`.

- [ ] **Step 1: Dominio y demo**

`lib/features/onboarding/domain/entities/fiscal_address_update.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

part 'fiscal_address_update.freezed.dart';

/// Todo lo que viaja al actualizar el domicilio fiscal.
///
/// El correo y el telefono son los de los pasos 3 y 4: el contrato de
/// direcciones del padron los lleva dentro de la direccion.
@freezed
abstract class FiscalAddressUpdate with _$FiscalAddressUpdate {
  /// Crea la solicitud.
  const factory FiscalAddressUpdate({
    required FiscalAddress address,
    required String email,
    required String phone,
    RegistryStatus? registryStatus,
  }) = _FiscalAddressUpdate;
}
```

`lib/features/onboarding/domain/fiscal_address_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/fiscal_address_update.dart';

// Un metodo a proposito: la interfaz es el punto donde se enchufa el endpoint
// real cuando backend lo publique, sin tocar pantallas ni notifier.
// ignore: one_member_abstracts
abstract interface class FiscalAddressRepository {
  /// Envia [update] y devuelve el numero de solicitud.
  Future<Result<String>> submit(FiscalAddressUpdate update);
}
```

`lib/features/onboarding/data/demo_fiscal_address_repository.dart`:

```dart
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/fiscal_address_update.dart';
import 'package:seniat/features/onboarding/domain/fiscal_address_repository.dart';

/// **Envio de demo.** No llama a ningun servidor.
///
/// tax-payer no tiene hoy una ruta que escriba el domicilio de un
/// contribuyente inscrito (verificado contra dev el 2026-09-30 con un
/// usuario real: la busqueda por RIF lo da por inscrito y sin expediente).
/// Hasta que backend indique el endpoint, esta clase ocupa su lugar para que
/// el flujo se recorra entero. Se reemplaza en `fiscalAddressRepositoryProvider`
/// y nada mas cambia.
class DemoFiscalAddressRepository implements FiscalAddressRepository {
  /// Crea el envio de demo con [latency] simulada.
  const DemoFiscalAddressRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Demora simulada de la red.
  final Duration latency;

  @override
  Future<Result<String>> submit(FiscalAddressUpdate update) async {
    await Future<void>.delayed(latency);
    return const Success(OnboardingDemoSource.addressReceiptNumber);
  }
}
```

En `inscription_providers.dart`:

```dart
/// Envio del domicilio fiscal. Hoy es la demo: ver
/// `DemoFiscalAddressRepository`.
@Riverpod(keepAlive: true)
FiscalAddressRepository fiscalAddressRepository(Ref ref) =>
    const DemoFiscalAddressRepository();
```

- [ ] **Step 2: Tests del notifier (fallan)**

Reemplazar el test `confirmar el domicilio asigna el comprobante` y el `notifier().confirmAddress()`
del test de `lastCompletedStep` por:

```dart
/// Envio que responde lo que el test le pida y recuerda lo que recibio.
class _AddressSubmitter implements FiscalAddressRepository {
  Result<String> response = const Success('SOL-123');
  final received = <FiscalAddressUpdate>[];

  @override
  Future<Result<String>> submit(FiscalAddressUpdate update) async {
    received.add(update);
    return response;
  }
}
```

```dart
  group('submitAddress', () {
    late _AddressSubmitter submitter;

    setUp(() {
      submitter = _AddressSubmitter();
      container = ProviderContainer(
        overrides: [
          fiscalAddressRepositoryProvider.overrideWithValue(submitter),
        ],
      );
      addTearDown(container.dispose);
    });

    test('envia domicilio, correo y telefono guardados', () async {
      notifier()
        ..setEmail('victor@ejemplo.test')
        ..setPhone('0414-1234567')
        ..setAddress(const FiscalAddress(roadName: '9 Corta'));

      await notifier().submitAddress();

      final sent = submitter.received.single;
      expect(sent.email, 'victor@ejemplo.test');
      expect(sent.phone, '0414-1234567');
      expect(sent.address.roadName, '9 Corta');
    });

    test('con exito confirma y guarda el numero de solicitud', () async {
      final result = await notifier().submitAddress();

      expect(result.valueOrNull, 'SOL-123');
      expect(data().addressConfirmed, isTrue);
      expect(data().addressReceiptNumber, 'SOL-123');
    });

    test('con error no confirma', () async {
      submitter.response = const Error(NetworkFailure());

      final result = await notifier().submitAddress();

      expect(result, isA<Error<String>>());
      expect(data().addressConfirmed, isFalse);
      expect(data().addressReceiptNumber, isNull);
    });
  });
```

Para `lastCompletedStep` (que llamaba `confirmAddress()` sincrónico): usar el container con el
override de arriba y `await notifier().submitAddress();`.

Run: `make gen && fvm flutter test test/features/onboarding/presentation/onboarding_notifier_test.dart`
Expected: FAIL (`submitAddress` no existe).

- [ ] **Step 3: Notifier**

Reemplazar `confirmAddress` en `onboarding_notifier.dart` (imports `fiscal_address_update.dart` e
`inscription_providers.dart`):

```dart
  /// Envia el domicilio con el correo y el telefono de los pasos 3 y 4, y
  /// solo con un `Success` lo da por confirmado.
  ///
  /// El numero de solicitud es el que devuelve el envio: es lo que muestra el
  /// comprobante.
  Future<Result<String>> submitAddress() async {
    final result = await ref
        .read(fiscalAddressRepositoryProvider)
        .submit(
          FiscalAddressUpdate(
            address: state.address,
            email: state.email.value,
            phone: state.phone.value,
            registryStatus: state.registryStatus,
          ),
        );
    if (result case Success(:final value)) {
      state = state.copyWith(
        addressConfirmed: true,
        addressReceiptNumber: value,
      );
    }
    return result;
  }
```

- [ ] **Step 4: Tests de la revisión (fallan)**

En `onboarding_screens_test.dart`, grupo nuevo `AddressReviewScreen`:

```dart
  group('AddressReviewScreen', () {
    Widget review({
      required Future<String?> Function() onConfirm,
      VoidCallback? onConfirmed,
    }) => AddressReviewScreen(
      address: _address,
      taxIds: const [],
      signerName: 'VÍCTOR RIVERO',
      signedAt: '30 de septiembre de 2026 · 10:00 a. m.',
      qrCode: OnboardingDemoSource.addressQrCode,
      onConfirm: onConfirm,
      onConfirmed: onConfirmed ?? () {},
    );

    testWidgets('un doble toque envia una sola vez', (tester) async {
      var calls = 0;
      final pending = Completer<String?>();
      await _pump(
        tester,
        review(
          onConfirm: () {
            calls++;
            return pending.future;
          },
        ),
      );

      final confirm = find.byKey(const Key('address_review_confirm'));
      await tester.tap(confirm);
      await tester.pump();
      await tester.tap(confirm, warnIfMissed: false);
      await tester.pump();

      expect(calls, 1);
      pending.complete(null);
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('un error queda en pantalla y no avanza', (tester) async {
      var confirmed = false;
      await _pump(
        tester,
        review(
          onConfirm: () async => 'No pudimos conectarnos.',
          onConfirmed: () => confirmed = true,
        ),
      );

      await tester.tap(find.byKey(const Key('address_review_confirm')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('No pudimos conectarnos.'), findsOneWidget);
      expect(confirmed, isFalse);
    });

    testWidgets('con exito avanza', (tester) async {
      var confirmed = false;
      await _pump(
        tester,
        review(
          onConfirm: () async => null,
          onConfirmed: () => confirmed = true,
        ),
      );

      await tester.tap(find.byKey(const Key('address_review_confirm')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(confirmed, isTrue);
    });
  });
```

(`_address` es la constante de fixture de la Task 4; `Completer` viene de `dart:async`.)

- [ ] **Step 5: `AddressReviewScreen` con envío**

1. Pasa a `StatefulWidget`. Parámetros: reemplazar `final VoidCallback onConfirm;` por

```dart
  /// Envia la actualizacion. Devuelve el mensaje de error, o `null` si salio
  /// bien.
  final Future<String?> Function() onConfirm;

  /// Se llama cuando el envio salio bien.
  final VoidCallback onConfirmed;
```

y sumar `required this.onConfirmed,` al constructor.
2. `State`:

```dart
class _AddressReviewScreenState extends State<AddressReviewScreen> {
  bool _isSubmitting = false;
  String? _error;

  Future<void> _confirm() async {
    // Sin esta guarda, un doble toque manda dos actualizaciones.
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final error = await widget.onConfirm();
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _error = error;
    });
    if (error == null) widget.onConfirmed();
  }
```

3. En `build`, todas las referencias a campos pasan a `widget.<campo>`; el botón:

```dart
          AppButton.success(
            key: const Key('address_review_confirm'),
            label: _isSubmitting ? 'Enviando…' : 'Confirmar actualización',
            icon: Icons.check_circle_outline_rounded,
            onPressed: _isSubmitting ? null : _confirm,
          ),
```

4. Como primer hijo de `children`, el error:

```dart
        if (_error != null) ...[
          InfoBanner.error(message: _error),
          const SizedBox(height: AppSpacing.md),
        ],
```

Si `AppButton.success` no acepta `onPressed: null`, revisar su firma en
`lib/core/widgets/app_button.dart` y usar su parámetro de deshabilitado o `isLoading` si existe.

- [ ] **Step 6: Router**

`_addressReviewScreen`:

```dart
        onConfirm: () async {
          final result = await ref
              .read(onboardingProvider.notifier)
              .submitAddress();
          return result.failureOrNull?.message;
        },
        onConfirmed: () =>
            unawaited(context.push(_route(state, OnboardingRoutes.addressDone))),
```

`_addressDoneScreen`: sin cambios. Ya lee `addressReceiptNumber`, que ahora es el numero que
devolvio el envio. El QR y la firma de la revision quedan como estan.

En `app_router_test.dart` `_pumpApp`, sumar:
`fiscalAddressRepositoryProvider.overrideWithValue(const DemoFiscalAddressRepository(latency: Duration.zero)),`.

En `onboarding_accessibility_test.dart`, `AddressReviewScreen(..., onConfirm: () async => null, onConfirmed: () {})`.

- [ ] **Step 7: Correr y cerrar la fase 4**

Run: `make gen && make analyze && make test`
Expected: `No issues found!`, todos PASS. Pegar salida real y parar para revisión.

---

### Task 7: Biometría del paso 9 y pantalla final sin "Ver mi perfil"

**Files:**
- Modify: `lib/core/session/biometric_session_store.dart`
- Modify: `lib/core/router/onboarding_routes.dart` (`_biometricsScreen`, `_successScreen`)
- Modify: `lib/features/onboarding/presentation/screens/onboarding_success_screen.dart`
- Modify: `test/features/onboarding/presentation/onboarding_accessibility_test.dart`
- Test: `test/core/session/biometric_session_store_test.dart`
- Test: `test/core/router/app_router_test.dart`

**Interfaces:**
- Consumes: `TokenStore.readAccessToken()`, `BiometricSessionStore`, `SessionController.status`,
  `AppPreferences.saveRememberedUsername`.
- Produces: `BiometricSessionStore.enrollFrom(TokenStore tokens) → Future<bool>`.

- [ ] **Step 1: Test del store (falla)**

`test/core/session/biometric_session_store_test.dart` (si ya existe, sumar el grupo):

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/biometric_session_store.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  group('enrollFrom', () {
    test('copia el token de la sesion abierta', () async {
      final storage = InMemorySecureStorage();
      final tokens = TokenStore(storage);
      await tokens.save(const AuthTokens(accessToken: 'jwt-real'));
      final store = BiometricSessionStore(storage);

      final enrolled = await store.enrollFrom(tokens);

      expect(enrolled, isTrue);
      expect(await store.readToken(), 'jwt-real');
    });

    test('sin sesion no guarda nada', () async {
      final storage = InMemorySecureStorage();
      final store = BiometricSessionStore(storage);

      final enrolled = await store.enrollFrom(TokenStore(storage));

      expect(enrolled, isFalse);
      expect(await store.readToken(), isNull);
    });
  });
}
```

Run: `fvm flutter test test/core/session/biometric_session_store_test.dart`
Expected: FAIL (`enrollFrom` no existe).

- [ ] **Step 2: `enrollFrom`**

En `BiometricSessionStore` (import `token_store.dart` ya está):

```dart
  /// Reserva el token de la sesion abierta para el proximo reingreso con
  /// huella. Lo usa el paso de biometria del onboarding, que es donde la
  /// persona dice que la quiere.
  ///
  /// Devuelve `false` si no hay sesion: sin token no hay nada que la huella
  /// pueda desbloquear despues.
  Future<bool> enrollFrom(TokenStore tokens) async {
    final token = await tokens.readAccessToken();
    if (token == null || token.isEmpty) return false;
    await save(token);
    return true;
  }
```

- [ ] **Step 3: Router — biometría y pantalla final**

`_biometricsScreen`:

```dart
Widget _biometricsScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => BiometricsScreen(
      onBack: _pop(context),
      onFinished: (enabled) async {
        ref
            .read(onboardingProvider.notifier)
            .setBiometricsEnabled(enabled: enabled);
        // Solo con una sesion real: en "soy nuevo" todavia no hay JWT, y
        // guardar uno de demo ofreceria una huella que el backend rechaza.
        final session = ref.read(sessionControllerProvider);
        if (enabled && session.status == SessionStatus.authenticated) {
          final enrolled = await ref
              .read(biometricSessionStoreProvider)
              .enrollFrom(ref.read(tokenStoreProvider));
          final username = ref.read(onboardingProvider).identity?.username;
          if (enrolled && username != null && username.isNotEmpty) {
            await ref
                .read(appPreferencesProvider)
                .saveRememberedUsername(username);
          }
        }
        if (!context.mounted) return;
        unawaited(context.push(_route(state, OnboardingRoutes.done)));
      },
    ),
  );
}
```

Import `package:seniat/core/preferences/preferences_providers.dart`. Si `BiometricsScreen.onFinished`
es `ValueChanged<bool>`, el `async` funciona igual (el `Future` se descarta); si `analyze` marca
`discarded_futures`, envolver el cuerpo en `unawaited(() async { ... }())`.

`_successScreen`: borrar la línea `onViewProfile: () => _pushPending(context, 'Mi perfil'),`.

`OnboardingSuccessScreen`: borrar el parámetro `onViewProfile`, su campo con dartdoc y el bloque
`if (onViewProfile != null) ...[ ... ]`.

`onboarding_accessibility_test.dart`: borrar `onViewProfile: () {},` en sus dos usos.

- [ ] **Step 4: Test de integración en el router**

En `app_router_test.dart`, grupo nuevo:

```dart
  group('biometria del onboarding', () {
    testWidgets('la pantalla final no ofrece "Ver mi perfil"', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);
      container
          .read(goRouterProvider)
          .go(
            OnboardingRoutes.pathFor(
              OnboardingRoutes.done,
              AccountSituation.existingUser,
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('Ver mi perfil'), findsNothing);
      expect(find.byKey(const Key('success_go_home')), findsOneWidget);
    });
  });
```

La logica nueva de la biometria vive en `enrollFrom` y se cubre en el Step 1 (con y sin
sesion). `BiometricsScreen` depende de `local_auth`, que no corre en tests de widget.

- [ ] **Step 5: Correr y cerrar la fase 5**

Run: `make gen && make analyze && make test`
Expected: `No issues found!`, todos PASS. Pegar salida real y parar para revisión.

---

### Task 8: Documentación y CI

**Files:**
- Modify: `docs/features/onboarding.md`
- Modify: `docs/backend-api.md`
- Modify: `README.md` (sólo si la entrada de onboarding cambia de descripción)

- [ ] **Step 1: `docs/features/onboarding.md`**

- **Endpoints que consume:** reemplazar "Ninguno" del camino existente por la tabla:

| Método | Ruta | Para qué |
|---|---|---|
| GET | `/api/taxpayers/profile/me` | identidad, correo y teléfono precargados |
| GET | `/api/v1/inscripciones/busqueda?rifPrevio=` | dónde está la persona en el padrón |
| GET | `/api/v1/catalogos/{tipo}` | los nueve selectores del domicilio |
| — | envío del domicilio | **demo** (`DemoFiscalAddressRepository`) hasta que backend indique el endpoint |

- **Modelo de datos:** `CatalogOption`, `RegistryStatus`, `FiscalAddress` nuevo, `FiscalAddressUpdate`,
  DTO `CatalogEntryDto` y `PreregistrationSearchDto`.
- **Estados:** `registryStatus`, `submitAddress`; quitar `selectLocation`/`clearLocation`.
- **Rutas:** quitar `…/address` (mapa) de la tabla; anotar que `AddressPickerScreen` y
  `SimulatedMap` quedan ocultos, no borrados.
- **Decisiones:** cascada que vacía dependientes; zona postal por estado; "No aplica" agregado por
  el repositorio; búsqueda por RIF y no por payload; el `contribuyenteId` no se usa como id de
  expediente; biometría desde el paso 9 con el límite de 24 h; pantalla final sin "Ver mi perfil".
- Reemplazar el párrafo "En «Datos del domicilio», Estado, Municipio y Parroquia son selectores
  encadenados. Por ahora consumen un catálogo local de demostración…" por la descripción real.

- [ ] **Step 2: `docs/backend-api.md`**

Sección nueva "tax-payer: inscripciones y catálogos" con lo verificado el 2026-09-30: rutas
anónimas, `GET /busqueda?rifPrevio=` para un inscrito, zonas postales sólo por estado,
`tipos-local` sin `00`, y la fila de pendientes: "Endpoint para actualizar el domicilio fiscal del
contribuyente inscrito".

- [ ] **Step 3: CI local**

Run: `make ci`
Expected: formato, análisis, tests, codegen al día y APK debug de `dev` en verde. Pegar salida real
y parar para revisión final.
