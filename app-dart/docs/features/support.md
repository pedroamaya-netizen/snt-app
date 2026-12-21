# Feature: support

Atención al contribuyente: asesor tributario y ayuda. Sigue el prototipo v3
(`grupos/servicios.tsx`: `Asesor`; `grupos/ayuda.tsx`: `CentroAyuda`,
`Soporte`, `SoporteChat`, `Terminos`, `Reportar`, `Oficinas`, `VideosAyuda` y `VideoAyudaPantalla`).
**Sin backend**: los datos salen de `SupportDemoSource` o de constantes de cada pantalla.

> **Las consultas públicas se borraron el 2026-11-22** (pantallas, rutas `/consultas`, entity,
> repositorio, destinos y el aviso `CONSULTATION_DETAIL`): DECISIONES §1 las deja fuera de la app
> para siempre (INI-16, PER-29, PJ-22).
>
> **El Asesor tributario está apagado desde el 2026-11-17**, como `ASESOR` en el diseño. Ningún menú lo
> enlaza (`ServicesScreen.helpSectionEnabled` y `CompanyMoreScreen.helpSectionEnabled`) y, desde el
> 2026-11-22, `/asistente` por enlace directo lleva al Inicio (`SupportRoutes.assistantEnabled`). Para
> volver a mostrarlo, poner las tres en `true`.

## Qué resuelve

Lo que no encaja en ninguna otra pestaña: preguntarle algo al asesor, encontrar ayuda, ver los videos
de ayuda, hablar con soporte, reportar un problema y ubicar las oficinas.

> **Sin chat ni Reportar desde el 2026-11-21** (diseño final y decisión de Ezequiel): el chat
> contestaba frases fijas («Ya revisé tu cuenta y está activa») y el reporte daba el caso inventado
> `SNT-2026-004512`. Ninguna entrada los abre —ni Perfil, ni «Ayuda y soporte», ni la discrepancia de
> identidad, ni «Generar un reclamo» tras el SAIME, ni «Solicitar corrección» de las firmas—. Las
> pantallas y sus rutas siguen para cuando backend tenga el servicio (B-31 de
> `docs/diseno-21-11-analisis.md`). La «Validación asistida», que agendaba una cita que no existe, se
> borró: «Oficinas del SENIAT» solo ubica las oficinas.

## Endpoints que consume

Ninguno.

## Modelo de datos

- **Videos de ayuda** (`core/help/help_videos.dart`, en `core` porque también los usa Perfil):
  `HelpVideo` (id, título, duración, ícono, tema, pasos con `**…**`, destacado y claves del
  buscador), `HelpVideoTopic` (Tu cuenta, RIF y obligaciones, Empresas) y la lista `helpVideos`.
- **Entities**:
  - `AssistantMessage`, `AssistantPreset` — freezed.
  - `MessageAuthor`, `AssistantAction` — enums.
  - `ReportKind` — enum con el título y los motivos de cada origen de Reportar. Es un enum y no dos
    parámetros de ruta para que la URL sobreviva a un enlace directo.

### Por qué `AssistantAction` es un enum y no una ruta

El asistente **no decide navegación**: propone un destino acotado y el router resuelve a dónde va.
Con un string libre, una respuesta mal escrita mandaría a una ruta inexistente.

## Estados

| Provider | Observa el perfil | Por qué |
|---|---|---|
| `assistantPresetsProvider` | sí | La v10 exige que el asistente responda sobre el contribuyente activo |

**La conversación del asistente es estado de pantalla, no de un notifier.** Se pierde al salir, y eso
es correcto sin backend: un historial que sobrevive daría a entender que quedó guardado en algún
lado.

## Rutas

