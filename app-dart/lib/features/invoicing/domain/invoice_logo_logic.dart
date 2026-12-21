import 'dart:typed_data';

// Reglas del logo del contribuyente (guia del core §11, 11/12/2026). El core
// reconoce el formato por los bytes, no por la extension; la app revisa lo
// mismo antes de subirlo para no gastar el envio. Los textos son los de la
// web (`customization.ts`).

/// Peso maximo del logo: 2 MB.
const int logoMaxBytes = 2 * 1024 * 1024;

/// Ancho y alto maximos del logo, en pixeles.
const logoMaxPixels = 4096;

/// El `codigo` del 404 de `GET .../customization/logo` sin logo cargado.
const logoNotConfiguredCode = 'LOGO_NO_CONFIGURADO';

/// El `codigo` de un archivo que no es PNG, JPEG ni WebP o esta danado.
const logoInvalidFormatCode = 'LOGO_FORMATO_INVALIDO';

/// El `codigo` de un logo de mas de 2 MB o de 4096 pixeles.
const logoTooLargeCode = 'LOGO_MUY_GRANDE';

/// El `codigo` de dos cambios del logo a la vez: se reintenta.
const logoConflictCode = 'CONFLICTO';

/// Error de un archivo que no es una imagen admitida.
const logoFormatMessage =
    'El logo debe ser una imagen PNG, JPG o WebP de hasta 2 MB.';

/// Error de un logo que pesa mas de 2 MB.
const logoTooHeavyMessage =
    'El logo pesa más de 2 MB. Elige una imagen más liviana.';

/// Error de un logo de mas de [logoMaxPixels] de ancho o de alto.
const logoTooWideMessage =
    'El logo mide más de $logoMaxPixels píxeles de ancho o de alto. Elige '
    'una imagen más pequeña.';

/// Error de un archivo vacio.
const logoEmptyMessage = 'El archivo está vacío. Elige otra imagen.';

bool _startsWith(Uint8List bytes, List<int> prefix, [int offset = 0]) {
  if (bytes.length < offset + prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[offset + i] != prefix[i]) return false;
  }
  return true;
}

