import 'package:flutter/material.dart';

/// Paleta de la app. **Unico lugar donde vive un color literal.**
///
/// Ningun widget debe escribir un `Color(0xFF...)`: si te falta un color, se
/// agrega aca. Esa es la diferencia entre cambiar la marca en un archivo y
/// tener que perseguir hexadecimales por todo el proyecto.
///
/// Sale del rediseno (prototipo de Figma Make, `seniatapp/src/styles/
/// theme.css`): la escala de azules del manual de marca, el amarillo y el rojo
/// de las tres S, y neutros azulados. Arriba esta la escala cruda; abajo, los
/// nombres con significado que usan las pantallas, armados con ella. Una
/// pantalla deberia usar los segundos.
///
/// El verde es **solo** para exito: no distingue a la empresa de la persona.
/// Eso lo hace el azul del encabezado y la etiqueta amarilla "Empresa".
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Escala de marca (manual de marca, igual que el portal rediseñado)
  // ---------------------------------------------------------------------------

  /// Azul casi negro: fondo de los encabezados del alta y de los procesos.
  static const brand950 = Color(0xFF0F1236);

  /// Azul de la marca, escala 925.
  static const brand925 = Color(0xFF151946);

  /// Azul de marca oscuro: boton primario y pastilla de la pestana activa.
  static const brand900 = Color(0xFF1A1F53);

  /// Azul de marca, escala 800.
  static const brand800 = Color(0xFF222A65);

  /// Azul marino medio: encabezado de la empresa, acentos sobre fondo claro.
  static const brand700 = Color(0xFF2C3679);

  /// Azul de marca, escala 600.
  static const brand600 = Color(0xFF3A4590);

  /// Azul medio: encabezado de la persona natural, borde de foco.
  static const brand500 = Color(0xFF4E5BA3);

  /// Azul de marca, escala 400.
  static const brand400 = Color(0xFF7480BD);

  /// Azul de marca, escala 300.
  static const brand300 = Color(0xFFA0A8D4);

  /// Azul de marca, escala 200.
  static const brand200 = Color(0xFFC5CAE6);

  /// Azul muy claro: anillo de foco y bordes de lo seleccionado.
  static const brand100 = Color(0xFFE2E5F3);

  /// Lavado azul: piezas de icono suaves, botones secundarios, segmentado.
  static const brand50 = Color(0xFFF1F2F9);

  /// Amarillo de marca (la S amarilla). Para formas, nunca para texto sobre
  /// blanco: ahi da 1,6:1.
  static const yellow = Color(0xFFFFC60A);

  /// Fondo amarillo muy suave.
  static const yellowSurface = Color(0xFFFFF8E0);

  /// Dorado de los bordes de aviso.
  static const gold = Color(0xFFE8B45D);

  /// Texto principal.
  static const neutral900 = Color(0xFF181A2B);

  /// Texto de parrafo secundario.
  static const neutral600 = Color(0xFF555A6E);

  /// Subtitulos y metadatos.
  static const neutral500 = Color(0xFF6B6F84);

  /// Iconos apagados y textos de relleno.
  static const neutral400 = Color(0xFF8B8FA3);

  /// Neutro, escala 300.
  static const neutral300 = Color(0xFFC5C8D5);

  /// Separadores.
  static const neutral200 = Color(0xFFE0E2EA);

  /// Fondos de pieza apagada (una fecha que no es la proxima).
  static const neutral100 = Color(0xFFEFF0F5);

  /// Fondo de las celdas de metricas.
  static const neutral50 = Color(0xFFF7F7FA);

  /// Verde de exito.
  static const green700 = Color(0xFF1C7A4D);

  /// Fondo verde de exito.
  static const green50 = Color(0xFFEEF8F2);

  /// Rojo de marca (la S roja): error, vencido u hoy.
  static const red600 = Color(0xFFC12037);

  /// Fondo rojo de error.
  static const red50 = Color(0xFFFDF1F3);

  // ---------------------------------------------------------------------------
  // Azules con nombre
  // ---------------------------------------------------------------------------

  /// Boton primario y acento principal. Es [brand900].
  static const Color navy = brand900;

  /// Acento azul sobre fondo claro: iconos, enlaces "Ver todo". Es
  /// [brand700].
  static const Color blue = brand700;

  /// Azul de los enlaces de texto ("¿Olvidaste tu contraseña?").
  static const link = Color(0xFF24479E);

  /// Azul de la empresa: encabezado, avatar y piezas de su contexto.
  static const Color company = brand700;

  /// Azul de la persona natural: encabezado y avatar de su contexto.
  static const Color person = brand500;

  // ---------------------------------------------------------------------------
  // Acentos
  // ---------------------------------------------------------------------------

  /// Amarillo legible como trazo o punto sobre blanco ("esta semana", una
  /// tarea por vencer). El punto de la etiqueta amarilla del diseno.
  static const warningStrong = Color(0xFFB98400);

  /// Amarillo de la firma tricolor del pulso de carga.
  static const tricolorYellow = Color(0xFFF4D90B);

  /// Rojo de la firma tricolor del pulso de carga.
  static const tricolorRed = Color(0xFFD92342);

  // ---------------------------------------------------------------------------
  // Neutrales
  // ---------------------------------------------------------------------------

  /// Fondo de las pantallas.
  static const surface = Color(0xFFF4F5F9);

  /// Fondo de tarjetas y campos.
  static const surfaceWhite = Color(0xFFFFFFFF);

  /// Borde de campos, tarjetas con contorno y botones con borde.
  static const border = Color(0xFFDCE0EA);

  /// Trazo de los anillos decorativos.
  static const Color ring = brand100;

  /// Texto principal sobre fondo claro.
  static const Color textPrimary = neutral900;

  /// Texto secundario sobre fondo claro.
  static const Color textSecondary = neutral500;

  /// Texto de relleno de los campos (placeholder).
  static const textPlaceholder = Color(0xFF8A93A6);

  /// Texto sobre fondo oscuro.
  static const textOnDark = Color(0xFFFFFFFF);

  /// Texto secundario sobre fondo oscuro: blanco al 70 %, el de las bajadas
  /// de los encabezados.
  static const textOnDarkMuted = Color(0xB3FFFFFF);

  /// Verde de estado **sobre fondo oscuro** ("Activo", "Activa").
  ///
  /// No es [success]: ese verde esta calculado para leerse sobre blanco y sobre
  /// el azul del encabezado queda casi negro.
  static const statusOnDark = Color(0xFF4ADE80);

  /// Superficie translucida para lo que va **sobre** el azul: botones
  /// redondos, pastillas, el segmentado del encabezado. Blanco al 10 %.
  static const onDarkSurface = Color(0x1AFFFFFF);

  /// Contorno de [onDarkSurface]: blanco al 15 %.
  static const onDarkBorder = Color(0x26FFFFFF);

  // ---------------------------------------------------------------------------
  // Estados
  // ---------------------------------------------------------------------------
  // Como las alertas del portal: tarjeta blanca con un lavado del tono desde
  // la izquierda, una pieza solida con el icono y un borde del tono muy suave.

  /// Error.
  static const Color error = red600;

  /// Fondo de los mensajes de error.
  static const Color errorSurface = red50;

  /// Borde de las alertas y tarjetas de error (`#F5C6CE` del kit v3).
  static const errorBorder = Color(0xFFF5C6CE);

  /// Texto de las alertas de error.
  static const errorText = Color(0xFF6A1220);

  /// Halo del campo con error y fondo al presionar el boton de peligro
  /// suave.
  static const errorRing = Color(0xFFFADDE2);

  /// Boton de peligro presionado.
  static const errorPressed = Color(0xFFA01A2E);

  /// Exito.
  static const Color success = green700;

  /// Fondo de los mensajes de exito.
  static const Color successSurface = green50;

  /// Borde de los mensajes de exito.
  static const successBorder = Color(0xFFCFEBDD);

  /// Texto de las alertas de exito.
  static const successText = Color(0xFF11482E);

  /// Texto y trazo de los mensajes informativos.
  static const Color info = brand700;

  /// Fondo de los mensajes informativos.
  static const Color infoSurface = brand50;

  /// Borde de los mensajes informativos.
  static const Color infoBorder = brand100;

  /// Texto de los avisos: el ocre de la etiqueta amarilla, legible sobre
  /// blanco.
  static const warning = Color(0xFF7A5600);

  /// Fondo de los avisos.
  static const warningSurface = Color(0xFFFFF8EB);

  /// Borde de los avisos.
  static const warningBorder = Color(0xFFF6E0B0);

  /// Texto de las alertas de aviso.
  static const warningText = Color(0xFF5F3806);

  /// Icono de las piezas "pendiente".
  static const warningIcon = Color(0xFF9A5B0B);

  /// Lavado de la alerta de aviso (`#FCF6EC`, diseno 14/12): el amarillo
  /// que se desvanece hacia el blanco desde la izquierda.
  static const warningWash = Color(0xFFFCF6EC);

  /// Borde de la alerta de exito: `verde-700` al 15 %.
  static const successAlertBorder = Color(0x261C7A4D);

  /// Borde de la alerta de aviso: [gold] al 30 %.
  static const warningAlertBorder = Color(0x4DE8B45D);

  /// Borde de la alerta de error: `rojo-600` al 15 %.
  static const errorAlertBorder = Color(0x26C12037);

  /// Ambar de una barra de avance incompleta y de su punto en la leyenda
  /// (`#E8A20C` de Mi cartelera en el prototipo v3).
  static const progressPending = Color(0xFFE8A20C);

  // ---------------------------------------------------------------------------
  // Kit v3 (`SeniatApp-03-11/src/app/v3/kit.tsx`)
  // ---------------------------------------------------------------------------

  /// Fondo del encabezado de los procesos por pasos.
  static const processHeader = Color(0xFF141A4A);

  /// Luz radial de los encabezados de proceso (`LUZ` del kit v3): azul claro
  /// al 45 % desde la esquina superior izquierda.
  static const processLight = RadialGradient(
    center: Alignment.topLeft,
    radius: 1.2,
    colors: [Color(0x735C73E5), Color(0x001A1F54)],
    stops: [0, 0.7],
  );

  /// Tonos de las tres S del encabezado de proceso.
  static const processMarkTones = [
    Color(0xFF232C6E),
    Color(0xFF2E3A85),
    Color(0xFF3D4A99),
  ];

  /// Halo del campo enfocado: `marca-100`.
  static const Color focusRing = brand100;

  /// Boton institucional deshabilitado.
  static const buttonDisabled = Color(0xFF8C8FA9);

  /// Boton de peligro deshabilitado.
  static const dangerDisabled = Color(0xFFE08F9B);

  /// Borde de "Cree o reactive su cuenta digital" en el login.
  static const firstTimeBorderStrong = Color(0xFFC9D3F0);

  /// Centro del borde degradado de la tarjeta destacada del login.
  static const featuredBorderMid = Color(0xFF5C73E5);

  /// Amarillo de los avisos para pintar una **forma** (la pieza del icono, una
  /// franja). Nunca para un texto: es [yellow].
  static const Color warningMark = yellow;

  /// Titulo de la nota de ayuda en la seleccion de perfil.
  static const Color onboardingHintTitle = warning;

  /// Texto secundario de la nota de ayuda en la seleccion de perfil.
  static const Color onboardingHintText = neutral600;

  /// Fondo de la nota de ayuda del onboarding.
  static const Color onboardingHintSurface = warningSurface;

  // ---------------------------------------------------------------------------
  // Superficies especificas
  // ---------------------------------------------------------------------------

  /// Fondo de la pantalla de captura de camara.
  ///
  /// Es [brand950] y no negro puro: sobre negro absoluto el encuadre y el
  /// texto quedan sin separacion del fondo en pantallas OLED.
  static const Color overlayDark = brand950;

  /// Barrera que tapa la app mientras algo la bloquea (el cambio de perfil).
  /// [overlayDark] al 60 %.
  static const scrim = Color(0x990F1236);

  /// Fondo de los chips neutros ("~8 min", "Usuario conservado: ...").
  static const Color chipSurface = brand50;

  /// Fondo de las piezas de icono suaves sobre superficie clara.
  static const Color iconSurface = brand50;

  /// Fondo tenue de las piezas del contexto empresarial.
  static const Color companySurface = brand50;

  // ---------------------------------------------------------------------------
  // Alerta accionable
  // ---------------------------------------------------------------------------
  // Reclama una accion: la usa "Identifica quien esta ingresando", que bloquea
  // el resto hasta resolverse. En el diseno es un aviso amarillo.

  /// Texto de la alerta accionable.
  static const Color alert = warning;

  /// Fondo de la alerta accionable.
  static const Color alertSurface = warningSurface;

  /// Borde de la alerta accionable.
  static const Color alertBorder = warningBorder;

  /// Fondo del boton de la alerta accionable. Lleva texto [brand950].
  static const Color alertAction = yellow;

  // ---------------------------------------------------------------------------
  // Comprobante de RIF en PDF
  // ---------------------------------------------------------------------------
  //
  // Los del comprobante que descarga la web, medidos sobre su PDF. Son
  // parecidos a los de la app pero no iguales, y el PDF tiene que salir igual
  // desde los dos lados: no se reemplazan por los tokens de arriba.

  /// Valores: fechas, unidad de adscripcion, domicilio y firma autorizada.
  static const receiptInk = Color(0xFF17203A);

  /// Etiquetas, nombre del titular y textos secundarios.
  static const receiptMuted = Color(0xFF687087);

  /// "RIF Digital v2.0" del pie.
  static const receiptFaint = Color(0xFF9AA1B4);

  /// "COMPROBANTE DE RIF" y la palabra "Condición".
  static const receiptHeading = Color(0xFF24285A);

  /// El RIF del bloque principal.
  static const receiptTaxId = Color(0xFF10154F);

  /// "REGISTRO DE INFORMACIÓN FISCAL".
  static const receiptAccent = Color(0xFF3158B8);

  /// Fondo del bloque del RIF.
  static const receiptPanel = Color(0xFFEEF3FF);

  /// Borde del bloque del RIF.
  static const receiptPanelBorder = Color(0xFFC8D4F1);

  /// Borde de la hoja y separadores.
  static const receiptRule = Color(0xFFD8DDEA);

  // ---------------------------------------------------------------------------
  // Encabezados
  // ---------------------------------------------------------------------------
  // El encabezado del rediseno es un azul solido con una luz suave arriba a la
  // derecha (`LUZ` del prototipo: `radial-gradient(120% 90% at 88% -15%,
  // rgba(78,91,163,.55), transparent 62%)`). Aca va como un degradado radial
  // estirado en elipse, del azul con la luz encima al azul de fondo. El color
  // del centro es la mezcla ya calculada de la luz al 55 % sobre cada fondo.

  /// Encabezado del alta, de los procesos y de las pantallas sin contexto.
  static const headerGradient = RadialGradient(
    center: Alignment(0.76, -1.3),
    colors: [Color(0xFF323A72), brand950],
    stops: [0, 0.62],
    transform: _HeaderLight(),
  );

  /// Encabezado de la empresa.
  static const companyHeaderGradient = RadialGradient(
    center: Alignment(0.76, -1.3),
    colors: [Color(0xFF3F4A90), company],
    stops: [0, 0.62],
    transform: _HeaderLight(),
  );

  /// Encabezado de la persona natural. La luz es del mismo azul que el fondo,
  /// asi que no se nota: queda por simetria con los otros dos.
  static const personHeaderGradient = RadialGradient(
    center: Alignment(0.76, -1.3),
    colors: [person, person],
    stops: [0, 0.62],
    transform: _HeaderLight(),
  );

  /// Tonos de las tres S sobre [headerGradient].
  static const List<Color> headerMarks = [brand800, brand700, brand600];

  /// Tonos de las tres S sobre [companyHeaderGradient].
  static const List<Color> companyHeaderMarks = [brand600, brand500, brand400];

  /// Tonos de las tres S sobre [personHeaderGradient].
  static const List<Color> personHeaderMarks = [
    Color(0xFF5F6CB2),
    brand400,
    Color(0xFF8B96CC),
  ];

  // ---------------------------------------------------------------------------
  // Arranque y login
  // ---------------------------------------------------------------------------
  // Del Figma "Seniat - Login" (Splash v3 y Propuesta 1 · Acceso directo), tal
  // como los usa el prototipo. Son propios de esas dos pantallas.

  /// Paradas de color de la cubierta del splash "La puerta": un degradado
  /// radial centrado en el logo.
  static const doorCoverColors = [
    Color(0xFF2D5FCC),
    Color(0xFF1E43A6),
    Color(0xFF152D7C),
    Color(0xFF0E1F5C),
  ];

  /// Posicion de cada color de [doorCoverColors].
  static const doorCoverStops = [0.0, 0.22, 0.42, 1.0];

  /// Azul del borde de la cubierta. Es el fondo de la ruta del splash.
  static const doorCoverEdge = Color(0xFF0E1F5C);

  /// Encabezado del login: `linear-gradient(to bottom, #131E58, #2549A8)`.
  static const loginHeaderGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF131E58), Color(0xFF2549A8)],
  );

  /// Blanco al 75 %: bajada del encabezado del login.
  static const textOnDark75 = Color(0xBFFFFFFF);

  /// Titulos de la tarjeta del login.
  static const accessInk = Color(0xFF121A3D);

  /// Bajada de la tarjeta del login.
  static const accessMuted = Color(0xFF5B6478);

  /// Halo difuminado de la luz que recorre un borde.
  static const borderLightHalo = Color(0xFF3F57C9);

  /// Sombra de la tarjeta del login.
  static const loginCardShadow = [
    BoxShadow(color: Color(0x1F0D1440), blurRadius: 15, offset: Offset(0, 10)),
  ];

  // ---------------------------------------------------------------------------
  // Avisos emergentes (`TarjetaAviso` del kit, DECISIONES §8)
  // ---------------------------------------------------------------------------

  /// Borde de la tarjeta del aviso: `marca-900` al 6 %.
  static const toastRing = Color(0x0F1A1F53);

  /// Sombra teñida de azul de la tarjeta del aviso.
  static const toastShadow = [
    BoxShadow(
      color: Color(0x6B10154F),
      blurRadius: 44,
      spreadRadius: -16,
      offset: Offset(0, 22),
    ),
    BoxShadow(color: Color(0x1A10154F), blurRadius: 8, offset: Offset(0, 2)),
  ];

  // ---------------------------------------------------------------------------
  // Videos de ayuda (`PildorasAyuda`, `FilaVideo` y `VideoAyudaPantalla`)
  // ---------------------------------------------------------------------------

  /// Luz de las miniaturas: azul claro al 50 % desde arriba a la izquierda.
  static const videoCardLight = RadialGradient(
    center: Alignment.topLeft,
    radius: 1.1,
    colors: [Color(0x805C73E5), Color(0x001A1F54)],
    stops: [0, 0.7],
  );

  /// Icono grande de fondo de la tarjeta: blanco al 15 %.
  static const videoCardIcon = Color(0x26FFFFFF);

  /// Pastilla de la duracion: negro al 25 %.
  static const videoDurationPill = Color(0x40000000);

  /// Fondo del recuadro del reproductor.
  static const videoStage = Color(0xFFF4F5F9);

  /// Velo del video en pausa: `marca-950` al 25 %.
  static const videoPausedVeil = Color(0x400F1236);

  /// Sombra de las tarjetas de la fila de videos.
  static const videoCardShadow = [
    BoxShadow(
      color: Color(0xB31A1F53),
      blurRadius: 28,
      spreadRadius: -16,
      offset: Offset(0, 12),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Sombras
  // ---------------------------------------------------------------------------

  /// Sombra de las tarjetas: apenas un borde de luz, como en el portal.
  static const softShadow = [
    BoxShadow(color: Color(0x0F1A1F53), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A1A1F53), blurRadius: 3, offset: Offset(0, 1)),
  ];

  /// Sombra del pie fijo de acciones, hacia el contenido.
  static const footerShadow = [
    BoxShadow(
      color: Color(0x1F1A1F53),
      blurRadius: 24,
      spreadRadius: -12,
      offset: Offset(0, -8),
    ),
  ];

  /// Sombra de la barra inferior, hacia arriba.
  static const tabBarShadow = [
    BoxShadow(
      color: Color(0x401A1F53),
      blurRadius: 30,
      spreadRadius: -12,
      offset: Offset(0, -10),
    ),
  ];

  /// Sombra de la opcion elegida del `Segmento` (`SegmentedChoice`):
  /// `0 1px 2px` de `marca-900` al 12 %.
  static const segmentShadow = [
    BoxShadow(color: Color(0x1F1A1F53), blurRadius: 2, offset: Offset(0, 1)),
  ];

  /// Sombra de lo que flota sobre el contenido: avisos, la barra inferior.
  static const raisedShadow = [
    BoxShadow(
      color: Color(0x471A1F53),
      blurRadius: 32,
      spreadRadius: -8,
      offset: Offset(0, 12),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Bienvenida v5 «En perspectiva»
  // ---------------------------------------------------------------------------
  // Los valores de `estilos.css` y `BienvenidaV5.tsx` del diseno del 16/11.
  // Casi todos pintan los objetos de la escena (el telefono, la laptop), no la
  // interfaz.

  /// Fondo de estudio: arriba casi blanco, hasta blanco al 62 %.
  static const welcomeBackdropTop = Color(0xFFF7F8FC);

  /// Luz azul muy suave detras de la escena (`#5C73E5` al 11 %).
  static const welcomeGlow = Color(0x1C5C73E5);

  /// Titulo de las laminas y negritas de la bajada.
  static const welcomeTitle = Color(0xFF121A3D);

  /// Canto de titanio del telefono y sus botones laterales.
  static const welcomeTitanium = [
    Color(0xFFA3A9BC),
    Color(0xFF4C5163),
    Color(0xFF262936),
    Color(0xFF575C6E),
    Color(0xFFB6BBCB),
  ];

  /// Capas del grosor mas cercanas al canto.
  static const welcomeEdgeNear = [
    Color(0xFF7A8094),
    Color(0xFF20232F),
    Color(0xFF545A6C),
  ];

  /// Capas del grosor mas lejanas.
  static const welcomeEdgeFar = Color(0xFF121524);

  /// Bisel y vidrio negro del telefono; tambien la isla dinamica.
  static const welcomeGlass = Color(0xFF05060C);

  /// Reflejo del vidrio del telefono: blanco al 26 %, 6 % y 0 %.
  static const welcomeGlassGlare = [
    Color(0x42FFFFFF),
    Color(0x0FFFFFFF),
    Color(0x00FFFFFF),
  ];

  /// Reflejo de la pantalla de la laptop: blanco al 18 %, 4 % y 0 %.
  static const welcomeScreenGlare = [
    Color(0x2EFFFFFF),
    Color(0x0AFFFFFF),
    Color(0x00FFFFFF),
  ];

  /// Sombra en el piso, debajo del telefono.
  static const Color welcomeFloor = brand950;

  /// Tapa de aluminio de la laptop.
  static const welcomeLaptopLid = [Color(0xFFD5D8E0), Color(0xFF9DA2B0)];

  /// Bisel de la pantalla de la laptop.
  static const welcomeLaptopBezel = Color(0xFF0A0B10);

  /// Camara de la laptop y su aro.
  static const welcomeLaptopCamera = Color(0xFF2A2D3A);

  /// Aro de la camara de la laptop.
  static const welcomeLaptopCameraRing = Color(0xFF15171F);

  /// Bisagra de la laptop.
  static const welcomeLaptopHinge = [Color(0xFF5D6273), Color(0xFF8E93A3)];

  /// Base de la laptop.
  static const welcomeLaptopBase = [
    Color(0xFFE9EBF0),
    Color(0xFFC9CDD6),
    Color(0xFF9EA3B1),
  ];

  /// Muesca para abrir la laptop.
  static const welcomeLaptopNotch = [Color(0xFFA9AEBB), Color(0xFFC4C8D2)];

  /// Hueco que deja en la pantalla una pieza que salio al frente.
  static const welcomeHole = Color(0xFFE9ECF4);

  /// Borde del hueco: la sombra interior del diseno, en una linea.
  static const welcomeHoleEdge = Color(0x1F0F1236);

  /// Sombra de una pieza al frente: canto, sombra larga y sombra corta. Se
  /// apagan multiplicando su alfa.
  static const welcomePieceShadow = [
    BoxShadow(color: Color(0x0F0F1236), spreadRadius: 1),
    BoxShadow(
      color: Color(0x730F1236),
      blurRadius: 50,
      spreadRadius: -18,
      offset: Offset(0, 30),
    ),
    BoxShadow(
      color: Color(0x330F1236),
      blurRadius: 16,
      spreadRadius: -8,
      offset: Offset(0, 8),
    ),
  ];

  /// Destello al pegarse una pieza: blanco al 35 % que se apaga.
  static const welcomeFlash = [Color(0x59FFFFFF), Color(0x00FFFFFF)];

  /// Aro del campo de contrasena enfocado en la pieza de la lamina 3.
  static const welcomeFieldRing = Color(0x1F1A1F53);

  /// Borde de las fichas que flotan.
  static const welcomeChipBorder = Color(0xFFE3E7F3);

  /// Sombra de las fichas que flotan.
  static const welcomeChipShadow = [
    BoxShadow(
      color: Color(0x6B0F1236),
      blurRadius: 44,
      spreadRadius: -18,
      offset: Offset(0, 26),
    ),
    BoxShadow(
      color: Color(0x2E0F1236),
      blurRadius: 14,
      spreadRadius: -8,
      offset: Offset(0, 6),
    ),
  ];
}

/// Estira la luz del encabezado en una elipse de 120 % del ancho por 90 % del
/// alto, como el `radial-gradient` del prototipo. `RadialGradient` solo hace
/// circulos del lado corto de la caja; esto escala ese circulo alrededor de su
/// centro.
class _HeaderLight extends GradientTransform {
  const _HeaderLight();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    // Mismo centro y radio que los degradados de arriba.
    final center = Offset(
      bounds.left + bounds.width * (0.76 + 1) / 2,
      bounds.top + bounds.height * (-1.3 + 1) / 2,
    );
    final radius = bounds.shortestSide * 0.5;
    if (radius == 0) return Matrix4.identity();
    return Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(
        bounds.width * 1.2 / radius,
        bounds.height * 0.9 / radius,
        1,
        1,
      )
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }
}
