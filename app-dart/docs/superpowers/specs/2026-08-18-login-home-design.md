# Diseño: inicio de sesión y pantalla principal

Fecha: 2026-08-18 · Estado: **implementado**. Ver las desviaciones al final

Maquetación de las cinco pantallas de `design seniat/Iniciar Sesion/` y de las dos de
`design seniat/Home/`, que son la vista principal después de iniciar sesión en sus dos versiones:
persona natural y persona jurídica. **Sin integración de backend**: el login sigue usando el fake de
`auth`, y el Home se alimenta de un origen de datos de demostración. La biometría y el permiso de
notificaciones son reales.

---

## Alcance

Dentro:

- Reescritura de `LoginScreen` con los cuatro estados que muestran las capturas: normal, usuario
  vacío, clave vacía y credenciales incorrectas.
- Pantalla de alta de notificaciones ("Mantente al día"), con permiso del sistema y preferencias
  persistidas.
- Home de persona natural y Home de persona jurídica, con barra inferior de navegación y selector de
  perfil activo.
- Renombre del campo de login de `email` a `username` en toda la cadena de `auth`.

Fuera:

- Las pestañas Cartelera, Documentos, Perfil y Más: no tienen diseño. Van a `PendingDesignScreen`
  para que ningún tap sea un callejón sin salida.
- Los destinos de los enlaces del pie del login (Cuenta bloqueada, Sin conexión) y de
  "¿Olvidaste tu clave?": mismo criterio.
- Endpoints reales del Home. El contrato queda escrito acá y en el doc de la feature, pero solo se
  implementa el repositorio de demostración.
- Push notifications. Se pide el permiso del sistema y se guardan las preferencias; no hay Firebase
  Messaging ni token enviado a ningún backend.

---

## Decisiones tomadas antes de diseñar

Seis preguntas cuya respuesta cambiaba el diseño de raíz:

| Tema | Decisión | Motivo |
|---|---|---|
| Capturas del Home cortadas | Se completan las secciones truncadas | Una tarjeta a medias se ve como un bug. Lo inventado queda listado en `docs/features/home.md` |
| Campo de login | Renombrar el contrato a `username` | El comp pide "Usuario SENIAT". No hay backend real todavía: alinear ahora cuesta poco, después cuesta caro |
| Barra inferior | Rutas reales + `PendingDesignScreen` | Es el patrón que ya usa el proyecto para Ayuda y Privacidad. Deep links y estado por pestaña salen gratis |
| Natural ↔ jurídica | Perfil activo en un notifier + hoja de selección | Es lo que sugiere el chip "Cambiar perfil · 1 empresa vinculada". Evita duplicar shell y barra inferior |
| Notificaciones | Permiso real + preferencias persistidas | El botón principal de una pantalla no puede mentir |
| Biometría | Desbloquea una sesión ya recordada | La alternativa exigía guardar la contraseña. La huella desbloquea los tokens del Keychain, nada más |

Y dos que se resolvieron dentro del diseño:

| Tema | Decisión | Motivo |
|---|---|---|
| Preferencias de notificación | `SecureStorage`, no `SharedPreferences` | Agregar un paquete exige aprobación previa (CLAUDE.md §2). Guardar un flag no sensible en el cajón blindado funciona y no suma dependencias |
| Color del hero del Home jurídico | **Azul**, siguiendo el comp | En el flujo de activación el verde significa "estamos gestionando la empresa". El comp del Home usa azul en las dos versiones, y el comp manda. Queda documentado como excepción a la convención |

---

## Cómo el Home evita depender de otras features

La regla 6 de CLAUDE.md prohíbe que una feature importe otra. El Home necesita dos cosas que hoy
viven en `auth`: el nombre para mostrar y el cierre de sesión. Se resuelven sin importar nada:

- **El nombre, el RIF y el estado salen del propio dashboard**, no de `authProvider`. Además de
  cumplir la regla, es lo realista: un endpoint de dashboard devuelve esos datos, y el Home muestra
  cosas que `GET /auth/me` no tiene por qué conocer.
- **El logout entra como callback.** Lo cablea `core/router/app_router.dart`, que es uno de los dos
  puntos de composición autorizados a conocer features. La pantalla recibe `onLogout` y no sabe
  quién lo implementa, que es la misma regla que ya cumple `WelcomeScreen`.

---

