import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// La foto de la factura de papel, para mirarla mientras se revisan los
/// datos: los bytes de la camara, la hoja dibujada de una muestra demo o, si
/// no hay imagen, un marcador con el nombre.
///
/// Es solo para mostrar: la foto no se envia a ningun servidor.
class ContingencyPhotoView extends StatelessWidget {
  /// Crea la vista.
  const ContingencyPhotoView({
    required this.name,
    super.key,
    this.bytes,
    this.svg,
    this.maxHeight = 240,
  });

  /// Nombre de la foto, para el marcador y la etiqueta de accesibilidad.
  final String name;

  /// Bytes de la foto tomada.
  final Uint8List? bytes;

  /// Hoja dibujada de una muestra demo.
  final String? svg;

  /// Alto maximo de la imagen.
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final image = switch ((bytes, svg)) {
      (final Uint8List b, _) => Image.memory(
        b,
        fit: BoxFit.contain,
        semanticLabel: 'Foto de la factura en papel',
        gaplessPlayback: true,
      ),
      (_, final String s) => SvgPicture.string(
        s,
        semanticsLabel: 'Foto de la factura en papel',
      ),
      _ => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.neutral900,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: image != null
            ? SizedBox(
                key: const Key('contingency_photo_image'),
                height: maxHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: image,
                ),
              )
            : SizedBox(
                key: const Key('contingency_photo_placeholder'),
                height: 120,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.xs,
                  children: [
                    const AppIcon(
                      LucideIcons.receipt,
                      size: 40,
                      color: AppColors.textOnDarkMuted,
                    ),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: AppTypography.captureHint,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
