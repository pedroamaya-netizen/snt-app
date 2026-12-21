import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/task_title.dart';

/// Pantalla de eleccion del alta: la `Eleccion` del prototipo v3
/// (`crear-activar`, `crear-pn`, `crear-pj`).
///
/// Fondo claro, el titulo con la flecha y una columna de tarjetas de acceso.
/// Tocar una tarjeta avanza de inmediato: no hay boton de confirmar.
class ChoiceScreen extends StatelessWidget {
  /// Crea la pantalla.
  const ChoiceScreen({
    required this.title,
    required this.subtitle,
    required this.options,
    super.key,
    this.onBack,
    this.note,
    this.stepLabel,
    this.footer = const [],
  });

  /// Titulo.
  final String title;

  /// Bajada.
  final String subtitle;

  /// Tarjetas, de arriba hacia abajo.
  final List<Widget> options;

  /// Flecha de volver.
  final VoidCallback? onBack;

  /// Alerta al pie, despues de las tarjetas.
  final Widget? note;

  /// Antetitulo azul, sobre el titulo.
  final String? stepLabel;

  /// Enlaces debajo de la alerta, centrados.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              TaskTitle(
                title: title,
                subtitle: subtitle,
                stepLabel: stepLabel,
                onBack: onBack,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: options,
              ),
              ?note,
              if (footer.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
