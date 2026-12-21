# Comprobante de RIF y "Actualizar RIF" — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reemplazar la tarjeta "Mi RIF digital" por el **Comprobante de RIF** de la demo y agregar el
asistente **Actualizar RIF** de 4 pasos (correo, teléfono y dirección fiscal), usando los endpoints y
repositorios que ya existen.

**Architecture:**
- **Comprobante:** vive en `features/credentials`. La entidad `TaxIdReceipt` y el widget
  `TaxIdDocument` reemplazan a `TaxIdCard`, en la misma ruta `/rif`.
- **Asistente:** vive en `features/profile` (`RifUpdateNotifier` + `RifUpdateScreen`). Escribe por
  `TaxpayerUpdateRepository` en orden y corta en la primera falla.
- **Piezas compartidas:** el bloque de campos del domicilio sube a
  `core/widgets/fiscal_address_fields.dart` para que lo usen el onboarding y el asistente. El OTP lo
  compone el router.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 + riverpod_generator 4.0.3, freezed 3.2.5,
json_serializable 6.13, go_router 17, mocktail.

**Spec:** `docs/superpowers/specs/2026-10-09-rif-receipt-and-update-design.md`

**Referencia visual:** `../App SENIAT PN y PJ (Actualización)/src/app/App.tsx`, líneas 5084-6290
(`RIFDocument`, `DatosPersonalesRIFScreen`, `ActualizarRIFScreen`).

## Global Constraints

- Usar siempre `fvm flutter` y `fvm dart`, nunca los comandos pelados. El codegen corre con `make gen`.
- **No tocar `core-backend`.** Todos los cambios van en `app-contribuyente-mobile`.
- **No agregar paquetes.** No correr `pub upgrade`.
- `fvm flutter analyze` debe dar 0 issues: todo miembro público lleva dartdoc y ninguna línea pasa
  de 80 columnas.
- **Comentarios en ASCII y en español.** El texto visible lleva acentos. Los identificadores van en
  inglés.
- **Ningún color, tamaño de fuente ni radio literal** en las pantallas: se usan `AppColors`,
  `AppSpacing`, `AppRadius` y el `textTheme`.
- **Las pantallas no navegan solas:** reciben callbacks y el router decide.
- **freezed 3.2.5 no admite campos `List`/`Set`/`Map`.** Esas clases se escriben a mano con
  `@immutable`.
- Todo provider que haga I/O lleva `@Riverpod(retry: _noAutoRetry)`.
- Un dato faltante se muestra como **"No disponible"**. Nunca se inventa: los rellenos de demo
  aparecen solo con `includePlaceholders` (`AppConfig.isDev`).
- Toda pantalla nueva tiene que sobrevivir a **320 px de ancho con tipografía al 160 %**.
- Mensajes de commit en inglés y terminados con
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
- Antes de cada `analyze` correr `fvm dart format lib test`. Si el analizador marca
  `cascade_invocations` o `avoid_single_cascade_in_expression_statements` en un test, se reescribe
  con o sin cascada según pida la regla: el comportamiento del test no cambia.
- **Por fases:** al cerrar cada fase se corre `make ci`, se pega la salida real y se para a esperar
  el visto bueno.

## Review Focus

1. **Correo o teléfono actual "No registrado".** El paso 1 tiene que mostrar el texto tal cual, sin
   enmascararlo ni romperse. Lo cubre la Task 6.
2. **Domicilio sin cambios pero con rótulos distintos** (el padrón dice "LA CANDELARIA" y el
   catálogo "PARROQUIA 01" con el mismo código). No cuenta como cambio y el paso 2 lo rechaza. Lo
   cubren las Tasks 4 (`sameAs`) y 6.
3. **El usuario sale del OTP sin verificar** (atrás o "Cambiar correo"). No se escribe nada y queda
   en el paso 3. Lo cubre la Task 6.
4. **Falla parcial y reintento.** Lo que ya quedó guardado no se vuelve a escribir. Lo cubren las
   Tasks 5 y 6.
5. **Empresa vinculada activa.** "Actualizar RIF" se ve deshabilitado, con su nota, y tocarlo no
   navega. Lo cubre la Task 3.

---

## Fase 1 — Comprobante de RIF

### Task 1: Ampliar el DTO del padrón y los formateadores

**Files:**
- Modify: `lib/core/taxpayer/taxpayer_profile_dto.dart`
- Modify: `lib/core/taxpayer/taxpayer_format.dart`
- Test: `test/core/taxpayer/taxpayer_profile_dto_test.dart`
- Test: `test/core/taxpayer/taxpayer_format_test.dart`

**Interfaces:**
- Produces: `TaxpayerProfileDto.fiscalYearEnd` (`String?`),
  `TaxpayerProfileDto.firstPersonalSignature` (`CommercialRegistryDto?`) y los campos nuevos de
  `CommercialRegistryDto`: `economicActivityCode`, `economicActivityDescription` y
  `registrationDate` (todos `String?`).
- Produces: `TaxpayerFormat.fiscalYearEnd(String? iso) → String?` (`'31/Diciembre'`) y
  `TaxpayerFormat.economicActivity(String? code, String? description) → String?`
  (`'4719 — DESCRIPCIÓN'`).

- [ ] **Step 0: Crear la rama**

```bash
cd app-contribuyente-mobile && git checkout dev && git pull --ff-only && git checkout -b feat/rif-receipt-update
```

- [ ] **Step 1: Escribir los tests que fallan**

Agregar al final de `main()` en `test/core/taxpayer/taxpayer_profile_dto_test.dart`:

```dart
  test('lee el cierre fiscal', () {
    final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

    expect(dto.fiscalYearEnd, '2024-12-31');
  });

  test('de las firmas personales guarda solo la primera', () {
    final dto = TaxpayerProfileDto.fromJson({
      ...naturalProfileJson,
      'personalSignatures': [
        {
          'commercialName': 'FIRMA UNO',
          'economicActivityCode': '4719',
          'economicActivityDescription': 'COMERCIO AL POR MENOR',
          'registrationDate': '2019-11-12',
        },
        {'commercialName': 'FIRMA DOS', 'economicActivityCode': '9999'},
      ],
    });

    expect(dto.firstPersonalSignature?.economicActivityCode, '4719');
    expect(
      dto.firstPersonalSignature?.economicActivityDescription,
      'COMERCIO AL POR MENOR',
    );
    expect(dto.firstPersonalSignature?.registrationDate, '2019-11-12');
  });

  test('sin firmas personales, o con basura, no hay firma', () {
    expect(
      TaxpayerProfileDto.fromJson(naturalProfileJson).firstPersonalSignature,
      isNull,
    );
    expect(
      TaxpayerProfileDto.fromJson({
        ...naturalProfileJson,
        'personalSignatures': ['texto'],
      }).firstPersonalSignature,
      isNull,
    );
  });

  test('el registro mercantil trae la actividad y la fecha', () {
    final dto = TaxpayerProfileDto.fromJson({
      ...ordinaryProfileJson,
      'commercialRegistry': {
        'registryOffice': 'REGISTRO MERCANTIL PRIMERO',
        'documentNumber': '45',
        'economicActivityCode': '4651',
        'economicActivityDescription': 'COMERCIO AL POR MAYOR',
        'registrationDate': '2019-11-12',
      },
    });

    expect(dto.commercialRegistry?.economicActivityCode, '4651');
    expect(dto.commercialRegistry?.registrationDate, '2019-11-12');
  });
```

Agregar este grupo a `test/core/taxpayer/taxpayer_format_test.dart`, dentro de `main()` (importa
`taxpayer_format.dart`, que el archivo ya importa):

```dart
  group('comprobante de RIF', () {
    test('cierre fiscal: dia y nombre del mes', () {
      expect(TaxpayerFormat.fiscalYearEnd('2024-12-31'), '31/Diciembre');
      expect(TaxpayerFormat.fiscalYearEnd('2005-03-01'), '01/Marzo');
      expect(TaxpayerFormat.fiscalYearEnd('no es fecha'), isNull);
      expect(TaxpayerFormat.fiscalYearEnd(null), isNull);
    });

    test('actividad economica: codigo y descripcion', () {
      expect(
        TaxpayerFormat.economicActivity('4719', 'COMERCIO'),
        '4719 — COMERCIO',
      );
      expect(TaxpayerFormat.economicActivity(null, 'COMERCIO'), 'COMERCIO');
      expect(TaxpayerFormat.economicActivity('4719', 'NO APLICA'), '4719');
      expect(TaxpayerFormat.economicActivity(null, '  '), isNull);
    });
  });
```

- [ ] **Step 2: Correr los tests y verificar que fallan**

Run: `fvm flutter test test/core/taxpayer/taxpayer_profile_dto_test.dart test/core/taxpayer/taxpayer_format_test.dart`
Expected: FAIL. No compila porque no existen `fiscalYearEnd`, `firstPersonalSignature`, `economicActivityCode` ni `TaxpayerFormat.fiscalYearEnd`.

- [ ] **Step 3: Ampliar el DTO**

En `lib/core/taxpayer/taxpayer_profile_dto.dart`:

1. Reemplazar el párrafo del header que dice "Quedan afuera `shareholders`, ..." por:

```dart
/// Quedan afuera `shareholders`, `taxObligations`, `legalRepresentative`,
/// `companyClass` y `secondaryPhone`. De `personalSignatures` se guarda solo
/// el primer elemento (ver [firstRegistryOrNull]): asi ningun DTO tiene
/// colecciones y freezed 3.2.5 genera codigo valido (ver la seccion de
/// trampas de CLAUDE.md).
```

2. En el factory de `TaxpayerProfileDto`, después de `String? email,`, agregar:

```dart
    /// Cierre del ejercicio fiscal, ISO-8601 (`2024-12-31`). Del dato solo
    /// importan el dia y el mes.
    String? fiscalYearEnd,
```

3. Después de `CommercialRegistryDto? commercialRegistry,`, agregar:

```dart
    /// Primera firma personal. De ahi sale la actividad economica de una
    /// persona natural, que no tiene registro mercantil.
    @JsonKey(
      name: 'personalSignatures',
      fromJson: firstRegistryOrNull,
      includeToJson: false,
    )
    CommercialRegistryDto? firstPersonalSignature,
```

4. En `CommercialRegistryDto`, después de `String? documentNumber,`, agregar:

```dart
    /// Codigo CIIU de la actividad economica.
    String? economicActivityCode,

    /// Descripcion de la actividad economica.
    String? economicActivityDescription,

    /// Fecha de inscripcion, ISO-8601.
    String? registrationDate,
```

5. Al final del archivo, agregar:

```dart
/// Primer documento de una lista del padron, o `null`.
///
/// Es el `fromJson` de [TaxpayerProfileDto.firstPersonalSignature]. Lo que
/// no sea una lista que empieza con un objeto cuenta como ausente: es un dato
/// informativo y no vale romper el perfil entero por el.
CommercialRegistryDto? firstRegistryOrNull(Object? json) {
  if (json is! List || json.isEmpty) return null;
  final first = json.first;
  if (first is! Map) return null;
  return CommercialRegistryDto.fromJson(Map<String, dynamic>.from(first));
}
```

- [ ] **Step 4: Agregar los formateadores**

En `lib/core/taxpayer/taxpayer_format.dart`, después de `_digits`, agregar:

```dart
  static const _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];
```

Después del método `date`, agregar:

```dart
  /// Cierre fiscal ISO-8601 (`2024-12-31`) como `31/Diciembre`, que es como
  /// lo escribe el comprobante de RIF: el año del dato no significa nada, el
  /// ejercicio cierra ese dia todos los años. `null` si no parsea.
  static String? fiscalYearEnd(String? iso) {
    final value = clean(iso);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    final day = parsed.day.toString().padLeft(2, '0');
    return '$day/${_monthNames[parsed.month - 1]}';
  }

  /// Actividad economica como `4719 — DESCRIPCION`. Con una sola de las dos
  /// partes, esa sola; sin ninguna, `null`.
  static String? economicActivity(String? code, String? description) {
    final parts = [clean(code), clean(description)].nonNulls;
    return parts.isEmpty ? null : parts.join(' — ');
  }
```

- [ ] **Step 5: Regenerar el código y correr los tests**

Run: `make gen && fvm flutter test test/core/taxpayer/`
Expected: PASS, todos los tests de `test/core/taxpayer/`.

- [ ] **Step 6: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add lib/core/taxpayer test/core/taxpayer
git commit -m "feat(taxpayer): read fiscal year end and economic activity from profile/me

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Entidad `TaxIdReceipt`, su mapeo y el repositorio

**Files:**
- Create: `lib/features/credentials/domain/entities/tax_id_receipt.dart`
- Create: `lib/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart`
- Modify: `lib/features/credentials/data/credentials_demo_source.dart`
- Modify: `lib/features/credentials/domain/credentials_repository.dart`
- Modify: `lib/features/credentials/data/credentials_repository_impl.dart`
- Modify: `lib/features/credentials/presentation/credentials_notifier.dart`
- Test: `test/features/credentials/data/credentials_repository_impl_test.dart`

**Interfaces:**
- Consumes (Task 1): `TaxpayerFormat.fiscalYearEnd`, `TaxpayerFormat.economicActivity`,
  `TaxpayerProfileDto.firstPersonalSignature`, `TaxpayerProfileDto.fiscalYearEnd` y
  `CommercialRegistryDto.registrationDate`.
- Produces:
  - `enum TaxIdReceiptKind { natural, legal }` y la clase freezed `TaxIdReceipt`, con los campos
    `kind`, `holderName`, `taxId`, `canUpdate` (requeridos) y `issuedAt`, `receiptNumber`,
    `address`, `economicActivity`, `fiscalYearEnd`, `contributorType`, `vatClass`,
    `regionalOffice`, `nationalId`, `maritalStatus`, `birthDate`, `nationality`, `companyType`,
    `commercialRegistry`, `registryDate` (todos `String?`).
  - `CredentialsRepository.taxIdReceipt(ActiveProfile) → Future<Result<TaxIdReceipt>>`.
  - `taxIdReceiptProvider`, un `AsyncNotifier<TaxIdReceipt>`.
  - `CredentialsDemoSource.personalReceipt` y `CredentialsDemoSource.companyReceipt`.
  - `contributorTypeFor(String? regimeCode) → String?`.

En esta tarea **conviven** el método viejo `taxIdCard` y el nuevo. El viejo se borra en la Task 3.

- [ ] **Step 1: Escribir los tests que fallan**

Agregar el import
`import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';` y este grupo
al final de `main()` en `test/features/credentials/data/credentials_repository_impl_test.dart`:

