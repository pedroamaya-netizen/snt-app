/// Escala de espaciados y radios.
///
/// Existe para que los margenes salgan de un conjunto acotado en vez de ser
/// numeros elegidos widget por widget: con una escala, dos pantallas hechas en
/// momentos distintos igual respiran parecido.
abstract final class AppSpacing {
  /// 4
  static const xxs = 4.0;

  /// 8
  static const xs = 8.0;

  /// 12
  static const sm = 12.0;

  /// 16
  static const md = 16.0;

  /// 20
  static const lg = 20.0;

  /// 24
  static const xl = 24.0;

  /// 32
  static const xxl = 32.0;

  /// 40
  static const xxxl = 40.0;

  /// Margen horizontal estandar de las pantallas (`px-5` del prototipo).
  static const screenHorizontal = 20.0;
}

/// Radios de esquina.
abstract final class AppRadius {
  /// 8
  static const sm = 8.0;

  /// 12
  static const md = 12.0;

  /// 12 — campos de texto, codigo de verificacion y captcha (kit v3).
  static const input = 12.0;

  /// 16 — botones.
  static const lg = 16.0;

  /// 16 — tarjetas (`rounded-2xl` del prototipo). Igual que [lg] a
  /// proposito: el diseno usa el mismo radio para las dos cosas.
  static const xl = 16.0;

  /// 24 — hojas inferiores y barra de pestanas.
  static const sheet = 24.0;

  /// 28 — curva con la que el encabezado azul se apoya sobre el contenido.
  static const headerCurve = 28.0;

  /// 999 — circular.
  static const pill = 999.0;
}

/// Alturas fijas de controles, para que los tamanos tactiles sean consistentes.
abstract final class AppSizes {
  /// Altura de botones e inputs. Por encima del minimo tactil de 48.
  static const control = 56.0;

  /// Alto de todo campo de formulario: texto, número, selector y buscador.
  /// Es el `Campo` del kit v3 (44). Un campo y el selector que va a su lado
  /// (la letra del RIF) no pueden tener alturas distintas: se fijan con este
  /// valor.
  static const field = 44.0;

  /// Lado de la pieza de color con el icono de los avisos (`InfoBanner`).
  static const alertMark = 36.0;

  /// Lado de la pieza de icono de filas y tarjetas (`size-11` del prototipo).
  static const iconTile = 44.0;

  /// Lado de los botones redondos del encabezado azul (volver, avisos).
  static const headerButton = 44.0;

  /// Alto de cada segmento del filtro segmentado (`h-9` del prototipo).
  static const segment = 36.0;

  /// Pastilla de la pestaña activa de la barra inferior (`w-14 h-8`).
  static const tabPillWidth = 56.0;

  /// Alto de la pastilla de la pestaña activa.
  static const tabPillHeight = 32.0;

  /// Ancho del logo del encabezado del login.
  static const loginLogoWidth = 148.0;

  /// Cuanto de la tarjeta del login se monta sobre el encabezado.
  static const loginCardOverlap = 112.0;

  /// Alto minimo debajo de la ultima tarjeta del login.
  static const loginBottomGap = 20.0;

  /// Ancho maximo de la tarjeta del login (en tablets no se estira).
  static const loginCardMaxWidth = 420.0;

  /// Alto de la imagen del captcha.
  static const captchaImageHeight = 48.0;

  /// Ancho de la imagen del captcha. Es el que manda sobre la legibilidad:
  /// con [captchaImageHeight] conserva la proporcion de la imagen del backend
  /// (180x50).
  static const captchaImageWidth = 172.0;

  /// Area tactil minima recomendada. La respeta `AppTextLink`.
  static const minTouchTarget = 44.0;
}
