# Feature: welcome (arranque y bienvenida)

## Qué resuelve

Dos cosas: el **arranque animado** y la **bienvenida v5 «En perspectiva»**.

### Arranque

Es lo primero que se ve al abrir la app. Desde el 2026-11-06 es el
splash "La puerta" (Figma "Seniat-App-Rediseño", 06 · Splash, nodo 71:237), tal como lo reproduce
`SeniatApp 2/src/app/v3/SplashPuerta.tsx`: sobre el azul de marca entra el logo, "seniat" sube letra
por letra detrás de una línea de corte y las estrellas brotan con resorte. Luego la palabra se va,
las S se juntan y la cubierta se vuelve una ventana con forma de las tres S, que se agranda 34
veces hasta dejar ver lo que hay debajo. Dura 2 s, más 0,6 s de azul antes de empezar.

Se abre sobre el destino real: sin sesión, la bienvenida la primera vez y el login después; con
sesión, el alta de notificaciones o el Inicio.

### Bienvenida

Cinco láminas antes del login. Diseño del 16/11 en `diseños/seniatapp-bienvenida-v5` (React),
reglas de cuándo mostrarla decididas el 19/11 (README del paquete) y decisiones de Ezequiel del
2026-11-20. Cada lámina tiene un teléfono en perspectiva 3D con una captura real de la app (en la 3,
además, el portal web en una laptop), un antetítulo, un título y una bajada. Se avanza con
«Siguiente» o deslizando el dedo; el avance de arriba sigue al dedo.

Al llegar a una lámina el teléfono sube desde abajo y **partes de su pantalla salen al frente**:
recortes de la misma captura (la tarjeta «Activa tu cuenta», el título y las tres filas de
«Activa tu cuenta» —captura `app-activar.webp`, diseño del 26/11—, el campo de la contraseña, «Invitar usuario» y la fila
con rol, el aviso verde y «Mi RIF»). Se leen y vuelven a su lugar con un microrrebote, un destello
y una vibración corta, dejando mientras tanto su hueco en la pantalla. En las láminas 2, 4 y 5
salen una tras otra. En la 3 el campo se enfoca y la clave se escribe punto por punto. Después
entran las **fichas** («Primer paso · Activa tu cuenta», «Rol · Autorizada»…), que siguen
flotando.

Salidas:

- **«Activar ahora»** (lámina 1) y **«Activar mi cuenta»** (lámina 5): van al login, que abre ahí
  mismo «¿Cómo has usado el SENIAT hasta hoy?». «Atrás» desde ahí vuelve al login, no a la
  bienvenida.
- **«Ya tengo mi cuenta»**: va al login; la bienvenida no queda detrás.

Cuenta como vista al tocar cualquiera de las tres o al llegar a la lámina 5.

### «Activa tu cuenta» (antes «¿Cómo has usado el SENIAT hasta hoy?»)

Desde el 2026-11-27 `/activate` es `ActivateAccountScreen`, con la cédula sola (ver
`docs/features/onboarding.md`); lo que sigue describe la pantalla que reemplazó.
`AccountPathScreen` (`features/onboarding`, borrada), en `/activate`: la entrada a la activación, desde
«Activar» de la bienvenida y desde «Crea o reactiva tu cuenta digital» del login. Reemplaza las dos
pantallas que había (persona natural o jurídica, y después la situación de cada una): pregunta cómo
entraba la persona, que es algo que sabe, y no si es «reactivar», que no siempre sabe.

| Opción | Camino que arranca |
|---|---|
| Entro al portal con mi usuario | Reactivación con cédula y rostro (`/recuperar-datos`, modo reactivar) |
| Es mi primera vez o lo usé hace mucho | «Soy nuevo» (`…/natural/new/start`) |
| Entro por mi empresa con el usuario de la empresa | Camino A de empresa (`…/juridica/existing/login`) |
| Activo mi empresa por primera vez | Camino B, por RIF (`…/juridica/new/rif`) |

