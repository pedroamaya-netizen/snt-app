import 'package:flutter/material.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Explica que paso cuando el permiso no se concedio.
///
/// Distingue los dos casos porque la salida es distinta: denegado esta vez se
/// puede volver a pedir; denegado para siempre solo se arregla en los Ajustes,
/// y ofrecer "reintentar" ahi seria un boton que no hace nada.
///
/// Lo usan el alta ("Mantente al dia") y las preferencias de aviso.
class NotificationPermissionNotice extends StatelessWidget {
  /// Crea el aviso para [outcome], que no puede ser
  /// [PermissionOutcome.granted].
  const NotificationPermissionNotice({
    required this.outcome,
    required this.onOpenSettings,
    this.deniedMessage = _defaultDeniedMessage,
    super.key,
  }) : assert(
         outcome != PermissionOutcome.granted,
         'Con el permiso concedido no hay nada que explicar',
       );

  static const _defaultDeniedMessage =
      'El sistema rechazó el permiso. Puedes intentarlo de nuevo o '
      'continuar y activarlas más tarde.';

  /// Como termino el pedido de permiso.
  final PermissionOutcome outcome;

  /// Abre los Ajustes del sistema. Unica salida con el permiso bloqueado.
  final Future<void> Function() onOpenSettings;

  /// Texto del caso "denegado esta vez". Cambia segun la pantalla: en el alta
  /// se puede "continuar"; en las preferencias no hay a donde continuar.
  final String deniedMessage;

  @override
  Widget build(BuildContext context) {
    if (outcome == PermissionOutcome.denied) {
      return InfoBanner.warning(
        key: const Key('notification_denied_notice'),
        title: 'No se activaron las notificaciones',
        message: deniedMessage,
      );
    }

    return InfoBanner.warning(
      key: const Key('notification_blocked_notice'),
      title: 'Permiso bloqueado',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El sistema ya no muestra el diálogo. Habilita las notificaciones '
            'desde los Ajustes del teléfono.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.warning,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('notification_open_settings_button'),
            label: 'Abrir Ajustes',
            icon: LucideIcons.settings,
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
  }
}