```dart
  group('comprobante de RIF', () {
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

    test('demo personal: persona natural, se puede actualizar', () async {
      final receipt = (await _repository.taxIdReceipt(
        const PersonalProfile(),
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.natural);
      expect(receipt.canUpdate, isTrue);
      expect(receipt.nationalId, isNotNull);
    });

    test('demo de empresa vinculada: no se puede actualizar', () async {
      final receipt = (await _repository.taxIdReceipt(
        _company,
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.legal);
      expect(receipt.canUpdate, isFalse);
      expect(receipt.vatClass, isNull);
    });

    test('persona natural real: lo que trae el padron y nada mas', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.natural);
      expect(receipt.holderName, 'JOSÉ ÁNGEL PÉREZ GÓMEZ');
      expect(receipt.taxId, 'V-00000001-9');
      expect(receipt.nationalId, 'V-00.000.001');
      expect(receipt.issuedAt, '16/03/2024');
      expect(receipt.fiscalYearEnd, '31/Diciembre');
      expect(receipt.canUpdate, isTrue);
      // Lo que el backend no tiene queda ausente fuera de dev.
      expect(receipt.receiptNumber, isNull);
      expect(receipt.vatClass, isNull);
      expect(receipt.maritalStatus, isNull);
      expect(receipt.contributorType, isNull);
      expect(receipt.economicActivity, isNull);
      expect(receipt.companyType, isNull);
    });

    test('la actividad de una persona sale de su primera firma', () async {
      when(source.me).thenAnswer(
        (_) async => Success(
          TaxpayerProfileDto.fromJson({
            ...naturalProfileJson,
            'personalSignatures': [
              {
                'economicActivityCode': '4719',
                'economicActivityDescription': 'COMERCIO AL POR MENOR',
              },
            ],
          }),
        ),
      );

      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.economicActivity, '4719 — COMERCIO AL POR MENOR');
    });

    test('empresa especial en su perfil: tipo especial y sin cedula', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(specialProfileJson)),
      );

      final receipt = (await repo(_specialIdentity).taxIdReceipt(
        const CompanyProfileSelection('J-00000003-5'),
      ) as Success<TaxIdReceipt>).value;

      expect(receipt.kind, TaxIdReceiptKind.legal);
      expect(receipt.contributorType, 'CONTRIBUYENTE ESPECIAL');
      expect(receipt.nationalId, isNull);
      expect(receipt.commercialRegistry, isNull);
      expect(receipt.canUpdate, isTrue);
    });

    test('en dev se rellenan solo los datos que el backend no tiene', () async {
      when(source.me).thenAnswer(
        (_) async => Success(TaxpayerProfileDto.fromJson(naturalProfileJson)),
      );

      final receipt = (await repo(
        _naturalIdentity,
        includePlaceholders: true,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(
        receipt.receiptNumber,
        CredentialsDemoSource.personalReceipt.receiptNumber,
      );
      expect(receipt.maritalStatus, isNotNull);
      // La actividad tiene fuente real: no se inventa aunque falte.
      expect(receipt.economicActivity, isNull);
    });

    test('la empresa vinculada de una persona sigue en demo', () async {
      final receipt = (await repo(
        _naturalIdentity,
      ).taxIdReceipt(_company) as Success<TaxIdReceipt>).value;

      expect(receipt.canUpdate, isFalse);
      verifyNever(source.me);
    });

    test('tipo de contribuyente por codigo de regimen', () {
      expect(contributorTypeFor('00'), 'CONTRIBUYENTE ORDINARIO');
      expect(contributorTypeFor('10'), 'CONTRIBUYENTE ESPECIAL');
      expect(contributorTypeFor('12'), isNull);
      expect(contributorTypeFor(null), isNull);
    });
  });
```

Agregar también los imports
`import 'package:seniat/features/credentials/data/credentials_demo_source.dart';` y
`import 'package:seniat/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart';`.

- [ ] **Step 2: Correr el test y verificar que falla**

Run: `fvm flutter test test/features/credentials/data/credentials_repository_impl_test.dart`
Expected: FAIL. No compila porque no existen `TaxIdReceipt`, `taxIdReceipt` ni `contributorTypeFor`.

- [ ] **Step 3: Crear la entidad**

`lib/features/credentials/domain/entities/tax_id_receipt.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'tax_id_receipt.freezed.dart';

/// Si el comprobante es de una persona o de una entidad.
///
/// Decide que datos fiscales lleva el documento: la cedula y el estado civil
/// son de una persona; el registro mercantil, de una empresa.
enum TaxIdReceiptKind {
  /// Persona natural.
  natural,

  /// Persona juridica, organismo o sucesion.
  legal,
}

/// El Comprobante de RIF del perfil activo, tal como lo imprime el SENIAT.
///
/// Todos los datos fiscales son nullable a proposito: `null` es "el padron
/// no lo tiene" y la vista lo escribe "No disponible". Un comprobante fiscal
/// con un dato inventado es peor que uno con un hueco.
///
/// Sin colecciones: freezed 3.2.5 no las soporta (CLAUDE.md, seccion 7).
@freezed
abstract class TaxIdReceipt with _$TaxIdReceipt {
  /// Crea el comprobante.
  const factory TaxIdReceipt({
    /// Persona o entidad.
    required TaxIdReceiptKind kind,

    /// Nombre o razon social.
    required String holderName,

    /// RIF formateado.
    required String taxId,

    /// `true` si es el expediente de quien inicio sesion: los endpoints de
    /// actualizacion solo escriben ese.
    required bool canUpdate,

    /// Fecha de emision, `dd/MM/yyyy`.
    String? issuedAt,

    /// Numero del comprobante. El backend no lo publica.
    String? receiptNumber,

    /// Domicilio fiscal completo.
    String? address,

    /// Actividad economica principal, `4719 — DESCRIPCION`.
    String? economicActivity,

    /// Cierre fiscal, `31/Diciembre`.
    String? fiscalYearEnd,

    /// `CONTRIBUYENTE ORDINARIO` o `CONTRIBUYENTE ESPECIAL`.
    String? contributorType,

    /// Clase de contribuyente del IVA. El backend no la publica.
    String? vatClass,

    /// Gerencia regional de adscripcion. El backend no la publica.
    String? regionalOffice,

    /// Cedula, solo persona natural.
    String? nationalId,

    /// Estado civil, solo persona natural. El backend no lo publica.
    String? maritalStatus,

    /// Fecha de nacimiento, solo persona natural. El backend no la publica.
    String? birthDate,

    /// Nacionalidad, solo persona natural. El backend no la publica.
    String? nationality,

    /// Tipo de sociedad, solo persona juridica. El backend no lo publica.
    String? companyType,

    /// Registro mercantil (oficina · numero), solo persona juridica.
    String? commercialRegistry,

    /// Fecha de inscripcion en el registro, solo persona juridica.
    String? registryDate,
  }) = _TaxIdReceipt;
}
```

- [ ] **Step 4: Agregar los comprobantes de demo**

En `lib/features/credentials/data/credentials_demo_source.dart`, agregar el import
`import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';` y, dentro de la
clase, antes de `personalCertificate`:

```dart
  /// Comprobante de RIF de la persona natural.
  ///
  /// Sus datos sin fuente en el backend (numero, clase IVA, estado civil,
  /// nacimiento, nacionalidad y gerencia) son tambien el relleno de `dev`
  /// para un perfil real.
  static const personalReceipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.natural,
    holderName: 'Mariana Salas',
    taxId: 'V-00.000.001',
    canUpdate: true,
    issuedAt: '12/03/2024',
    receiptNumber: 'RIF-PN-2026-001234',
    nationalId: 'V-00.000.001',
    contributorType: 'CONTRIBUYENTE ORDINARIO',
    vatClass: 'Contribuyente Ordinario del IVA',
    maritalStatus: 'Soltera',
    birthDate: '18/03/1989',
    nationality: 'Venezolana',
    fiscalYearEnd: '31/Diciembre',
    regionalOffice: 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CAPITAL',
    address: 'Caracas, Municipio Libertador',
    economicActivity:
        '4719 — Comercio al por menor en establecimientos no especializados',
  );

  /// Comprobante de RIF de la empresa vinculada de la demo.
  ///
  /// `canUpdate` es falso: la persona opera en nombre de la empresa, y los
  /// endpoints de actualizacion solo escriben el expediente propio. Sin clase
  /// IVA a proposito: asi la demo muestra un "No disponible".
  static const companyReceipt = TaxIdReceipt(
    kind: TaxIdReceiptKind.legal,
    holderName: 'Inversiones Orinoco Digital, C.A.',
    taxId: 'J-00000002-2',
    canUpdate: false,
    issuedAt: '10/03/2024',
    receiptNumber: 'RIF-PJ-2026-000842',
    companyType: 'Compañía Anónima (C.A.)',
    commercialRegistry: 'Tomo 45-A · Folio 122',
    registryDate: '12/11/2019',
    contributorType: 'CONTRIBUYENTE ORDINARIO',
    fiscalYearEnd: '31/Diciembre',
    regionalOffice: 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGIÓN CAPITAL',
    address: 'Av. Libertador, Torre Plaza, Piso 8, Caracas',
    economicActivity:
        '4651 — Comercio al por mayor de equipos tecnológicos y servicios '
        'digitales',
  );
```

- [ ] **Step 5: Crear el mapeo**

`lib/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart`:

```dart
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Tipo de contribuyente segun el `tipoContribuyente` de la sesion.
///
/// Solo los dos codigos que el catalogo nombra sin ambiguedad. El `12`
/// ("especiales/ordinarios") queda ausente: nadie tiene que figurar como
/// especial, ni como ordinario, sin serlo.
String? contributorTypeFor(String? regimeCode) =>
    switch (regimeCode?.trim()) {
      '00' => 'CONTRIBUYENTE ORDINARIO',
      '10' => 'CONTRIBUYENTE ESPECIAL',
      _ => null,
    };

/// Mapeo del perfil del padron al comprobante de RIF.
extension TaxpayerTaxIdReceiptMapper on TaxpayerProfileDto {
  /// Devuelve el [TaxIdReceipt] de este contribuyente.
  ///
  /// [regimeCode] es el `tipoContribuyente` de la sesion: el perfil del
  /// padron no lo trae. Los datos sin fuente en el backend se rellenan con la
  /// demo solo si [includePlaceholders], que el provider enciende en `dev`.
  /// Los que si tienen fuente —la actividad, el cierre— nunca se rellenan.
  TaxIdReceipt toTaxIdReceipt({
    required String? regimeCode,
    required bool canUpdate,
    required bool includePlaceholders,
  }) {
    final legal =
        personhoodFromCode(TaxpayerFormat.clean(personhood?.code)) ==
        Personhood.legal;
    final registry = legal ? commercialRegistry : firstPersonalSignature;
    final demo = legal
        ? CredentialsDemoSource.companyReceipt
        : CredentialsDemoSource.personalReceipt;
    String? placeholder(String? value) => includePlaceholders ? value : null;

    return TaxIdReceipt(
      kind: legal ? TaxIdReceiptKind.legal : TaxIdReceiptKind.natural,
      holderName: TaxpayerFormat.name(this),
      taxId: TaxpayerFormat.rif(rif),
      canUpdate: canUpdate,
      issuedAt: TaxpayerFormat.date(certificateIssuedOn),
      receiptNumber: placeholder(demo.receiptNumber),
      address: TaxpayerFormat.fullAddress(fiscalAddress),
      economicActivity: TaxpayerFormat.economicActivity(
        registry?.economicActivityCode,
        registry?.economicActivityDescription,
      ),
      fiscalYearEnd: TaxpayerFormat.fiscalYearEnd(fiscalYearEnd),
      contributorType: contributorTypeFor(regimeCode),
      vatClass: placeholder(demo.vatClass),
      regionalOffice: placeholder(demo.regionalOffice),
      nationalId: legal
          ? null
          : TaxpayerFormat.nationalId(nationalId, rif: rif),
      maritalStatus: legal ? null : placeholder(demo.maritalStatus),
      birthDate: legal ? null : placeholder(demo.birthDate),
      nationality: legal ? null : placeholder(demo.nationality),
      companyType: legal ? placeholder(demo.companyType) : null,
      commercialRegistry: legal ? _registry() : null,
      registryDate: legal
          ? TaxpayerFormat.date(commercialRegistry?.registrationDate)
          : null,
    );
  }

  String? _registry() {
    final parts = [
      TaxpayerFormat.clean(commercialRegistry?.registryOffice),
      TaxpayerFormat.clean(commercialRegistry?.documentNumber),
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
```

- [ ] **Step 6: Agregar el método al repositorio**

En `lib/features/credentials/domain/credentials_repository.dart`, agregar el import
`import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';` y, después de
`taxIdCard`:

```dart
  /// Comprobante de RIF del perfil.
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile);
```

En `lib/features/credentials/data/credentials_repository_impl.dart`, agregar los imports
`import 'package:seniat/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart';` y
`import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';`.

En `DemoCredentialsRepository`, después de `taxIdCard`:

```dart
  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    await Future<void>.delayed(latency);

    return switch (profile) {
      PersonalProfile() => const Success(
        CredentialsDemoSource.personalReceipt,
      ),
      CompanyProfileSelection(:final rif) =>
        rif == knownCompanyRif
            ? const Success(CredentialsDemoSource.companyReceipt)
            : const Error(_unknownCompany),
    };
  }
```

En `CredentialsRepositoryImpl`, después de `taxIdCard`:

```dart
  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    final identity = _identity;
    if (identity == null && !_demoWithoutIdentity) {
      return const Error(_unavailable);
    }
    if (identity == null || !_isOwn(profile, identity)) {
      return _demo.taxIdReceipt(profile);
    }

    // Propio: es el unico expediente que los endpoints `me` pueden escribir.
    return switch (await _source.me()) {
      Success(:final value) => Success(
        value.toTaxIdReceipt(
          regimeCode: identity.regimeCode,
          canUpdate: true,
          includePlaceholders: _includePlaceholders,
        ),
      ),
      Error(:final failure) => Error<TaxIdReceipt>(failure),
    };
  }
```

- [ ] **Step 7: Agregar el notifier**

En `lib/features/credentials/presentation/credentials_notifier.dart`, agregar el import
`import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';` y, después de
`TaxIdCardNotifier`:

```dart
/// Comprobante de RIF del perfil activo.
@Riverpod(retry: _noAutoRetry)
class TaxIdReceiptNotifier extends _$TaxIdReceiptNotifier {
  /// Carga el comprobante del perfil activo.
  @override
  Future<TaxIdReceipt> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(credentialsRepositoryProvider);

    return switch (await repository.taxIdReceipt(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
```

- [ ] **Step 8: Regenerar el código y correr los tests**

Run: `make gen && fvm flutter test test/features/credentials/`
Expected: PASS, todos los tests de credenciales.

- [ ] **Step 9: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add lib/features/credentials test/features/credentials
git commit -m "feat(credentials): add TaxIdReceipt mapped from the registry

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: Pantalla del comprobante y retiro de la tarjeta

**Files:**
- Create: `lib/features/credentials/presentation/widgets/tax_id_document.dart`
- Create: `lib/features/credentials/presentation/screens/tax_id_receipt_screen.dart`
- Delete: `lib/features/credentials/presentation/screens/tax_id_card_screen.dart`
- Delete: `lib/features/credentials/data/taxpayer_tax_id_mapper.dart`
- Modify: `lib/features/credentials/domain/entities/credentials.dart` (sacar `TaxIdCard`)
- Modify: `lib/features/credentials/data/credentials_demo_source.dart` (sacar `personalTaxId` y `companyTaxId`)
- Modify: `lib/features/credentials/domain/credentials_repository.dart` (sacar `taxIdCard`)
- Modify: `lib/features/credentials/data/credentials_repository_impl.dart` (sacar `taxIdCard` de las dos clases)
- Modify: `lib/features/credentials/presentation/credentials_notifier.dart` (sacar `TaxIdCardNotifier`)
- Modify: `lib/core/router/credentials_routes.dart`
- Modify: `docs/features/credentials.md`
- Test: `test/features/credentials/presentation/credentials_screens_test.dart`
- Test: `test/features/credentials/data/credentials_repository_impl_test.dart`

**Interfaces:**
- Consumes (Task 2): `TaxIdReceipt`, `TaxIdReceiptKind`, `taxIdReceiptProvider` y
  `CredentialsDemoSource.personalReceipt/companyReceipt`.
