import 'package:flutter/material.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Antes de empezar "Soy nuevo, no tengo cuenta" (`ob-inicio-nuevo` de
/// SeniatApp 2): lo que va a hacer, igual que en "Recuperar mis datos".
class NewAccountIntroScreen extends StatelessWidget {
  /// Crea la pantalla.
  const NewAccountIntroScreen({
    required this.process,
    required this.onStart,
    super.key,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Sigue a la cedula.
  final VoidCallback onStart;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => ProcessScaffold.at(
    process,
    onBack: onBack,
    title: 'Crea tu cuenta digital',
    subtitle: 'Validamos tu identidad con tu cédula y tu rostro.',
    footer: AppButton.primary(
      key: const Key('new_account_start'),
      label: 'Empezar',
      showArrow: true,
      onPressed: onStart,
    ),
    children: const [
      GroupedList(
        rows: [
          ListRow(
            icon: LucideIcons.idCard,
            title: 'Cédula',
            description: 'Escanea con la cámara o escribe el número',
          ),
          ListRow(
            icon: LucideIcons.scanFace,
            title: 'Rostro',
            description: 'Verificamos con el SAIME',
          ),
          ListRow(
            icon: LucideIcons.mail,
            title: 'Correo y teléfono',
            description: 'Verifica con el código enviado',
          ),
          ListRow(
            icon: LucideIcons.mapPin,
            title: 'Domicilio fiscal',
            description: 'Regístralo con tu ubicación',
          ),
          ListRow(
            icon: LucideIcons.keyRound,
            title: 'Usuario y clave',
            description: 'Créalos para ingresar',
          ),
        ],
      ),
      InfoBanner.info(
        message:
            'Al culminar el proceso, tu cuenta queda registrada e ingresas '
            'directo.',
      ),
    ],
  );
}
