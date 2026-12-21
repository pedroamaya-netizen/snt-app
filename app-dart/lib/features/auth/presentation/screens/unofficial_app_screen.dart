import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/auth/presentation/widgets/unofficial_app_notice.dart';

/// Pantalla a la que el router manda a quien intenta activar su cuenta o
/// recuperar sus datos desde una copia no oficial de la app.
///
/// No navega por su cuenta: [onBack] la resuelve el router.
class UnofficialAppScreen extends StatelessWidget {
  /// Crea la pantalla.
  const UnofficialAppScreen({required this.onBack, super.key});

  /// «Volver».
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Copia no oficial',
      onBack: onBack,
      footer: AppButton.primary(
        key: const Key('unofficial_app_back'),
        label: 'Volver',
        onPressed: onBack,
      ),
      children: const [UnofficialAppNotice()],
    );
  }
}