Debajo, la nota «Si ya tenías usuario, lo conservas…», **«Ver de nuevo qué cambia»** (empuja
`/bienvenida`) y **«¿Activaste tu cuenta en SeniatApp? Inicia sesión»**, que como la flecha vuelve
al login. Solo hay captura del diseño (`app-primera-vez-3.webp`), no código: se armó con
`ChoiceScreen` y `QuickAccessCard`, como las elecciones del alta, con las bajadas completas.

No consulta nada al backend.

### Cuándo se muestra

Una vez por teléfono, sin sesión. La marca es del teléfono, no de la cuenta.

| Situación al abrir | Resultado |
|---|---|
| Primera vez después de instalar (también tras reinstalar o borrar datos) | Bienvenida |
| Ya la vio (tocó una salida o llegó a la lámina 5) | Login |
| Cerró la app sin llegar a la lámina 5 ni tocar nada | Bienvenida desde la lámina 1 |
| Sesión abierta | Inicio (o el alta de avisos) |
| Cerró la sesión / otra persona en el mismo teléfono | Login |
| Actualizó la app | Lo de siempre: la marca sobrevive a la actualización |
| La pide de nuevo | «Ver de nuevo qué cambia» en «Es mi primera vez…». Desde el 2026-11-23 ya no está en la Ayuda: el diseño del 21/11 lo deja solo ahí (PER-21) |

Del orden del diseño (enlace → registro a medias → sesión → marca → bienvenida) solo aplican los
tres últimos: los avisos push solo se abren con sesión, no hay enlaces profundos, y el único
registro que se retoma es el onboarding pendiente, que también necesita sesión.

## Endpoints que consume

No aplica.

## Modelo de datos

No aplica.

## Estados

### Arranque

Son dos piezas. `SplashDoor` (`core/widgets/splash_door.dart`) pinta la animación y se quita sola
al terminar. `SplashScreen` es la ruta `/`: un fondo azul con un `Timer` de 1,4 s que llama a
`onFinished`. El destino lo decide el router con la sesión: ninguna de las dos navega.

### Bienvenida

`WelcomeScreen` no tiene notifier: es un `PageController` y un `ValueNotifier<double>` con el
progreso continuo (0 a 4), que leen el avance de arriba, los textos (se apagan y se desplazan a
distinta velocidad) y el giro de los objetos. Cada objeto es un `WelcomeStage` con su propio
`AnimationController`: sube desde 340 px abajo en 1,1 s al llegar su lámina y baja al irse. La
espera inicial también es una animación, no un `Timer`, para que `pumpAndSettle` la vea.

Las piezas y las fichas de cada teléfono las lleva `WelcomePhoneScene` con **un solo reloj por
lámina** (un `AnimationController` en milisegundos). `WelcomeTimeline` traduce ese reloj a cómo se
ve cada pieza (`WelcomePieceFrame`: oculta, al frente, volviendo, pegada o apagándose) y cada
ficha. Son funciones puras: se prueban sin pintar. Dejar la lámina vuelve el reloj a cero, así
todo queda en su lugar al instante y al volver se repite, como pide el diseño. Lo que flota sin fin
(las fichas) va con un `Ticker` aparte; en los tests se congela con
`WelcomePhoneScene.debugFreeze`, igual que `FeaturedCard`.

La marca vive en `AppPreferences.hasSeenWelcome`, que se lee en `restore()` y se escribe con
`markWelcomeSeen()`. No notifica: el router la consulta solo al salir del splash.

