import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Tarjeta de acceso: el `AccesoRapido` del kit v3.
///
/// Pieza de icono, titulo, bajada de dos lineas y un chevron arriba a la
/// derecha. La usan los accesos del inicio y las elecciones del alta ("Persona
/// natural" / "Persona jurídica").
///
/// Sin [onTap] la tarjeta queda deshabilitada: atenuada, sin chevron y sin
/// respuesta al toque. Es para una opcion que todavia no esta disponible.
class QuickAccessCard extends StatelessWidget {
  /// Crea la tarjeta.
  const QuickAccessCard({
    required this.icon,
    required this.title,
    super.key,
    this.onTap,
    this.description,
    this.descriptionMaxLines = 2,
  });

  /// Icono de la pieza.
  final AppIconData icon;

  /// Titulo.
  final String title;

  /// Bajada.
  final String? description;

  /// Lineas de la bajada antes de cortarla. Dos en los accesos del inicio,
  /// que van en grilla; `null` en una eleccion a todo el ancho, donde la
  /// bajada explica el camino y no se puede cortar.
  final int? descriptionMaxLines;

  /// Accion; `null` deshabilita la tarjeta.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    final enabled = onTap != null;
    final card = Material(
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.brand50,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconPiece(icon: icon),
                  const SizedBox(height: AppSpacing.sm),
                  Text(title, style: AppTypography.cardTitle),
                  if (description != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      description!,
                      style: AppTypography.cardDescription,
                      maxLines: descriptionMaxLines,
                      overflow: descriptionMaxLines == null
                          ? null
                          : TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (enabled)
              Positioned(
                top: 14,
                right: 14,
                child: ExcludeSemantics(
                  child: AppIcon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: AppColors.brand700.withValues(alpha: 0.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (enabled) return card;
    // Mismo atenuado que `OptionCard` deshabilitada.
    return Semantics(
      enabled: false,
      child: Opacity(opacity: 0.5, child: card),
    );
  }
}

/// Icono sobre su pieza de color: la `PiezaIcono` del kit v3.
class _IconPiece extends StatelessWidget {
  const _IconPiece({required this.icon});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.brand50,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: AppIcon(icon, size: 20, color: AppColors.brand700),
    );
  }
}
