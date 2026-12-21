import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/achievement_list.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/person_companies_section.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

/// «Tu cuenta está lista» (`rd-listo`): su usuario y lo que quedo listo.
///
/// El usuario sale de la identidad; si backend todavia no lo devuelve, la
/// tarjeta no aparece (nunca se muestra el RIF en su lugar).
class RecoverDataDoneScreen extends StatelessWidget {
  /// Crea la pantalla.
  const RecoverDataDoneScreen({
    required this.process,
    required this.person,
    required this.changed,
    required this.onFinish,
    this.actionLabel = 'Ir al inicio',
    this.createdPassword = true,
    this.confirmedAddress = false,
    this.activation = false,
    super.key,
  });

  /// `true` en «Activa tu cuenta» de quien tenia usuario del portal: «Tu
  /// cuenta está activa» con los textos de `act-listo` (diseno del 26/11).
  final bool activation;

  /// `true` si el recorrido creo una clave nueva. El onboarding pendiente
  /// cierra con la sesion y no la pide: ahi el logro es «Seguridad
  /// configurada», como en el diseno (`ob-ex-confirmacion`).
  final bool createdPassword;

  /// `true` si el recorrido pidio el domicilio fiscal. Recuperar mis datos
  /// no lo pide, y decir «confirmado» seria falso.
  final bool confirmedAddress;

  /// Punto del proceso, ya completado.
  final ProcessStep process;

  /// La persona.
  final RecoveredPerson person;

  /// Contactos que cambio.
  final Set<RecoveryChannel> changed;

  /// "Ir al inicio".
  final VoidCallback onFinish;

  /// Texto del boton: en el modo empresa, «Entrar a la empresa» o «Seguir
  /// con mi solicitud de acceso».
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    // Resultado final: no se vuelve a un paso ya escrito.
    return PopScope(
      canPop: false,
      child: ProcessScaffold.at(
        process,
        footer: AppButton.primary(
          key: const Key('recover_data_finish'),
          label: actionLabel,
          showArrow: true,
          onPressed: onFinish,
        ),
        children: [
          if (activation) ..._activationChildren() else ..._recoveryChildren(),
        ],
      ),
    );
  }

  /// «Tu cuenta está activa» (`act-listo`).
  List<Widget> _activationChildren() {
    final name = activationFirstName(person.fullName);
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
      if (person.username case final username?)
        CredentialCard(
          value: username,
          label: 'Tu usuario',
        ),
      if (person.companies case final companies?)
        PersonCompaniesSection(companies: companies),
      AchievementList(
        items: [
          'Identidad confirmada',
          'Correo y teléfono verificados',
          if (confirmedAddress) 'Domicilio fiscal confirmado',
          if (createdPassword) 'Clave nueva creada',
        ],
      ),
    ];
  }

  /// «Tu cuenta está lista» (`rd-listo`).
  List<Widget> _recoveryChildren() => [
    OutcomeView(
      centered: true,
      title: 'Tu cuenta está lista',
      message: person.firstName.isEmpty
          ? 'Ya puedes usar todos los servicios'
          : '${person.firstName}, ya puedes usar todos los servicios',
    ),
    if (person.username case final username?)
      CredentialCard(
        value: username,
        label: 'Usuario para ingresar',
        note: 'Úsalo con tu clave cada vez que ingreses.',
      ),
    AchievementList(
      items: [
        'Identidad verificada con el SAIME',
        if (changed.contains(RecoveryChannel.email))
          'Correo actualizado y verificado'
        else
          'Correo verificado',
        if (changed.contains(RecoveryChannel.sms))
          'Teléfono actualizado y verificado'
        else
          'Teléfono verificado',
        if (createdPassword) 'Clave nueva creada' else 'Seguridad configurada',
        if (confirmedAddress) 'Domicilio fiscal confirmado',
      ],
    ),
  ];
}
