import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';

/// Vista provisional de las pantallas del modulo mientras se construyen.
///
/// Es el plan del 16-nov: cada pantalla nace como esqueleto que muestra esto y
/// el chunk que le toca la reemplaza por el diseno real. Se borra cuando no
/// quede ninguna pantalla que la use.
class InvoicingPendingView extends StatelessWidget {
  /// Crea la vista.
  const InvoicingPendingView({required this.title, super.key, this.onBack});

  /// Titulo de la pantalla que todavia no esta lista.
  final String title;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(title: title, onBack: onBack),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: const [
                  EmptyStateView(
                    icon: LucideIcons.hourglass,
                    iconColor: AppColors.textSecondary,
                    title: 'En construcción',
                    message:
                        'Esta parte de la facturación todavía no está lista.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
