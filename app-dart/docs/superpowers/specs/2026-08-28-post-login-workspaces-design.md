# Diseño: los dos espacios de trabajo posteriores al login

Maquetación de las pantallas que siguen al inicio de sesión, en las dos versiones que la app ya
distingue: **espacio personal** (persona natural) y **espacio empresa** (persona jurídica).

- **Fuente:** `App SENIAT PN y PJ v3`, la demo ejecutable de Figma Maker (`src/app/App.tsx`,
  11.236 líneas) y sus diez prompts incrementales en `src/imports/`.
- **Estado:** sin backend. Todo sale de demo sources, igual que hace hoy `HomeDemoSource`.
- **Fecha:** 2026-08-28.

---

## 1. Contexto

El Inicio ya está construido en sus dos versiones (`PersonalHomeView` y `CompanyHomeView`), pero
todo lo que cuelga de él no: las tres pestañas que no son Inicio son `PendingDesignScreen`, y los
accesos rápidos terminan en un `SnackBar` que nombra el destino en vez de abrirlo.

El prompt v10 de la demo —*Separación de perfiles*— define el problema en sus términos: la app tiene
que dejar clarísimo si estás operando como vos mismo o en nombre de una empresa, y eso no se
resuelve pintando el encabezado de otro color. Se separan identidad, lenguaje, datos, indicadores,
acciones, navegación, permisos, documentos, notificaciones e historial.

Esta spec cubre el **núcleo** de ese trabajo. Fiscalizaciones y el grueso de Facturación quedan para
una segunda tanda; la sección 9 lo detalla.

---

## 2. Alcance

### 2.1 Dentro

39 pantallas nuevas, repartidas en 7 features nuevas y 1 ampliada.

| Feature | Pantallas | Perfil |
|---|---|---|
| `portfolio` | Cartelera, Mi Cartelera Fiscal, detalle de requisito, detalle de obligación | ambos |
| `documents` | Documentos, detalle de documento | personal |
| `profile` | Perfil, Seguridad, Apariencia, Empresas vinculadas | personal |
| `notifications` *(existe)* | Centro de notificaciones, Preferencias | ambos |
| `support` | Asistente, Consultas ciudadanas, detalle de consulta, Ayuda antifraude | ambos |
| `credentials` | RIF digital, Certificado electrónico | ambos |
| `invoicing` | Facturas (personal), Facturación (empresa) | ambos |
| `company` | 19 pantallas del espacio empresa | empresa |

Más tres cambios transversales: `ActiveProfile` sube a `core/`, el shell pasa de 4 a 7 ramas, y
aparece el indicador de contexto persistente.

### 2.2 Fuera

Ver la sección 9. En resumen: Fiscalizaciones (20 pantallas), Nueva factura y sus derivados (5),
Declaración y Pago personales, el registro de empresa desde el perfil (6), y la actualización de
cédula y domicilio desde el perfil.

---

## 3. Decisiones arquitectónicas

### 3.1 `ActiveProfile` sube a `core/profile/`

Hoy `ActiveProfile` y `activeProfileProvider` viven en `features/home/`. A partir de esta tanda los
consumen ocho features: la Cartelera necesita saber de quién son las obligaciones, el Centro de
notificaciones necesita etiquetar cada aviso, y el indicador de contexto va en todas las pantallas.

La regla 6 de CLAUDE.md prohíbe que `features/portfolio` importe `features/home`. Se mueven la
entity y el notifier a `lib/core/profile/`.

No es una excepción a la regla "core no conoce features": es un reencuadre correcto. El perfil
activo es **estado de sesión**, del mismo rango que `SessionController` —de hecho el logout tiene
que resetearlo—, y no un detalle de la pantalla de Inicio. `features/home` pasa a importarlo como
cualquier otra feature.

Archivos que se tocan: `active_profile.dart` y `active_profile_notifier.dart` cambian de carpeta;
`home_shell.dart`, `home_notifier.dart`, `home_screen.dart`, `profile_switcher_sheet.dart` y
`app_router.dart` actualizan el import. Es un movimiento mecánico y los tests existentes lo cubren.