## Perfil activo: una ruta, dos vistas

```dart
sealed class ActiveProfile {}
final class PersonalProfile extends ActiveProfile {}
final class CompanyProfileSelection extends ActiveProfile { final String rif; }
```

`activeProfileProvider` (`keepAlive`) arranca en `PersonalProfile`. La hoja de selección lo cambia y
`HomeScreen` pinta `PersonalHomeView` o `CompanyHomeView` según la variante. Con `sealed` + `switch`,
agregar un tipo de perfil mañana hace que el compilador señale los lugares a completar.

Se descartó tener dos rutas (`/home` y `/home/empresa/:rif`): duplicaría el shell y la barra
inferior, y el comp presenta el cambio como un cambio de contexto dentro del mismo lugar, no como
navegar a otra pantalla.

**La empresa vinculada no reusa `CompanyProfile` de `onboarding`.** El Home define su propio
`LinkedCompany`: son features distintas, y la forma que necesita un dashboard (nombre, RIF, estado,
rol de la persona) no es la del expediente de registro mercantil.

---

## Barra inferior

`StatefulShellRoute.indexedStack` con cuatro ramas:

| Rama | Ruta | Natural | Jurídica |
|---|---|---|---|
| 0 | `/home` | Inicio | Empresa |
| 1 | `/home/cartelera` | Cartelera | Cartelera |
| 2 | `/home/documentos` | Documentos | — oculta |
| 3 | `/home/perfil` | Perfil | Más |

Los ítems los deriva `HomeNavBar` del perfil activo: la barra cambia de tres a cuatro ítems y
relabela, pero las ramas son siempre las mismas. Así la pestaña de Cartelera conserva su estado al
cambiar de perfil, y cuando llegue el diseño de esas pantallas se reemplaza el placeholder sin tocar
la navegación.

Las cuatro rutas quedan protegidas por defecto: no están en `Routes.publicRoutes`.

---

## Notificaciones: por qué entra en el guard

La pantalla se muestra **una sola vez**, después del primer login. Que una pantalla decida sola
cuándo aparecer contradice la regla de que las pantallas no navegan, así que la decisión va donde ya
viven las decisiones de navegación: el `redirect` del router.

- `core/preferences/app_preferences.dart` — `ChangeNotifier` sobre `SecureStorage` con el flag de
  "ya respondió" y las categorías elegidas.
- `bootstrap()` lo restaura antes del primer frame, igual que hace con la sesión. Sin eso el guard
  tendría que ser asíncrono, y no puede.
- El router pasa a `refreshListenable: Listenable.merge([session, preferences])`.
- Con sesión y flag sin responder, cualquier destino protegido redirige a `/notifications/setup`.
  Al responder —activando o con "Ahora no"— el flag queda escrito y el guard deja pasar.

"Ahora no" **también** escribe el flag: si no lo hiciera, la pantalla volvería a aparecer en el
siguiente arranque y sería imposible entrar a la app sin contestarla.

---

## Login

Estructura, de arriba abajo, siguiendo el patrón de `WelcomeScreen`:

1. `GradientHeader` con `AppLogo`, titular en dos líneas (**las dos en blanco**, a diferencia del
   hero de bienvenida donde la segunda es amarilla), subtítulo y dos chips translúcidos.
2. Fondo decorativo tenue de líneas y nodos, con `CustomPainter` sobre `AppColors.ring`. Es local a
   la feature: solo esta pantalla lo usa.
3. `InfoBanner.info` con las credenciales de demostración, **solo si `demoHelpersEnabled`** — es
   decir, solo en el flavor `dev`.
4. Los dos campos con etiqueta arriba, "Recordar usuario" + "¿Olvidaste tu clave?".
5. `AppButton.primary` con escudo y `AppButton.secondary` con huella.
6. Los cinco enlaces del pie, en dos `Wrap`.

### Los cuatro estados

| Captura | Estado | De dónde sale |
|---|---|---|
| `1.Iniciar sesion` | Normal | — |
| `1.1` | "Ingresa tu usuario SENIAT" | `validator` local del campo |
| `1.2` | "Ingresa tu clave" | `validator` local del campo |
| `1.3` | "Usuario o clave incorrectos. Verifica e intenta de nuevo." | El 401 (`UnauthorizedFailure`), anclado al campo por la pantalla |

