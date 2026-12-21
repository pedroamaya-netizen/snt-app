# Calendario tributario compartido (PN / PJ)

Fecha: 2026-10-06 · Estado: diseño aprobado en conversación, pendiente de revisión escrita

Fuente: demo de Figma Make en `../App SENIAT PN y PJ (Actualización)` (`CalendarioScreen` en
`src/app/App.tsx`) y su especificación `src/imports/MD-PANTALLA-CALENDARIO-APP-SENIAT-MOBILE.md`.

## Objetivo

Reemplazar la pestaña Calendario por **una sola pantalla para los dos perfiles**: cuadrícula
mensual, compromisos del día seleccionado, próximos compromisos y los compromisos sin fecha. Lo que
cambia entre persona natural y empresa es la **data del perfil activo**, no la pantalla.

Hoy la rama 4 del shell muestra `CompanyCalendarScreen` (una agenda que lee el workspace demo de
la empresa) con el perfil de empresa, y `PendingDesignScreen` con el personal.

**Solo se modifica `app-contribuyente-mobile`.** El demo y el backend no se tocan.

### Fuera de alcance

- Calcular fechas de vencimiento a partir del período: sería inventar una regla tributaria, y el
  MD lo prohíbe.
- Que el Inicio ("Próximas fechas") lea de la misma fuente: sigue con su `HomeDashboard`.
- Mover las fechas de las obligaciones demo (ver § 6).
- Refactorizar la Cartelera más allá de lo necesario para compartir su fuente.

## 1. Decisiones tomadas

| Pregunta | Decisión |
|---|---|
| Origen de los datos | **Real donde se pueda**: la misma fuente que la Cartelera, `PortfolioRepository.obligations(profile)` |
| Compromisos reales sin `fechaVencimiento` | Van a una sección **"Sin fecha de vencimiento"**; no entran en la cuadrícula |
| Orden de la barra inferior | **Inicio · Cartelera · Calendario · Perfil**, como el demo |
| Dónde vive el código | **Dentro de `features/portfolio`** (opción A) |
| Agenda vs. cuadrícula | **Cuadrícula mensual**, como el demo. Se revierte la decisión "agenda, no cuadrícula" de `docs/features/company.md` |

### Por qué en `features/portfolio`

Cartelera y Calendario son dos vistas de las mismas obligaciones (§ 4 del MD). Una feature
`calendar` aparte tendría que importar `portfolio` (prohibido por la regla 6 de CLAUDE.md), o mover
el repositorio, el mapper y la entity a `core/` (un refactor que el MD pide no hacer), o duplicar el
mapeo de compromisos y la decisión real/demo por perfil (dos fuentes que pueden discrepar).

### Qué es real y qué es demo

Lo decide `PortfolioRepositoryImpl`, que no cambia:

| Perfil | Fuente | ¿Trae fechas? |
|---|---|---|
| Persona natural | `GET /api/compromisos` | No hoy: `fechaVencimiento` llega `null` |
| Empresa con sesión propia | `GET /api/compromisos` | No hoy |
| Empresa vinculada a una persona | `PortfolioDemoSource.companyObligations` | Sí |
| Sin identidad de sesión (fake auth) | `PortfolioDemoSource` | Sí |

Con datos reales, la cuadrícula queda sin puntos y todo cae en "Sin fecha de vencimiento" hasta
que backend mande la fecha. Cuando la mande, se completa sola, sin tocar la app. Es el comportamiento
buscado: la pantalla no muestra fechas que el SENIAT no informó.

## 2. Dominio (`features/portfolio/domain`)

### 2.1 `CalendarDay`

Value object de Dart puro, `@immutable`, con constructor `const`:

```dart
const CalendarDay(2026, 8, 5)
```

- Campos `year`, `month`, `day`. Implementa `Comparable<CalendarDay>`, `==` y `hashCode`.
- `static CalendarDay of(DateTime)` toma la fecha local e ignora la hora.
- Sirve para comparar y agrupar; no formatea.

**No es `DateTime`** por dos razones:

1. `DateTime` no tiene constructor `const`, y las listas de `PortfolioDemoSource` son `static const`.
2. Una fecha límite fiscal es un día, sin hora ni zona horaria. Con `DateTime`, el mismo
   vencimiento podría caer en días distintos según dónde se construya.

Vive en su propio archivo, `domain/entities/calendar_day.dart`. No usa freezed: la clase es trivial
y escribirla a mano evita codegen.

### 2.2 `TaxObligation.dueDate`

Campo nuevo y opcional en la entity: `CalendarDay? dueDate`.

- `deadline` (texto) y `daysLeft` **quedan como están**, para que la Cartelera no cambie.
- La entity sigue usando freezed: `CalendarDay` no es una colección, así que no cae en la trampa
  de la sección 7 de CLAUDE.md.

### 2.3 `ObligationCalendar`

Clase de Dart puro en `domain/obligation_calendar.dart`. Se construye con `List<TaxObligation>` y
expone:

| Miembro | Devuelve |
|---|---|
| `on(CalendarDay day)` | Obligaciones con `dueDate == day`, en el orden de entrada |
| `hasObligations(CalendarDay day)` | Si el día lleva punto |
| `firstDayWithObligationsIn(int year, int month)` | Primer día del mes con compromisos, o `null` |
| `upcoming({required CalendarDay from})` | Con `dueDate >= from`, ordenadas por fecha (estable ante empates) |
| `undated` | Sin `dueDate`, en el orden de entrada (el de la Cartelera: por período) |
| `isDemo` | `true` si hay obligaciones y ninguna es `isPaymentCommitment` (una lista vacía no es demo: puede ser una sesión real sin deudas) |

La vista no hace cuentas sobre fechas de obligaciones; todo pasa por esta clase.

## 3. Datos (`features/portfolio/data`)

- **`payment_commitment_mapper.dart`** llena `dueDate` desde `fechaVencimiento` con el
  `parseIsoDate` existente (`core/tax_account/tax_account_format.dart`) y `CalendarDay.of`. Con
  `null` o una fecha ilegible, `dueDate` queda `null`.
- **`portfolio_demo_source.dart`**: cada obligación recibe `dueDate` igual a su `deadline` actual.
  Por ejemplo, `deadline: '05/08/2026'` lleva `dueDate: CalendarDay(2026, 8, 5)`.

No se agrega un notifier. La pantalla lee el `obligationsProvider` existente: observa
`activeProfileProvider`, así que cambiar de perfil recarga Cartelera y Calendario juntos, y su
retry automático ya está desactivado.

## 4. Pantalla `CalendarScreen` (`features/portfolio/presentation/screens/calendar_screen.dart`)

`ConsumerStatefulWidget`. Es una pestaña: no lleva botón de volver. **No navega**: recibe
`ValueChanged<String>? onObligation` (regla 4 del design system).

### 4.1 Estructura

De arriba hacia abajo:

1. **`DetailHeader.compact`**
   - título: "Calendario"
   - subtítulo: "Consulta tus próximas fechas y compromisos tributarios"
2. **Un `ListView` con el resto.** Hay un solo scroll vertical, sin scroll horizontal, con padding
   `AppSpacing.md` y espacio inferior suficiente sobre la barra.
   1. **Tarjeta del mes** (`AppCard`):
      - Fila `‹  Octubre 2026  ›`. Cada flecha es un botón de al menos `minTouchTarget` (44) con
        semántica "Mes anterior" / "Mes siguiente". El nombre del mes se escribe con texto propio
        en español ("Enero"…"Diciembre"), sin `intl`.
      - Encabezado `L M M J V S D`.
      - Cuadrícula de 7 columnas que empieza el lunes, con celdas vacías antes del día 1.
      - Leyenda: punto "Con compromisos" y marco "Hoy".
   2. **"Compromisos del día"** (`SectionHeader`), con la fecha seleccionada `dd/MM/yyyy` a la
      derecha.
      - Con compromisos: un `ObligationCard` por cada uno, separados por `AppSpacing.xs`.
      - Sin compromisos: una fila compacta con icono y "No tienes compromisos para esta fecha.".
        No se usa `EmptyStateView`, que ocupa demasiado para lo que pide el MD (§ 11).
   3. **"Próximos compromisos"**: `upcoming(from: hoy)` con `ObligationCard`. Si no hay
      ninguno, una línea: "No tienes compromisos próximos con fecha.".
   4. **"Sin fecha de vencimiento"**: solo si `undated` no está vacío. Lleva la nota "El SENIAT aún
      no informa la fecha límite de estos compromisos." y los `ObligationCard` correspondientes.
   5. **Nota al pie, solo si `isDemo`**: "Información demostrativa. No constituye un calendario
      fiscal oficial."