- Produces:
  - `TaxIdDocument({required TaxIdReceipt receipt})`.
  - `const taxIdReceiptUnavailable = 'No disponible'`.
  - `TaxIdReceiptScreen({VoidCallback? onBack, Future<bool?> Function()? onUpdate})`.
  - Las keys `tax_id_document`, `tax_id_update_button`, `tax_id_download_button`,
    `tax_id_update_notice` y `tax_id_retry_button`.

- [ ] **Step 1: Escribir los tests que fallan**

En `test/features/credentials/presentation/credentials_screens_test.dart`:

1. Reemplazar el import de `tax_id_card_screen.dart` por:

```dart
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';
import 'package:seniat/features/credentials/domain/entities/credentials.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';
import 'package:seniat/features/credentials/presentation/widgets/tax_id_document.dart';
```

y borrar los imports que queden sin uso (`app_card.dart`, `app_logo.dart`, `app_spacing.dart`), si
el analizador lo pide.

2. Agregar a `pumpScreen` un parámetro `CredentialsRepository? repository` y usarlo en el override:
`credentialsRepositoryProvider.overrideWithValue(repository ?? const DemoCredentialsRepository(latency: Duration.zero)),`.

3. Antes de `void main()`, agregar:

```dart
/// Cuenta las cargas del comprobante y puede fallar a pedido.
class _CountingRepository implements CredentialsRepository {
  int receiptCalls = 0;
  Failure? failure;

  static const _demo = DemoCredentialsRepository(latency: Duration.zero);

  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    receiptCalls++;
    final failure = this.failure;
    if (failure != null) return Error(failure);
    return _demo.taxIdReceipt(profile);
  }

  @override
  Future<Result<ElectronicCertificate>> certificate(ActiveProfile profile) =>
      _demo.certificate(profile);
}
```

4. Reemplazar el `group('TaxIdCardScreen', ...)` entero por:

```dart
  group('TaxIdReceiptScreen', () {
    testWidgets('en personal: titulo, comprobante y datos de la persona', (
      tester,
    ) async {
      await pumpScreen(tester, const TaxIdReceiptScreen());

      expect(find.text('Datos personales y RIF'), findsOneWidget);
      expect(find.text('COMPROBANTE DE RIF'), findsOneWidget);
      expect(find.text('REGISTRO DE INFORMACIÓN FISCAL'), findsOneWidget);
      expect(find.text('Mariana Salas'), findsOneWidget);
      expect(find.text('CÉDULA DE IDENTIDAD'), findsOneWidget);
      expect(find.text('Soltera'), findsOneWidget);
      expect(find.byKey(const Key('tax_id_update_notice')), findsNothing);
    });

    testWidgets('el RIF es el dato del bloque principal', (tester) async {
      await pumpScreen(tester, const TaxIdReceiptScreen());

      final rif = find.descendant(
        of: find.byKey(const Key('tax_id_document_registry')),
        matching: find.text('V-00.000.001'),
      );
      expect(rif, findsOneWidget);
    });

    testWidgets('respeta el orden del documento', (tester) async {
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        surfaceSize: const Size(400, 2400),
      );

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final order = [
        top('COMPROBANTE DE RIF'),
        top('REGISTRO DE INFORMACIÓN FISCAL'),
        top('CÉDULA DE IDENTIDAD'),
        top('GERENCIA REGIONAL'),
        top('Domicilio fiscal'),
        top('Actividad económica principal (CIIU)'),
        top('Nota de autenticidad'),
        top('RIF Digital'),
      ];
      expect(order, [...order]..sort());
    });

    testWidgets('en empresa vinculada: datos de la empresa y sin actualizar', (
      tester,
    ) async {
      var opened = 0;
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(
          onUpdate: () async {
            opened++;
            return null;
          },
        ),
        profile: const CompanyProfileSelection(_companyRif),
      );

      expect(find.text('Datos de la empresa y RIF'), findsOneWidget);
      expect(find.text('TIPO DE SOCIEDAD'), findsOneWidget);
      // La clase IVA de la empresa de demo no existe: se dice, no se inventa.
      expect(find.text(taxIdReceiptUnavailable), findsOneWidget);
      expect(find.byKey(const Key('tax_id_update_notice')), findsOneWidget);

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();
      expect(opened, 0);
    });

    testWidgets('al volver de actualizar con exito, recarga', (tester) async {
      final repository = _CountingRepository();
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(onUpdate: () async => true),
        repository: repository,
      );
      expect(repository.receiptCalls, 1);

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();

      expect(repository.receiptCalls, 2);
    });

    testWidgets('al volver sin cambios, no recarga', (tester) async {
      final repository = _CountingRepository();
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(onUpdate: () async => null),
        repository: repository,
      );

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();

      expect(repository.receiptCalls, 1);
    });

    testWidgets('descargar avisa que el PDF todavia no esta', (tester) async {
      await pumpScreen(tester, const TaxIdReceiptScreen());

      await tester.tap(find.byKey(const Key('tax_id_download_button')));
      await tester.pump();

      expect(find.textContaining('próximamente'), findsOneWidget);
    });

    testWidgets('un error ofrece reintentar', (tester) async {
      final repository = _CountingRepository()
        ..failure = const NetworkFailure();
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        repository: repository,
      );

      expect(
        find.text('No fue posible cargar la información del RIF.'),
        findsOneWidget,
      );

      repository.failure = null;
      await tester.tap(find.byKey(const Key('tax_id_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('COMPROBANTE DE RIF'), findsOneWidget);
    });
  });

  group('TaxIdDocument', () {
    testWidgets('lo que falta dice No disponible', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: TaxIdDocument(
                receipt: TaxIdReceipt(
                  kind: TaxIdReceiptKind.natural,
                  holderName: 'PERSONA',
                  taxId: 'V-00000001-9',
                  canUpdate: true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Fecha de emisión: No disponible'), findsOneWidget);
      expect(find.text('Nro.: No disponible'), findsOneWidget);
      // Ocho datos fiscales, domicilio y actividad.
      expect(find.text(taxIdReceiptUnavailable), findsNWidgets(10));
    });
  });
```

5. En el `group('responsive', ...)`, reemplazar el mapa `cases` y el loop por:

```dart
    const cases = <String, (Widget, ActiveProfile)>{
      'Comprobante personal': (TaxIdReceiptScreen(), PersonalProfile()),
      'Comprobante de empresa': (
        TaxIdReceiptScreen(),
        CompanyProfileSelection(_companyRif),
      ),
      'CertificateScreen': (CertificateScreen(), PersonalProfile()),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value.$1,
          profile: entry.value.$2,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }
```

6. En `test/features/credentials/data/credentials_repository_impl_test.dart`:
   - Borrar los grupos `'RIF digital'` y `'estado por vencimiento'`.
   - En `'CredentialsRepositoryImpl'`, borrar los tests que llaman a `taxIdCard`:
     `'persona natural: su RIF real, con cedula'`,
     `'empresa en su propio perfil: RIF real, registro No registrado'`,
     `'en dev la actividad se rellena'`, `'la empresa de demo de una persona sigue en demo'` y
     `'sin identidad delega en la demo'`.
   - En `'con sesion pero sin identidad, error y no la demo'`, cambiar `repo.taxIdCard(...)` por
     `repo.taxIdReceipt(...)`.
   - Borrar el import de `taxpayer_tax_id_mapper.dart`.
   - Agregar al grupo `'comprobante de RIF'`:

```dart
    test('sin identidad delega en la demo', () async {
      final receipt = (await repo(
        null,
      ).taxIdReceipt(const PersonalProfile()) as Success<TaxIdReceipt>).value;

      expect(receipt.holderName, 'Mariana Salas');
      verifyNever(source.me);
    });
```

- [ ] **Step 2: Correr los tests y verificar que fallan**

Run: `fvm flutter test test/features/credentials/`
Expected: FAIL. No compila porque no existen `TaxIdReceiptScreen` ni `TaxIdDocument`.

- [ ] **Step 3: Crear el documento**

`lib/features/credentials/presentation/widgets/tax_id_document.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_logo.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Texto de un dato que el padron no trae.
const taxIdReceiptUnavailable = 'No disponible';

const _institution =
    'Servicio Nacional Integrado de Administración Aduanera y Tributaria';

/// El Comprobante de RIF como documento institucional.
///
/// Es **solo el documento**: sin botones ni controles, para poder reusarlo
/// tal cual el dia que exista la descarga en PDF. El orden de las secciones
/// es obligatorio (MD de Perfil, seccion 10) y no se reorganiza como tablero:
/// identidad SENIAT, comprobante, bloque del RIF, datos fiscales, domicilio,
/// actividad, autenticidad y pie.
class TaxIdDocument extends StatelessWidget {
  /// Crea el documento.
  const TaxIdDocument({required this.receipt, super.key});

  /// Comprobante a mostrar.
  final TaxIdReceipt receipt;

  List<({String label, String? value})> get _fields => switch (receipt.kind) {
    TaxIdReceiptKind.natural => [
      (label: 'Cédula de identidad', value: receipt.nationalId),
      (label: 'Tipo de contribuyente', value: receipt.contributorType),
      (label: 'Clase IVA', value: receipt.vatClass),
      (label: 'Estado civil', value: receipt.maritalStatus),
      (label: 'Fecha de nacimiento', value: receipt.birthDate),
      (label: 'Nacionalidad', value: receipt.nationality),
      (label: 'Cierre fiscal', value: receipt.fiscalYearEnd),
      (label: 'Gerencia regional', value: receipt.regionalOffice),
    ],
    TaxIdReceiptKind.legal => [
      (label: 'Tipo de sociedad', value: receipt.companyType),
      (label: 'Registro mercantil', value: receipt.commercialRegistry),
      (label: 'Fecha de registro', value: receipt.registryDate),
      (label: 'Tipo de contribuyente', value: receipt.contributorType),
      (label: 'Clase IVA', value: receipt.vatClass),
      (label: 'Cierre fiscal', value: receipt.fiscalYearEnd),
      (label: 'Gerencia regional', value: receipt.regionalOffice),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('tax_id_document'),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Masthead(receipt: receipt),
            const SizedBox(height: AppSpacing.md),
            _RegistryBlock(receipt: receipt),
            const SizedBox(height: AppSpacing.md),
            _FieldGrid(fields: _fields),
            _Section(title: 'Domicilio fiscal', value: receipt.address),
            _Section(
              title: 'Actividad económica principal (CIIU)',
              value: receipt.economicActivity,
            ),
            const _Rule(),
            _Authenticity(receiptNumber: receipt.receiptNumber),
            const _Rule(),
            const _Footer(),
          ],
        ),
      ),
    );
  }
}

/// Separador horizontal entre secciones del documento.
class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Divider(height: 1, thickness: 1, color: AppColors.border),
  );
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.receipt});

  final TaxIdReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secondary = text.labelSmall?.copyWith(
      color: AppColors.textSecondary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // El logo del asset es blanco: va sobre azul marino, igual que
            // en la franja de la tarjeta anterior. Sobre el blanco del
            // documento no se veria.
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: AppLogo(width: 88),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                _institution,
                style: secondary?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'COMPROBANTE DE RIF',
          style: text.titleSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Fecha de emisión: ${receipt.issuedAt ?? taxIdReceiptUnavailable}',
          style: secondary,
        ),
        Text(
          'Nro.: ${receipt.receiptNumber ?? taxIdReceiptUnavailable}',
          style: secondary,
        ),
      ],
    );
  }
}

class _RegistryBlock extends StatelessWidget {
  const _RegistryBlock({required this.receipt});

  final TaxIdReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return DecoratedBox(
      key: const Key('tax_id_document_registry'),
      decoration: BoxDecoration(
        color: AppColors.infoSurface,
        border: Border.all(color: AppColors.infoBorder),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          children: [
            Text(
              'REGISTRO DE INFORMACIÓN FISCAL',
              textAlign: TextAlign.center,
              style: text.labelSmall?.copyWith(
                color: AppColors.blue,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              receipt.taxId,
              textAlign: TextAlign.center,
              style: text.headlineSmall?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              receipt.holderName,
              textAlign: TextAlign.center,
              style: text.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pares etiqueta / valor en dos columnas, o en una si no entran.
///
/// Pasa a una columna antes que achicar la letra: en 320px o con tipografia
/// grande, dos columnas dejarian cada valor en tres renglones.
class _FieldGrid extends StatelessWidget {
  const _FieldGrid({required this.fields});

  final List<({String label, String? value})> fields;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 280 && scale <= 1.3;
        const gap = AppSpacing.md;
        final width = twoColumns
            ? (constraints.maxWidth - gap) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: AppSpacing.sm,
          children: [
            for (final field in fields)
              SizedBox(
                width: width,
                child: _LabeledValue(label: field.label, value: field.value),
              ),
          ],
        );
      },
    );
  }
}

class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: text.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value ?? taxIdReceiptUnavailable,
          style: text.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Seccion a todo el ancho, con separador arriba. El valor no se trunca.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.value});

  final String title;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Rule(),
        Text(
          title,
          style: text.labelLarge?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value ?? taxIdReceiptUnavailable,
          style: text.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// QR demostrativo y nota de autenticidad. El QR va arriba si no entra al
/// costado.
class _Authenticity extends StatelessWidget {
  const _Authenticity({required this.receiptNumber});

  final String? receiptNumber;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(1);

    const qr = SizedBox.square(
      dimension: 88,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
        child: Icon(
          Icons.qr_code_2_rounded,
          size: 72,
          color: AppColors.navy,
          semanticLabel: 'Código QR demostrativo',
        ),
      ),
    );
    final note = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nota de autenticidad',
          style: text.labelLarge?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Este comprobante es un documento informativo. Su validez puede '
          'ser verificada mediante el código QR o consultando el RIF en los '
          'servicios oficiales del SENIAT.',
          style: text.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'QR demostrativo · ${receiptNumber ?? taxIdReceiptUnavailable}',
          style: text.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 280 && scale <= 1.3) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              qr,
              const SizedBox(width: AppSpacing.md),
              Expanded(child: note),
            ],
          );
        }
        return Column(
          children: [qr, const SizedBox(height: AppSpacing.sm), note],
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          _institution,
          textAlign: TextAlign.center,
          style: text.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'RIF Digital',
          style: text.labelSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 4: Crear la pantalla**

`lib/features/credentials/presentation/screens/tax_id_receipt_screen.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/credentials/presentation/credentials_notifier.dart';
import 'package:seniat/features/credentials/presentation/widgets/tax_id_document.dart';

