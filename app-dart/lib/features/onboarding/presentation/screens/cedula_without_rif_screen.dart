import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/outcome_view.dart';

/// La cedula de «Activa tu cuenta» esta en el padron sin RIF
/// (`IN_REGISTRY_WITHOUT_RIF` de la entrada unica, B-34).
///
/// El diseno no trae este caso y backend todavia no define el camino
/// (B-37): la app solo informa (Ezequiel, 2026-11-30). El texto es
/// provisional hasta que lo definan. Como «Tu cuenta ya está activa», no
/// muestra datos: la identidad todavia no se confirmo.
class CedulaWithoutRifScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CedulaWithoutRifScreen({required this.onDone, super.key});

  /// «Entendido»: vuelve al ingreso.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(
                    child: OutcomeView(
                      key: Key('cedula_without_rif'),
                      tone: OutcomeTone.info,
                      centered: true,
                      title: 'Tu cédula ya está en el SENIAT',
                      message:
                          'Figura en el registro, pero todavía sin RIF. Por '
                          'ahora no puedes activar tu cuenta desde la app.',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          children: [
            AppButton.primary(
              key: const Key('cedula_without_rif_done'),
              label: 'Entendido',
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}
