import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_card.dart';

/// Que le toca a una persona cuya cedula no esta vinculada a la empresa.
enum CompanyAccountCheck {
  /// Su cuenta personal esta al dia: inicia sesion.
  signIn,

  /// Su cuenta esta pendiente: la activa y despues solicita acceso.
  activate,

  /// La cedula no esta registrada.
  unknown,
}

/// Estado de la cuenta de quien no pertenece a la empresa
/// (`identificacion-personal-pj` del prototipo v3).
class CompanyAccountCheckScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyAccountCheckScreen({
    required this.process,
    required this.check,
    required this.rif,
    required this.onContinue,
    super.key,
    this.legalName,
    this.onBack,
    this.showsStepLabel = true,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Caso de la persona.
  final CompanyAccountCheck check;

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social. `null` en el camino B: escribir un RIF no revela nada.
  final String? legalName;

  /// Sigue segun el caso.
  final VoidCallback onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// `false` en el camino B, donde este paso no se numera.
  final bool showsStepLabel;

  @override
  Widget build(BuildContext context) {
    final (title, text, button) = switch (check) {
      CompanyAccountCheck.signIn => (
        'Inicia sesión con tu cuenta personal',
        'Para solicitar acceso, inicia sesión con tu cuenta de persona '
            'natural de SeniatApp.',
        'Iniciar sesión',
      ),
      CompanyAccountCheck.activate => (
        'Activa tu cuenta personal',
        'Primero completa la actualización de datos y la activación de tu '
            'cuenta de persona natural. Luego podrás solicitar acceso.',
        'Continuar con la activación',
      ),
      CompanyAccountCheck.unknown => (
        'Usuario no identificado',
        'La cédula ingresada no está registrada en SeniatApp. No se asignaron '
            'permisos de la empresa.',
        'Volver a identificación',
      ),
    };
    final isUnknown = check == CompanyAccountCheck.unknown;
    return ProcessScaffold.at(
      process,
      onBack: onBack,
      showsStepLabel: showsStepLabel,
      title: title,
      children: [
        CompanyCard(rif: rif, legalName: legalName, tag: 'Modo limitado'),
        if (isUnknown)
          InfoBanner.error(message: text)
        else
          InfoBanner.warning(
            title: 'Tu cédula no está vinculada a esta empresa',
            message: text,
          ),
        AppButton.primary(
          key: const Key('company_account_check_continue'),
          label: button,
          showArrow: !isUnknown,
          onPressed: onContinue,
        ),
      ],
    );
  }
}