/// Datos personales y RIF: el Comprobante de RIF del perfil activo.
///
/// Arriba van los controles de la app (volver, Actualizar RIF y Descargar) y
/// debajo el documento, que es lo unico que iria a un PDF. El titulo dice de
/// quien es: "Datos de la empresa y RIF" operando como empresa.
///
/// "Actualizar RIF" se deshabilita, con una nota, cuando el comprobante no es
/// del expediente propio: los endpoints de actualizacion solo escriben el de
/// quien inicio sesion.
class TaxIdReceiptScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const TaxIdReceiptScreen({super.key, this.onBack, this.onUpdate});

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Abre el asistente. Devuelve `true` si se guardo algo, y entonces el
  /// comprobante se recarga.
  final Future<bool?> Function()? onUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(activeProfileProvider);
    final receipt = ref.watch(taxIdReceiptProvider);
    final loaded = receipt.value;
    final onUpdate = this.onUpdate;

    Future<void> update() async {
      final updated = await onUpdate?.call();
      if (updated == true && context.mounted) {
        ref.invalidate(taxIdReceiptProvider);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            title: profile is PersonalProfile
                ? 'Datos personales y RIF'
                : 'Datos de la empresa y RIF',
            onBack: onBack,
          ),
          _ActionBar(
            onUpdate: loaded != null && loaded.canUpdate && onUpdate != null
                ? () => unawaited(update())
                : null,
            onDownload: loaded == null ? null : () => _downloadNotice(context),
            showUpdateNotice: loaded != null && !loaded.canUpdate,
          ),
          Expanded(
            child: switch (receipt) {
              AsyncLoading() => const _LoadingView(),
              AsyncError(:final error) => _ErrorView(failure: failureOf(error)),
              AsyncData(:final value) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [TaxIdDocument(receipt: value)],
              ),
            },
          ),
        ],
      ),
    );
  }

  static void _downloadNotice(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'La descarga del comprobante en PDF estará disponible próximamente.',
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.onUpdate,
    required this.onDownload,
    required this.showUpdateNotice,
  });

  final VoidCallback? onUpdate;
  final VoidCallback? onDownload;
  final bool showUpdateNotice;

  @override
  Widget build(BuildContext context) {
    // Con tipografia grande los dos botones no entran lado a lado.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final update = AppButton.primary(
      key: const Key('tax_id_update_button'),
      label: 'Actualizar RIF',
      icon: Icons.edit_outlined,
      onPressed: onUpdate,
    );
    final download = AppButton.secondary(
      key: const Key('tax_id_download_button'),
      label: 'Descargar',
      icon: Icons.download_rounded,
      onPressed: onDownload,
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stacked) ...[
              update,
              const SizedBox(height: AppSpacing.xs),
              download,
            ] else
              Row(
                children: [
                  Expanded(child: update),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: download),
                ],
              ),
            if (showUpdateNotice) ...[
              const SizedBox(height: AppSpacing.xs),
              const InfoBanner.info(
                key: Key('tax_id_update_notice'),
                message:
                    'La actualización de los datos de la empresa se realiza '
                    'desde su propia cuenta.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Cargando información del RIF…',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          EmptyStateView(
            icon: Icons.cloud_off_rounded,
            iconColor: AppColors.error,
            title: 'No fue posible cargar la información del RIF.',
            message: failure.message,
          ),
          AppButton.primary(
            key: const Key('tax_id_retry_button'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(taxIdReceiptProvider),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Cambiar la ruta y retirar la tarjeta**

En `lib/core/router/credentials_routes.dart`, reemplazar el import de `tax_id_card_screen.dart` por
el de `tax_id_receipt_screen.dart`, cambiar el comentario de `taxId` a
`/// Comprobante de RIF ("Datos personales y RIF").` y el builder por:

```dart
      builder: (context, state) =>
          TaxIdReceiptScreen(onBack: context.canPop() ? context.pop : null),
```

En este paso `onUpdate` queda sin conectar y el botón se ve deshabilitado. Se conecta en la Task 7.

Borrar los archivos y las piezas viejas:

```bash
git rm lib/features/credentials/presentation/screens/tax_id_card_screen.dart \
       lib/features/credentials/data/taxpayer_tax_id_mapper.dart
```

- En `credentials.dart`: borrar la clase `TaxIdCard` y su dartdoc. Quedan `CredentialStatus`,
  `CertificateUse` y `ElectronicCertificate`.
- En `credentials_demo_source.dart`: borrar `personalTaxId` y `companyTaxId`.
- En `credentials_repository.dart`: borrar `taxIdCard` y actualizar el dartdoc ("El comprobante
  propio sale de ...").
- En `credentials_repository_impl.dart`: borrar `taxIdCard` de las dos clases y el import de
  `taxpayer_tax_id_mapper.dart`.
- En `credentials_notifier.dart`: borrar `TaxIdCardNotifier`.

- [ ] **Step 6: Regenerar el código y correr los tests**

Run: `make gen && fvm flutter test test/features/credentials/ test/core/router/`
Expected: PASS. Si un test de `test/core/router/` buscaba el texto "Mi RIF digital", se cambia por
"Datos personales y RIF".

- [ ] **Step 7: Actualizar `docs/features/credentials.md`**

- Primer párrafo: decir que el RIF se muestra como **Comprobante de RIF** (demo
  `App SENIAT PN y PJ (Actualización)`, `RIFDocument`) y que es la pantalla de "Datos personales
  y RIF".
- En la tabla "Qué sale de dónde": cambiar `taxIdCard` por `taxIdReceipt` y agregar la columna
  `canUpdate` (`true` en el perfil propio, `false` en otra empresa).
- En "Modelo de datos": reemplazar `TaxIdCard` por `TaxIdReceipt`. Agregar la tabla de fuentes de
  la sección 3.2 de la spec, el mapeo `taxpayer_tax_id_receipt_mapper.dart`,
  `contributorTypeFor` y el "No disponible" para los datos sin fuente.
- En "Estados": cambiar `taxIdCardProvider` por `taxIdReceiptProvider`.
- Nueva sección "Decisiones": la vigencia y "Renovar RIF" se retiraron porque no están en la
  demo. Descargar muestra un aviso porque el PDF no está implementado y `TaxIdDocument` queda
  listo para él. El logo es blanco y por eso va sobre azul marino.

- [ ] **Step 8: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add -A lib/features/credentials lib/core/router/credentials_routes.dart test/features/credentials test/core/router docs/features/credentials.md
git commit -m "feat(credentials): show the RIF as the institutional receipt

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 9: Cierre de fase 1**

Run: `make ci`
Expected: formato sin cambios, `No issues found!` y `All tests passed!`.
Pegar la salida real y **parar a esperar el visto bueno** antes de la fase 2.

---

## Fase 2 — Campos de domicilio compartidos

### Task 4: `FiscalAddressFields` en `core`, `FiscalAddress.sameAs` y OTP sin paso

**Files:**
- Move: `lib/features/onboarding/presentation/widgets/catalog_select_field.dart` → `lib/core/widgets/catalog_select_field.dart`
- Create: `lib/core/widgets/fiscal_address_fields.dart`
- Modify: `lib/features/onboarding/presentation/screens/address_form_screen.dart`
- Modify: `lib/core/taxpayer/fiscal_address.dart`
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
- Test: `test/core/widgets/fiscal_address_fields_test.dart`
- Test: `test/core/taxpayer/fiscal_address_test.dart`
- Test: `test/features/onboarding/presentation/onboarding_screens_test.dart`

**Interfaces:**
- Produces:
  - `FiscalAddressFields({required FiscalAddress initial, required AddressCatalogRepository catalogs, required ValueChanged<FiscalAddress> onChanged, bool enabled = true})`.
    Avisa por `onChanged` en el primer frame, con los rótulos ya normalizados, y en cada cambio.
    Se valida con el `Form` del padre.
  - `FiscalAddress.sameAs(FiscalAddress other) → bool`.
  - `OtpVerificationScreen(showsStep: bool = true)`.
  - Las keys `address_select_<campo>` y `address_field_<campo>` no cambian.

- [ ] **Step 1: Escribir los tests que fallan**

Agregar a `test/core/taxpayer/fiscal_address_test.dart`, dentro de `main()`:

```dart
  group('sameAs', () {
    const base = FiscalAddress(
      state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
      parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
      roadType: CatalogOption(code: '01', label: 'CALLE'),
      roadName: '9 CORTA',
      premisesType: CatalogOption.premisesNotApplicable,
    );

    test('mismos codigos con otros rotulos: es el mismo domicilio', () {
      final relabeled = base.copyWith(
        parish: const CatalogOption(code: '10', label: 'PARROQUIA 01'),
        roadName: ' 9 corta ',
      );

      expect(base.sameAs(relabeled), isTrue);
    });

    test('otro codigo o otro texto: es otro domicilio', () {
      expect(
        base.sameAs(
          base.copyWith(
            parish: const CatalogOption(code: '11', label: 'LA CANDELARIA'),
          ),
        ),
        isFalse,
      );
      expect(base.sameAs(base.copyWith(roadName: '10 CORTA')), isFalse);
    });

    test('sin local, el nombre del local no cuenta', () {
      expect(base.sameAs(base.copyWith(premisesName: 'PISO 4')), isTrue);
    });
  });
```

(Si el archivo no importa `catalog_option.dart`, agregar el import.)

Crear `test/core/widgets/fiscal_address_fields_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';

import '../../support/fake_address_catalogs.dart';

const _initial = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1001', label: '1001'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'LOS JARDINES',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: '9 CORTA',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'NRO 278',
  premisesType: CatalogOption.premisesNotApplicable,
);

Future<List<FiscalAddress>> _pump(
  WidgetTester tester, {
  bool enabled = true,
}) async {
  final changes = <FiscalAddress>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Form(
            child: FiscalAddressFields(
              initial: _initial,
              catalogs: FakeAddressCatalogs(),
              enabled: enabled,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return changes;
}

void main() {
  testWidgets('avisa el domicilio inicial con los rotulos del catalogo', (
    tester,
  ) async {
    final changes = await _pump(tester);

    expect(changes, isNotEmpty);
    // La parroquia 10 del catalogo se llama distinto que en el padron.
    expect(changes.last.parish?.label, 'PARROQUIA 01');
    expect(changes.last.sameAs(_initial), isTrue);
  });

  testWidgets('escribir un campo avisa el domicilio nuevo', (tester) async {
    final changes = await _pump(tester);

    final road = find.descendant(
      of: find.byKey(const Key('address_field_roadName')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(road);
    await tester.enterText(road, '10 CORTA');
    await tester.pump();

    expect(changes.last.roadName, '10 CORTA');
  });

  testWidgets('deshabilitado no deja elegir ni escribir', (tester) async {
    await _pump(tester, enabled: false);

    final selects = tester.widgetList<CatalogSelectField>(
      find.byType(CatalogSelectField),
    );
    expect(selects.every((select) => select.onChanged == null), isTrue);
    final fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    expect(fields.every((field) => !field.enabled), isTrue);
  });
}
```

Agregar al `group('OtpVerificationScreen', ...)` de
`test/features/onboarding/presentation/onboarding_screens_test.dart`:

```dart
    testWidgets('fuera del onboarding no muestra el paso', (tester) async {
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.email,
          destination: 'persona@ejemplo.test',
          showsStep: false,
          onVerified: () async => null,
        ),
      );

      expect(find.textContaining('Paso'), findsNothing);
    });
```

- [ ] **Step 2: Correr los tests y verificar que fallan**

Run: `fvm flutter test test/core/taxpayer/fiscal_address_test.dart test/core/widgets/fiscal_address_fields_test.dart test/features/onboarding/presentation/onboarding_screens_test.dart`
Expected: FAIL. No compila porque no existen `sameAs`, `FiscalAddressFields` ni `showsStep`.

- [ ] **Step 3: Mover `CatalogSelectField`**

```bash
git mv lib/features/onboarding/presentation/widgets/catalog_select_field.dart lib/core/widgets/catalog_select_field.dart
```

No tiene `part`, así que no hay generados que borrar. Arreglar el import en
`address_form_screen.dart`, que se reescribe en el Step 5.

- [ ] **Step 4: Crear `FiscalAddressFields`**

`lib/core/widgets/fiscal_address_fields.dart`. Es el cuerpo del formulario de
`AddressFormScreen` movido sin cambiar la lógica, más el aviso por `onChanged` y el `enabled`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';

/// Los campos del domicilio fiscal con los catalogos del padron.
///
/// Lo usan el paso 7 del onboarding, la edicion del domicilio desde Perfil y
/// el asistente "Actualizar RIF": por eso vive en `core`.
///
/// La geografia es una cascada —estado, municipio, parroquia, ciudad— y el
/// codigo postal cuelga del estado, porque es lo unico por lo que el padron
/// filtra las zonas. Cambiar un nivel vacia todo lo que depende de el: una
/// parroquia de otro municipio es una direccion que el backend no rechaza y
/// que nadie puede encontrar.
///
/// No tiene `Form` propio: sus campos validan con el del padre. Avisa el
/// domicilio por [onChanged] en el primer frame —con los rotulos ya tomados
/// del catalogo— y en cada cambio. Recibe el repositorio por constructor y
/// lleva el estado de cada selector el mismo: asi se monta en un test sin
/// `ProviderScope`, y el reintento es un boton y no el de Riverpod.
class FiscalAddressFields extends StatefulWidget {
  /// Crea los campos.
  const FiscalAddressFields({
    required this.initial,
    required this.catalogs,
    required this.onChanged,
    super.key,
    this.enabled = true,
  });

  /// Valores iniciales. Se leen una sola vez, al montarse.
  final FiscalAddress initial;

  /// Fuente de los catalogos.
  final AddressCatalogRepository catalogs;

  /// Recibe el domicilio cada vez que cambia.
  final ValueChanged<FiscalAddress> onChanged;

  /// `false` deja los campos a la vista pero sin edicion.
  final bool enabled;

  @override
  State<FiscalAddressFields> createState() => _FiscalAddressFieldsState();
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
  // El padron no tiene columna de piso: va dentro del nombre del local, igual
  // que en el ejemplo del propio backend ("PISO 4").
  premisesName(
    'Número o nombre del local',
    isRequired: true,
    hint: 'Ej. Piso 4, oficina 8-B',
  ),
  reference(
    'Punto de referencia',
    hint: 'Ej. Frente al parque, al lado del banco',
  );

  const _Text(this.label, {this.isRequired = false, this.hint});

  final String label;
  final bool isRequired;
  final String? hint;
}

class _FiscalAddressFieldsState extends State<FiscalAddressFields> {
  final Map<_Select, _Slot> _slots = {
    for (final select in _Select.values) select: _Slot(),
  };
  late final Map<_Text, TextEditingController> _texts = {
    _Text.sectorName: TextEditingController(text: widget.initial.sectorName),
    _Text.roadName: TextEditingController(text: widget.initial.roadName),
    _Text.buildingName: TextEditingController(
      text: widget.initial.buildingName,
    ),
    _Text.premisesName: TextEditingController(
      text: widget.initial.premisesName,
    ),
    _Text.reference: TextEditingController(text: widget.initial.reference),
  };

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _slots[_Select.state]!.value = initial.state;
    _slots[_Select.municipality]!.value = initial.municipality;
    _slots[_Select.parish]!.value = initial.parish;
    _slots[_Select.city]!.value = initial.city;
    _slots[_Select.postalZone]!.value = initial.postalZone;
    _slots[_Select.sectorType]!.value = initial.sectorType;
    _slots[_Select.roadType]!.value = initial.roadType;
    _slots[_Select.buildingType]!.value = initial.buildingType;
    _slots[_Select.premisesType]!.value = initial.premisesType;

    for (final controller in _texts.values) {
      controller.addListener(_notify);
    }

    // Se pide todo lo que ya tiene sus padres elegidos: los cinco planos
    // siempre, y la geografia hasta donde llegue lo que venia elegido.
    for (final select in _Select.values) {
      unawaited(_load(select));
    }

    // El padre arranca con el domicilio que armaria este widget, y no con el
    // que recibio: sin local, por ejemplo, el nombre del local no viaja.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notify();
    });
  }

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _code(_Select select) => _slots[select]!.value?.code;

  /// `true` si los padres de [select] estan elegidos.
  bool _canRequest(_Select select) {
    final state = _code(_Select.state);
    final municipality = _code(_Select.municipality);
    return switch (select) {
      _Select.municipality || _Select.postalZone => state != null,
      _Select.parish => state != null && municipality != null,
      _Select.city =>
        state != null && municipality != null && _code(_Select.parish) != null,
      _ => true,
    };
  }

  /// La consulta de [select]. Solo se llama si [_canRequest].
  Future<Result<List<CatalogOption>>> _request(_Select select) {
    final catalogs = widget.catalogs;
    final state = _code(_Select.state) ?? '';
    final municipality = _code(_Select.municipality) ?? '';
    final parish = _code(_Select.parish) ?? '';
    return switch (select) {
      _Select.state => catalogs.states(),
      _Select.municipality => catalogs.municipalities(state: state),
      _Select.parish => catalogs.parishes(
        state: state,
        municipality: municipality,
      ),
      _Select.city => catalogs.cities(
        state: state,
        municipality: municipality,
        parish: parish,
      ),
      _Select.postalZone => catalogs.postalZones(state: state),
      _Select.sectorType => catalogs.sectorTypes(),
      _Select.roadType => catalogs.roadTypes(),
      _Select.buildingType => catalogs.buildingTypes(),
      _Select.premisesType => catalogs.premisesTypes(),
    };
  }

  Future<void> _load(_Select select) async {
    if (!_canRequest(select)) return;
    final slot = _slots[select]!;
    final generation = slot.generation;
    final request = _request(select);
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
          // El valor que precarga Perfil trae el texto de la fila del padron,
          // que no tiene por que ser el del catalogo. Se toma la opcion real
          // para que la revision muestre lo mismo que el selector.
          final code = slot.value?.code;
          for (final option in value) {
            if (option.code == code) slot.value = option;
          }
        case Error(:final failure):
          slot.error = failure.message;
      }
    });
    _notify();
  }

  void _choose(_Select select, CatalogOption option) {
    if (_slots[select]!.value == option) return;
    setState(() {
      _slots[select]!.value = option;
      for (final dependent in select.dependents) {
        _slots[dependent]!.reset();
      }
    });
    _notify();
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

  FiscalAddress _current() => FiscalAddress(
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
    reference: _text(_Text.reference),
  );

  void _notify() => widget.onChanged(_current());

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
        onChanged: widget.enabled && _canRequest(select)
            ? (option) => _choose(select, option)
            : null,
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
      enabled: widget.enabled,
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
    return Column(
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
        _field(_Text.reference),
      ],
    );
  }
}
```

- [ ] **Step 5: Reescribir `AddressFormScreen` sobre el widget**

Reemplazar el contenido de `lib/features/onboarding/presentation/screens/address_form_screen.dart`
por:

```dart
import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Paso 7: completar el domicilio fiscal con los catalogos del padron. Perfil
/// usa el mismo formulario para editar el domicilio registrado.
///
/// Los campos y su cascada viven en [FiscalAddressFields], que comparte con
/// el asistente "Actualizar RIF". Esta pantalla pone el encabezado, el `Form`
/// que los valida y el boton.
class AddressFormScreen extends StatefulWidget {
  /// Crea la pantalla.
  const AddressFormScreen({
    required this.address,
    required this.catalogs,
    required this.onReview,
    super.key,
    this.onBack,
    this.showsStep = true,
  });

