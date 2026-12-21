import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart'
    show Barcode, BarcodeBar, BarcodeQRCorrectionLevel;
import 'package:seniat/core/theme/app_colors.dart';

/// QR de verificacion de un documento, con correccion M.
class VerificationQr extends StatelessWidget {
  /// Crea el QR de [data].
  const VerificationQr({
    required this.data,
    super.key,
    this.semanticLabel = 'Código QR de verificación',
    this.size = 72,
  });

  /// Enlace de verificacion.
  final String data;

  /// Lo que anuncia el lector de pantalla.
  final String semanticLabel;

  /// Lado del codigo.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticLabel,
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPainter(data),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = AppColors.brand900;
    final modules = Barcode.qrCode(
      errorCorrectLevel: BarcodeQRCorrectionLevel.medium,
    ).make(data, width: size.width, height: size.height);
    for (final module in modules) {
      if (module is BarcodeBar && module.black) {
        canvas.drawRect(
          Rect.fromLTWH(module.left, module.top, module.width, module.height),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.data != data;
}
