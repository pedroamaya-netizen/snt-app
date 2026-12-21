import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';

/// Tipografia de la app: Georama.
///
/// Los pesos disponibles son los declarados en `pubspec.yaml`: 400, 500, 600,
/// 700 y 800. Pedir un peso no declarado hace que Flutter sintetice el mas
/// cercano, y el resultado se ve mal.
///
/// Los estilos con nombre semantico ([heroTitle], [buttonLabel], …) se usan
/// cuando el rol es especifico de esta app. Para texto corriente conviene
/// `Theme.of(context).textTheme`, que sale de [textTheme].
abstract final class AppTypography {
  /// Familia declarada en pubspec.yaml.
  static const fontFamily = 'Georama';

  /// Titulo grande de los encabezados azules (28, bold, apretado). Es el
  /// `h1` del prototipo: `text-[28px] font-bold leading-[1.12]
  /// tracking-[-0.01em]`.
  static const heroTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.12,
    letterSpacing: -0.28,
    color: AppColors.textOnDark,
  );

  /// Bajada de los encabezados azules: blanco al 70 %.
  static const heroSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textOnDarkMuted,
  );

  /// Titulo de seccion sobre fondo claro ("¿Qué necesitas hacer?").
  static const sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Etiqueta corta en mayuscula ("COMPROBANTE DE RIF", rotulos de grupo).
  static const overline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: 0.6,
    color: AppColors.textSecondary,
  );

  /// Texto de los botones grandes. Los medianos y chicos lo achican en
  /// `AppButton`.
  static const buttonLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// Enlace de texto, en el azul de los enlaces y sin subrayado, como
  /// "¿Olvidaste tu contraseña?" del diseno.
  static const link = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Enlace en el tono principal (`Enlace tono="principal"` del kit v3): el
  /// "Centro de ayuda" del pie de ayuda.
  static const linkStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.neutral900,
  );

  /// "Bienvenido a SeniatApp", sobre el encabezado del login.
  static const accessTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 23,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: 0,
    color: AppColors.textOnDark,
  );

  /// Bajada del encabezado del login.
  static const accessSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textOnDark75,
  );

  /// «Versión 0.22.0» al pie del ingreso: 12, gris. Sobre el azul del
  /// ingreso vinculado va con `textOnDarkMuted`.
  static const appVersion = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.neutral500,
  );

  /// "Inicia sesión", titulo de la tarjeta del login.
  static const loginCardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.accessInk,
  );

  /// Bajada de la tarjeta del login: 13, gris azulado.
  static const loginCardSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.accessMuted,
  );

  /// Titulo de "Cree o reactive su cuenta digital": 14, negrita.
  static const createAccountTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.accessInk,
  );

  /// Bajada de esa tarjeta: 13, semibold, azul de marca.
  static const createAccountSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Rotulo de las pestañas de la barra inferior.
  static const tabLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 0,
  );

  /// Texto que se escribe en un campo: 15, como el `Campo` del kit v3.
  static const fieldInput = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Error y ayuda bajo un campo: 13.
  static const fieldMessage = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
  );

  /// Digito de una casilla del codigo de verificacion: 24, negrita, de
  /// ancho fijo.
  static const otpDigit = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Titulo de la tarea (`Titulo` del kit v3): 28, negrita.
  static const taskTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.28,
    color: AppColors.textPrimary,
  );

  /// Bajada del titulo de la tarea: 16, gris.
  static const taskSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Pregunta gris antes de un enlace en la misma linea: «¿Activaste tu
  /// cuenta en SeniatApp?» antes de «Inicia sesión». Mismo tamano que
  /// [link], para que la linea no salte.
  static const linkPrompt = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// "Paso X" sobre un titulo, en azul.
  static const stepLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// "Paso X de N" del encabezado de proceso, blanco al 70 %.
  static const processStep = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textOnDarkMuted,
  );

  /// Nombre del proceso en su encabezado: 16, negrita, blanco.
  static const processName = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.textOnDark,
  );

  /// Titulo de una tarjeta de acceso: 15, negrita.
  static const cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Bajada de una tarjeta de acceso: 13, gris.
  static const cardDescription = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Etiqueta del estatus de un aviso del carrusel: 13, semibold. El color
  /// lo pone el tono del aviso.
  static const carouselTag = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.brand950,
  );

  /// Titulo de un aviso del carrusel: 22, negrita.
  static const carouselTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.22,
    color: AppColors.textOnDark,
  );

  /// Texto de un aviso del carrusel: 14, blanco al 80 %.
  static const carouselText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.375,
    letterSpacing: 0,
    color: Color(0xCCFFFFFF),
  );

  /// Boton blanco del carrusel: 15, negrita.
  static const carouselAction = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.brand900,
  );

  /// Titulo de un acceso rapido: 18, negrita.
  static const quickAccessTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Bajada de un acceso rapido: 14, gris.
  static const quickAccessDescription = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Iniciales del avatar de perfil: 13, semibold.
  static const avatarInitials = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: 0,
    color: AppColors.textOnDark,
  );

  /// Globo de no leidos: 11, negrita.
  static const badgeCount = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: 0,
    color: AppColors.textOnDark,
  );

  /// Titulo de un aviso emergente: 15, semibold.
  static const toastTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Texto de un aviso emergente: 13 sobre 19, gris.
  static const toastText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 19 / 13,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Boton de accion de un aviso emergente: 14, semibold, blanco.
  static const toastAction = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.surfaceWhite,
  );

  /// Titulo de una seccion de pestaña (`Seccion` del kit v3): 17, negrita.
  static const tabSectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Antetitulo de un Inicio ("Perfil personal"): 13, semibold, azul.
  static const tabEyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Linea gris bajo el titulo de un Inicio: 14.
  static const tabSubtitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Titulo de la clave guardada («Una sola clave para la app y la web»):
  /// 24, negrita.
  static const passwordReadyTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.24,
    color: AppColors.textPrimary,
  );

  /// Pastilla de un canal en la clave guardada («SeniatApp»): 14, semibold,
  /// azul de marca.
  static const channelPill = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.brand900,
  );

  /// «Tu usuario es …» en la clave guardada: 15, gris.
  static const passwordReadyLine = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.neutral600,
  );

  /// El usuario dentro de [passwordReadyLine]: negrita, oscuro.
  static const passwordReadyUsername = TextStyle(
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// Titulo de una carga: 17, semibold.
  static const loadingTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Dato destacado de solo lectura, como el usuario en la clave nueva: 22,
  /// negrita.
  static const userHighlight = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.22,
    color: AppColors.textPrimary,
  );

  /// Texto de una alerta en linea: 14, interlineado ajustado.
  static const alertText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.375,
    letterSpacing: 0,
  );

  /// Titulo de una alerta (`InfoBanner`): 15, semibold, color del texto.
  static const alertTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.375,
    letterSpacing: 0,
    color: AppColors.neutral900,
  );

  /// Cuerpo de una alerta (`InfoBanner`): 14 con 21 de interlineado, en
  /// gris. El color del tono ya lo lleva la pieza; el texto no se tine.
  static const alertBody = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
    color: AppColors.neutral600,
  );

  /// Titulo de una tarjeta de opcion: 15, semibold.
  static const optionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Titulo de una hoja inferior: 18, negrita.
  static const sheetTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Rotulo de un campo, arriba de la caja ("Usuario personal").
  static const fieldLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Titulo bajo el sello de verificacion ("Correo verificado"): 20,
  /// negrita, verde.
  static const verifiedTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.success,
  );

  /// Texto bajo el sello de verificacion: 14, gris.
  static const verifiedMessage = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Etiqueta de estado ("Recomendado"): 12, semibold.
  static const tagLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// Rotulo de la credencial ("Su usuario para ingresar"): 13, semibold,
  /// azul de marca.
  static const credentialLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Valor de la credencial: 26, negrita. Se achica para no partirse.
  static const credentialValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.accessInk,
  );

  /// Boton chico de la credencial ("Copiar"): 13, semibold.
  static const credentialAction = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// Linea de una lista de logros: 15.
  static const achievement = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Linea de una lista de requisitos: 13.
  static const ruleLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
  );

  /// Consejo numerado de un paso ("Busque un lugar con buena luz"): 16.
  static const stepTip = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Numero del consejo, dentro de su circulo: 12, semibold.
  static const stepTipNumber = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: 0,
    color: AppColors.brand900,
  );

  /// Indicacion bajo el visor de una captura ("Quédese quieto"): 20,
  /// negrita.
  static const captureTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Indicacion dentro de un marco de captura ("Encuadre su cédula aquí"):
  /// 14, semibold, azul de marca.
  static const captureHint = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Antetitulo de la credencial del RIF ("Registro de Información
  /// Fiscal"): 12, semibold, amarillo.
  static const credentialEyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.yellow,
  );

  /// RIF de la credencial: 28, bold, blanco.
  static const credentialRif = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: 0.3,
    color: AppColors.textOnDark,
  );

  /// Titular de la credencial: 16, semibold, blanco.
  static const credentialHolder = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0,
    color: AppColors.textOnDark,
  );

  /// Pie de la credencial (emision y numero): 12, azul claro.
  static const credentialMeta = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.brand100,
  );

  /// Parrafo dentro de una tarjeta (un domicilio): 15, regular.
  static const paragraph = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Etiqueta de una fila de `DataList`: 14, regular, gris.
  static const dataLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Valor de una fila de `DataList`: 14, semibold.
  static const dataValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Beneficio de una obligacion ("Descuento del 5 %"): 13, semibold, verde.
  static const benefit = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.success,
  );

  /// Cifra del resumen de la Cartelera ("4 de 5"): 24, bold, verde.
  static const summaryFigure = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.success,
  );

  /// El "de 5" de [summaryFigure]: 14, semibold, gris.
  static const summaryFigureUnit = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );

  /// Titulo de un vacio dentro de una tarjeta ("No tiene obligaciones
  /// pendientes"): 16, semibold.
  static const emptyTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Cifra grande de una tarjeta de estado ("67 %"): 28, bold.
  static const statusFigure = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Rotulo de la tarjeta del domicilio confirmado: 13, semibold, verde.
  static const addressConfirmedLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.success,
  );

  /// Titulo de la nota de ayuda en la seleccion de perfil del onboarding.
  static const onboardingHintTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 16 / 11,
    letterSpacing: 0,
    color: AppColors.onboardingHintTitle,
  );

  /// Cuerpo de la nota de ayuda en la seleccion de perfil del onboarding.
  static const onboardingHintBody = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 16 / 11,
    letterSpacing: 0,
    color: AppColors.onboardingHintText,
  );

  /// Antetitulo de una lamina de la bienvenida ("Paso a paso").
  static const welcomeEyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.neutral600,
  );

  /// Titulo de una lamina de la bienvenida: `text-[30px] font-extrabold
  /// leading-[1.12] tracking-[-0.015em]`.
  static const welcomeTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 1.12,
    letterSpacing: -0.45,
    color: AppColors.welcomeTitle,
  );

  /// Bajada de una lamina de la bienvenida.
  static const welcomeBody = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.45,
    letterSpacing: 0,
    color: AppColors.brand700,
  );

  /// Lo que va en negrita en la bajada: nombres de botones y opciones.
  static const welcomeBodyStrong = TextStyle(
    fontWeight: FontWeight.w700,
    color: AppColors.welcomeTitle,
  );

  /// Hora de la barra de estado del telefono dibujado. Es parte de la
  /// ilustracion: no escala con el texto del sistema.
  static const welcomeStatusBar = TextStyle(
    fontFamily: fontFamily,
    fontSize: 7.5,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: 0,
  );

  /// Linea de arriba de una ficha de la bienvenida ("Primer paso"). Es parte
  /// de la escena: no escala con el texto del sistema.
  static const welcomeChipTop = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.25,
    letterSpacing: 0,
    color: AppColors.neutral500,
  );

  /// Linea de abajo de una ficha de la bienvenida ("Activa tu cuenta").
  static const welcomeChipBottom = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: 0,
    color: AppColors.welcomeTitle,
  );

  /// Titulo de una tarjeta de video de ayuda: 15, negrita, blanco.
  static const videoCardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.surfaceWhite,
  );

  /// Duracion de un video («0:29») y el tiempo del reproductor: 12,
  /// semibold, con cifras tabulares.
  static const videoTime = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.surfaceWhite,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// El paso simulado del reproductor: 21, negrita.
  static const videoStep = TextStyle(
    fontFamily: fontFamily,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.22,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// `TextTheme` de Material, para que cualquier widget del framework use la
  /// tipografia correcta sin configurarlo widget por widget.
  ///
  /// Todos llevan `letterSpacing` explicito: sin el, Material le suma el
  /// espaciado de su escala (0,25 a 0,5) y Georama se ve suelta. El diseno no
  /// separa las letras salvo en los titulos, que las aprieta.
  static const textTheme = TextTheme(
    // Titulo de los encabezados.
    displayLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.12,
      letterSpacing: -0.28,
    ),
    // Titulo de los encabezados compactos (pestañas, detalle).
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.24,
    ),
    // Titulo de seccion.
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: 0,
    ),
    // Titulo de tarjeta grande ("Mi RIF").
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: 0,
    ),
    // Titulo de fila o de tarjeta.
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.35,
      letterSpacing: 0,
    ),
    // Texto de los campos y parrafo destacado.
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.45,
      letterSpacing: 0,
    ),
    // Parrafo corriente.
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.5,
      letterSpacing: 0,
    ),
    // Notas y metadatos.
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.45,
      letterSpacing: 0,
    ),
    // Botones medianos y enlaces de accion.
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: 0,
    ),
    // Rotulos de campo y etiquetas de estado.
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0,
    ),
    // Textos minimos (contadores, insignias).
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.3,
      letterSpacing: 0,
    ),
  );
}