  /// Valores iniciales: vacios la primera vez en el onboarding, los elegidos
  /// al volver a editar desde el resumen, o los del padron desde Perfil.
  final FiscalAddress address;

  /// `false` fuera del onboarding: en Perfil no hay "Paso 7 de 9".
  final bool showsStep;

  /// Fuente de los catalogos.
  final AddressCatalogRepository catalogs;

  /// Se llama con el domicilio completo al pasar a la revision.
  final ValueChanged<FiscalAddress> onReview;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late FiscalAddress _address = widget.address;

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onReview(_address);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: widget.showsStep ? OnboardingStep.address.indicator : null,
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
              FiscalAddressFields(
                initial: widget.address,
                catalogs: widget.catalogs,
                // Sin setState: el valor solo se lee al enviar.
                onChanged: (address) => _address = address,
              ),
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

- [ ] **Step 6: Agregar `sameAs` a `FiscalAddress`**

En `lib/core/taxpayer/fiscal_address.dart`, después de `oneLine`:

```dart
  /// `true` si [other] es el mismo domicilio, aunque cambien los rotulos.
  ///
  /// Compara codigos y textos, no rotulos: el domicilio que precarga el
  /// padron trae el texto de su fila y el formulario lo reemplaza por el del
  /// catalogo, y eso no es mudarse. Los textos se comparan sin espacios de
  /// borde ni caja. Sin local, el nombre del local no cuenta.
  bool sameAs(FiscalAddress other) {
    String? code(CatalogOption? option) => option?.code;
    String text(String value) => value.trim().toUpperCase();
    String premises(FiscalAddress address) =>
        address.hasPremises ? text(address.premisesName) : '';

    return code(state) == code(other.state) &&
        code(municipality) == code(other.municipality) &&
        code(parish) == code(other.parish) &&
        code(city) == code(other.city) &&
        code(postalZone) == code(other.postalZone) &&
        code(sectorType) == code(other.sectorType) &&
        code(roadType) == code(other.roadType) &&
        code(buildingType) == code(other.buildingType) &&
        code(premisesType) == code(other.premisesType) &&
        text(sectorName) == text(other.sectorName) &&
        text(roadName) == text(other.roadName) &&
        text(buildingName) == text(other.buildingName) &&
        premises(this) == premises(other) &&
        text(reference) == text(other.reference);
  }
```

- [ ] **Step 7: Agregar `showsStep` al OTP**

En `contact_verification_screens.dart`, en `OtpVerificationScreen`:
- En el constructor, después de `this.onBack,`, agregar `this.showsStep = true,`.
- Después de `final VoidCallback? onBack;`, agregar:

```dart
  /// `false` fuera del onboarding: el asistente "Actualizar RIF" de Perfil
  /// no tiene "Paso 3 de 9".
  final bool showsStep;
```

- En `build` de `_OtpVerificationScreenState`, cambiar `step: channel.step.indicator,` por
  `step: widget.showsStep ? channel.step.indicator : null,`.

- [ ] **Step 8: Regenerar el código y correr los tests**

Run: `make gen && fvm flutter test test/core/ test/features/onboarding/`
Expected: PASS. Los tests existentes de `AddressFormScreen` y del onboarding siguen en verde sin
cambios, salvo imports.

- [ ] **Step 9: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add -A lib/core lib/features/onboarding test/core test/features/onboarding
git commit -m "refactor(address): share the fiscal address fields from core

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 10: Cierre de fase 2**

Run: `make ci`
Expected: formato sin cambios, `No issues found!` y `All tests passed!`.
Pegar la salida real y **parar a esperar el visto bueno** antes de la fase 3.

---

## Fase 3 — Asistente "Actualizar RIF"

### Task 5: Estado y envío del asistente (`RifUpdateNotifier`)

**Files:**
- Create: `lib/features/profile/domain/entities/rif_update.dart`
- Create: `lib/features/profile/presentation/rif_update_notifier.dart`
- Test: `test/features/profile/presentation/rif_update_notifier_test.dart`

**Interfaces:**
- Consumes: `profileAddressRepositoryProvider` (`TaxpayerUpdateRepository`), `profileProvider` y
  `fiscalAddressProvider`, de `profile_notifier.dart`.
- Produces:
  - `enum RifUpdateField { email, phone, address }`.
  - La clase sellada `WriteOutcome`, con `WritePending`, `WriteSaved` y `WriteFailed(String message)`.
  - La clase freezed `RifUpdate`, con `email`, `phone`, `address`, `emailVerified`,
    `phoneVerified`, `emailOutcome`, `phoneOutcome`, `addressOutcome` e `isSubmitting`, y los
    getters `requested`, `outcomeOf(field)`, `needsEmailOtp`, `needsPhoneOtp`, `isComplete` y
    `hasFailure`.
  - `rifUpdateProvider`, con `setRequest({String? email, String? phone, FiscalAddress? address})`,
    `markEmailVerified()`, `markPhoneVerified()` y `submit() → Future<RifUpdate>`.

- [ ] **Step 1: Escribir los tests que fallan**

`test/features/profile/presentation/rif_update_notifier_test.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockProfile extends Mock implements ProfileRepository {}

class _MockWrites extends Mock implements TaxpayerUpdateRepository {}

const _address = DemoTaxpayerUpdateRepository.demoAddress;

void main() {
  late _MockProfile profile;
  late _MockWrites writes;

  setUpAll(() => registerFallbackValue(const FiscalAddress()));

  setUp(() {
    profile = _MockProfile();
    writes = _MockWrites();
    when(profile.profile).thenAnswer(
      (_) async => const Success(ProfileDemoSource.profile),
    );
    when(writes.fiscalAddress).thenAnswer((_) async => const Success(_address));
    when(() => writes.updateEmail(any())).thenAnswer(
      (_) async => const Success(null),
    );
    when(() => writes.updatePrimaryPhone(any())).thenAnswer(
      (_) async => const Success(null),
    );
    when(() => writes.updateFiscalAddress(any())).thenAnswer(
      (_) async => const Success(null),
    );
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        profileRepositoryProvider.overrideWithValue(profile),
        profileAddressRepositoryProvider.overrideWithValue(writes),
      ],
    );
    addTearDown(c.dispose);
    // autoDispose: sin un oyente, el estado se descartaria entre lecturas.
    c.listen(rifUpdateProvider, (_, _) {});
    return c;
  }

  test('sin OTP verificado no escribe nada', () async {
    final c = container();
    c
        .read(rifUpdateProvider.notifier)
        .setRequest(email: 'nuevo@correo.test');

    final result = await c.read(rifUpdateProvider.notifier).submit();

    expect(result.needsEmailOtp, isTrue);
    verifyNever(() => writes.updateEmail(any()));
  });

  test('escribe en orden correo, telefono y domicilio', () async {
    final c = container();
    c.read(rifUpdateProvider.notifier)
      ..setRequest(
        email: 'nuevo@correo.test',
        phone: '0414-000-0000',
        address: _address,
      )
      ..markEmailVerified()
      ..markPhoneVerified();

    final result = await c.read(rifUpdateProvider.notifier).submit();

    verifyInOrder([
      () => writes.updateEmail('nuevo@correo.test'),
      () => writes.updatePrimaryPhone('0414-000-0000'),
      () => writes.updateFiscalAddress(_address),
    ]);
    expect(result.isComplete, isTrue);
    expect(result.isSubmitting, isFalse);
  });

  test('corta en la primera falla y no sigue', () async {
    when(() => writes.updatePrimaryPhone(any())).thenAnswer(
      (_) async => const Error(ServerFailure(statusCode: 503, message: 'caido')),
    );
    final c = container();
    c.read(rifUpdateProvider.notifier)
      ..setRequest(
        email: 'nuevo@correo.test',
        phone: '0414-000-0000',
        address: _address,
      )
      ..markEmailVerified()
      ..markPhoneVerified();

    final result = await c.read(rifUpdateProvider.notifier).submit();

    expect(result.emailOutcome, const WriteSaved());
    expect(result.phoneOutcome, const WriteFailed('caido'));
    expect(result.addressOutcome, const WritePending());
    expect(result.hasFailure, isTrue);
    verifyNever(() => writes.updateFiscalAddress(any()));
  });

  test('reintentar escribe solo lo pendiente', () async {
    when(() => writes.updatePrimaryPhone(any())).thenAnswer(
      (_) async => const Error(ServerFailure(statusCode: 503, message: 'caido')),
    );
    final c = container();
    c.read(rifUpdateProvider.notifier)
      ..setRequest(email: 'nuevo@correo.test', phone: '0414-000-0000')
      ..markEmailVerified()
      ..markPhoneVerified();
    await c.read(rifUpdateProvider.notifier).submit();

    when(() => writes.updatePrimaryPhone(any())).thenAnswer(
      (_) async => const Success(null),
    );
    final result = await c.read(rifUpdateProvider.notifier).submit();

    verify(() => writes.updateEmail(any())).called(1);
    verify(() => writes.updatePrimaryPhone(any())).called(2);
    expect(result.isComplete, isTrue);
  });

  test('si guardo algo, recarga el perfil', () async {
    final c = container();
    // Con un oyente, el perfil no se descarta entre lecturas y la segunda
    // carga solo puede venir de la invalidacion.
    c.listen(profileProvider, (_, _) {});
    await c.read(profileProvider.future);
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);

    await c.read(rifUpdateProvider.notifier).submit();
    await c.read(profileProvider.future);

    verify(profile.profile).called(2);
  });

  test('pedir el mismo correo conserva la verificacion; otro, no', () {
    final c = container();
    final notifier = c.read(rifUpdateProvider.notifier)
      ..setRequest(email: 'uno@correo.test')
      ..markEmailVerified()
      ..setRequest(email: 'uno@correo.test');
    expect(c.read(rifUpdateProvider).emailVerified, isTrue);

    notifier.setRequest(email: 'dos@correo.test');
    expect(c.read(rifUpdateProvider).emailVerified, isFalse);
  });
}
```

- [ ] **Step 2: Correr el test y verificar que falla**

Run: `fvm flutter test test/features/profile/presentation/rif_update_notifier_test.dart`
Expected: FAIL. No compila porque no existen `rif_update.dart` ni `rif_update_notifier.dart`.

- [ ] **Step 3: Crear la entidad**

`lib/features/profile/domain/entities/rif_update.dart`:

```dart
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

part 'rif_update.freezed.dart';

/// Los datos que el asistente "Actualizar RIF" puede cambiar, en el orden en
/// que se escriben.
enum RifUpdateField {
  /// Correo de la cuenta.
  email,

  /// Telefono principal del domicilio fiscal.
  phone,

  /// Ubicacion del domicilio fiscal.
  address,
}

/// Como quedo la escritura de un dato.
sealed class WriteOutcome {
  /// Constructor base.
  const WriteOutcome();
}

/// Todavia no se escribio.
final class WritePending extends WriteOutcome {
  /// Crea el estado.
  const WritePending();

  @override
  bool operator ==(Object other) => other is WritePending;

  @override
  int get hashCode => (WritePending).hashCode;
}

/// El padron lo acepto.
final class WriteSaved extends WriteOutcome {
  /// Crea el estado.
  const WriteSaved();

  @override
  bool operator ==(Object other) => other is WriteSaved;

  @override
  int get hashCode => (WriteSaved).hashCode;
}

/// El padron lo rechazo, o no se pudo llegar.
final class WriteFailed extends WriteOutcome {
  /// Crea el estado con el mensaje del `Failure`.
  const WriteFailed(this.message);

  /// Que mostrar.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is WriteFailed && other.message == message;

  @override
  int get hashCode => message.hashCode;
}

/// Lo que el asistente va a pedir, lo verificado y como salio cada escritura.
///
/// Un dato `null` es "no se pide". Los tres resultados son campos sueltos y
/// no un mapa: freezed 3.2.5 no soporta colecciones (CLAUDE.md, seccion 7).
@freezed
abstract class RifUpdate with _$RifUpdate {
  /// Crea el estado.
  const factory RifUpdate({
    /// Correo nuevo.
    String? email,

    /// Telefono nuevo.
    String? phone,

    /// Domicilio nuevo.
    FiscalAddress? address,

    /// `true` si el OTP del correo nuevo ya se verifico.
    @Default(false) bool emailVerified,

    /// `true` si el OTP del telefono nuevo ya se verifico.
    @Default(false) bool phoneVerified,

    /// Escritura del correo.
    @Default(WritePending()) WriteOutcome emailOutcome,

    /// Escritura del telefono.
    @Default(WritePending()) WriteOutcome phoneOutcome,

    /// Escritura del domicilio.
    @Default(WritePending()) WriteOutcome addressOutcome,

    /// `true` mientras se escribe.
    @Default(false) bool isSubmitting,
  }) = _RifUpdate;

  const RifUpdate._();

  /// Los datos pedidos, en orden de escritura.
  List<RifUpdateField> get requested => [
    if (email != null) RifUpdateField.email,
    if (phone != null) RifUpdateField.phone,
    if (address != null) RifUpdateField.address,
  ];

  /// Como salio la escritura de [field].
  WriteOutcome outcomeOf(RifUpdateField field) => switch (field) {
    RifUpdateField.email => emailOutcome,
    RifUpdateField.phone => phoneOutcome,
    RifUpdateField.address => addressOutcome,
  };

  /// `true` si falta verificar el correo nuevo.
  bool get needsEmailOtp => email != null && !emailVerified;

  /// `true` si falta verificar el telefono nuevo.
  bool get needsPhoneOtp => phone != null && !phoneVerified;

  /// `true` si se pidio algo y todo quedo guardado.
  bool get isComplete =>
      requested.isNotEmpty &&
      requested.every((field) => outcomeOf(field) is WriteSaved);

  /// `true` si alguna escritura fallo.
  bool get hasFailure =>
      requested.any((field) => outcomeOf(field) is WriteFailed);
}
```

- [ ] **Step 4: Crear el notifier**

`lib/features/profile/presentation/rif_update_notifier.dart`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'rif_update_notifier.g.dart';

/// El asistente "Actualizar RIF": que se pide, que se verifico y el envio.
///
/// Es `autoDispose`: lo observan el asistente y sus dos pantallas de OTP, y
/// al cerrarse se descarta, asi el proximo arranca limpio.
///
/// El envio usa las mismas tres escrituras que el onboarding, en orden
/// —correo, telefono, domicilio— y **corta en la primera falla**: cada una
/// audita y la del domicilio renueva el certificado, asi que seguir despues
/// de un error dejaria un estado dificil de explicar. Reintentar escribe solo
/// lo que no quedo guardado.
@riverpod
class RifUpdateNotifier extends _$RifUpdateNotifier {
  /// Sin pedido.
  @override
  RifUpdate build() => const RifUpdate();