### 3.2 El shell pasa de 4 a 7 ramas

Se conserva el mecanismo de `HomeShell` —ramas fijas, `tabsFor(profile)` decide cuáles se ven y cómo
se rotulan— y se amplía el número de ramas:

| Rama | Ruta | Personal | Empresa |
|---|---|---|---|
| 0 | `/home` | Inicio | Empresa |
| 1 | `/home/cartelera` | Cartelera | Cartelera |
| 2 | `/home/facturas` | Facturas | Facturación |
| 3 | `/home/documentos` | Documentos | — |
| 4 | `/home/perfil` | Perfil | — |
| 5 | `/home/calendario` | — | Calendario |
| 6 | `/home/mas` | — | Más |

Personal muestra 0·1·2·3·4. Empresa muestra 0·1·5·2·6, en ese orden visual: Empresa · Cartelera ·
Calendario · Facturación · Más, que es el de la demo. Como `HomeTab` ya separa el índice de rama del
índice visual, el orden es libre y no hace falta reordenar ramas.

**Las ramas 1 y 2 son compartidas y cambian de contenido según el perfil.** La demo hace lo mismo:
`empresa-cartelera-emp` redirige a `cartelera`. Duplicarlas en ramas separadas por perfil daría 9
ramas para mostrar como mucho 5, y rompería la propiedad que hoy tiene el shell de conservar el
estado de la pestaña al cambiar de perfil.

La lógica de rama huérfana que ya existe cubre los casos nuevos sin cambios: si estás parado en
Documentos o Perfil y cambiás a una empresa, saltás a la rama 0 en el `addPostFrameCallback`.

### 3.3 Las pantallas de detalle se empujan sobre el navigator raíz

Todo lo que no es una de las 7 ramas se abre a pantalla completa, **sin barra inferior**, con
`parentNavigatorKey: rootNavigatorKey`.

Es una desviación consciente de la demo, que en contexto de empresa conserva la barra en
Notificaciones, Consultas, Asistente y Calendario. En la demo eso es gratis porque no hay pila de
navegación: hay una variable `screen`. En Flutter, mantener la barra en una pantalla empujada exige
colgarla de una rama, y entonces "volver" desde ella deja de ser un `pop` y pasa a depender de qué
rama estaba activa. El costo no se justifica: son pantallas que se abren desde el menú Más o desde
la campana, y de las que uno vuelve con el botón atrás.

### 3.4 Indicador de contexto persistente

La v10 §6 exige que toda pantalla diga desde qué perfil se está operando:

- Personal: `Perfil personal · Mariana Salas`
- Empresa: razón social en una línea, `Mariana Salas · Accionista` en la siguiente

Se resuelve con un componente nuevo en `core/widgets/profile_context_bar.dart`, que lee
`activeProfileProvider` y se coloca en el encabezado de cada pantalla nueva. Cumple la regla del
design system: se crea en `core/` porque lo necesitan las ocho features, no una.

El encabezado de las pantallas de detalle es el de la demo: gradiente azul oscuro, botón de volver
circular, título, y debajo el indicador. Se extrae como `DetailHeader` en `core/widgets/`, porque
39 pantallas repitiéndolo a mano es exactamente lo que produce las diferencias de 2px entre
pantallas hechas en semanas distintas.

### 3.5 Roles de empresa

El espacio empresa se comporta distinto según quién opera. La demo define cuatro roles con listas de
permisos explícitas:

| Rol | Persona | Permisos |
|---|---|---|
| Representante legal | Carlos Rivas | declarar, pagar, firmar, personas, fiscalización, facturar, cartelera, estructura |
| Contadora externa | Ana Pérez | declarar, cartelera, retenciones, facturar-consulta |
| Operadora de facturación | Lucía Torres | facturar, sello, borradores |
| Accionista | Mariana Salas | consultar, estructura |

