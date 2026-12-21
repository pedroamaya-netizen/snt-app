import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/widgets/achievement_list.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/person_companies_section.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

/// Cierre de "Soy nuevo" (`ob-cuenta-creada`): el resultado, el usuario para
/// ingresar y lo que quedo listo. Quien ya tenia cuenta cierra en el final de
/// la reactivacion.
class OnboardingSuccessScreen extends StatelessWidget {
  /// Crea la pantalla.
  const OnboardingSuccessScreen({
    required this.process,
    required this.data,
    required this.onGoHome,
    this.actionLabel = 'Ir al inicio',
    this.activation = false,
    super.key,
  });

  /// `true` en «Soy nuevo» de «Activa tu cuenta»: «Tu cuenta está activa»
  /// con los textos de `act-listo` (diseno del 26/11).
  final bool activation;

  /// Punto del proceso, ya completado.
  final ProcessStep process;

  /// Estado final del flujo.
  final OnboardingData data;

  /// Entra a la pantalla principal.
  final VoidCallback onGoHome;

  /// Texto del boton: quien no pertenece a la empresa sigue a solicitar
  /// acceso.
  final String actionLabel;

  /// Primer nombre real de quien termino el flujo: el diseno saluda solo
  /// con el nombre («Mariana, ya puedes…»).
  String get _firstName {
    final saime = data.saimeIdentity;
    final fromSaime = [
      saime?.givenNames,
      saime?.surnames,
    ].whereType<String>().join(' ');
    final name = fromSaime.trim().isNotEmpty
        ? fromSaime
        : data.identity?.fullName ?? '';
    return name.trim().split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final username = data.accountUsername;
    final name = _firstName;
    // Resultado final: no se vuelve a un paso ya escrito.
    return PopScope(
      canPop: false,
      child: _Haptic(
        child: ProcessScaffold.at(
          process,
          footer: AppButton.primary(
            key: const Key('success_go_home'),
            label: actionLabel,
            showArrow: true,
            onPressed: onGoHome,
          ),
          children: activation
              ? _activationChildren(username)
              : [
                  OutcomeView(
                    centered: true,
                    title: 'Tu cuenta está lista',
                    message: name.isEmpty
                        ? 'Ya puedes usar todos los servicios'
                        : '$name, ya puedes usar todos los servicios',
                  ),
                  if (username != null)
                    CredentialCard(
                      value: username,
                      label: 'Usuario para ingresar',
                      note: 'Úsalo con tu clave cada vez que ingreses.',
                    ),
                  const AchievementList(
                    items: [
                      'Identidad validada',
                      'Contactos verificados',
                      'Expediente actualizado',
                      'Domicilio confirmado',
                      'Seguridad configurada',
                    ],
                  ),
                ],
        ),
      ),
    );
  }

  /// «Tu cuenta está activa» (`act-listo`).
  List<Widget> _activationChildren(String? username) {
    final name = activationFirstName(_firstName);
    return [
      OutcomeView(
        centered: true,
        title: 'Tu cuenta está activa',
        message: name == null
            ? 'Ya entras en la app y en el portal web con tu usuario y tu '
                  'clave.'
            : '$name, ya entras en la app y en el portal web con tu usuario '
                  'y tu clave.',
      ),
      if (username != null)
        CredentialCard(value: username, label: 'Tu usuario'),
      if (data.companies case final companies?)
        PersonCompaniesSection(companies: companies),
      const AchievementList(
        items: [
          'Identidad confirmada',
          'Correo y teléfono verificados',
          'Domicilio fiscal confirmado',
          'Usuario y clave creados',
        ],
      ),
    ];
  }
}

/// Vibracion de exito al aparecer el resultado final.
class _Haptic extends StatefulWidget {
  const _Haptic({required this.child});

  final Widget child;

  @override
  State<_Haptic> createState() => _HapticState();
}

class _HapticState extends State<_Haptic> {
  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.mediumImpact());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