  /// Fija lo que se va a pedir al pasar a la confirmacion.
  ///
  /// La verificacion de un contacto sobrevive solo si el valor no cambio:
  /// volver a la confirmacion con el mismo correo no pide otro codigo.
  void setRequest({String? email, String? phone, FiscalAddress? address}) {
    if (state.isSubmitting) return;
    final current = state;
    state = RifUpdate(
      email: email,
      phone: phone,
      address: address,
      emailVerified: current.emailVerified && current.email == email,
      phoneVerified: current.phoneVerified && current.phone == phone,
    );
  }

  /// El OTP del correo fue correcto.
  void markEmailVerified() => state = state.copyWith(emailVerified: true);

  /// El OTP del telefono fue correcto.
  void markPhoneVerified() => state = state.copyWith(phoneVerified: true);

  /// Escribe lo pedido que no este guardado. Devuelve el estado final.
  ///
  /// No hace nada si falta un OTP, si no hay nada pedido o si ya esta
  /// escribiendo. Si guardo algo, recarga el perfil y el domicilio: el
  /// repositorio ya descarto su cache de `profile/me`.
  Future<RifUpdate> submit() async {
    final request = state;
    if (request.isSubmitting ||
        request.requested.isEmpty ||
        request.needsEmailOtp ||
        request.needsPhoneOtp) {
      return request;
    }

    state = request.copyWith(isSubmitting: true);
    final repository = ref.read(profileAddressRepositoryProvider);
    var savedAny = false;

    for (final field in request.requested) {
      if (state.outcomeOf(field) is WriteSaved) continue;
      final result = await switch (field) {
        RifUpdateField.email => repository.updateEmail(request.email!),
        RifUpdateField.phone => repository.updatePrimaryPhone(request.phone!),
        RifUpdateField.address => repository.updateFiscalAddress(
          request.address!,
        ),
      };
      // `ref.mounted`: un `ref` usado despues de descartado lanza.
      if (!ref.mounted) return request;

      final failure = result.failureOrNull;
      final outcome = failure == null
          ? const WriteSaved()
          : WriteFailed(failure.message);
      state = switch (field) {
        RifUpdateField.email => state.copyWith(emailOutcome: outcome),
        RifUpdateField.phone => state.copyWith(phoneOutcome: outcome),
        RifUpdateField.address => state.copyWith(addressOutcome: outcome),
      };
      if (failure != null) break;
      savedAny = true;
    }

    state = state.copyWith(isSubmitting: false);
    if (savedAny) {
      ref
        ..invalidate(profileProvider)
        ..invalidate(fiscalAddressProvider);
    }
    return state;
  }
}
```

- [ ] **Step 5: Regenerar el código y correr el test**

Run: `make gen && fvm flutter test test/features/profile/presentation/rif_update_notifier_test.dart`
Expected: PASS, los 6 tests.

- [ ] **Step 6: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add lib/features/profile test/features/profile
git commit -m "feat(profile): add RIF update state with ordered writes

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: Pantalla del asistente (`RifUpdateScreen`)

**Files:**
- Modify: `lib/features/profile/domain/entities/user_profile.dart` (agregar `fiscalYearEnd`)
- Modify: `lib/features/profile/data/taxpayer_user_profile_mapper.dart`
- Modify: `lib/features/profile/data/profile_demo_source.dart`
- Create: `lib/features/profile/presentation/screens/rif_update_screen.dart`
- Test: `test/features/profile/presentation/rif_update_screen_test.dart`
- Test: `test/features/profile/data/taxpayer_user_profile_mapper_test.dart`

**Interfaces:**
- Consumes (Task 4): `FiscalAddressFields` y `FiscalAddress.sameAs`. Consumes (Task 5):
  `rifUpdateProvider`, `RifUpdate`, `RifUpdateField` y `WriteOutcome`. Consumes (Task 1):
  `TaxpayerFormat.fiscalYearEnd`.
- Produces:
  - `UserProfile.fiscalYearEnd` (`String?`).
  - `RifUpdateScreen({required AddressCatalogRepository catalogs, VoidCallback? onBack, Future<bool?> Function()? onVerifyEmail, Future<bool?> Function()? onVerifyPhone, VoidCallback? onViewReceipt, VoidCallback? onHome})`.
  - Las keys `rif_update_continue`, `rif_update_email_toggle`, `rif_update_email_field`,
    `rif_update_phone_toggle`, `rif_update_phone_field`, `rif_update_address_toggle`,
    `rif_update_step_error`, `rif_update_send`, `rif_update_result_title`, `rif_update_retry`,
    `rif_update_view_receipt`, `rif_update_home` y `rif_update_load_error`.

- [ ] **Step 1: Escribir los tests que fallan**

`test/features/profile/data/taxpayer_user_profile_mapper_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/profile/data/taxpayer_user_profile_mapper.dart';

import '../../../support/taxpayer_fixtures.dart';

void main() {
  test('el perfil lleva el cierre fiscal del padron', () {
    final profile = TaxpayerProfileDto.fromJson(
      naturalProfileJson,
    ).toUserProfile(includePlaceholders: false);

    expect(profile.fiscalYearEnd, '31/Diciembre');
  });

  test('sin cierre en el padron, queda ausente', () {
    final profile = const TaxpayerProfileDto().toUserProfile(
      includePlaceholders: false,
    );

    expect(profile.fiscalYearEnd, isNull);
  });
}
```

`test/features/profile/presentation/rif_update_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';
import 'package:seniat/features/profile/presentation/screens/rif_update_screen.dart';

import '../../../support/fake_address_catalogs.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockProfile extends Mock implements ProfileRepository {}

/// Escrituras en memoria: registra cada una y puede fallar por dato.
class _Writes implements TaxpayerUpdateRepository {
  // La parroquia 10 se llama distinto que en el catalogo falso: asi se ve
  // que un rotulo distinto no cuenta como cambio de domicilio.
  FiscalAddress saved = const FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
    city: CatalogOption(code: '001', label: 'CIUDAD 01'),
    postalZone: CatalogOption(code: '1001', label: '1001'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'LOS JARDINES',
    roadType: CatalogOption(code: '01', label: 'CALLE'),
    roadName: '9 CORTA',
    buildingType: CatalogOption(code: '04', label: 'CASA'),
    buildingName: 'NRO 278',
    premisesType: CatalogOption.premisesNotApplicable,
  );

  final emails = <String>[];
  final phones = <String>[];
  final addresses = <FiscalAddress>[];
  Failure? phoneFailure;

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => Success(saved);

  @override
  Future<Result<void>> updateEmail(String email) async {
    emails.add(email);
    return const Success(null);
  }

  @override
  Future<Result<void>> updatePrimaryPhone(String phone) async {
    phones.add(phone);
    final failure = phoneFailure;
    return failure == null ? const Success(null) : Error(failure);
  }

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    addresses.add(address);
    return const Success(null);
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required _Writes writes,
  UserProfile profile = ProfileDemoSource.profile,
  Future<bool?> Function(ProviderContainer)? onVerifyEmail,
  Future<bool?> Function(ProviderContainer)? onVerifyPhone,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final repository = _MockProfile();
  when(repository.profile).thenAnswer((_) async => Success(profile));

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      profileRepositoryProvider.overrideWithValue(repository),
      profileAddressRepositoryProvider.overrideWithValue(writes),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: RifUpdateScreen(
          catalogs: FakeAddressCatalogs(),
          onVerifyEmail: onVerifyEmail == null
              ? null
              : () => onVerifyEmail(container),
          onVerifyPhone: onVerifyPhone == null
              ? null
              : () => onVerifyPhone(container),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('rif_update_continue')));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> _toggle(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
}

Future<bool?> _approveEmail(ProviderContainer c) async {
  c.read(rifUpdateProvider.notifier).markEmailVerified();
  return true;
}

Future<bool?> _approvePhone(ProviderContainer c) async {
  c.read(rifUpdateProvider.notifier).markPhoneVerified();
  return true;
}

void main() {
  testWidgets('paso 1: datos actuales, correo enmascarado', (tester) async {
    await _pump(tester, writes: _Writes());

    expect(find.text('Datos actuales'), findsWidgets);
    expect(find.text('maria***@ejemplo.test'), findsOneWidget);
    expect(find.text('31/Diciembre'), findsOneWidget);
    expect(find.text('Cargas familiares'), findsOneWidget);
  });

  testWidgets('paso 1: un correo no registrado se muestra tal cual', (
    tester,
  ) async {
    await _pump(
      tester,
      writes: _Writes(),
      profile: ProfileDemoSource.profile.copyWith(email: 'No registrado'),
    );

    expect(find.text('No registrado'), findsOneWidget);
  });

  testWidgets('paso 2: sin nada marcado no avanza', (tester) async {
    await _pump(tester, writes: _Writes());
    await _continue(tester);
    await _continue(tester);

    expect(
      find.text('Seleccione al menos una opción para continuar.'),
      findsOneWidget,
    );
  });

  testWidgets('paso 2: un correo invalido no avanza', (tester) async {
    await _pump(tester, writes: _Writes());
    await _continue(tester);
    await _toggle(tester, 'rif_update_email_toggle');
    await _enter(tester, 'rif_update_email_field', 'no-es-correo');
    await _continue(tester);

    expect(find.text('Ingresa un correo válido.'), findsOneWidget);
  });

  testWidgets('paso 2: el mismo domicilio con otro rotulo no es un cambio', (
    tester,
  ) async {
    await _pump(tester, writes: _Writes());
    await _continue(tester);
    await _toggle(tester, 'rif_update_address_toggle');
    await _continue(tester);

    expect(
      find.text(
        'Modifique al menos un dato de la dirección fiscal para continuar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('paso 3: muestra el valor anterior y el nuevo', (tester) async {
    await _pump(tester, writes: _Writes());
    await _continue(tester);
    await _toggle(tester, 'rif_update_email_toggle');
    await _enter(tester, 'rif_update_email_field', 'nuevo@correo.test');
    await _continue(tester);

    expect(find.text('Cambios solicitados'), findsOneWidget);
    expect(find.text(ProfileDemoSource.profile.email), findsOneWidget);
    expect(find.text('nuevo@correo.test'), findsOneWidget);
  });

  testWidgets('salir del OTP sin verificar no escribe nada', (tester) async {
    final writes = _Writes();
    await _pump(tester, writes: writes, onVerifyEmail: (_) async => null);
    await _continue(tester);
    await _toggle(tester, 'rif_update_email_toggle');
    await _enter(tester, 'rif_update_email_field', 'nuevo@correo.test');
    await _continue(tester);
    await tester.tap(find.byKey(const Key('rif_update_send')));
    await tester.pumpAndSettle();

    expect(writes.emails, isEmpty);
    expect(find.text('Cambios solicitados'), findsOneWidget);
  });

  testWidgets('envio completo: correo y domicilio guardados', (tester) async {
    final writes = _Writes();
    await _pump(tester, writes: writes, onVerifyEmail: _approveEmail);
    await _continue(tester);
    await _toggle(tester, 'rif_update_email_toggle');
    await _enter(tester, 'rif_update_email_field', 'nuevo@correo.test');
    await _toggle(tester, 'rif_update_address_toggle');
    await _enter(tester, 'address_field_roadName', '10 CORTA');
    await _continue(tester);
    await tester.tap(find.byKey(const Key('rif_update_send')));
    await tester.pumpAndSettle();

    expect(writes.emails, ['nuevo@correo.test']);
    expect(writes.addresses.single.roadName, '10 CORTA');
    expect(find.text('Datos actualizados'), findsOneWidget);
  });

  testWidgets('falla parcial: reintentar escribe solo lo pendiente', (
    tester,
  ) async {
    final writes = _Writes()
      ..phoneFailure = const ServerFailure(statusCode: 503, message: 'caido');
    await _pump(
      tester,
      writes: writes,
      onVerifyEmail: _approveEmail,
      onVerifyPhone: _approvePhone,
    );
    await _continue(tester);
    await _toggle(tester, 'rif_update_email_toggle');
    await _enter(tester, 'rif_update_email_field', 'nuevo@correo.test');
    await _toggle(tester, 'rif_update_phone_toggle');
    await _enter(tester, 'rif_update_phone_field', '0414-000-0000');
    await _continue(tester);
    await tester.tap(find.byKey(const Key('rif_update_send')));
    await tester.pumpAndSettle();

    expect(find.text('Guardado'), findsOneWidget);
    expect(find.textContaining('caido'), findsOneWidget);

    writes.phoneFailure = null;
    await tester.tap(find.byKey(const Key('rif_update_retry')));
    await tester.pumpAndSettle();

    expect(writes.emails, hasLength(1));
    expect(writes.phones, hasLength(2));
    expect(find.text('Datos actualizados'), findsOneWidget);
  });

  for (final step in [1, 2]) {
    testWidgets('paso $step entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      await _pump(
        tester,
        writes: _Writes(),
        textScale: 1.6,
        surfaceSize: const Size(320, 900),
      );
      if (step == 2) await _continue(tester);

      expect(tester.takeException(), isNull);
    });
  }
}
```

- [ ] **Step 2: Correr los tests y verificar que fallan**

Run: `fvm flutter test test/features/profile/`
Expected: FAIL. No compila porque no existen `fiscalYearEnd` ni `RifUpdateScreen`.

- [ ] **Step 3: Agregar `fiscalYearEnd` al perfil**

- En `user_profile.dart`, después de `required String address,`:

```dart
    /// Cierre fiscal, `31/Diciembre`. `null` si el padron no lo trae.
    String? fiscalYearEnd,
```

- En `taxpayer_user_profile_mapper.dart`, dentro de `UserProfile(...)`, después de `address: ...,`:

```dart
      fiscalYearEnd: TaxpayerFormat.fiscalYearEnd(fiscalYearEnd),
```

- En `profile_demo_source.dart`, en `profile`, después de `address: 'No registrado',`:
  `fiscalYearEnd: '31/Diciembre',`.

- [ ] **Step 4: Crear la pantalla**

`lib/features/profile/presentation/screens/rif_update_screen.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';

const _unavailable = 'No disponible';

/// "Actualizar RIF": el asistente de cuatro pasos de la demo.
///
/// 1. Datos actuales (solo lectura). 2. Modificaciones: correo, telefono y
/// dirección fiscal, cada uno con su casilla. 3. Confirmación con el valor
/// anterior y el nuevo. 4. Resultado por dato.
///
/// Se adapta a la logica que ya existe: el correo y el telefono nuevos pasan
/// por su OTP antes de escribirse ([onVerifyEmail] y [onVerifyPhone], que el
/// router resuelve con la pantalla del onboarding), y las escrituras son
/// inmediatas, no una solicitud pendiente: por eso el cierre dice
/// "actualizados" y no hay numero de solicitud.
class RifUpdateScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const RifUpdateScreen({
    required this.catalogs,
    super.key,
    this.onBack,
    this.onVerifyEmail,
    this.onVerifyPhone,
    this.onViewReceipt,
    this.onHome,
  });

