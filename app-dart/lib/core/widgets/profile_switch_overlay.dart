import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

/// Bloquea la app mientras cambia la identidad y muestra por que fallo.
///
/// Va **una sola vez**, en el `builder` de `MaterialApp`, por encima del
/// `Navigator`: asi cubre tambien hojas y dialogos (el cambio se puede pedir
/// desde la hoja de perfiles o desde un dialogo del Centro de
/// notificaciones), y ninguna pantalla tiene que acordarse de pintarlo.
///
/// Mientras el cambio vuela, el token esta por reemplazarse: dejar tocar algo
/// dispararia requests con una identidad a medio cambiar.
class ProfileSwitchOverlay extends ConsumerWidget {
  /// Crea el overlay sobre [child].
  const ProfileSwitchOverlay({
    required this.child,
    required this.onSwitched,
    required this.onNeedsActivation,
    super.key,
  });

  /// La app.
  final Widget child;

  /// Se llama una vez por cada cambio exitoso. El router lo usa para ir al
  /// Inicio: quedarse en un detalle de la identidad anterior mostraria datos
  /// ajenos.
  final VoidCallback onSwitched;

  /// La empresa elegida, con este RIF crudo, no esta activada: se abre su
  /// pantalla en vez de entrar. Es una ruta y no un velo mas, para que el
  /// atras del sistema la cierre.
  final ValueChanged<String> onNeedsActivation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(profileSwitchProvider, (previous, next) {
      if (next is ProfileSwitchSucceeded) {
        onSwitched();
        ref.read(profileSwitchProvider.notifier).dismiss();
      }
      if (next is ProfileSwitchNeedsActivation) {
        onNeedsActivation(next.rif);
        ref.read(profileSwitchProvider.notifier).dismiss();
      }
    });

    final state = ref.watch(profileSwitchProvider);
    final notifier = ref.read(profileSwitchProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        child,
        // La pantalla de paso del kit v3: el cargador a pantalla completa.
        if (state case ProfileSwitchInProgress(:final title, :final detail))
          Positioned.fill(
            child: Material(
              key: const Key('profile_switch_progress'),
              color: AppColors.neutral50,
              child: SeniatLoadingView(
                title: title,
                message: detail,
                fullScreen: true,
              ),
            ),
          ),
        if (state case ProfileSwitchFailed(:final failure, :final canRetry))
          _Blocker(
            child: Column(
              key: const Key('profile_switch_error'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No pudimos cambiar de perfil',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(failure.message, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                if (canRetry) ...[
                  AppButton.primary(
                    key: const Key('profile_switch_retry'),
                    label: 'Reintentar',
                    icon: LucideIcons.refreshCw,
                    onPressed: notifier.retry,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                AppButton.ghost(
                  key: const Key('profile_switch_dismiss'),
                  label: 'Entendido',
                  onPressed: notifier.dismiss,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Barrera modal con una tarjeta centrada que scrollea si no entra.
class _Blocker extends StatelessWidget {
  const _Blocker({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.scrim,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Material(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