| Ruta | Pantalla |
|---|---|
| `/asistente` | `AssistantScreen`. Apagada: lleva al Inicio mientras `assistantEnabled` sea `false` |
| `/help` | `HelpCenterScreen`. Pública |
| `/privacy` | `TermsScreen`. Pública |
| `/help/soporte` | `SupportContactScreen`. Pública |
| `/help/chat` | `SupportChatScreen`. **Solo con `USE_FAKE_AUTH`** desde el 2026-11-23: contesta frases fijas (B-31) |
| `/help/reportar?tipo=` | `ReportProblemScreen`. **Solo con `USE_FAKE_AUTH`** desde el 2026-11-23: entrega un número de caso inventado (B-31). La URL se arma con `reportPath`; un tipo desconocido es `problem` |
| `/help/oficinas` | `OfficesScreen`. Pública. «Cómo llegar» abre el mapa con `ExternalLinkService` |
| `/help/videos?tema=` | `HelpVideosScreen`. Pública. `tema` es `HelpVideoTopic.name` y abre filtrada |
| `/help/videos/:id` | `HelpVideoScreen`. Pública. Un id que no existe lleva a `/help/videos`. La URL se arma con `videoPath` |

## Decisiones de diseño

**La ayuda es pública.** Todo `/help` es un prefijo público de `Routes`: desde el onboarding se llega
sin sesión, y Reportar discrepancia también. Las rutas son planas para que volver quede en quien abrió
cada pantalla.

**«Llamar al 0800-SENIAT-1» abre el marcador** (PER-27, desde el 2026-11-23) con
`ExternalLinkService.dial` (`tel:08007364281`). Si el teléfono no puede llamar, copia el número y lo
avisa. **No hay fila de correo**: el diseño abre un `mailto:` sin destinatario y el SENIAT todavía no
dio la dirección oficial.

**Centro de ayuda** (diseño del 21/11, PER-21 y PER-22): arriba «Videos cortos», después el buscador,
las preguntas y «Contactar soporte». Ya no lleva «Ver de nuevo qué cambia»: el diseño lo deja solo
en «Es mi primera vez…». Las preguntas son las del diseño, con dos nuevas («¿Cómo le doy acceso a mi
contador u otra persona?» y «Olvidé la clave de la empresa, ¿qué hago?»), salvo tres respuestas que
dicen lo que hace la app:
- **Cartelera:** «lo que tienes por pagar y lo que ya pagaste», no «declaraciones recientes», porque
  la cartelera de la persona sigue «Por pagar / Pagadas» (decisión de Ezequiel del 2026-11-22).
- **Pedir acceso:** la aprueba la empresa y solo una ya activada en SeniatApp, no «cualquiera de los
  accionistas» (backend d6cc3206 no cambió la regla).
- **Dar acceso:** «elige su rol en la empresa», sin nombrar roles: los da el servicio.

**Videos de ayuda** (PER-02 y PER-23). Los videos del diseño (720 × 1040, sin audio) **todavía no
llegaron**, y lo más probable es que lleguen como URL (Ezequiel, 2026-11-23). `HelpVideoScreen`
prueba, en orden: `HelpVideo.url` (solo `https`; iOS no tiene excepciones de ATS y Android no
permite tráfico en claro), y si no tiene, el archivo `assets/videos/ayuda/ayuda-<id>.mp4` (lo busca
en el `AssetManifest`). Lo reproduce con `video_player`, en silencio y entero. Sin ninguno de los dos,
o si no se puede leer o tarda más de 4 s, dice «Este video todavía no está disponible.», sin controles.
**No simula** (decisión de Ezequiel, 2026-11-23): la simulación de pasos del prototipo se borró. Con
video, arranca solo, tocarlo pausa y al final ofrece «Ver de nuevo»; debajo, play o pausa, la barra y
«m:ss / m:ss».

**Solo se ofrecen los videos que se pueden ver** (`availableHelpVideos`: los que tienen `url` https).
Hoy no llegó ninguno, así que Perfil y el Centro de ayuda no muestran la fila de videos y
`/help/videos/:id` cae en la lista. En los tests, `debugAvailableHelpVideos` declara cuáles hay. Para sumar los videos: con URL, ponerla en el `url`
de cada `HelpVideo` de `core/help/help_videos.dart`; con archivos, copiarlos a `assets/videos/ayuda/`
y declarar la carpeta en `assets:` del `pubspec.yaml` (hoy no está declarada porque Flutter exige que
exista).