  /// Fuente de los catalogos del domicilio.
  final AddressCatalogRepository catalogs;

  /// Sale del asistente desde el paso 1.
  final VoidCallback? onBack;

  /// Abre el OTP del correo. `true` si se verifico.
  final Future<bool?> Function()? onVerifyEmail;

  /// Abre el OTP del telefono. `true` si se verifico.
  final Future<bool?> Function()? onVerifyPhone;

  /// Vuelve al comprobante, avisando que hubo cambios.
  final VoidCallback? onViewReceipt;

  /// Vuelve al Inicio.
  final VoidCallback? onHome;

  @override
  ConsumerState<RifUpdateScreen> createState() => _RifUpdateScreenState();
}

class _RifUpdateScreenState extends ConsumerState<RifUpdateScreen> {
  static const _steps = [
    'Datos actuales',
    'Modificaciones',
    'Confirmación',
    'Resultado',
  ];

  int _step = 1;
  bool _emailSelected = false;
  bool _phoneSelected = false;
  bool _addressSelected = false;
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _addressFormKey = GlobalKey<FormState>();

  /// Ultimo valor del bloque del domicilio. Sobrevive a ir y volver del
  /// paso 2: el bloque se vuelve a montar con el.
  FiscalAddress? _address;
  String? _emailError;
  String? _phoneError;
  String? _stepError;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _goTo(int step) => setState(() {
    _step = step;
    _stepError = null;
  });

  void _back() {
    if (ref.read(rifUpdateProvider).isSubmitting) return;
    switch (_step) {
      case 1:
        widget.onBack?.call();
      case 4:
        widget.onViewReceipt?.call();
      default:
        _goTo(_step - 1);
    }
  }

  void _continueFromChanges(FiscalAddress? current) {
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    // Validacion laxa, la misma del onboarding: la autoridad sobre si un
    // correo o un telefono existen es el backend.
    final emailError =
        _emailSelected && !(email.contains('@') && email.contains('.'))
        ? 'Ingresa un correo válido.'
        : null;
    final phoneError =
        _phoneSelected && phone.replaceAll(RegExp(r'\D'), '').length < 10
        ? 'Ingresa un número de 11 dígitos con el código de operadora.'
        : null;

    var addressValid = true;
    String? stepError;
    if (_addressSelected) {
      addressValid = _addressFormKey.currentState?.validate() ?? false;
      final address = _address;
      if (addressValid &&
          address != null &&
          current != null &&
          address.sameAs(current)) {
        stepError =
            'Modifique al menos un dato de la dirección fiscal para '
            'continuar.';
      }
    }
    if (!_emailSelected && !_phoneSelected && !_addressSelected) {
      stepError = 'Seleccione al menos una opción para continuar.';
    }

    setState(() {
      _emailError = emailError;
      _phoneError = phoneError;
      _stepError = stepError;
    });
    if (emailError != null ||
        phoneError != null ||
        stepError != null ||
        !addressValid) {
      return;
    }

    ref
        .read(rifUpdateProvider.notifier)
        .setRequest(
          email: _emailSelected ? email : null,
          phone: _phoneSelected ? phone : null,
          address: _addressSelected ? _address : null,
        );
    _goTo(3);
  }