Las tarjetas son el **`ObligationCard` de la Cartelera sin cambios**: mismo borde de prioridad,
misma pastilla y mismo icono. No aparece un sistema de badges nuevo (§ 9 del MD). Tocar una abre el
detalle de obligación que ya existe.

### 4.2 Celdas

Ningún estado depende solo del color (§ 16 del MD).

| Estado | Tratamiento |
|---|---|
| Seleccionado | Fondo `AppColors.navy`, número en `textOnDark` |
| Hoy (no seleccionado) | Borde `AppColors.blue` y la palabra "Hoy" debajo del número |
| Con compromisos | Punto debajo del número: `tricolorRed`, o `tricolorYellow` si está seleccionado. Uno o varios compromisos dan un único punto |
| Normal | Número en `textPrimary` |

- Semántica de cada celda: botón, "5 de agosto", más ", 2 compromisos" si los tiene, y
  `selected` si está seleccionado.
- Cada celda lleva `Key('calendar_day_YYYY-MM-DD')` para los tests.
- Los colores y radios salen de los tokens; no hay literales (regla 1 de la UI).

### 4.3 Estado de la pantalla

Estado de widget (como el filtro de la Cartelera), no del notifier:

- `_visibleMonth` (año y mes) y `_selected` (`CalendarDay`).
- **Al abrir:** el mes actual, con hoy seleccionado.
- **Al cambiar de mes:** se selecciona `firstDayWithObligationsIn(mes)`; si no hay, hoy si cae en
  ese mes; si tampoco, el día 1 (es la lógica del demo).
- **Al cambiar de perfil:** el contenido lleva `key` derivada del perfil activo, así que el estado
  se reinicia a hoy y no arrastra la selección del otro perfil.
- **Al volver a tocar la pestaña:** la reinicia a su raíz, como ya hace `HomeShell`.
- "Hoy" sale de `DateTime.now()` pasado por `CalendarDay.of`. Para los tests, la pantalla acepta un
  parámetro opcional `DateTime Function()? clock`.

### 4.4 Carga y error

Es el mismo `switch` sobre `AsyncValue` que `PortfolioScreen`:

- **Carga:** `CircularProgressIndicator` debajo del encabezado.
- **Error:** el `_ErrorView` de la Cartelera, con "Reintentar". Pasa de privado en
  `portfolio_screen.dart` a `presentation/widgets/portfolio_error_view.dart`, porque ahora lo
  usan dos pantallas (regla 3).

### 4.5 Tipografía grande y teléfono chico

A 320px de ancho, cada celda mide unos 38px, y un "30" al 160% junto con el punto y "Hoy" no entra.
Por eso **solo la cuadrícula** (encabezado de días y celdas) se envuelve en
`MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)`. El resto de la pantalla escala sin
límite. La fila del mes usa `Flexible` para que "Septiembre 2026" no empuje las flechas.

## 5. Navegación y shell

- **`app_router.dart`, rama 4 (`Routes.homeCalendar`):**
  `CalendarScreen(onObligation: (id) => context.push(PortfolioRoutes.obligationPath(id)))` para
  los dos perfiles. Desaparecen el `Consumer`, el `switch` por perfil y el `PendingDesignScreen`.
- **`_openDestination`:** `HomeDestination.calendar` pasa a `route: Routes.homeCalendar`. Se abre
  con `go`, porque es una rama del shell, como `portfolio`.
- **`home_shell.dart`:** `_tabs` queda en el orden `Inicio (0) · Cartelera (1) · Calendario (4) ·
  Perfil (3)`. El icono de Calendario no cambia.
