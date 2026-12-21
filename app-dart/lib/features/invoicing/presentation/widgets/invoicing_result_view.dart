import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// El resultado de un proceso de facturacion, como el `Resultado centrado`
/// del prototipo (`PantallaApp className="justify-center"` con `pie`).
///
/// La banda azul dice «Completado» con el nombre del proceso y una X para
/// salir; el cuerpo no repite el nombre: arranca con el sello, el titulo y
/// el texto centrados, debajo lo que se emitio ([children]: un monto, la
/// lista de datos) y las acciones van fijas abajo ([actions]).
class InvoicingResultView extends StatelessWidget {
  /// Crea el resultado.
  const InvoicingResultView({
    required this.processName,
    required this.totalSteps,
    required this.title,
    required this.actions,
    super.key,
    this.message,
    this.tone = OutcomeTone.success,
    this.onClose,
    this.amountCents,
    this.children = const [],
  });

  /// El monto grande y centrado bajo el texto («Bs. 11,60»), en centimos.
  final int? amountCents;

  /// Nombre del proceso en la banda azul: «Nueva factura».
  final String processName;

  /// Pasos del proceso (la barra queda completa).
  final int totalSteps;

  /// Titulo del resultado: «Factura emitida».
  final String title;

  /// Texto bajo el titulo.
  final String? message;

  /// Exito o pendiente (una proforma guardada sin enviar).
  final OutcomeTone tone;

  /// La X de la banda. Sin callback no se dibuja.
  final VoidCallback? onClose;

  /// Lo emitido, debajo del sello: un monto, la lista de datos.
  final List<Widget> children;

  /// Botones del pie, de arriba abajo (el principal primero).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ProcessScaffold(
    processName: processName,
    step: totalSteps + 1,
    totalSteps: totalSteps,
    onBack: onClose,
    closeIcon: true,
    footer: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: actions,
    ),
    children: [
      const SizedBox(height: AppSpacing.lg),
      OutcomeView(
        key: const Key('invoicing_result'),
        title: title,
        message: message,
        tone: tone,
        centered: true,
      ),
      if (amountCents case final cents?)
        Text(
          formatCents(cents),
          key: const Key('invoicing_result_amount'),
          style: AppTypography.taskTitle,
          textAlign: TextAlign.center,
        ),
      ...children,
    ],
  );
}