El comp dibuja los errores con un ícono a la izquierda del texto, que `TextFormField.errorText` no
sabe hacer. Se resuelve extendiendo `AppTextField` para usar el slot `error:` de `InputDecoration`
con un `Row(ícono, texto)`. Se hace en el componente y no en la pantalla, así el resto de la app
—que hoy tiene errores sin ícono— queda consistente de una vez.

### Contrato

`email` → `username` en `LoginRequestDto`, `AuthRepository.login`, `AuthNotifier.login` y
`FakeAuthRemoteDataSource`. `User` **conserva** `email`: sigue siendo un dato del usuario y la
tarjeta de identidad del Home lo muestra. El fake acepta el usuario y la clave de demostración que
enseña el comp, y para cualquier otra combinación devuelve el mismo 401 que devolvería el backend,
con el mensaje del comp y el error anclado al campo `username`.

### Biometría

`BiometricService` real, que ya existe. El botón está habilitado solo si un login previo dejó el
usuario recordado; si no, va deshabilitado con su explicación. Al autenticar con éxito se restaura la
sesión desde los tokens del Keychain. **Nunca se guarda una contraseña**, y el usuario recordado no
es un secreto: va junto a las preferencias, no junto a los tokens.

---

## Home de persona natural

| Bloque | Contenido | Componentes |
|---|---|---|
| Hero | Chip "Perfil personal", campana, saludo, nombre, RIF + estado, chip "Cambiar perfil" | `DashboardHero`, `AppChip.onDark` |
| Situación tributaria | Tarjeta translúcida con dos líneas de estado y un botón sobre azul | `SituationCard`, `MarkerList`, `AppButton.onDarkSecondary` |
| ¿Qué necesitas hacer? | Tres accesos: Mi RIF, Mi Cartelera, Más | `QuickActionGrid` |
| Mi Cartelera personal | 3/3 documentos, barra de progreso, banner verde | `SectionHeader`, `PortfolioCard`, `InfoBanner.success` |
| Mi identidad digital | Avatar, nombre, RIF, sello SAIME, correo y teléfono | `IdentityCard`, `AppInitialsAvatar`, `KeyValueRow` |

**Completado respecto del comp:** la tarjeta de identidad digital se corta en la captura después de
la fila "Correo". Se completa con "Teléfono" y "Fuente: SENIAT / SAIME", que son los datos que la
misma tarjeta muestra en el flujo de activación.

## Home de persona jurídica

| Bloque | Contenido | Componentes |
|---|---|---|
| Hero | Volver, campana con badge, maletín, chip "Cambiar", razón social, RIF + estado, chip de persona | `DashboardHero` |
| Tu empresa hoy | Acciones pendientes, fecha, tres líneas de estado, botón | `SituationCard` |
| Dos métricas | Obligaciones pendientes (naranja) y Cartelera (verde) | `StatTile` |
| ¿Qué deseas hacer? | Cuatro accesos: Ver Cartelera, Ver RIF, Personas, Más servicios | `QuickActionGrid` |
| Mis tareas en esta empresa | Tarjeta de tarea con punto de estado, responsable, límite, tipo y acción | `SectionHeader`, `TaskCard` |
| Próximos vencimientos | Lista de vencimientos con su enlace | `SectionHeader`, `TaskCard` |

**Completado respecto del comp:** la sección "Próximos vencimientos" asoma cortada al pie de la
captura. Se completa con tres filas derivadas de los datos que la propia pantalla ya menciona
(licencia municipal, IVA, ISLR).

Las dos métricas usan tokens que ya existen: `alertSurface` + `orange` para obligaciones y
`successSurface` + `success` para cartelera. No hacen falta colores nuevos.

---

## Componentes que salen de esto

Al sistema, no a las pantallas:

| Componente | Dónde | Segundo uso que lo justifica |
|---|---|---|
| `AppChip` con ícono y `.onDark` | `core/widgets/app_icon_badge.dart` | Chips del hero del login y pastillas del Home |
| `AppCheckbox` | `core/widgets/app_checkbox.dart` | Login y **reemplaza** el `_RememberRow` privado de `onboarding_login_screen.dart` |
| `SectionHeader` | `core/widgets/section_header.dart` | Cuatro secciones entre los dos Home |
| `StatTile` | `core/widgets/stat_tile.dart` | Las dos métricas del Home jurídico |
| Error con ícono en `AppTextField` | `core/widgets/app_text_field.dart` | Todos los campos de la app |

