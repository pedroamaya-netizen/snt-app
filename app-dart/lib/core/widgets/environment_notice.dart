import 'package:flutter/material.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Aviso de que el entorno bloquea la operacion, con su codigo de soporte.
class EnvironmentBlockedNotice extends StatelessWidget {
  /// Crea el aviso para [verdict].
  const EnvironmentBlockedNotice(this.verdict, {super.key});

  /// Bloqueo que se explica.
  final EnvironmentBlocked verdict;

  /// Titulo del bloqueo por inyeccion o depurador.
  static const toolTitle = 'No podemos continuar en este teléfono';

  /// Cuerpo del bloqueo por inyeccion o depurador.
  static const toolBody =
      'Detectamos una herramienta que puede alterar SeniatApp mientras la '
      'usas. Por tu seguridad, esta operación no está disponible. Cierra esa '
      'herramienta y vuelve a abrir la app.';

  /// Titulo del bloqueo por emulador.
  static const emulatorTitle = 'SeniatApp no funciona en emuladores';

  /// Cuerpo del bloqueo por emulador.
  static const emulatorBody =
      'Para iniciar sesión y hacer operaciones sensibles, usa SeniatApp en un '
      'teléfono.';

  bool get _isEmulator => verdict.signal == EnvironmentSignal.emulator;

  @override
  Widget build(BuildContext context) {
    return InfoBanner.error(
      key: const Key('environment_blocked_notice'),
      title: _isEmulator ? emulatorTitle : toolTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_isEmulator ? emulatorBody : toolBody),
          const SizedBox(height: AppSpacing.xs),
          Text('Código: ${verdict.code}'),
        ],
      ),
    );
  }
}

/// Hoja con el bloqueo del entorno. Se cierra con «Entendido».
Future<void> showEnvironmentBlockedSheet(
  BuildContext context,
  EnvironmentBlocked verdict,
) => showAppBottomSheet<void>(
  context,
  child: Builder(
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EnvironmentBlockedNotice(verdict),
        const SizedBox(height: AppSpacing.md),
        AppButton.primary(
          label: 'Entendido',
          onPressed: () => Navigator.of(sheet).pop(),
        ),
      ],
    ),
  ),
);

/// Hoja del aviso de root. `true` con «Entendido, continuar»; `false` con
/// «Cancelar» o al cerrarla sin elegir.
Future<bool> showRootWarningSheet(BuildContext context) async {
  final accepted = await showAppBottomSheet<bool>(
    context,
    title: 'Tu teléfono tiene permisos de administrador',
    child: Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Este teléfono tiene root o jailbreak. Eso hace que tus datos '
            'estén más expuestos a otras apps. Puedes seguir, pero te '
            'recomendamos no usar SeniatApp en un teléfono modificado.',
            style: AppTypography.cardDescription,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.primary(
            label: 'Entendido, continuar',
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.ghost(
            label: 'Cancelar',
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    ),
  );
  return accepted ?? false;
}

/// [EnvironmentPrompter] que abre las hojas en el `Navigator` de la app.
///
/// Sin `Navigator` (todavia no existe) no hay hoja: [showBlocked] no hace
/// nada y [confirmRoot] devuelve `false`, que frena la operacion, lo seguro.
final class SheetEnvironmentPrompter implements EnvironmentPrompter {
  /// Crea el prompter sobre [navigator].
  SheetEnvironmentPrompter(this.navigator);

  /// El `Navigator` raiz de la app, o `null` si todavia no existe.
  final NavigatorState? Function() navigator;

  @override
  Future<void> showBlocked(EnvironmentBlocked verdict) async {
    final context = navigator()?.context;
    if (context == null || !context.mounted) return;
    await showEnvironmentBlockedSheet(context, verdict);
  }

  @override
  Future<bool> confirmRoot() async {
    final context = navigator()?.context;
    if (context == null || !context.mounted) return false;
    return showRootWarningSheet(context);
  }
}
