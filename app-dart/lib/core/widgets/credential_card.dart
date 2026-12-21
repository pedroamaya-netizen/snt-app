import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Usuario con el que se ingresa: la `CredencialUsuario` del kit (12/11).
///
/// Va en las pantallas finales de un alta y arriba de la clave nueva de
/// quien ya tenia cuenta. Es lo unico que la persona tiene que recordar al
/// salir, asi que se puede copiar y nunca se parte: si no cabe, se achica.
/// Nunca muestra el RIF: el RIF ya no es el usuario.
class CredentialCard extends StatefulWidget {
  /// Crea la credencial.
  const CredentialCard({
    required this.value,
    super.key,
    this.label = 'Tu usuario para ingresar',
    this.note = 'Úsalo con tu clave en la app y en el portal web.',
  });

  /// El usuario.
  final String value;

  /// Rotulo de arriba.
  final String label;

  /// Nota de abajo, o `null` para no mostrarla.
  final String? note;

  /// Ancho por debajo del cual "Copiar" queda solo como icono.
  static const compactWidth = 380.0;

  /// Cuanto se ve "Copiado" antes de volver a "Copiar".
  static const copiedFor = Duration(seconds: 2);

  @override
  State<CredentialCard> createState() => _CredentialCardState();
}

class _CredentialCardState extends State<CredentialCard> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    unawaited(HapticFeedback.selectionClick());
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(CredentialCard.copiedFor, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < CredentialCard.compactWidth;
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.brand50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.firstTimeBorderStrong,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brand900,
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      LucideIcons.user,
                      size: 18,
                      color: AppColors.textOnDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.credentialLabel,
                    ),
                  ),
                  _CopyButton(
                    copied: _copied,
                    compact: compact,
                    onTap: _copy,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.value,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTypography.credentialValue,
                ),
              ),
              if (widget.note case final note?) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(note, style: AppTypography.cardDescription),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({
    required this.copied,
    required this.compact,
    required this.onTap,
  });

  final bool copied;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = copied ? 'Copiado' : 'Copiar';
    final color = copied ? AppColors.success : AppColors.brand900;
    return Semantics(
      button: true,
      // Dice que copia (KIT-09): el lector de pantalla no ve la credencial.
      label: copied ? 'Usuario copiado' : 'Copiar el usuario',
      excludeSemantics: true,
      // La pastilla mide 36 como en el diseno; el area tactil, 44.
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Material(
          color: AppColors.surfaceWhite,
          shape: StadiumBorder(
            side: BorderSide(
              color: copied ? AppColors.successBorder : AppColors.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36, minWidth: 44),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(
                      copied ? LucideIcons.check : LucideIcons.copy,
                      size: 15,
                      color: color,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: AppTypography.credentialAction.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