/// El tipo de la imagen segun sus primeros bytes: `image/png`,
/// `image/jpeg` o `image/webp`; `null` si no es ninguno de los tres.
String? logoContentTypeOf(Uint8List bytes) {
  if (_startsWith(bytes, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A])) {
    return 'image/png';
  }
  if (_startsWith(bytes, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (_startsWith(bytes, 'RIFF'.codeUnits) &&
      _startsWith(bytes, 'WEBP'.codeUnits, 8)) {
    return 'image/webp';
  }
  return null;
}

/// La extension del archivo que se sube, segun [contentType].
String logoFileName(String contentType) => switch (contentType) {
  'image/jpeg' => 'logo.jpg',
  'image/webp' => 'logo.webp',
  _ => 'logo.png',
};

int _be16(Uint8List b, int i) => (b[i] << 8) | b[i + 1];

int _be32(Uint8List b, int i) =>
    (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3];

int _le24(Uint8List b, int i) => b[i] | (b[i + 1] << 8) | (b[i + 2] << 16);

/// Ancho y alto de la imagen, leidos de su cabecera (PNG, JPEG o WebP).
/// `null` si no se pueden leer: entonces decide el core.
(int, int)? logoDimensionsOf(Uint8List bytes) {
  switch (logoContentTypeOf(bytes)) {
    case 'image/png':
      return bytes.length < 24 ? null : (_be32(bytes, 16), _be32(bytes, 20));
    case 'image/webp':
      return _webpDimensions(bytes);
    case 'image/jpeg':
      return _jpegDimensions(bytes);
  }
  return null;
}

(int, int)? _webpDimensions(Uint8List b) {
  if (b.length < 30) return null;
  final chunk = String.fromCharCodes(b.sublist(12, 16));
  switch (chunk) {
    case 'VP8 ':
      return (
        (b[26] | (b[27] << 8)) & 0x3FFF,
        (b[28] | (b[29] << 8)) & 0x3FFF,
      );
    case 'VP8L':
      return (
        1 + (((b[22] & 0x3F) << 8) | b[21]),
        1 + (((b[24] & 0x0F) << 10) | (b[23] << 2) | ((b[22] & 0xC0) >> 6)),
      );
    case 'VP8X':
      return (1 + _le24(b, 24), 1 + _le24(b, 27));
  }
  return null;
}

(int, int)? _jpegDimensions(Uint8List b) {
  var i = 2;
  while (i + 9 < b.length) {
    if (b[i] != 0xFF) return null;
    final marker = b[i + 1];
    // Los SOF (C0 a CF) llevan el alto y el ancho; C4, C8 y CC no son SOF.
    final isFrame =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (isFrame) return (_be16(b, i + 7), _be16(b, i + 5));
    i += 2 + _be16(b, i + 2);
  }
  return null;
}

/// Lo que impide subir [bytes] como logo, o `null` si sirve: vacio, que no
/// sea PNG, JPEG ni WebP, mas de 2 MB o mas de 4096 pixeles. El core vuelve
/// a revisarlo.
String? logoFileProblem(Uint8List bytes) {
  if (bytes.isEmpty) return logoEmptyMessage;
  if (logoContentTypeOf(bytes) == null) return logoFormatMessage;
  if (bytes.length > logoMaxBytes) return logoTooHeavyMessage;
  final size = logoDimensionsOf(bytes);
  if (size != null && (size.$1 > logoMaxPixels || size.$2 > logoMaxPixels)) {
    return logoTooWideMessage;
  }
  return null;
}

// Logo muy claro (14/12, igual que la web): un logo blanco o casi todo
// claro sobre fondo transparente no se ve en el papel blanco de la factura.
// Se avisa, pero no se impide subirlo ni se altera la imagen.

/// Alfa minimo (de 255) para que un pixel cuente como visible.
const logoVisibleAlpha = 32;

/// Luminancia relativa (0 a 1) desde la que un pixel visible es claro.
const logoLightLuminance = 0.85;

/// Parte de los pixeles visibles que tienen que ser claros para que el logo
/// entero sea «muy claro».
const logoLightShare = 0.9;

/// Lado maximo, en pixeles, de la muestra que se revisa. La imagen se
/// decodifica ya reducida a este tamano: un logo de 4096 x 4096 son 16
/// millones de pixeles, y para saber si es claro alcanza con 65 mil.
const logoSampleMaxSide = 256;

/// El aviso de un logo muy claro.
const logoTooLightMessage =
    'Tu logo es muy claro: sobre el papel blanco de la factura casi no se '
    'verá. Usa una versión oscura o con fondo de color.';

/// El tamano al que se reduce un logo de [width] x [height] antes de
/// revisarlo: el lado mayor queda en [maxSide] como mucho, sin deformarlo y
/// sin agrandar una imagen que ya es chica.
(int, int) logoSampleSize(
  int width,
  int height, {
  int maxSide = logoSampleMaxSide,
}) {
  final longest = width > height ? width : height;
  if (longest <= maxSide || width <= 0 || height <= 0) return (width, height);
  int scaled(int side) {
    final value = (side * maxSide / longest).round();
    return value < 1 ? 1 : value;
  }

  return (scaled(width), scaled(height));
}

/// Si el logo es «muy claro», dados sus pixeles [rgba] sin premultiplicar
/// (4 bytes por pixel: rojo, verde, azul y alfa).
///
/// Un pixel es visible con alfa >= [logoVisibleAlpha], y claro si ademas su
/// luminancia (0.2126 R + 0.7152 G + 0.0722 B) / 255 llega a
/// [logoLightLuminance]. El logo es muy claro si no tiene pixeles visibles
/// (es todo transparente) o si los claros son al menos [logoLightShare] de
/// los visibles. Los bytes sobrantes de un pixel incompleto se ignoran.
bool isLogoTooLight(List<int> rgba) {
  var visible = 0;
  var light = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < logoVisibleAlpha) continue;
    visible++;
    final luminance =
        (0.2126 * rgba[i] + 0.7152 * rgba[i + 1] + 0.0722 * rgba[i + 2]) / 255;
    if (luminance >= logoLightLuminance) light++;
  }
  return visible == 0 || light >= visible * logoLightShare;
}

/// Si el documento es propio: el logo solo sale en los documentos que emite
/// la cuenta ([accountTaxId]), no en los recibidos. Compara el RIF sin
/// guiones ni espacios.
bool isOwnDocumentIssuer(String issuerTaxId, String accountTaxId) {
  String plain(String rif) =>
      rif.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
  return plain(issuerTaxId) == plain(accountTaxId);
}