El rol determina los accesos rápidos del Inicio empresarial, qué tareas se ven, qué ítems del menú
Más salen con candado, y si "Firmar y presentar" aparece o se reemplaza por un aviso.

Se modela como `CompanyRole` en `features/company/domain/entities/`, con el conjunto de permisos
como `Set<CompanyPermission>` y un helper `can(permission)`. Los ítems restringidos derivan a
`EmpresaAccionRestringida` → `EmpresaSolicitarAcceso`.

**Se conserva el selector de rol del Inicio empresarial que trae la demo.** Es un recurso de
demostración, no de producto —en producción el rol lo determina el backend—, pero sin él no hay
forma de recorrer las cuatro variantes que la v10 §23 pide entregar. Va marcado como tal en el
dartdoc y en el doc de la feature, y sale del árbol el día que haya backend.

### 3.6 Los datos se separan por perfil en `data`, no en la UI

La v10 §3 prohíbe mezclar obligaciones, facturas, carteleras, declaraciones, pagos, certificados,
borradores y actividad entre espacios. Esa separación se hace en la capa `data`: cada repositorio
recibe el `ActiveProfile` y devuelve los datos de ese perfil. Filtrar en la UI dejaría el dato
cargado en memoria y a un `if` de distancia de aparecer donde no debe.

**Identidades de demostración**, unificadas con las que el repo ya usa en `HomeDemoSource`:

| | Personal | Empresa |
|---|---|---|
| Nombre | Mariana Salas | Inversiones Orinoco Digital, C.A. |
| RIF | V-00.000.001 | J-00000002-2 |
| Operador | — | Mariana Salas · Accionista |

La demo es inconsistente consigo misma: las pantallas viejas usan "María González / Comercial MG,
C.A." y las nuevas "Mariana Salas / Inversiones Orinoco Digital". El repo ya adoptó la segunda al
maquetar el Inicio; se descarta la primera y se reescriben los datos que la mencionan.

### 3.7 La transición entre perfiles no es una ruta

La v10 §24 pide una transición breve al cambiar de perfil, con nombre, RIF y una frase que confirma
el contexto nuevo. La demo la implementa como una pantalla (`perfil-transicion`) que se
auto-descarta con un timer.

En Flutter se hace como un overlay dentro del flujo del selector, no como ruta. Una ruta que se
descarta sola pelea con el botón atrás del sistema, aparece en la pila si alguien vuelve, y obliga a
razonar qué pasa si el usuario navega mientras corre el timer. El overlay no tiene ninguno de esos
problemas y produce el mismo efecto visual.

Respeta `MediaQuery.disableAnimations`: con reducción de movimiento el cambio es inmediato, igual
que hace hoy la tarjeta colapsable del Inicio personal.

---

## 4. Rutas

Constantes nuevas en `core/router/routes.dart` para las ramas, y un archivo por espacio para los
detalles: `core/router/portfolio_routes.dart`, `profile_routes.dart` y la ampliación de
`company_routes.dart`.

### 4.1 Ramas del shell

`/home` · `/home/cartelera` · `/home/facturas` · `/home/documentos` · `/home/perfil` ·
`/home/calendario` · `/home/mas`

### 4.2 Detalles