- **Se elimina:**
  - `CompanyCalendarScreen`;
  - `CompanyCalendarEvent` (en `company_work.dart`, con su `.freezed.dart` regenerado);
  - el campo `CompanyWorkspace.calendar` y `_calendar` de `CompanyDemoWorkspace`;
  - las referencias en `company_screens_test.dart` y `company_repository_impl_test.dart`.

## 6. Datos demo con fechas pasadas

Las obligaciones demo personales son de julio a septiembre de **2025** y las de empresa de agosto
de **2026**. Hoy (2026-10-06), en modo demo, el calendario abre en un mes vacío y "Próximos
compromisos" sale vacío. Los compromisos se ven navegando hacia atrás.

**No se mueven en este trabajo**: la Cartelera muestra `daysLeft` fijos, y cambiar solo las fechas
los desalinearía. Queda anotado en `docs/features/portfolio.md`.

## 7. Tests

| Qué | Dónde |
|---|---|
| `CalendarDay`: `of` ignora la hora, orden e igualdad | `test/features/portfolio/domain/calendar_day_test.dart` |
| `ObligationCalendar`: `on` con varios en un día, `upcoming` desde hoy y ordenado, `undated`, `firstDayWithObligationsIn`, `isDemo` | `test/features/portfolio/domain/obligation_calendar_test.dart` |
| Mapper: `fechaVencimiento` presente → `dueDate`; `null` o ilegible → `null` | `test/features/portfolio/data/payment_commitment_mapper_test.dart` |
| `CalendarScreen` con repositorio mockeado (mocktail) y `clock` fijo: punto en días con compromisos, tocar un día actualiza "Compromisos del día", dos compromisos el mismo día con un solo punto, día vacío, navegar meses, sección "Sin fecha", nota demo solo con datos demo, tocar una tarjeta llama a `onObligation`, cambio de perfil reinicia la selección, error con "Reintentar" | `test/features/portfolio/presentation/calendar_screen_test.dart` |
| Sin desborde a 320px con `textScaleFactor` 1.6 | mismo archivo |
| Orden de pestañas `Inicio · Cartelera · Calendario · Perfil` | `test/features/home/presentation/home_screens_test.dart` |
| Rama 4 muestra `CalendarScreen` en los dos perfiles; "Mi Calendario" del Inicio personal abre la pestaña | `test/core/router/app_router_test.dart` |

## 8. Documentación

- **`docs/features/portfolio.md`:** pantalla Calendario, `CalendarDay`, `ObligationCalendar`,
  sección "Sin fecha", la limitación de `fechaVencimiento` y las fechas demo pasadas.
- **`docs/features/home.md`:** orden nuevo de la barra; la rama 4 renderiza `CalendarScreen` en los
  dos perfiles; se borra "El calendario personal todavía no existe".
- **`docs/features/company.md`:** salen `CompanyCalendarEvent`, la ruta del calendario y la
  decisión "agenda, no cuadrícula".
- **`README.md`:** la descripción de Cartelera menciona el Calendario y la de Empresa ya no.

## 9. Criterios de aceptación (del MD, adaptados)

1. La barra muestra **Inicio · Cartelera · Calendario · Perfil** en los dos perfiles.
2. La pestaña Calendario abre la misma pantalla para PN y PJ; la data cambia con el perfil activo.
3. Hay navegación mensual, día actual marcado, día seleccionado marcado y punto en los días con
   compromisos (uno solo aunque haya varios).
4. Seleccionar un día actualiza "Compromisos del día"; un día vacío muestra el estado vacío
   compacto.
5. "Próximos compromisos" lista lo que tiene fecha desde hoy, en orden cronológico.
6. Los compromisos reales sin fecha aparecen en "Sin fecha de vencimiento" y no en la cuadrícula.
7. Las tarjetas son las de la Cartelera y abren el detalle existente.
8. "Mi Calendario" del Inicio personal abre la pestaña Calendario.
9. Sin desborde a 320px con tipografía al 160%.
10. `fvm flutter analyze` sin issues y `fvm flutter test` en verde.
