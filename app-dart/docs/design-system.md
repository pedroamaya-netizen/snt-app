# Sistema de diseño

Referencia para maquetar cualquier pantalla nueva. **Leelo antes de escribir UI.**

La regla que sostiene todo lo demás: **ningún widget de pantalla define un color, un tamaño de
fuente, un espaciado o un radio literal.** Si te falta un valor, se agrega al sistema, no a la
pantalla. Es la diferencia entre cambiar la marca en un archivo y perseguir hexadecimales por todo
el proyecto.

- [Dónde vive cada cosa](#dónde-vive-cada-cosa)
- [Colores](#colores)
- [Íconos](#íconos)
- [Tipografía](#tipografía)
- [Espaciado, radios y tamaños](#espaciado-radios-y-tamaños)
- [Componentes](#componentes)
- [Qué botón usar](#qué-botón-usar)
- [Cómo maquetar una pantalla nueva](#cómo-maquetar-una-pantalla-nueva)
- [Responsive](#responsive)
- [Accesibilidad](#accesibilidad)
- [Trampas ya resueltas](#trampas-ya-resueltas)

---

## Dónde vive cada cosa

| Archivo | Qué define |
|---|---|
| [`core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart) | Paleta, sombras y los fondos de los encabezados |
| [`core/theme/app_typography.dart`](../lib/core/theme/app_typography.dart) | Estilos con nombre y el `TextTheme` de Material |
| [`core/theme/app_spacing.dart`](../lib/core/theme/app_spacing.dart) | `AppSpacing`, `AppRadius`, `AppSizes` |
| [`core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart) | Arma el `ThemeData` claro con lo anterior |
| [`core/theme/lucide_icons.g.dart`](../lib/core/theme/lucide_icons.g.dart) | Los íconos (generado, ver [Íconos](#íconos)) |
| [`core/widgets/`](../lib/core/widgets/) | Componentes reutilizables |
| `features/<f>/presentation/widgets/` | Widgets propios de una feature |

**La fuente del diseño es el prototipo v3** que está en `../SeniatApp-03-11/` (publicado en
https://app-facturacion-26.vercel.app). Sus tokens están en `src/styles/theme.css`; sus piezas, en
`src/app/v3/kit.tsx`, `pasos.tsx` y `acciones.tsx`; sus reglas de diseño y de textos, en
`src/app/v3/GUIA.md`; y sus pantallas, en `src/app/v3/grupos/*.tsx` (cada id es la pantalla en
`#id` del prototipo publicado).

### Piezas del kit v3 y su equivalente en Flutter

| Kit v3 | Flutter |
|---|---|
| `Boton` (institucional, secundario, outline, ghost, peligro, peligro-suave, claro; sm/md/lg; flecha; cargando) | `AppButton.primary` / `.tonal` / `.secondary` / `.ghost` / `.error` / `.destructiveGhost` / `.onDark`, `size`, `showArrow`, `isLoading` |
| `Enlace` | `AppTextLink` (`.strong` para el tono principal; `icon` para «Descargar» o «Compartir») |
| `Campo` | `AppTextField` (etiqueta arriba por defecto, 44 de alto, halo al enfocar) |
| `CampoDocumento` / `CampoRif` | `DocumentNumberField` |
| `HojaInferior` | `showAppBottomSheet` (`fixedHeight` para una lista con buscador: no se achica al filtrar; `header` es la zona fija de arriba; `scrollable` para un cuerpo que se desplaza solo, como una lista a demanda; `heightFactor` 0,9 para la `alta`). Se abre en el navegador raíz y tapa la barra de pestañas, como en el kit (z-60 sobre z-20): para cerrarla con un `context` de afuera, `Navigator.of(context, rootNavigator: true)`. Sube en 320 ms con `cubic-bezier(0.32, 0.72, 0, 1)` y baja en 240 ms con `cubic-bezier(0.4, 0, 1, 1)` (`AppBottomSheet.animationStyle`); con «reducir movimiento», sin viaje. El `alAbrir` del kit no hace falta: ninguna hoja pone el foco sola |
| `Casilla` | `AppCheckbox` (`small` para "Recordarme") |
| `TarjetaOpcion` | `ChoiceRadioCard` |
| `CodigoVerificacion` | `OtpField` |
| `CodigoSeguridad` | `CaptchaField` (la imagen la da el backend) |
| `Alerta` | `InfoBanner` |
| `BotonAtras` | `AppBackButton` |
| `Titulo` | `TaskTitle` |
| `PantallaProceso` + `EncabezadoProceso` | `ProcessScaffold` (`ProcessStep` lo arma el router). El encabezado queda fijo y solo se desplaza la hoja |
| `AccesoRapido` + `PiezaIcono` | `QuickAccessCard` |
| `SelloVerificado` | `VerifiedSeal` |
| `Resultado` | `OutcomeView` |
| `IsotipoCargador` / `Cargando` | `SeniatLoader` / `SeniatLoadingView` |
| (no está en el kit) | `Skeleton` + `SkeletonBlock` / `SkeletonLine` (`skeleton.dart`): la forma del contenido mientras carga, cuando se conoce (el Inicio, el carrusel). Late con `neutral200` y no late con las animaciones reducidas |
| (no está en el kit) | `SessionClosingOverlay`: «Cerrando sesión» a pantalla completa, en el `builder` de `MaterialApp` |
| `Fila` + `PiezaIcono` / `Lista` | `ListRow` + `IconTile` / `GroupedList`. `ListRow.leading` pone otra pieza en lugar del ícono: las filas de personas llevan `AppInitialsAvatar.soft` (40 px, `marca-50`, PJ-38) |
| `Segmento` | `SegmentedChoice`. Con dos opciones, mitades y texto de 14; con tres o más, cada una parte del ancho de su texto de 13 y el sobrante se reparte parejo (`flex-auto`); si no entran se achican en proporción y cortan con «…». 4 entre opciones; la elegida en blanco con `segmentShadow` |
| `ProveedorAvisos` y `TarjetaAviso` | `showAppToast` (o `showAppToastIn` desde fuera del `Navigator`): tonos `AppToastTone` info, éxito, advertencia y error, con su pieza de 40 rellena; acción opcional (`AppToastAction`); 6 s, o 9 s con acción; línea amarilla de tiempo que se detiene al tocar; el más reciente encima, dos como máximo; entra y sale con animación. Reemplaza a los `SnackBar` de Material, que ya no se usan. En los tests, `debugHoldAppToasts` detiene el tiempo |
| `Etiqueta` | `StatusTag` |
| `TextoVerificado` | `VerifiedText` (en `verified_seal.dart`) |
| `SoloLectura` | `ReadOnlyValue` |
| `CredencialUsuario` | `CredentialCard` (el usuario, nunca el RIF). El botón se anuncia «Copiar el usuario» |
| `ClaveLista` | `PasswordReadyView` (clave guardada: «Una sola clave para la app y la web») |
| `Logros` | `AchievementList` |
| `Requisitos` | `PasswordRulesChecklist` (`confirmation` agrega «Las dos claves coinciden») |
| `Selector` | `CatalogSelectField` (hoja inferior, «Buscar» con más de 8 opciones) |
| `mascaraTelefono` | `PhoneMaskFormatter` |
| `Visor` y el óvalo del rostro (`pasos.tsx`) | `CaptureFrame`, `CaptureOval` y `CaptureReview` (en la feature de onboarding) |
| `AccesosRapidos` (con `proximo`) | `QuickAccessGrid` (`comingSoon`: `QuickAccessComingSoon`, deshabilitada y punteada; con accesos impares en la grilla, con pares a todo el ancho) |
| `border-dashed` | `DashedBorderPainter` (`dashed_border.dart`), como `foregroundPainter` de un `CustomPaint` |
| `PildorasAyuda` y `FilaVideo` | `HelpVideoRail` (tarjetas de 132 × 172 que salen hasta el borde con `bleed`) y `PlayBadge`, el play amarillo. Colores `AppColors.video*`, textos `AppTypography.videoCardTitle`, `videoTime` y `videoStep` |
| `ConVolver` | `TabTitle` envolviendo el título de la raíz de una pestaña; la flecha sale solo si `HomeShell` pone un `TabReturnScope` con destino |
| Encabezado de `Servicios` (con la bajada de la empresa) | `ServicesMenu(subtitle:)` |
| `DomicilioConfirmado` | `AddressConfirmedCard` (en la feature de onboarding) |
| `Datos` | `DataList`. Un valor con 17 caracteres o más seguidos sin espacio, o que no entra al lado, va debajo de la etiqueta y alineado a la izquierda (KIT-04) |
| `Seccion` | `TabSection` (`trailing` para un dato a la derecha del título). El dato o el enlace van pegados a la derecha y centrados con el título; miden lo que necesitan, hasta media fila, y el título se queda con el resto (antes se repartían la fila a medias y el título bajaba de línea) |
| `Datos` con una `Etiqueta` como valor | `DataList(tagRows:)`: filas cuyo valor es una pieza, después de `rows` (el Estado «Autorización pendiente» de Vincular) |
| `PantallaInterna` (con `antetitulo` y `accion`) | `InternalScaffold` (`eyebrow`, `action`). El antetitulo y la fila del título quedan fijos; la bajada y el contenido se desplazan, y con algo desplazado aparece una línea bajo el título. `InternalScaffold.slivers` recibe slivers en vez de hijos: para algo fijo al desplazar (`PinnedHeaderSliver`, el buscador de Mis empresas) o una lista a demanda |
| `PanelMarca` | `BrandPanel` |
| `BotonDescargar` / `EnlaceDescargar` y `descargarPdf` (`acciones.tsx`) | `DownloadButton` / `DownloadLink` y `DocumentPdf` + `buildDocumentPdf` (`core/documents/`) |
| `BotonCompartir` / `EnlaceCompartir` | `ShareButton` / `ShareLink` (hoja del sistema, `FileShareService.shareText`) |
| `Recordatorio` | — (se borró `ReminderCard` el 2026-11-23: era simulado; B-32) |
| `BarraBusqueda`, `FiltrosRapidos`, `LineaResultados` | `AppSearchBar`, `QuickFilterRow`, `ResultsLine` (`search_filters.dart`) |
| `FilaEmpresa`, `AvatarEmpresa`, `GrupoEmpresas` | `CompanyRow`, `CompanyAvatar` (36, 44 o 52) con `companyInitials`, `CompanyGroupCard` (`company_row.dart`). Para listas largas, en slivers: `companyGroupSlivers`, `companyLetterSlivers` (letras fijas desde `companyLettersFrom` = 20) y `CompanyNoResults` (`company_list.dart`) |
| `AccionesEmpresas` | `CompanyRequestsActions` (`core/profile`): Solicitudes e invitaciones con el número rojo y la frase de lo que espera, y Vincular otra empresa. Misma pieza en la hoja «Cambiar de perfil» y en Perfil |
| `u()` y la marca `**…**` | `MarkupText`, `boldMarkupSpans` y `stripBoldMarkup` (`markup_text.dart`). Los mensajes de `InfoBanner`, `OutcomeView`, `EmptyStateView` (desde el 2026-11-23 el mensaje es opcional: sin él, solo el titular) y las respuestas de `FaqAccordion` ya la usan |
| `fmtRif` y `Dato` | `formatRif` (`core/profile/taxpayer_identity.dart`): el RIF sin guiones |

Las piezas que todavía no tienen equivalente se agregan en la fase que las usa por primera vez.

**Dos reglas de texto del diseño del 21/11 (DECISIONES, punto 10):**

- **Los nombres de botones y opciones van en negrita, nunca entre comillas.** En el código se
  escriben entre `**` (`'Presiona **Recuperar mis datos**.'`) y se pintan con `MarkupText`. La marca
  no toca los datos enmascarados (`V-33***333`). Las comillas «» quedan solo para citar documentos o
  valores.
- **El RIF se muestra sin guiones** (`V123456783`). Todo RIF que llega a la pantalla pasa por
  `formatRif`, que acepta el crudo o con guiones y da siempre lo mismo; por eso también sirve de
  clave (`CompanyProfileSelection`). Lo que va al backend sale de `rawRif`. El PDF del comprobante
  ya lo imprimía así.

**La app es solo clara.** Se ve igual con el teléfono en modo oscuro: `SeniatApp` fija
`ThemeMode.light`, iOS declara `UIUserInterfaceStyle = Light` en el `Info.plist` (teclado, hojas y
diálogos del sistema) y Android no tiene recursos `values-night`.

La raíz también envuelve todas las rutas con `KeyboardDismissArea`: tocar fuera
de un campo cierra el teclado. Los formularios desplazables usan cierre al
arrastrar, y las barras de acción del onboarding suben sobre `viewInsets` para
que el teclado nunca cubra su botón principal.

---

### Textos: tuteo y números con letras

Desde el diseño del 12/11 **toda la app va en tuteo** («Ingresa», «Revisa tus datos», «Presiona»), con un
solo «tu» por frase. Los mensajes que llegan del backend se muestran como vienen. Las cantidades chicas
van con letras, como `enLetras` del prototipo: `countInWords` (`core/format/count_in_words.dart`)
da «Tres requerimientos obligatorios», «Una sin leer» o «una empresa vinculada»; desde once, en cifras.

## Colores

`AppColors`. Arriba está la **escala cruda** del manual de marca; abajo, los **nombres con
significado** armados con ella. Las pantallas usan los segundos.

### Escala de marca

| Escala | Valores |
|---|---|
| `brand950` … `brand50` | `#0F1236` `#151946`(925) `#1A1F53` `#222A65` `#2C3679` `#3A4590` `#4E5BA3` `#7480BD` `#A0A8D4` `#C5CAE6` `#E2E5F3` `#F1F2F9` |
| `neutral900` … `neutral50` | `#181A2B` `#555A6E`(600) `#6B6F84`(500) `#8B8FA3` `#C5C8D5` `#E0E2EA` `#EFF0F5` `#F7F7FA` |
| `yellow` / `yellowSurface` / `gold` | `#FFC60A` / `#FFF8E0` / `#E8B45D` |
| `green700` / `green50` | `#1C7A4D` / `#EEF8F2` — **solo éxito** |
| `red600` / `red50` | `#C12037` / `#FDF1F3` |

### Con significado

| Token | Valor | Uso |
|---|---|---|
| `navy` | `brand900` | Botón primario, pastilla de la pestaña activa |
| `blue` | `brand700` | Acentos sobre claro, "Ver todo ›" |
| `link` | `#24479E` | Enlaces de texto ("¿Olvidaste tu contraseña?") |
| `company` / `person` | `brand700` / `brand500` | Azul del contexto empresa y persona |
| `surface` / `surfaceWhite` | `#F4F5F9` / blanco | Fondo de pantalla / tarjetas y campos |
| `border` | `#DCE0EA` | Campos y bordes |
| `textPrimary` / `textSecondary` | `neutral900` / `neutral500` | Texto |
| `textPlaceholder` | `#8A93A6` | Relleno de los campos |
| `textOnDark` / `textOnDarkMuted` | blanco / blanco al 70 % | Sobre el azul |
| `onDarkSurface` / `onDarkBorder` | blanco al 10 % / al 15 % | Botones redondos, pastillas y segmentado sobre el azul |
| `error`, `success`, `info`, `warning` (+ `Surface`, `Border`) | rojo, verde, azul, ocre | Avisos |
| `warningWash`, `successAlertBorder`, `warningAlertBorder`, `errorAlertBorder` | `#FCF6EC`, verde al 15 %, dorado al 30 %, rojo al 15 % | Lavado y bordes de `InfoBanner` (los de info son `brand50` y `infoBorder`) |
| `warningMark` / `warningStrong` | `yellow` / `#B98400` | Amarillo para **formas** / para un trazo o punto legible |
| `alert…` | los de `warning` | "Identifica quién está ingresando" y `AppButton.alert` |
| `receipt…` | — | **Congelados**: solo el comprobante de RIF (ver abajo) |

**El verde no distingue a la empresa de la persona.** Eso lo hace el azul del encabezado
(`company` más oscuro que `person`) y la etiqueta amarilla "Empresa". El verde es solo éxito.

### Encabezados

El encabezado del rediseño es un **azul sólido con una luz suave arriba a la derecha** (el `LUZ` del
prototipo) y **las tres S** asomando abajo a la derecha. Hay tres fondos, uno por contexto:
`headerGradient` (`brand950`: alta, procesos), `companyHeaderGradient` (`company`) y
`personHeaderGradient` (`person`). La luz es un `RadialGradient` estirado en elipse por
`_HeaderLight`. No los uses directo: usá [`GradientHeader`](#gradientheader), que además pone las
tres S con sus tonos, la curva y el color de la barra de estado.

### Sombras

| Token | Uso |
|---|---|
| `softShadow` | Tarjetas: apenas un borde de luz, como el portal |
| `segmentShadow` | Opción elegida del `Segmento` (`0 1px 2px`, marca al 12 %) |
| `toastRing`, `toastShadow` | Borde y sombra teñida del aviso emergente |
| `footerShadow` | Pie fijo de acciones |
| `tabBarShadow` | Barra inferior |
| `raisedShadow` | Lo que flota sobre el contenido |

### Comprobante de RIF: congelado

Desde el rediseño v3 la **pantalla** del comprobante pasa al diseño nuevo en su fase; el **PDF** que
se descarga queda igual. Hasta esa fase, el documento de pantalla (`TaxIdDocument`) y el PDF
**no siguen al rediseño**: usan
solo `AppColors.receipt…`, `AppTypography.receipt…` y `AppRadius.receipt`.
`test/features/credentials/presentation/tax_id_receipt_frozen_test.dart` compara cada texto con su
estilo, los tamaños y la huella del PDF contra una referencia tomada antes del rediseño.

---

## Íconos

Son los de **Lucide 0.487.0**, la versión exacta del prototipo, guardados como SVG en
`LucideIcons` y pintados con `AppIcon` (sobre `flutter_svg`). No es el paquete
`lucide_icons_flutter`: ese trae Lucide 1.x, donde cambió el dibujo de 14 de los íconos del
diseño.

```dart
const AppIcon(LucideIcons.house)                       // tamaño y color del IconTheme
AppIcon(LucideIcons.bell, size: 20, color: AppColors.textOnDark)
AppIcon(LucideIcons.fingerprint, size: 26, strokeWidth: 1.8)  // trazo como el diseño
```

`AppIcon` se comporta como `Icon` (hereda tamaño, color y opacidad del `IconTheme`). Los
componentes reciben `AppIconData`, no `IconData`. En los tests: `findAppIcon(LucideIcons.x)` de
`test/support/app_icon_finder.dart`.

**Para agregar uno:** su nombre de Lucide en `tool/lucide_icons.txt` y `make lucide-icons`. El
script avisa si el nombre no existe en la 0.487.0 (lucide.dev muestra la versión actual).

---

## Tipografía

**Georama.** Pesos declarados: **400, 500, 600, 700, 800**. Pedir un peso no declarado
hace que Flutter lo sintetice y se ve mal.

Se usan las variantes **estáticas de ancho normal**, no la VariableFont: los pesos estáticos mapean
a `fontWeight` de forma predecible en Android y iOS, y el archivo variable de Georama trae además
un eje `wdth` con siete anchos que el diseño no usa.

Todos los estilos llevan `letterSpacing` explícito: sin él, Material suma el espaciado de su escala
y Georama se ve suelta. El diseño solo aprieta los títulos.

### Estilos con nombre — `AppTypography`

| Estilo | Tamaño | Peso | Uso |
|---|---|---|---|
| `heroTitle` | 28 | 700 | Título de los encabezados azules |
| `heroSubtitle` | 14 | 400 | Bajada sobre el azul (blanco al 70 %) |
| `sectionTitle` | 20 | 700 | Título de sección |
| `overline` | 11 | 700 | Rótulos en mayúscula |
| `fieldLabel` | 13.5 | 600 | Rótulo arriba de un campo |
| `tabLabel` | 12 | 500 | Pestañas de la barra inferior |
| `buttonLabel` | 16 | 600 | Lo aplica `AppButton` |
| `link` | 13.5 | 600 | Lo aplica `AppTextLink`. Azul `link`, sin subrayado |
| `receipt…` | — | — | Congelados, solo el comprobante de RIF |

### `TextTheme` de Material

| Slot | Tamaño | Peso | Uso |
|---|---|---|---|
| `displayLarge` | 28 | 700 | Título de encabezado |
| `headlineMedium` | 24 | 700 | Título de encabezado compacto |
| `headlineSmall` | 20 | 700 | Título de sección |
| `titleLarge` | 18 | 700 | Título de tarjeta grande |
| `titleMedium` | 16 | 700 | Título de fila o tarjeta |
| `bodyLarge` | 16 | 400 | Texto de los campos |
| `bodyMedium` | 14 | 400 | Párrafo |
| `bodySmall` | 13 | 400 | Notas y metadatos |
| `labelLarge` | 15 | 600 | Botones medianos |
| `labelMedium` | 13 | 600 | Etiquetas, segmentado |
| `labelSmall` | 11 | 500 | Mínimos |

---

## Espaciado, radios y tamaños

### `AppSpacing`

| Token | px | Uso típico |
|---|---|---|
| `xxs` | 4 | Separaciones mínimas |
| `xs` | 8 | Entre elementos muy relacionados |
| `sm` | 12 | Entre botones apilados |
| `md` | 16 | Padding interno de tarjetas, entre campos de un formulario |
| `lg` | 20 | Separación de bloques |
| `xl` | 24 | Entre secciones |
| `xxl` | 32 | Aire generoso |
| `xxxl` | 40 | Separaciones grandes |
| `screenHorizontal` | 20 | **Margen horizontal de toda pantalla** (`px-5` del prototipo) |

### `AppRadius`

| Token | px | Uso |
|---|---|---|
| `sm` | 8 | Segmentos, detalles chicos |
| `md` | 12 | Piezas de ícono, segmentado, chips |
| `input` | 14 | **Campos**, código y captcha |
| `lg` | 16 | **Botones** |
| `xl` | 16 | **Tarjetas** y avisos |
| `sheet` | 24 | Hojas inferiores, diálogos, barra inferior |
| `headerCurve` | 28 | Curva del encabezado azul |
| `pill` | 999 | Circular |
| `receipt` | 16 | Congelado: comprobante de RIF |

### `AppSizes`

| Token | px | Uso |
|---|---|---|
| `control` | 56 | Altura de botones |
| `segment` | 36 | Segmento del filtro |
| `alertMark` | 36 | Pieza de color de los avisos |
| `iconTile` / `headerButton` | 44 | Pieza de ícono / botón redondo del encabezado |
| `tabPillWidth` × `tabPillHeight` | 56 × 32 | Pastilla de la pestaña activa |
| `minTouchTarget` | 44 | Área táctil mínima. La respeta `AppTextLink` |

---

## Componentes

Están en [`core/widgets/`](../lib/core/widgets/). **Usá estos, no `FilledButton` ni `TextFormField`
crudos:** así no aparecen diferencias de 2px entre pantallas hechas en semanas distintas.

### AppButton

Diez variantes, misma API. Los colores son los del prototipo: `primary` es su `primary`,
`secondary` su `outline`, `tonal` su `secondary` y `onDarkSecondary` su `oscuro`.

```dart
AppButton.primary(
  label: 'Iniciar sesión',
  icon: LucideIcons.lock,             // opcional
  isLoading: false,                   // spinner + bloquea el tap
  expanded: true,                     // ocupa todo el ancho
  onPressed: () {},                   // null = deshabilitado
)

AppButton.secondary(label: 'Crear cuenta', onPressed: () {})
// Con un numero rojo despues del texto; con 0 o null no se ve.
AppButton.secondary(label: 'Solicitudes e invitaciones', badgeCount: 2, onPressed: () {})
AppButton.ghost(label: 'Cancelar', onPressed: () {})   // expanded: false por defecto

// Azul tenue con contorno suave. Para acciones pegadas a una tarjeta blanca.
AppButton.tonal(label: 'Descargar', icon: LucideIcons.download, onPressed: () {})

// Cierra un tramo exitoso: identidad validada, correo verificado, domicilio confirmado.
AppButton.success(label: 'Continuar', onPressed: () {})

// Sobre el gradiente azul.
AppButton.onDark(label: 'Entrar al Inicio', onPressed: () {})
AppButton.onDarkSecondary(label: 'Ver mi perfil', onPressed: () {})

// Levanta una restricción activa. No es "la acción principal de la pantalla".
AppButton.alert(label: 'Identificarme ahora', onPressed: () {})

// Ícono a la derecha, para los que indican avance.
AppButton.primary(
  label: 'Continuar',
  icon: LucideIcons.arrowRight,
  iconPosition: AppButtonIconPosition.trailing,
  onPressed: () {},
)
```

`tonal` **no es un "secondary sin borde"**: `secondary` es blanco y se apoya sobre el gris de la
pantalla; `tonal` va pegado a una tarjeta blanca, donde un botón blanco con borde se confunde con la
tarjeta y deja de leerse como acción. Las dos acciones del RIF digital son el caso.

`success` **no es un "primary verde"**: marca el final feliz de un tramo. `alert` **no es un
"primary amarillo"**: es lo único que levanta una restricción activa. Usarlos para otra cosa les saca
ese significado. El ícono a la izquierda *califica* la acción ("candado · Iniciar sesión"); a
la derecha *indica avance* ("Continuar →").

| Parámetro | Default | Notas |
|---|---|---|
| `label` | requerido | |
| `onPressed` | requerido | `null` lo deja deshabilitado, con su estilo |
| `icon` | `null` | A la izquierda del texto |
| `isLoading` | `false` | Muestra spinner, oculta el texto y **bloquea el tap** |
| `expanded` | `true` en primary/secondary, `false` en ghost | Ancho completo |

### AppCheckbox

```dart
AppCheckbox(
  value: rememberUser,
  label: 'Recordar usuario',
  onChanged: (value) => ...,   // null la deja inerte
)
```

Casilla **cuadrada** para preferencias reversibles y de bajo compromiso: acompaña a un formulario y no
debe robarle atención. La forma también informa: cuadrado es "podés marcar varias", círculo es
elección única.

### AppTextField

```dart
AppTextField.email(
  label: 'Correo',
  controller: _emailController,
  enabled: !isSubmitting,
  validator: _validateEmail,     // validación local del Form
  errorText: errorDelBackend,    // error externo, se muestra tal cual
)

AppTextField.password(label: 'Contraseña', controller: _passwordController)

AppTextField(                    // genérico
  label: 'RIF',
  keyboardType: TextInputType.number,
  inputFormatters: [...],
  maxLength: 10,
)
```

Los constructores con nombre existen para que el teclado, los autofill hints y la capitalización no
se decidan de nuevo —ni se olviden— en cada formulario. `.password` ya trae el botón de mostrar u
ocultar el texto.

**Todo campo editable lleva `hint`**, un ejemplo de lo que va ("Ej. nombre@correo.com"), y se ve
siempre con el campo vacío. Con la etiqueta arriba no hay nada que hacer; con la etiqueta dentro,
Flutter escondería la pista hasta enfocar, así que `AppTextField` fija la etiqueta arriba
(`FloatingLabelBehavior.always`) cuando hay `hint`.

**`validator` vs `errorText`:** `validator` es la validación local que corre con
`_formKey.currentState!.validate()`. `errorText` es lo que vino del backend y se muestra sin
re-validar, y **tiene prioridad sobre el `validator`** — un 401 del backend no debe quedar tapado por
una validación local que ya pasó.

**Los errores llevan ícono**, los dos: el externo y el del `validator`. Por dentro, `errorText` viaja
como `forceErrorText` y el dibujo lo hace `errorBuilder`, así los dos orígenes terminan en el mismo
`field.errorText` y los pinta el mismo código. El ícono no es adorno: el color no puede ser el único
portador de la información.

### AppCard

```dart
// Tarjeta que flota: blanca, radio 16 y sombra suave, sin borde.
AppCard(
  padding: const EdgeInsets.all(AppSpacing.md),  // default
  onTap: () {},        // opcional: la vuelve tocable con splash recortado
  showBorder: false,   // default: la tarjeta del diseño no lleva borde
  showShadow: true,
  accent: AppColors.error,   // opcional: franja de urgencia a la izquierda
  child: ...,
)

// Item de una lista: blanco, radio 12, sin sombra, borde que puede llevar color.
AppCard.listItem(onTap: () {}, borderColor: AppColors.error, child: ...)
```

`listItem` es el **elemento de una lista**; `AppCard` es una **superficie que flota**. La diferencia
importa cuando hay cinco seguidos: con sombra, cinco items compiten por la atención y ninguno gana.

`borderColor` pinta **las dos cosas a la vez**, y no es redundante: el contorno completo —fino, 1.5px
contra el 1px del neutro, porque a 1px un contorno rojo se lee como un gris teñido— hace que el item
se lea entero como una unidad de ese color; la franja gruesa del lado de arranque es lo que se ve al
bajar la vista por el margen izquierdo sin leer nada.

La franja reusa `accent` por dentro, así que va como hijo posicionado de un `Stack`. **No puede ser
un lado más ancho del mismo `Border`**: Flutter exige que un borde con `borderRadius` sea uniforme
—mismo color *y mismo ancho*— y revienta al pintar, no al analizar.

### AppTextLink

```dart
AppTextLink(label: 'Necesito ayuda para entrar', onPressed: () {})
```

Garantiza 44px de alto táctil aunque el texto sea chico — algo que un `GestureDetector` sobre un
`Text` no cumple.

### AppSearchBar, QuickFilterRow y ResultsLine

```dart
AppSearchBar(
  controller: _search,
  onChanged: (text) => setState(() => _query = text),
  fieldKey: 'statement_search',     // la X: statement_search_clear; filtros: statement_search_filters
  activeFilters: filters.activeCount,
  onFilters: _openFilters,          // sin él, no hay botón de filtros
)
QuickFilterRow(
  keyPrefix: 'statement_tax_',      // statement_tax_<clave>
  options: [(key: 'vat', label: 'IVA', selected: true), ...],
  onTap: toggle,
  wrap: false,                      // true dentro de una hoja de filtros
)
ResultsLine(count: 3, onClear: clearAll)   // count null: solo «Limpiar filtros»
```

`BarraBusqueda`, `FiltrosRapidos` y `LineaResultados` del kit v3 (`search_filters.dart`). Lo usan el
Centro de notificaciones y el Estado de cuenta. El chip elegido va en azul claro con borde y check,
nunca azul sólido. La burbuja del botón de filtros cuenta los activos.

### AppLogo

```dart
const AppLogo()                    // negativo, 152 de ancho: fondos oscuros
const AppLogo(width: 120)
const AppLogo.positive(width: 96)  // positivo: fondos claros (comprobante de RIF)
```

Las dos variantes son la versión principal horizontal del manual de marca. `AppLogo()` es el
negativo (`logo-seniat.png`, letras blancas sobre transparente) que usan Welcome y Login sobre
fondo azul. `AppLogo.positive` es el positivo (`logo-seniat-positive.png`, letras
azules sobre blanco), recortado del JPG oficial; va sobre blanco, nunca sobre un fondo de color,
porque el asset no es transparente. Las dos ocupan el mismo espacio para un mismo `width`.

### GradientHeader

```dart
GradientHeader(
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
  child: Column(children: [...]),
)
```

Es el encabezado azul del prototipo: el fondo con la luz, **las tres S** abajo a la derecha (con
los tonos del fondo que se le pase) y **la curva** de 28 con la que se apoya sobre el contenido
(`curve: false` la saca; `curveColor` es el fondo de la pantalla de abajo). Aplica además el estilo
claro de la barra de estado y el `SafeArea` superior: el fondo llega hasta el borde y solo el
contenido respeta el área segura.

### HeaderRoundButton

Botón redondo de 44 sobre el encabezado azul: blanco al 10 % con contorno al 15 %.
`HeaderRoundButton.back(onPressed: …)` es el "Volver" de todos los encabezados; con `count` lleva el
globo rojo de no leídos (la campana del Inicio).

### Arranque (`splash_door.dart`)

`SplashDoor` y `SplashDoorTimeline` reproducen el splash "La puerta" con sus tiempos y curvas. Va
por encima del router: ver [docs/features/welcome.md](features/welcome.md).

### FeaturedCard

Tarjeta destacada, el `TarjetaDestacada` del kit (12/11, variante «Reflejo»): llama la atención
con un movimiento sobrio. Entra una vez, su borde degradado respira y cada 2,8 s la cruza un reflejo;
la flecha empuja y suelta un anillo al terminar. Un solo reloj mueve todas las piezas, que arranca
cuando `SplashDoor` termina de abrirse. Se usa una sola vez por pantalla. Con movimiento reducido
queda quieta, solo con el borde. Es una animación sin fin, así que `test/flutter_test_config.dart`
la detiene con `FeaturedCard.debugFreeze`. Reemplazó a `BorderLight` (la luz que recorría el
borde).

### InfoBanner

Son la alerta del portal: tarjeta blanca con el tono entrando desde la izquierda, borde suave y una
**pieza sólida** de 36 con el ícono (blanco; oscuro sobre el amarillo). Cada tono trae su ícono. El
título va en `textPrimary` y el cuerpo en `neutral600`: el color lo pone la pieza, no el texto.

### BottomActionBar

Pie fijo blanco con borde arriba y sombra hacia el contenido.

### Pantallas sin diseño

No hay marcador de pantalla pendiente. Si el diseño no trae una pantalla, ni la ruta ni el botón que
llevaría a ella existen (Ezequiel, 2026-11-05).

---

### Componentes del flujo de activación

Salieron de maquetar las 34 pantallas del onboarding, pero **no son específicos de esa feature**:
están en `core/widgets/` porque el siguiente flujo largo los va a necesitar igual. Los detalles de
cada uno están en su dartdoc.

| Componente | Para qué | Nota |
|---|---|---|
| `AppIconBadge` | Cuadrado redondeado con ícono | El color **no tiene default**: cada uso le da un significado |
| `AppInitialsAvatar` | Círculo con iniciales | Primer nombre y primer apellido (`personInitials`, `core/format/person_initials.dart`, la única regla de iniciales de persona en la app; las empresas usan `companyInitials`). Con un solo término no inventa una segunda inicial |
| `AppChip` | Pastilla de texto corto | "~8 min", "Usuario conservado: …" |
| `InfoBanner` | Alerta del portal (lavado y pieza sólida, diseño 14/12) | Cuatro tonos: `.info`, `.success`, `.warning`, `.error`. Admite `child`. Los avisos de app no oficial y de entorno bloqueado también la usan |
| `MarkerList` | Lista con marcador | `MarkerStyle` es **obligatorio**: el tilde afirma, el punto instruye, el círculo promete |
| `OptionCard` | Tarjeta tocable de bifurcación | El chevron es fijo; duración e ícono comparten eje, y detalle y título comparten columna |
| `KeyValueRow` | Etiqueta izquierda / valor derecha | |
| `OtpField` | Código de 6 dígitos | Un solo campo, no seis cajitas: así el autofill del SMS funciona solo |
| `ResultPanel` | Círculo + título + detalle | |
| `BottomActionBar` | Acciones fijas al pie | `stacked` o `side`; incluye `SafeArea` y continúa la superficie sin divisor superior |
| `CameraCaptureView` | Captura con encuadre | Dueña del ciclo de vida de la cámara |
| `AppChip` con `icon` / `.onDark` | Pastilla con ícono, y su variante sobre el gradiente | Con ícono se vuelve circular; es la forma que tiene en el comp |

El encabezado admite además `tone` (persona / empresa), `trailing` (la pastilla de estado) y un
`StepIndicator`. Ese último es lo que permite que dos enums de pasos distintos —`OnboardingStep` con
nueve y `CompanyStep` con cuatro— se dibujen con el mismo badge sin que ninguno pueda escribir su
número a mano.

Y en `features/onboarding/presentation/widgets/`, lo que hoy sólo tiene sentido ahí:
`OnboardingScaffold` y `OnboardingHeader`.

> **Se promueven a `core/` cuando aparezca el segundo uso**, no antes. Es la regla 3 de la guía.

### AppTextField: etiqueta arriba

El formulario de domicilio y el login del flujo usan la etiqueta **por encima** del campo, con
asterisco rojo si es obligatoria — no la etiqueta flotante de Material. En un formulario de once
campos, las etiquetas flotantes obligan a enfocar campo por campo para leer qué pide cada uno.

```dart
AppTextField(
  label: 'Municipio',
  labelAbove: true,
  isRequired: true,                 // asterisco rojo + "obligatorio" en la semántica
  labelDescription: 'Como aparece en el documento',   // entre etiqueta y campo
  helperText: 'Incluye el código de operadora',       // debajo del campo
)
```

`labelDescription` va **arriba** del campo y `helperText` abajo, y la diferencia no es estética: lo
que hace falta saber *antes* de escribir va arriba; lo que se lee después, abajo.

⚠️ `isRequired` **no valida nada**. Marcar un campo como obligatorio y no ponerle `validator` es un
error silencioso que el usuario descubre recién al enviar.

## Qué botón usar

| Situación | Componente |
|---|---|
| La acción principal de la pantalla | `AppButton.primary` — **a lo sumo uno visible por pantalla** |
| Una alternativa de peso similar | `AppButton.secondary` |
| Una acción pegada a una tarjeta blanca | `AppButton.tonal` |
| Acción de baja prioridad, "Cancelar", "Volver" | `AppButton.ghost` |
| Enlace de texto, ayuda, legales | `AppTextLink` |
| Enlace de una sección ("Ver todo") | `TabSection(actionLabel:)` — sin subrayado |
| Ícono solo en una barra | `IconButton` con `tooltip` (obligatorio el tooltip) |

Durante una operación en curso: `isLoading: true` en el botón que la disparó, y `enabled: false` en
los campos del formulario.

---

## Cómo maquetar una pantalla nueva

1. **Ubicación**: `features/<feature>/presentation/screens/<nombre>_screen.dart`.
2. **La pantalla no navega.** Recibe callbacks (`onLogin`, `onContinue`, …) y el router decide los
   destinos. Así se puede montar en un test sin router, y el mapa de navegación queda en un archivo.
3. **Registrá la ruta** en `core/router/routes.dart`. Si es alcanzable sin sesión, agregala a
   `Routes.publicRoutes`; **todo lo que no esté ahí requiere sesión**, que es el default seguro.
4. **Margen horizontal**: `AppSpacing.screenHorizontal`.
5. **Usá los componentes.** Si te falta una variante, agregala al componente, no a la pantalla.
6. **Un componente se crea cuando lo necesitan dos pantallas**, no antes. Lo específico de una
   feature va en `features/<f>/presentation/widgets/` y se promueve a `core/` con el segundo uso.
7. **Texto de usuario con acentos.** Los comentarios del código están en ASCII, pero "Iniciar
   sesión" y "contraseña" son contenido: sin acento son un error de ortografía en la app.
8. **Escribí los tests y el doc de la feature.** Ver la sección 6 de [CLAUDE.md](../CLAUDE.md).

### Esqueleto

```dart
class MiPantalla extends StatelessWidget {
  const MiPantalla({required this.onContinuar, super.key});

  final VoidCallback onContinuar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Título')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              Text('Contenido', style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              AppButton.primary(label: 'Continuar', onPressed: onContinuar),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## Responsive

Dos requisitos que toda pantalla tiene que cumplir, y que hay tests para verificar:

1. **Entrar en la pantalla más chica que soportamos** (375×667, un iPhone SE).
2. **No romperse con tipografía grande del sistema** (`textScaleFactor` 1.6).

Todo el contenido va en un `SingleChildScrollView` (en iOS, `physics: const
ClampingScrollPhysics()` si la vista **no** debe rebotar). Desde el rediseño no queda ninguna
pantalla que no deba desplazarse: el login también lo hace, como el prototipo.

Filas de texto: `Wrap` o `Flexible`, nunca un `Row` pelado que pueda desbordar.

---

## Accesibilidad

- **Área táctil mínima 44px.** `AppButton` (56) y `AppTextLink` (44) ya la cumplen.
- **Todo `IconButton` lleva `tooltip`.** Es lo que lee el lector de pantalla.
- **Las imágenes informativas llevan `semanticLabel`** (ver `AppLogo`); las decorativas se envuelven
  en `ExcludeSemantics` en bloque para no hacer leer cinco íconos sueltos.
- **El color no puede ser el único portador de información.** Los errores llevan ícono y texto.

---

## Trampas ya resueltas

Cosas que costaron un rato. No hay que volver a descubrirlas:

- **`Size.fromHeight(x)` equivale a `Size(double.infinity, x)`.** Usarlo en el `minimumSize` de un
  botón le pone ancho mínimo infinito, así que se expande siempre e ignora cualquier bandera de
  ancho. Hay test de regresión en `app_button_test.dart`.
- **`Center` sin `widthFactor` se expande a todo el ancho disponible.** Tres enlaces en fila
  terminaban ocupando una línea cada uno. Se arregla con `Center(widthFactor: 1)`.
- **En iOS un `SingleChildScrollView` rebota aunque el contenido entre** (`BouncingScrollPhysics` es
  el default). Se ve como que la pantalla "se mueve" y los elementos de arriba se cortan.
- **Una ilustración con partes de tamaño fijo se rompe al encogerla.** Si el contenedor escala, sus
  piezas tienen que escalar con él o se apiñan y se tapan.
- **El logo tiene 13px transparentes a los lados y 15px abajo** (medido sobre el canal alfa del asset
  200×115; la tarjeta visible es 174×100). Sin compensarlo, la sombra queda despegada y descentrada.
- **En los tests no está cargada Georama**, salvo que la cargues. Flutter usa una fuente de
  reemplazo con otras métricas. Para tocar widgets, `tester.ensureVisible(finder)`; para **medir
  layout**, `loadAppFonts()` de `test/support/load_app_fonts.dart` — sin eso medís algo que no pasa
  en el dispositivo (con la de reemplazo, el iPhone 17 Pro parecía necesitar 89px más de los que
  necesita).
- **`pumpAndSettle` nunca termina si hay un `CircularProgressIndicator` en pantalla.** Usá `pump()`.
- **`riverpod_generator` le saca el sufijo `Notifier` al nombre**: `class AuthNotifier` genera
  `authProvider`, no `authNotifierProvider`.

---

## Modo oscuro

**No hay.** La app es solo clara por decisión de producto, también con el teléfono en oscuro (ver
[Dónde vive cada cosa](#dónde-vive-cada-cosa)). No existe `AppTheme.dark` ni selector de tema.