## Rutas

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/` | `SplashScreen` | no |
| `/bienvenida` | `WelcomeScreen` | no |

Al terminar el splash: `/bienvenida` o `/login` (con `extra` para llegar sin transición),
`/notifications/setup` o `/home`. «Activar» de la bienvenida hace `go('/login')` con un `extra` que
el login lee como `openActivationRequest`. Desde «Ver de nuevo qué cambia»,
`/bienvenida` se empuja; con sesión, sus salidas solo cierran.

La ruta `/activate` es «Activa tu cuenta» (ver `docs/features/onboarding.md`).
`/activate/juridica` ya no tiene pantalla propia, y los caminos de empresa ya no tienen entrada desde el login.

## Decisiones de diseño

- **`SplashDoor` va por encima del router, no es una ruta.** Se monta en el `builder` de
  `MaterialApp.router`, así se abre sobre lo que haya debajo. El prototipo solo conoce el login; en
  la app también puede ser el Inicio.
- **El destino llega antes de abrir.** La ventana se abre a los 1,94 s (0,6 de pausa más 1,34) y la
  ruta cambia a los 1,4 s, debajo de la cubierta. Así el destino ya está en su sitio y no se ve su
  transición.
- **Trazos y no imágenes.** Una imagen agrandada 34 veces dejaría de estar nítida. Los trazos salen
  del SVG oficial con `tool/splash_logo.py` a `core/widgets/splash_logo_data.g.dart`; no se agregó
  `path_parsing` porque solo llega como dependencia de `flutter_svg`.
- **Tiempos separados del dibujo.** `SplashDoorTimeline` tiene los tiempos y curvas del prototipo
  como funciones puras, y se prueban sin pintar nada.
- **Movimiento reducido.** No se monta la puerta y la ruta avisa de una vez.
- **La marca de la bienvenida va en `shared_preferences`, no en el Keychain** (aprobado por
  Ezequiel el 2026-11-20). En iOS el Keychain sobrevive a la desinstalación y la regla pide volver
  a mostrarla al reinstalar. `DeviceFlags` (`core/storage/device_flags.dart`) la aísla; en Android
  `allowBackup="false"` y `data_extraction_rules.xml` evitan que el respaldo la restaure (y cierran
  MOV-007 del pentest). Si leerla falla, se muestra: verla dos veces es mejor que nunca.
- **Sin migración.** La app no está en producción: todos la ven una vez al instalar esta versión.
- **«Activar» pasa por el login.** Empujar la activación desde la bienvenida perdería el usuario
  que devuelve la reactivación (el login lo escribe en el campo) y dejaría la bienvenida detrás.
- **El pedido de abrir la activación es un objeto nuevo en cada `go`, no un `bool`.** go_router
  reutiliza la página del login si sigue en la pila. Vista otra vez la bienvenida desde la
  activación, el login ya tenía el pedido anterior y un `true` igual al de antes no la volvía a
  abrir: «Activar ahora» dejaba a la persona en el login.
- **«¿Cuál es tu situación?» de persona natural sigue existiendo** (`/activate/natural`), pero ya
  no es un paso de la entrada. La abre quien activa su cuenta personal desde el recorrido de una
  empresa, donde no tiene sentido ofrecer los caminos de empresa.
- **Sin nada debajo, los pasos de empresa vuelven a `/activate`.** Antes caían en la situación de
  la empresa; con la sesión abierta salen del flujo (`_leaveCompanyFlow`).
- **Perspectiva por capas.** Flutter no tiene `preserve-3d`: cada capa del canto del teléfono lleva
  la matriz completa (perspectiva de 1400, giro, subida, profundidad) y se pintan de atrás hacia
  adelante. Las matrices son las de CSS (`m34 = -1/d`), así que el dibujo coincide con el del
  diseño; se comparó lámina por lámina con la referencia publicada.
- **Texto balanceado.** Flutter no tiene `text-wrap: balance`. `_BalancedText` busca el ancho más
  angosto que conserva la cantidad de líneas, que es lo que hace el navegador.
- **Pantallas bajas y letra grande.** La escena (360 × 520) se achica con `FittedBox` y nunca baja
  de 160 px; si el texto no entra, se desliza. Probado a 320 × 568 con letra al 160 %.
- **Accesibilidad.** La escena se excluye de la semántica (es dibujo); el número y el título de la
  lámina se anuncian en una región viva de 1 × 1 (Flutter descarta los nodos sin área). El
  contenedor usa `explicitChildNodes`: sin eso se tragaba «Ya tengo mi cuenta».
- **Capturas del diseñador tal cual** (`assets/welcome/`, 600 px de ancho). Las piezas se
  recortan de ellas con medidas en px de 390 (`WelcomeScene.scenes`, copiadas de
  `BienvenidaV5.tsx`): si una pantalla cambia, hay que pedirle la captura nueva y revisar esas
  medidas.
- **Las piezas viajan como en CSS.** El `transform` del diseño (de `translateZ(1px)
  scale(0,459)` en su lugar a cancelar el giro, `translateZ(170px)` y su escala de lectura) se
  interpola paso por paso, igual que lo hace el navegador (`welcomePieceMatrix`). Comparado con
  `?fase=frente` y `?quieto=1` de la referencia publicada.
- **El recorte contra el borde.** Una pieza que en la app sigue debajo del borde de la pantalla
  (la cuarta opción de la lámina 2) sale entera y, al volver, se recorta contra ese borde con las
  esquinas de la pantalla, interpolando el `clip-path` del diseño.
- **Los huecos van dentro de la pantalla**, no como otra capa: así las esquinas de la pantalla los
  recortan solas.
- **La vibración** es `HapticFeedback.lightImpact` al pegarse cada pieza (la web pide 25 ms y la
  app no puede elegir la duración); el cambio de lámina usa `selectionClick`. Con «reducir
  movimiento» no hay vibración, ni rebote, ni destello: las piezas aparecen al frente, se apagan y
  reaparecen en su lugar.

## Fuera de alcance

- La animación nativa de arranque (la pantalla del sistema antes de Flutter) no cambió.
- El aviso de novedades por versión: el README lo menciona pero no tiene diseño.
- Las flechas del teclado del diseño: la app es solo móvil.

## Tests

`test/core/widgets/splash_door_test.dart`: tiempos, retiro al terminar sin volver a montar lo de
abajo, toques bloqueados mientras cubre y movimiento reducido.
`test/features/welcome/presentation/splash_screen_test.dart`: fondo a pantalla completa y aviso una
sola vez, con y sin movimiento reducido. El paso al destino está en el test del router.
`test/features/welcome/presentation/welcome_screen_test.dart`: láminas, salidas, deslizar, vista
una sola vez al llegar a la 5, anuncio y nodos de semántica, subida y bajada de los objetos,
movimiento reducido, y 320 × 568 / 360 × 640 con letra al 160 %.
`test/features/welcome/presentation/welcome_timeline_test.dart`: los tiempos del diseño (juntas, en
cascada, la clave, movimiento reducido), cada estado de una pieza, las fichas y la clave escrita.
`welcome_screen_test.dart`, grupo «piezas y fichas»: sale, deja su hueco y vuelve; vibra al
pegarse (y no con movimiento reducido); cambiar de lámina a mitad la reinicia; la clave a mitad de
escribirse en la lámina 3.
`test/core/router/app_router_test.dart`, grupo «bienvenida»: cuándo se muestra, las salidas, atrás
desde la activación, verla de nuevo desde la Ayuda con sesión y desde la activación («Activar
ahora» la vuelve a abrir). Grupo «Activa tu cuenta»: «Inicia sesión» y la flecha vuelven al login, y sin nada debajo la
flecha va al login. El reparto por cédula, en `test/core/router/account_recovery_routes_test.dart`
(grupo «Activa tu cuenta»), y la pantalla en
`test/features/onboarding/presentation/activate_account_screen_test.dart`.
`test/core/preferences/app_preferences_test.dart`, grupo «marca de la bienvenida»: se guarda fuera
del Keychain, se pierde al reinstalar, y un fallo no borra las demás preferencias.
