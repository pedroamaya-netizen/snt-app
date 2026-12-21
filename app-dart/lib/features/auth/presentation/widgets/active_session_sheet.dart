import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// Pregunta si se sigue con un ingreso que cerrara la sesion que el usuario
/// ya tiene abierta en la app.
///
/// Es el `confirmReplace` de `AuthNotifier.login` para las dos pantallas de
/// ingreso: el login general y el del acceso de empresa. Devuelve `true` con
/// «Continuar»; con «Cancelar», cerrando la hoja o con [context] ya
/// desmontado, `false`.
///
/// El texto no dice «otro dispositivo»: `session/active` solo responde si hay
/// sesion, no donde. Puede ser la de este mismo telefono, que alguien cerro
/// sin «Cerrar sesión».
Future<bool> confirmActiveSessionReplace(BuildContext context) async {
  if (!context.mounted) return false;
  final answer = await showAppBottomSheet<bool>(
    context,
    title: ActiveSessionSheet.title,
    footer: Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.primary(
            key: ActiveSessionSheet.continueKey,
            label: 'Continuar',
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(
            key: ActiveSessionSheet.cancelKey,
            label: 'Cancelar',
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    ),
    child: const ActiveSessionSheet(),
  );
  return answer ?? false;
}

/// Cuerpo de la hoja de [confirmActiveSessionReplace].
///
/// Publico para poder montarlo en un test sin abrir la ruta modal.
class ActiveSessionSheet extends StatelessWidget {
  /// Crea el cuerpo.
  const ActiveSessionSheet({super.key});

  /// Titulo de la hoja.
  static const title = 'Ya tienes una sesión abierta';

  /// Explicacion bajo el titulo.
  static const message =
      'Tu usuario tiene una sesión abierta en la app, en este u otro '
      'teléfono. Si continúas, esa sesión se cerrará.';

  /// Clave del boton que sigue con el ingreso.
  static const continueKey = Key('active_session_continue');

  /// Clave del boton que lo cancela.
  static const cancelKey = Key('active_session_cancel');

  @override
  Widget build(BuildContext context) {
    return const Text(message, style: AppTypography.cardDescription);
  }
}
