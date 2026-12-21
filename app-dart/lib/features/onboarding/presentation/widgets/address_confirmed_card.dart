import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

/// Domicilio confirmado en el lugar: el `DomicilioConfirmado` de
/// `pasos.tsx`.
///
/// La direccion resumida en una tarjeta verde, el sello montado sobre su
/// borde de arriba y, debajo, "Domicilio confirmado".
class AddressConfirmedCard extends StatelessWidget {
  /// Crea la tarjeta.
  const AddressConfirmedCard({required this.lines, super.key});

  /// Lineas de la direccion, en orden.
  final List<String> lines;

  /// Diametro del sello.
  static const _seal = 76.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 36),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                48,
                AppSpacing.md,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.successSurface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.success, width: 1.5),
              ),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(
                        LucideIcons.mapPin,
                        size: 14,
                        color: AppColors.success,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Domicilio fiscal',
                        style: AppTypography.addressConfirmedLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  for (final line in lines)
                    Text(
                      line,
                      textAlign: TextAlign.center,
                      style: AppTypography.achievement,
                    ),
                ],
              ),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(child: VerifiedSeal(size: _seal)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        const VerifiedText(
          title: 'Domicilio confirmado',
          message: 'Guardamos tu domicilio fiscal',
        ),
      ],
    );
  }
}