  Future<void> _send() async {
    if (ref.read(rifUpdateProvider).needsEmailOtp) {
      final verified = await widget.onVerifyEmail?.call();
      if (!mounted || verified != true) return;
    }
    if (ref.read(rifUpdateProvider).needsPhoneOtp) {
      final verified = await widget.onVerifyPhone?.call();
      if (!mounted || verified != true) return;
    }
    await ref.read(rifUpdateProvider.notifier).submit();
    if (mounted) _goTo(4);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final address = ref.watch(fiscalAddressProvider);
    final update = ref.watch(rifUpdateProvider);
    final failed = profile.hasError || address.hasError;
    final ready = profile.hasValue && address.hasValue;
    final current = address.value;

    final body = switch (_step) {
      1 => _currentData(profile.value, current, ready: ready, failed: failed),
      2 => _changes(current),
      3 => _confirmation(profile.value, current, update),
      _ => _result(update),
    };

    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            DetailHeader(
              title: 'Actualizar RIF',
              subtitle: profile.value?.fullName,
              onBack: _back,
              bottom: _StepProgress(step: _step, labels: _steps),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: body,
              ),
            ),
            _bottomBar(ready: ready, update: update, current: current),
          ],
        ),
      ),
    );
  }

  List<Widget> _currentData(
    UserProfile? profile,
    FiscalAddress? address, {
    required bool ready,
    required bool failed,
  }) {
    if (failed) {
      return [
        const InfoBanner.error(
          key: Key('rif_update_load_error'),
          message: 'No fue posible cargar tus datos actuales.',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.secondary(
          label: 'Reintentar',
          icon: Icons.refresh_rounded,
          onPressed: () => ref
            ..invalidate(profileProvider)
            ..invalidate(fiscalAddressProvider),
        ),
      ];
    }
    if (!ready || profile == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    return [
      _StepTitle(title: _steps[0]),
      const SizedBox(height: AppSpacing.sm),
      const InfoBanner.info(
        title: 'Revise sus datos actuales',
        message:
            'Los datos que se muestran a continuación son los que están '
            'registrados en el sistema. En el siguiente paso podrá '
            'seleccionar cuáles desea actualizar.',
      ),
      const SizedBox(height: AppSpacing.md),
      _DataCard(
        title: 'Información fiscal',
        rows: [
          ('RIF', profile.taxId),
          ('Nombre o razón social', profile.fullName),
          ('Correo electrónico', _maskEmail(profile.email)),
          ('Cierre fiscal', profile.fiscalYearEnd ?? _unavailable),
          ('Cargas familiares', _unavailable),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      _DataCard(
        title: 'Dirección fiscal',
        rows: [
          ('Estado', address?.state?.label ?? _unavailable),
          (
            'Municipio / Parroquia',
            _join(address?.municipality?.label, address?.parish?.label),
          ),
          ('Ciudad', address?.city?.label ?? _unavailable),
          ('Sector', _pair(address?.sectorType, address?.sectorName)),
          ('Vialidad', _pair(address?.roadType, address?.roadName)),
          ('Edificación', _pair(address?.buildingType, address?.buildingName)),
          ('Local', _premises(address)),
          ('Teléfono', profile.phone),
        ],
      ),
    ];
  }

  List<Widget> _changes(FiscalAddress? current) {
    final text = Theme.of(context).textTheme;
    return [
      _StepTitle(title: _steps[1]),
      const SizedBox(height: AppSpacing.xxs),
      Text(
        'Seleccione únicamente la información que necesita actualizar.',
        style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CardTitle(
              title: 'Seleccione los campos a actualizar',
              subtitle:
                  'Marque los campos que desea modificar y escriba el nuevo '
                  'valor.',
            ),
            _ToggleField(
              toggleKey: const Key('rif_update_email_toggle'),
              label: 'Correo electrónico',
              selected: _emailSelected,
              onChanged: (value) => setState(() {
                _emailSelected = value;
                _emailError = null;
              }),
              child: AppTextField(
                key: const Key('rif_update_email_field'),
                label: 'Nuevo correo electrónico',
                labelAbove: true,
                controller: _email,
                enabled: _emailSelected,
                hint: 'ejemplo@correo.com',
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            _ToggleField(
              toggleKey: const Key('rif_update_phone_toggle'),
              label: 'Teléfono de contacto',
              selected: _phoneSelected,
              onChanged: (value) => setState(() {
                _phoneSelected = value;
                _phoneError = null;
              }),
              child: AppTextField(
                key: const Key('rif_update_phone_field'),
                label: 'Nuevo teléfono',
                labelAbove: true,
                controller: _phone,
                enabled: _phoneSelected,
                hint: '0412-000-0000',
                keyboardType: TextInputType.phone,
                errorText: _phoneError,
                onChanged: (_) {
                  if (_phoneError != null) setState(() => _phoneError = null);
                },
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            _ToggleField(
              toggleKey: const Key('rif_update_address_toggle'),
              label: 'Dirección fiscal',
              description: 'Habilita el bloque completo del domicilio.',
              selected: _addressSelected,
              onChanged: (value) => setState(() {
                _addressSelected = value;
                _stepError = null;
              }),
              child: Form(
                key: _addressFormKey,
                child: FiscalAddressFields(
                  initial: _address ?? current ?? const FiscalAddress(),
                  catalogs: widget.catalogs,
                  enabled: _addressSelected,
                  // Sin setState: el valor solo se lee al continuar.
                  onChanged: (value) => _address = value,
                ),
              ),
            ),
          ],
        ),
      ),
      if (_stepError case final message?) ...[
        const SizedBox(height: AppSpacing.sm),
        InfoBanner.error(
          key: const Key('rif_update_step_error'),
          message: message,
        ),
      ],
    ];
  }

  List<Widget> _confirmation(
    UserProfile? profile,
    FiscalAddress? current,
    RifUpdate update,
  ) {
    final contactRows = [
      if (update.email case final email?)
        (
          label: 'Correo electrónico',
          before: profile?.email ?? _unavailable,
          after: email,
        ),
      if (update.phone case final phone?)
        (
          label: 'Teléfono de contacto',
          before: profile?.phone ?? _unavailable,
          after: phone,
        ),
    ];
    final next = update.address;
    final addressRows = next == null
        ? const <_Change>[]
        : _addressChanges(current, next);

    return [
      _StepTitle(title: _steps[2]),
      const SizedBox(height: AppSpacing.sm),
      const InfoBanner.warning(
        title: 'Revise los cambios antes de confirmar',
        message:
            'Al enviar, los datos se actualizarán en el padrón del SENIAT. '
            'Si cambió el correo o el teléfono, primero le pediremos un '
            'código de verificación.',
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CardTitle(title: 'Cambios solicitados'),
            for (final row in contactRows) _ChangeRow(change: row),
            if (addressRows.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: _CardTitle.inline(title: 'Dirección fiscal'),
              ),
              for (final row in addressRows) _ChangeRow(change: row),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _result(RifUpdate update) {
    final text = Theme.of(context).textTheme;
    final complete = update.isComplete;
    return [
      const SizedBox(height: AppSpacing.lg),
      Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: complete ? AppColors.successSurface : AppColors.warningSurface,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Icon(
              complete ? Icons.verified_user_outlined : Icons.error_outline,
              size: 40,
              color: complete ? AppColors.success : AppColors.warning,
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        complete
            ? 'Datos actualizados'
            : 'No se pudieron guardar todos los datos',
        key: const Key('rif_update_result_title'),
        textAlign: TextAlign.center,
        style: text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        complete
            ? 'Tus datos fueron actualizados en el padrón del SENIAT.'
            : 'Revisa el detalle e intenta de nuevo con los datos pendientes.',
        textAlign: TextAlign.center,
        style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        child: Column(
          children: [
            for (final field in update.requested)
              _OutcomeRow(
                label: _fieldLabel(field),
                outcome: update.outcomeOf(field),
              ),
          ],
        ),
      ),
      if (!complete) ...[
        const SizedBox(height: AppSpacing.sm),
        AppButton.secondary(
          key: const Key('rif_update_retry'),
          label: 'Reintentar pendientes',
          icon: Icons.refresh_rounded,
          isLoading: update.isSubmitting,
          onPressed: update.isSubmitting
              ? null
              : () => unawaited(ref.read(rifUpdateProvider.notifier).submit()),
        ),
      ],
    ];
  }

  Widget _bottomBar({
    required bool ready,
    required RifUpdate update,
    required FiscalAddress? current,
  }) {
    final busy = update.isSubmitting;
    return switch (_step) {
      1 => BottomActionBar(
        children: [
          AppButton.primary(
            key: const Key('rif_update_continue'),
            label: 'Continuar',
            icon: Icons.arrow_forward_rounded,
            iconPosition: AppButtonIconPosition.trailing,
            onPressed: ready ? () => _goTo(2) : null,
          ),
        ],
      ),
      2 => BottomActionBar(
        layout: BottomActionLayout.side,
        children: [
          AppButton.secondary(label: 'Atrás', onPressed: () => _goTo(1)),
          AppButton.primary(
            key: const Key('rif_update_continue'),
            label: 'Continuar',
            onPressed: () => _continueFromChanges(current),
          ),
        ],
      ),
      3 => BottomActionBar(
        layout: BottomActionLayout.side,
        children: [
          AppButton.secondary(
            label: 'Atrás',
            onPressed: busy ? null : () => _goTo(2),
          ),
          AppButton.primary(
            key: const Key('rif_update_send'),
            label: 'Enviar solicitud',
            isLoading: busy,
            onPressed: busy ? null : () => unawaited(_send()),
          ),
        ],
      ),
      _ => BottomActionBar(
        children: [
          AppButton.secondary(
            key: const Key('rif_update_view_receipt'),
            label: 'Ver comprobante RIF',
            icon: Icons.description_outlined,
            onPressed: busy ? null : widget.onViewReceipt,
          ),
          AppButton.primary(
            key: const Key('rif_update_home'),
            label: 'Volver al inicio',
            icon: Icons.home_outlined,
            onPressed: busy ? null : widget.onHome,
          ),
        ],
      ),
    };
  }
}

typedef _Change = ({String label, String before, String after});

String _fieldLabel(RifUpdateField field) => switch (field) {
  RifUpdateField.email => 'Correo electrónico',
  RifUpdateField.phone => 'Teléfono de contacto',
  RifUpdateField.address => 'Dirección fiscal',
};

/// `mariana.salas@x` -> `maria***@x`. Lo que no es un correo ("No
/// registrado") se muestra tal cual.
String _maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) return email;
  final visible = at < 5 ? at : 5;
  return '${email.substring(0, visible)}***${email.substring(at)}';
}

String _pair(CatalogOption? type, String? name) {
  final parts = [
    type?.label,
    name?.trim(),
  ].nonNulls.where((part) => part.isNotEmpty);
  return parts.isEmpty ? _unavailable : parts.join(' ');
}

String _join(String? first, String? second) {
  final parts = [first, second].nonNulls;
  return parts.isEmpty ? _unavailable : parts.join(' / ');
}

String _premises(FiscalAddress? address) =>
    address == null || !address.hasPremises
    ? _unavailable
    : _pair(address.premisesType, address.premisesName);

/// Las partes del domicilio que cambiaron.
///
/// Las de catalogo se comparan por codigo: el rotulo del padron y el del
/// catalogo pueden diferir sin que haya cambio.
/// Una parte del domicilio: rotulo, como se muestra y con que se compara.
typedef _AddressPart = (
  String label,
  String Function(FiscalAddress?) show,
  Object? Function(FiscalAddress?) identity,
);

List<_Change> _addressChanges(FiscalAddress? before, FiscalAddress after) {
  String text(String? value) => (value ?? '').trim().toUpperCase();
  final parts = <_AddressPart>[
    ('Estado', (a) => a?.state?.label ?? _unavailable, (a) => a?.state?.code),
    (
      'Municipio',
      (a) => a?.municipality?.label ?? _unavailable,
      (a) => a?.municipality?.code,
    ),
    ('Parroquia', (a) => a?.parish?.label ?? _unavailable, (a) => a?.parish?.code),
    ('Ciudad', (a) => a?.city?.label ?? _unavailable, (a) => a?.city?.code),
    (
      'Código postal',
      (a) => a?.postalZone?.label ?? _unavailable,
      (a) => a?.postalZone?.code,
    ),
    (
      'Sector',
      (a) => _pair(a?.sectorType, a?.sectorName),
      (a) => (a?.sectorType?.code, text(a?.sectorName)),
    ),
    (
      'Vialidad',
      (a) => _pair(a?.roadType, a?.roadName),
      (a) => (a?.roadType?.code, text(a?.roadName)),
    ),
    (
      'Edificación',
      (a) => _pair(a?.buildingType, a?.buildingName),
      (a) => (a?.buildingType?.code, text(a?.buildingName)),
    ),
    (
      'Local',
      _premises,
      (a) => (
        a?.premisesType?.code,
        a != null && a.hasPremises ? text(a.premisesName) : '',
      ),
    ),
    (
      'Punto de referencia',
      (a) {
        final value = a?.reference.trim() ?? '';
        return value.isEmpty ? _unavailable : value;
      },
      (a) => text(a?.reference),
    ),
  ];
  return [
    for (final (label, show, identity) in parts)
      if (identity(before) != identity(after))
        (label: label, before: show(before), after: show(after)),
  ];
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.step, required this.labels});

  final int step;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: 'Paso $step de ${labels.length}: ${labels[step - 1]}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.xxs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: AppSpacing.xxs + 2,
                    decoration: BoxDecoration(
                      color: i + 1 < step
                          ? AppColors.statusOnDark
                          : i + 1 == step
                          ? AppColors.tricolorYellow
                          : AppColors.onDarkSurface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${i + 1}. ${labels[i]}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: i + 1 == step
                          ? AppColors.textOnDark
                          : AppColors.textOnDarkMuted,
                      fontWeight: i + 1 == step
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleLarge?.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w900,
    ),
  );
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.title, this.subtitle}) : _inline = false;

  /// Titulo de un bloque dentro de la tarjeta, sin fondo ni borde.
  const _CardTitle.inline({required this.title})
    : subtitle = null,
      _inline = true;

  final String title;
  final String? subtitle;
  final bool _inline;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.titleSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
    if (_inline) return content;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: content,
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(title: title, subtitle: 'Solo lectura'),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                for (final (label, value) in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            value,
                            textAlign: TextAlign.end,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleField extends StatelessWidget {
  const _ToggleField({
    required this.toggleKey,
    required this.label,
    required this.selected,
    required this.onChanged,
    required this.child,
    this.description,
  });

  final Key toggleKey;
  final String label;
  final String? description;
  final bool selected;
  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCheckbox(
            key: toggleKey,
            value: selected,
            onChanged: onChanged,
            label: label,
          ),
          if (description case final description?) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              description,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change});

  final _Change change;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget column(String caption, String value, {required bool isNew}) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                style: text.labelSmall?.copyWith(
                  color: isNew ? AppColors.blue : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                value,
                style: text.bodySmall?.copyWith(
                  color: isNew ? AppColors.textPrimary : AppColors.textSecondary,
                  fontWeight: isNew ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            change.label,
            style: text.labelLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              column('VALOR ANTERIOR', change.before, isNew: false),
              const SizedBox(width: AppSpacing.sm),
              column('VALOR NUEVO', change.after, isNew: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _OutcomeRow extends StatelessWidget {
  const _OutcomeRow({required this.label, required this.outcome});

  final String label;
  final WriteOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, color, status) = switch (outcome) {
      WriteSaved() => (Icons.check_circle_rounded, AppColors.success, 'Guardado'),
      WriteFailed(:final message) => (
        Icons.error_rounded,
        AppColors.error,
        'No se pudo guardar: $message',
      ),
      WritePending() => (
        Icons.schedule_rounded,
        AppColors.textSecondary,
        'Pendiente',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(status, style: text.bodySmall?.copyWith(color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

Nota para quien implemente: si `fvm dart format` parte la lista de records de `_addressChanges`
de otra forma, se acepta su formato.

- [ ] **Step 5: Regenerar el código y correr los tests**

Run: `make gen && fvm flutter test test/features/profile/`
Expected: PASS, incluidos los tests existentes de perfil.

Si el test de 320 px desborda en la barra lateral de los pasos 2 y 3 con "Enviar solicitud",
cambiar esa `BottomActionBar` a la disposición `stacked` cuando
`MediaQuery.textScalerOf(context).scale(1) > 1.3`, igual que en `_ActionBar` de la Task 3, y
volver a correr.

- [ ] **Step 6: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add lib/features/profile test/features/profile
git commit -m "feat(profile): add the four-step RIF update screen

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: Rutas, conexión con el comprobante, prueba de punta a punta y documentación

**Files:**
- Modify: `lib/core/router/profile_routes.dart`
- Modify: `lib/core/router/credentials_routes.dart`
- Modify: `test/core/router/app_router_test.dart`
- Modify: `docs/features/profile.md`
- Modify: `docs/backend-api.md`
- Modify: `README.md` (solo si el índice de features no lista `credentials` o `profile`)

**Interfaces:**
- Consumes: `RifUpdateScreen` (Task 6), `rifUpdateProvider` (Task 5),
  `OtpVerificationScreen(showsStep:)` y `ContactChannel` (Task 4) y `TaxIdReceiptScreen(onUpdate:)`
  (Task 3).
- Produces: `ProfileRoutes.rifUpdate = '/perfil/rif/actualizar'`,
  `ProfileRoutes.rifUpdateEmailOtp = '/perfil/rif/actualizar/otp-correo'` y
  `ProfileRoutes.rifUpdatePhoneOtp = '/perfil/rif/actualizar/otp-telefono'`.

- [ ] **Step 1: Escribir el test de punta a punta que falla**

En `test/core/router/app_router_test.dart`:

1. En `_ProfileAddresses`, agregar `final emails = <String>[];` y reemplazar `updateEmail` por:

```dart
  @override
  Future<Result<void>> updateEmail(String email) async {
    emails.add(email);
    return const Success(null);
  }
```

2. Agregar los imports que falten:
   `import 'package:seniat/core/router/credentials_routes.dart';` y
   `import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';`.

3. Agregar este test junto a los de "Domicilio fiscal" de Perfil:

```dart
    testWidgets(
      'Datos personales y RIF: actualizar el correo con OTP y volver',
      (tester) async {
        final addresses = _ProfileAddresses();
        final container = await _pumpApp(
          tester,
          withSession: true,
          profileSource: const _ProfileSource(),
          profileAddresses: addresses,
        );
        container.read(goRouterProvider).go(Routes.homeProfile);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('profile_menu_taxId')));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), CredentialsRoutes.taxId);
        expect(find.text('Datos personales y RIF'), findsOneWidget);
        expect(find.text('COMPROBANTE DE RIF'), findsOneWidget);

        await tester.tap(find.byKey(const Key('tax_id_update_button')));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), ProfileRoutes.rifUpdate);

        await tester.tap(find.byKey(const Key('rif_update_continue')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rif_update_email_toggle')));
        await tester.pump();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('rif_update_email_field')),
            matching: find.byType(TextFormField),
          ),
          'nuevo@correo.test',
        );
        await tester.tap(find.byKey(const Key('rif_update_continue')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rif_update_send')));
        await tester.pumpAndSettle();

        expect(
          _currentLocation(tester, container),
          ProfileRoutes.rifUpdateEmailOtp,
        );
        expect(find.textContaining('Paso'), findsNothing);
        await tester.enterText(
          find.byKey(const Key('otp_field')),
          OnboardingDemoSource.demoOtp,
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('otp_verify_button')));
        await tester.pumpAndSettle();

        expect(addresses.emails, ['nuevo@correo.test']);
        expect(_currentLocation(tester, container), ProfileRoutes.rifUpdate);
        expect(find.text('Datos actualizados'), findsOneWidget);

        await tester.tap(find.byKey(const Key('rif_update_view_receipt')));
        await tester.pumpAndSettle();
        expect(_currentLocation(tester, container), CredentialsRoutes.taxId);
      },
    );
```

- [ ] **Step 2: Correr el test y verificar que falla**

Run: `fvm flutter test test/core/router/app_router_test.dart --plain-name "Datos personales y RIF"`
Expected: FAIL. No compila porque `ProfileRoutes.rifUpdate` no existe.

- [ ] **Step 3: Agregar las rutas del asistente**

En `lib/core/router/profile_routes.dart`:

1. Imports nuevos:

```dart
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';
import 'package:seniat/features/profile/presentation/screens/rif_update_screen.dart';
```

2. Constantes, después de `addressDone`:

```dart
  /// Asistente "Actualizar RIF", que se abre desde el comprobante.
  static const rifUpdate = '/perfil/rif/actualizar';

  /// OTP del correo nuevo del asistente.
  static const rifUpdateEmailOtp = '/perfil/rif/actualizar/otp-correo';

  /// OTP del telefono nuevo del asistente.
  static const rifUpdatePhoneOtp = '/perfil/rif/actualizar/otp-telefono';
```

3. En `build`, después de `GoRoute(path: addressDone, ...)`:

```dart
    GoRoute(path: rifUpdate, builder: _rifUpdateScreen),
    GoRoute(
      path: rifUpdateEmailOtp,
      builder: (context, state) =>
          _rifUpdateOtpScreen(context, ContactChannel.email),
    ),
    GoRoute(
      path: rifUpdatePhoneOtp,
      builder: (context, state) =>
          _rifUpdateOtpScreen(context, ContactChannel.phone),
    ),
```

4. Al final del archivo:

```dart
Widget _rifUpdateScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => RifUpdateScreen(
      catalogs: ref.read(addressCatalogRepositoryProvider),
      onBack: context.canPop() ? context.pop : null,
      onVerifyEmail: () => context.push<bool>(ProfileRoutes.rifUpdateEmailOtp),
      onVerifyPhone: () => context.push<bool>(ProfileRoutes.rifUpdatePhoneOtp),
      // `true`: el comprobante que esta debajo se recarga.
      onViewReceipt: () => context.pop(true),
      onHome: () => context.go(Routes.home),
    ),
  );
}

/// El OTP del onboarding, sin "Paso N de 9". Verificar **no escribe**: marca
/// el dato como verificado y vuelve al asistente, que escribe todo junto.
Widget _rifUpdateOtpScreen(BuildContext context, ContactChannel channel) {
  return Consumer(
    builder: (context, ref, _) {
      final request = ref.watch(rifUpdateProvider);
      return OtpVerificationScreen(
        channel: channel,
        destination:
            (channel == ContactChannel.email ? request.email : request.phone) ??
            '',
        showsStep: false,
        onBack: context.pop,
        onChangeDestination: context.pop,
        onVerified: () async {
          final notifier = ref.read(rifUpdateProvider.notifier);
          if (channel == ContactChannel.email) {
            notifier.markEmailVerified();
          } else {
            notifier.markPhoneVerified();
          }
          context.pop(true);
          return null;
        },
      );
    },
  );
}
```

5. Actualizar el dartdoc de la clase: "Ninguna lleva parámetro" sigue siendo cierto. Agregar una
   línea: "El asistente 'Actualizar RIF' y sus OTP también viven aquí: escriben el expediente de
   quien inició sesión".

- [ ] **Step 4: Conectar el comprobante con el asistente**

En `lib/core/router/credentials_routes.dart`, agregar
`import 'package:seniat/core/router/profile_routes.dart';` y cambiar el builder de `taxId` por:

```dart
      builder: (context, state) => TaxIdReceiptScreen(
        onBack: context.canPop() ? context.pop : null,
        onUpdate: () => context.push<bool>(ProfileRoutes.rifUpdate),
      ),
```

- [ ] **Step 5: Correr los tests del router**

Run: `fvm flutter test test/core/router/`
Expected: PASS, incluido el test nuevo.

- [ ] **Step 6: Documentar**

`docs/features/profile.md`. Agregar la sección "Asistente Actualizar RIF" con:
- **Qué es:** el flujo de la demo `ActualizarRIFScreen`, que se abre desde "Datos personales y
  RIF".
- **Rutas:** `/perfil/rif/actualizar`, `/perfil/rif/actualizar/otp-correo` y
  `/perfil/rif/actualizar/otp-telefono`.
- **Endpoints:** `PUT /api/taxpayers/email/me`, `PATCH /api/taxpayers/phones/me` y
  `PUT /api/taxpayers/addresses/me`, por `TaxpayerUpdateRepository`, en ese orden y cortando en la
  primera falla.
- **Estado:** `RifUpdateNotifier` y `RifUpdate`, con `WriteOutcome` por dato. Los OTP solo
  verifican y no escriben.
- **Diferencias con la demo:**
  - el cierre dice "actualizados" y no muestra número de solicitud;
  - "Ver comprobante RIF" en lugar de "Imprimir";
  - la dirección usa los campos reales del padrón;
  - el nombre va en un solo renglón ("Nombre o razón social"), porque `UserProfile` no separa
    nombres y apellidos;
  - "Cargas familiares" figura como "No disponible".
- **Empresa vinculada:** el botón aparece deshabilitado, porque los endpoints `me` escriben el
  expediente de quien inició sesión.
- **Fuera de alcance:** la pantalla "Domicilios" con "Otras direcciones" de la demo.
- En "Modelo de datos", sumar `UserProfile.fiscalYearEnd`.

`docs/backend-api.md`. En la sección de `GET /api/taxpayers/profile/me` agregar:

> La app también lee `fiscalYearEnd` (cierre fiscal, del que solo importan día y mes),
> `commercialRegistry.economicActivityCode/Description/registrationDate` y el **primer** elemento
> de `personalSignatures` (la actividad económica de una persona natural). El comprobante de RIF
> no tiene fuente para estos datos: número de comprobante, clase IVA, estado civil, fecha de
> nacimiento, nacionalidad, gerencia regional y tipo de sociedad. Se muestran como "No
> disponible" fuera de `dev`.

`README.md`: comprobar con `grep -n "features/credentials.md\|features/profile.md" README.md`. Si
falta alguno, agregarlo al índice de features con el mismo formato que las demás entradas.

- [ ] **Step 7: Analizar y commitear**

Run: `fvm flutter analyze`
Expected: `No issues found!`

```bash
git add lib/core/router test/core/router docs README.md
git commit -m "feat(router): wire the RIF update wizard to the receipt

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 8: Cierre de fase 3**

Run: `make ci`
Expected: formato sin cambios, `No issues found!` y `All tests passed!`.

Probar a mano en el simulador con `make run-dev`:
1. Perfil → Datos personales y RIF: comprobante completo y botones.
2. Actualizar RIF → cambiar el correo → OTP `123456` → "Datos actualizados" → Ver comprobante.
3. Cambiar a la empresa vinculada → el RIF de la empresa, con "Actualizar RIF" deshabilitado y su
   nota.

Pegar la salida real de `make ci` y **parar a esperar el visto bueno**.
