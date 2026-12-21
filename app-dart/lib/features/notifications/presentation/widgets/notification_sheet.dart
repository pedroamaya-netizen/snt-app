import 'package:flutter/material.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';

/// Abre la hoja de detalle de [notification]: la `HojaInferior` de
/// `Notificaciones` del prototipo v3.
///
/// Diseño del 14/12: solo el titulo va en negrita y no hay linea de
/// categoria, hora y remitente. Tampoco hay «Marcar como leída» (abrir el
/// aviso ya lo marco) ni «Guardar comunicación». La unica accion es [onTarget],
/// «Ir a la pantalla»: `null` si el aviso no lleva a ninguna o la app no tiene
/// esa pantalla, y entonces la hoja va sin pie.
Future<void> showNotificationSheet(
  BuildContext context, {
  required InboxNotification notification,
  VoidCallback? onTarget,
}) {
  final detail = notification.detail;

  return showAppBottomSheet<void>(
    context,
    title: notification.title,
    footer: onTarget == null
        ? null
        : AppButton.primary(
            key: const Key('notification_target_button'),
            label: 'Ir a la pantalla',
            icon: LucideIcons.chevronRight,
            iconPosition: AppButtonIconPosition.trailing,
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              onTarget();
            },
          ),
    child: Column(
      key: const Key('notification_sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(notification.description, style: AppTypography.paragraph),
        if (detail != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            detail,
            key: const Key('notification_detail'),
            style: AppTypography.paragraph.copyWith(
              color: AppColors.neutral600,
            ),
          ),
        ],
      ],
    ),
  );
}
