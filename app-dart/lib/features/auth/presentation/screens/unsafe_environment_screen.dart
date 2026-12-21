import 'package:flutter/material.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/environment_notice.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';

/// Pantalla a la que el router manda a quien intenta activar su cuenta o
/// recuperar sus datos sin sesion en un entorno que bloquea
/// (SEG-APP-003-01).
///
/// No navega por su cuenta: [onBack] la resuelve el router.
class UnsafeEnvironmentScreen extends StatelessWidget {
  /// Crea la pantalla para [verdict].
  const UnsafeEnvironmentScreen({
    required this.verdict,
    required this.onBack,
    super.key,
  });

  /// Bloqueo que se explica.
  final EnvironmentBlocked verdict;

  /// «Volver».
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Entorno no seguro',
      onBack: onBack,
      footer: AppButton.primary(
        key: const Key('unsafe_environment_back'),
        label: 'Volver',
        onPressed: onBack,
      ),
      children: [EnvironmentBlockedNotice(verdict)],
    );
  }
}
