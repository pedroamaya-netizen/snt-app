import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Confirmacion de que la empresa quedo activa ante el SENIAT
/// (`empresa-activada-final` del prototipo v3).
///
/// Es el final de los dos caminos de empresa. La persona ya tiene su sesion,
/// asi que no vuelve al login: [onContinue] la lleva a su Inicio y la cambia
/// a la empresa. Sin la fila "Expediente": el backend no lo dice.
class CompanyActivatedScreen extends StatelessWidget {
  /// Crea el resultado.
  const CompanyActivatedScreen({
    required this.process,
    required this.legalName,
    required this.rif,
    required this.activatedBy,
    required this.activatedAt,
    required this.onContinue,
    super.key,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Razon social.
  final String legalName;

  /// RIF formateado.
  final String rif;

  /// Nombre de la persona que la activo.
  final String activatedBy;

  /// Cuando se activo, segun el dispositivo.
  final DateTime activatedAt;

  /// Lleva al Inicio de la empresa.
  final VoidCallback onContinue;

  String get _date {
    String two(int value) => value.toString().padLeft(2, '0');
    final at = activatedAt;
    return '${two(at.day)}/${two(at.month)}/${at.year}, '
        '${two(at.hour)}:${two(at.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    // Resultado final: la empresa ya se activo, no se vuelve atras.
    return PopScope(
      canPop: false,
      child: ProcessScaffold.at(
        process,
        footer: AppButton.primary(
          key: const Key('company_activated_continue'),
          label: 'Ir al inicio',
          showArrow: true,
          onPressed: onContinue,
        ),
        children: [
          OutcomeView(
            centered: true,
            title: 'Empresa activada',
            message: '$legalName, ya puedes usar todos los servicios',
          ),
          AppCard(
            child: Column(
              children: [
                KeyValueRow(
                  label: 'RIF activo',
                  value: rif,
                  keepsValueWhole: true,
                ),
                KeyValueRow(label: 'Activada por', value: activatedBy),
                KeyValueRow(label: 'Fecha', value: _date),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