La fila de destacados (`HelpVideoRail`, en `core/widgets`) va en Perfil («Aprende en un minuto») y en
el Centro de ayuda («Videos cortos»). «Videos de ayuda» busca sin tildes (también la de la «ñ») en el
título, los pasos, las claves y el tema, filtra por tema y agrupa con el total.

Del catálogo del diseño quedan fuera `soporte` (el chat está apagado), `pagos` («Mis pagos» pasó a
Estado de cuenta y DECISIONES §9 dice que se rehace) y los de Facturación y Fiscalización. Algunos
pasos se ajustaron para no prometer lo que la app no hace: Actualizar RIF y el domicilio escriben
directo (no hay solicitud que se verifique), Recuperar mis datos ya no pide el domicilio, la cartelera
de la persona es «Por pagar / Pagadas», el punto del calendario es azul y una solicitud de acceso la
aprueba la empresa. Cuando lleguen los MP4, el video real se ve tal cual lo grabó diseño.

**Oficinas del SENIAT solo ubica.** Las cinco gerencias regionales van fijas en
`domain/seniat_offices.dart`, copiadas del diseño, que avisa que las direcciones salen de directorios
públicos y hay que confirmarlas con el SENIAT antes de publicar. «Cómo llegar» abre una búsqueda de
Google Maps (`SENIAT <dirección>`); si no abre, un aviso.

**Un reporte no se guarda.** Daría el caso `SNT-2026-004512` del anexo C y nada más; por eso ninguna
entrada lo abre. Sus temporizadores se cancelan al salir de la pantalla.

**No está la pregunta de fiscalización:** la función no se implementa. La búsqueda de la ayuda no
distingue acentos, porque en el teléfono casi nadie los escribe.

**`ChatBubble`, `ChatTyping` y `ChatComposer` son de la feature:** los comparten el asesor y el chat.

**El asistente busca coincidencia exacta con la sugerencia, no por substrings.** La demo busca la
segunda palabra de cada pregunta dentro del texto del usuario, y con eso "no quiero declarar todavía"
dispara la respuesta de "¿Cuándo debo declarar?", que dice lo contrario. Lo que no coincide cae en
una respuesta de reserva que **remite explícitamente a un especialista**: un asistente que improvisa
una respuesta tributaria es peor que uno que admite el límite.

**Las sugerencias del asistente cambian con el perfil, y hay un test que verifica que las personales
no mencionen a la empresa.** Preguntar "¿qué tengo pendiente?" en el espacio personal y recibir el
IVA de una empresa es exactamente la confusión que la separación de espacios busca evitar.

**El asesor contesta con una espera simulada** (`replyDelay`, 800 ms) y no acepta otra pregunta
mientras tanto. Las sugerencias desaparecen tras la primera respuesta.

## Fuera de alcance

- **Un asistente o un chat real.** Las respuestas están preparadas; no hay modelo ni asesor detrás.
- **`agregar-persona` y `nueva-declaracion`:** el primero solo se abre desde un paso de la activación
  de empresas que la app no tiene, y declarar no existe en la app.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/support/data/support_repository_impl_test.dart` | Las sugerencias por perfil y la respuesta de reserva |
| `test/features/support/presentation/help_videos_test.dart` | El catálogo (sin soporte ni pagos, los siete destacados), los temas con su total, la búsqueda sin tildes, los filtros y `?tema=`, sin resultados, y el reproductor simulado: pasos, pausa, «Ver de nuevo», el archivo que pregunta y 320px al 160% |
| `test/features/support/presentation/help_screens_test.dart` | Búsqueda de la ayuda, los videos cortos arriba y sin la bienvenida, las preguntas del 21/11, destinos de soporte, Llamar (y copiar sin marcador), respuestas del chat, secciones de términos, los tres tipos de reporte, sus validaciones, Soporte sin chat ni reporte, las oficinas y «Cómo llegar», salir con un temporizador activo, y 320px con tipografía al 160% |
| `test/features/support/presentation/support_screens_test.dart` | El saludo y las sugerencias por perfil, la respuesta de reserva, y 320px con tipografía al 160% |