| Ruta | Pantalla |
|---|---|
| `/cartelera/mi-cartelera` | Mi Cartelera Fiscal |
| `/cartelera/requisito/:id` | Detalle de requisito |
| `/obligacion/:id` | Detalle de obligación |
| `/documento/:id` | Detalle de documento |
| `/rif` | RIF digital |
| `/certificado` | Certificado electrónico |
| `/notificaciones` | Centro de notificaciones |
| `/notificaciones/preferencias` | Preferencias de notificación |
| `/consultas` | Consultas ciudadanas |
| `/consultas/:id` | Detalle de consulta |
| `/asistente` | Asistente tributario |
| `/ayuda/antifraude` | Ayuda antifraude |
| `/perfil/seguridad` | Seguridad |
| `/perfil/apariencia` | Apariencia |
| `/perfil/empresas` | Empresas vinculadas |
| `/empresa/tareas` | Mis tareas en esta empresa |
| `/empresa/declaraciones` | Declaraciones |
| `/empresa/declaraciones/:id` | Detalle de declaración |
| `/empresa/pagos` | Pagos y compromisos |
| `/empresa/firmas` | Firmas pendientes |
| `/empresa/estructura` | Accionistas, representantes y beneficiarios |
| `/empresa/expediente` | Expediente societario |
| `/empresa/establecimientos` | Establecimientos |
| `/empresa/actividad` | Actividad y auditoría |
| `/empresa/trazabilidad` | Trazabilidad |
| `/empresa/personas` | Personas y accesos |
| `/empresa/personas/invitar` | Invitar operador |
| `/empresa/personas/invitacion-enviada` | Invitación enviada |
| `/empresa/personas/operador/:id` | Detalle de operador |
| `/empresa/personas/operador/:id/suspender` | Suspender operador |
| `/empresa/restringido` | Acción restringida |
| `/empresa/solicitar-acceso` | Solicitar acceso |

Ninguna entra en `Routes.publicRoutes`: quedan protegidas por el default seguro del guard.

**Las URL con parámetro se construyen siempre con un builder que termina en `assert`**, nunca
interpolando el patrón a mano. La sección 7 de CLAUDE.md documenta por qué: una ruta con un
parámetro sin resolver igual matchea, y el parámetro toma el valor literal `":id"` sin que nada
falle a la vista. `OnboardingRoutes.pathFor` es el precedente a copiar.

`/empresa/restringido` recibe acción, módulo y rol requerido como **query params**, no por `extra`:
así la pantalla sobrevive a un restore de estado y el `assert` puede verificarlos.

---

## 5. Modelo de datos

Cada feature repite la estructura que ya usa `home`: entities en `domain/entities/`, repositorio
abstracto en `domain/`, `data/<feature>_demo_source.dart` con los datos de la demo y
`data/<feature>_repository_impl.dart` que los sirve. Sin DTO: sin endpoints no hay JSON que
reflejar.

### 5.1 Entities principales

| Feature | Entities |
|---|---|
| `portfolio` | `TaxObligation` (tipo, título, vencimiento, prioridad, estado, monto, beneficio, días restantes), `PortfolioRequirement` (grupo, título, disponibilidad, vigencia, detalles, documentos, alerta), `RequirementDocument` |
| `documents` | `TaxDocument` (nombre, tipo, estado, emisor, emisión, vencimiento, si es de cartelera, grupo, período) |
| `profile` | `ProfileSummary`, `ProfileMenuSection` / `ProfileMenuItem`, `SecuritySettings`, `LinkedCompanySummary` |
| `notifications` | `TaxNotification` (tipo, categoría, título, cuerpo, cuerpo extendido, tiempo, leída, acción, fuente, **perfil de origen**), `NotificationFilter` |
| `support` | `CitizenConsultation` (título, resumen, descripción, objetivo, aplica a, beneficios, consideraciones, estado, fechas, participantes, respuesta, resultados, FAQ), `AssistantMessage`, `AssistantPreset` |
| `credentials` | `TaxIdCard`, `ElectronicCertificate` |
| `invoicing` | `Invoice` (id, cliente, RIF, fecha, monto, estado, tipo, tipo de documento, sello, timeline, ítems) |
| `company` | `CompanyRole`, `CompanyPermission`, `CompanyTask`, `CompanyFiling`, `CompanyPayment`, `PendingSignature`, `Shareholder`, `LegalRepresentative`, `Establishment`, `ActivityLogEntry`, `CompanyPerson`, `Operator`, `OperatorInvitation`, `CalendarEvent`, `RestrictedAction` |

### 5.2 Trampa de freezed a tener presente

`freezed` 3.2.5 **genera código que no compila si una clase tiene un campo de colección** —lo dice la
sección 7 de CLAUDE.md, y el analyzer no lo marca: el error aparece recién al correr los tests.

