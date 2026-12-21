import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo sintesis en positivo: el del encabezado de las pestañas.
class AppSynthesisLogo extends StatelessWidget {
  /// Crea el logo con [height] de alto.
  const AppSynthesisLogo({super.key, this.height = 28});

  /// Alto visible. El ancho sale de la proporcion del SVG.
  final double height;

  /// Asset del logo.
  static const String assetName = 'assets/logos/seniat-sintesis-positivo.svg';

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    assetName,
    height: height,
    semanticsLabel: 'SENIAT',
  );
}

/// Logo horizontal del SENIAT.
///
/// Conserva el espacio que ocupaba la marca para no alterar el layout de
/// Welcome, Login o Splash.
class AppLogo extends StatelessWidget {
  /// Crea el logo en negativo: letras blancas sobre transparente, para fondos
  /// oscuros.
  const AppLogo({super.key, this.width = 152}) : _asset = _negativeAsset;

  /// Crea el logo en positivo: letras azules sobre blanco, para fondos claros
  /// como el del comprobante de RIF.
  const AppLogo.positive({super.key, this.width = 152})
    : _asset = positiveAssetName;

  /// Ancho visible del logo, en pixeles logicos.
  final double width;

  final String _asset;

  /// Asset del logo en positivo. Publico para precargarlo antes de dibujar
  /// el comprobante fuera de pantalla, donde no hay tiempo de esperar a que
  /// se decodifique.
  static const String positiveAssetName =
      'assets/logos/logo-seniat-positive.png';

  static const double _layoutAspectRatio = 174 / 100;
  static const _negativeAsset = 'assets/logos/logo-seniat.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width / _layoutAspectRatio,
      child: Image.asset(
        _asset,
        fit: BoxFit.contain,
        semanticLabel:
            'SENIAT, Servicio Nacional Integrado de '
            'Administración Aduanera y Tributaria',
      ),
    );
  }
}