Tokens nuevos en `AppColors`: `dashboardGradient` (el hero del Home es más cerrado que el de
bienvenida, que abre a `#2857B8`) y `onDarkSurface`, que hoy es un `0x26FFFFFF` literal escondido
dentro de `AppIconBadge.onDark`.

---

## Datos

`HomeDemoSource` con los valores exactos de los comps: Mariana Salas, RIF V-00.000.001, e
Inversiones Orinoco Digital, C.A., J-00000002-2 —la misma empresa que ya usa `CompanyDemoSource`,
para que las dos features cuenten la misma historia—. Detrás de `HomeRepository`, que devuelve
`Result<T>` como el resto del proyecto.

Contrato previsto, documentado pero **no implementado**:

| Método | Path | Response |
|---|---|---|
| `GET` | `/home/personal` | Nombre, RIF, estado, situación, cartelera, identidad, empresas vinculadas |
| `GET` | `/home/company/{rif}` | Razón social, RIF, estado, resumen, métricas, tareas, vencimientos |

---

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/auth/presentation/login_screen_test.dart` | Los cuatro estados, el banner de demo solo en dev, la biometría deshabilitada sin sesión recordada |
| `test/features/auth/data/*`, `auth_notifier_test.dart` | Actualización al contrato `username` |
| `test/features/notifications/…` | Notifier con `PermissionService` falso: concedido, denegado, denegado para siempre, "Ahora no" |
| `test/features/home/presentation/home_notifier_test.dart` | Notifier con repositorio mockeado (mocktail), incluido el cambio de perfil |
| `test/features/home/presentation/home_screens_test.dart` | Las dos vistas, la hoja de selección, la barra inferior con tres y cuatro ítems |
| `test/features/home/…` responsive | `textScaleFactor` 1.6 y 320px de ancho, sin desbordes |
| `test/core/router/app_router_test.dart` | El guard de notificaciones y las cuatro ramas del shell |
| `test/core/widgets/…` | `AppCheckbox`, `SectionHeader`, `StatTile`, error con ícono |

---

## Orden de implementación

1. **Componentes y tokens compartidos**, más el refactor de `_RememberRow`. Va primero porque las
   dos features siguientes los usan.
2. **Login**: contrato `username`, los cuatro estados, biometría, tests, `docs/features/auth.md`.
3. **Notificaciones**: preferencias en core, guard del router, pantalla, permisos, tests, doc.
4. **Home de persona natural**: entidades, demo source, repositorio, notifiers, shell con barra.
5. **Home de persona jurídica** y selector de perfil, tests de las dos vistas, `docs/features/home.md`,
   índice del README y `docs/design-system.md`.

Cada fase termina con `make analyze` en cero y `make test` en verde antes de pasar a la siguiente.

---

## Desviaciones durante la implementación

Tres cosas salieron distintas de lo planificado. Están reflejadas en el código y en los docs de
feature; se anotan acá para que el spec no quede mintiendo.

**1. El 401 no viaja como `ValidationFailure`.** El spec decía anclar el error al campo de usuario vía
`fieldErrors['username']`. Pero en el contrato un 401 mapea a `UnauthorizedFailure`, que no tiene
errores por campo, y falsear un 422 para lograrlo habría sido mentirle al mapeador. La decisión de
anclar el mensaje al campo la toma la pantalla, y si el backend manda `details`, esos ganan.

**2. `freezed` 3.2.5 no sirve para clases con colecciones.** Genera
`_X({required final List<T> xs}) : _xs = xs;`, que el compilador rechaza; el analyzer no lo marca y el
error aparece al correr los tests. Se verificó con una sonda mínima antes de decidir. Consecuencia:
`PersonalDashboard`, `CompanyDashboard` y `NotificationSetupState` se escribieron a mano con
`@immutable`. Las entities sin colecciones siguen con freezed. Quedó anotado en CLAUDE.md.

**3. `AppPreferences` y `BiometricSessionStore` quedaron separados.** El spec ponía el usuario
recordado y el bundle biométrico en el mismo lugar. Terminaron en dos: el usuario recordado no es un
secreto y va con las preferencias; el refresh token sí lo es y va a `core/session/`, bajo su propia
clave del Keychain. Mezclarlos habría puesto un token dentro de la clase que documenta guardar cosas
no sensibles.