Varias de las entities de arriba tienen listas: `PortfolioRequirement.docs`, `Invoice.items`,
`Invoice.timeline`, `CitizenConsultation.faq`, `CompanyRole.permissions`. **Esas se escriben a mano
con `@immutable`**, igual que `PersonalDashboard` y `CompanyDashboard`. Las que no tienen
colecciones sí usan freezed.

Conviene decidirlo antes de escribir cada entity: descubrirlo al correr los tests cuesta una vuelta
completa de `make gen`.

### 5.3 Notificaciones y perfil de origen

`TaxNotification` lleva el perfil al que pertenece. El Centro las filtra por *Todas · Personales ·
`<empresa>`*, y abrir una que no es del perfil activo dispara la confirmación de cambio que pide la
v10 §19: informar, confirmar, cambiar perfil, abrir destino. Es el único punto de la tanda donde una
pantalla cambia el perfil activo por sí sola, y por eso pasa por un diálogo explícito.

---

## 6. Estados

Cada feature expone un `AsyncNotifier` con codegen que observa `activeProfileProvider`, igual que
`HomeNotifier`:

| Estado | UI |
|---|---|
| cargando | spinner centrado |
| datos | la pantalla |
| vacío | ilustración + texto, cuando la lista queda en cero para ese perfil o rol |
| error | mensaje + "Reintentar" |

Dos cosas que se heredan de `home` y no se re-discuten:

- **`@Riverpod(retry: _noAutoRetry)` en todo provider que haga I/O.** Riverpod 3 reintenta sin
  límite por defecto, y además un `build()` que lanza con retry activo hace que `.future` nunca
  complete y cuelgue el test hasta el timeout.
- **Cambiar de perfil reconstruye el provider**, así que la pantalla entra por su estado de carga en
  vez de mostrar por un frame los datos del perfil anterior.

El estado vacío es nuevo y aparece de verdad: con el rol de accionista, "Mis tareas en esta empresa"
queda en una sola tarea, y con el de operadora, "Firmas pendientes" queda en cero.

---

## 7. Errores

Sin cambios respecto de lo que ya hay. `Result<T>` y `Failure` sellados, consumidos con `switch`
exhaustivo. Los demo sources devuelven `Success` salvo en los casos que la demo modela como error
—pedir el panel de un RIF que no está vinculado al usuario, que ya devuelve `Error`—.

La v10 §25 pide además estados de discrepancia de perfil: acción iniciada desde el perfil
equivocado, borrador que pertenece a otro perfil, acceso empresarial vencido. Se modelan como una
variante `ProfileMismatchFailure`, y la regla es la que fija el prompt: detener la acción sensible,
decir cuál es el perfil correcto, ofrecer cambiar, no perder lo cargado.

Agregar esa variante hace que el compilador señale todos los `switch` que hay que completar. Eso es
lo esperado; se completan.

---

## 8. Interfaz

Aplican sin excepción las reglas del design system:

1. **Ningún literal de color, tamaño de fuente o radio en una pantalla.** Todo de `AppColors`,
   `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`. La demo está llena de `#162D73` y
   `#168A5B` en línea: se traducen a tokens, y los que falten se agregan a `AppColors`.
2. **Las pantallas usan los componentes de `core/widgets/`.** Esta tanda agrega `ProfileContextBar`,
   `DetailHeader`, `SegmentedTabs` (lo piden estructura societaria, expediente y personas y
   accesos), `EmptyState`, `StatusChip` y `TimelineList`.
3. **Un componente se crea cuando lo necesitan dos pantallas.** Lo específico vive en
   `features/<feature>/presentation/widgets/`.
4. **Las pantallas no navegan solas**: reciben callbacks y el router decide.
5. **Los textos que lee el usuario llevan acentos**; los comentarios del código van en ASCII.
6. **Toda pantalla sobrevive a 320px con tipografía al 160%**, con el contenido dentro de un scroll
   y las filas de texto en `Wrap` o `Flexible`.

**Tema oscuro: no existe.** La sección 3 de CLAUDE.md dice que `core/theme/` tiene "ThemeData claro
y oscuro", y eso hoy es falso: `AppColors` es una paleta plana clara, `app_theme.dart` construye un
solo `ThemeData` y `bootstrap.dart` fija `ThemeMode.light`. La pantalla de Apariencia se maqueta con
las tres opciones de la demo y persiste la elección en `AppPreferences`, pero **"Oscuro" queda
deshabilitada con la leyenda de que llega más adelante**: un selector que promete un tema
inexistente es peor que no tenerlo. Construir la paleta oscura y auditar 39 pantallas con ella es un
proyecto aparte. Hay que corregir esa línea de CLAUDE.md en el mismo commit.

---

## 9. Fuera de alcance

| Qué | Cuántas pantallas | Por qué |
|---|---|---|
| Fiscalizaciones completas | 20 | Segunda tanda. Incluye actas, firma electrónica, subsanación y evaluación de atención |
| Nueva factura, detalle, QR, verificación, nota de crédito, facturas en fiscalización | 5 | Segunda tanda. De Facturación entran solo las dos listas que sostienen las pestañas |
| Declaración y Pago personales | 2 | Son la contraparte personal de los módulos diferidos; entrar solos dejaría el flujo a medias |
| Registro de empresa desde el perfil | 6 | Flujo de alta, no de operación diaria |
| Actualizar cédula y domicilio desde el perfil | 8 | Existen equivalentes en el onboarding, pero reusarlos escribiría en el notifier del alta, que es otro flujo. Van a `PendingDesignScreen` |
| Tema oscuro | — | Ver sección 8 |
| Backend | — | Sin endpoints. Cuando existan, entra un `Api<X>Repository` junto al de demo y ninguna pantalla cambia |
| Persistencia del perfil activo entre sesiones | — | La v10 §0 la pide ("reanudación de sesión → último ambiente activo"); hoy se arranca siempre en personal. Queda anotado |

Los destinos fuera de alcance que la UI igual muestra —porque el menú Más de la demo los lista—
siguen la convención del proyecto: van a `PendingDesignScreen`, y su entrada en el enum de destinos
hace que agregar uno rompa la compilación hasta que alguien decida a dónde va.

---

## 10. Tests

Lo que exige la sección 6 de CLAUDE.md, por cada feature nueva:

- **Notifier con repositorio mockeado** (mocktail): los dos perfiles, el cambio entre ellos, el
  camino de error y el estado vacío.
- **Repositorio / demo source**: que los valores sean los de la demo, y que pedir datos de un perfil
  no devuelva los del otro.
- **Pantalla**: los textos visibles, los callbacks de navegación, y 320px con tipografía al 160%.

Además, transversales:

- `test/core/router/app_router_test.dart`: las 7 ramas, los ítems de cada perfil, el cambio de rama,
  y la rama huérfana al cambiar de perfil desde Documentos o Perfil.
- `test/core/profile/`: que el logout resetee el perfil activo.
- `test/features/company/`: la matriz de permisos por rol —qué accesos rápidos, qué tareas y qué
  ítems del menú salen con candado para cada uno de los cuatro—. Es la lógica con más ramas de la
  tanda y la que más barato sale cubrir.

No hay golden tests en el proyecto y esta tanda no los introduce: la apariencia no queda cubierta.

---

## 11. Orden de implementación

Tres tandas, cada una verificable por separado:

1. **Cimientos.** `ActiveProfile` a `core/profile/`, shell de 7 ramas, `ProfileContextBar` y
   `DetailHeader`, y los componentes compartidos nuevos. Al terminar, la app navega a siete
   pestañas y cinco de ellas siguen siendo `PendingDesignScreen`, pero nada quedó roto.
2. **Espacio personal.** `portfolio`, `documents`, `profile`, `credentials`, `notifications`,
   `support`, y la lista de facturas.
3. **Espacio empresa.** `company` completa, más la vista de facturación empresarial.

La tanda 1 desbloquea las otras dos, que son independientes entre sí.
