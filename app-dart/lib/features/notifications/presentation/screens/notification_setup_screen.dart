import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/features/notifications/presentation/notification_setup_notifier.dart';
import 'package:seniat/features/notifications/presentation/widgets/notification_permission_notice.dart';

/// Lo que se muestra en el alta: las cinco del `CONSENTIMIENTO` del diseno,
/// con las dos recomendadas. Es informativa; los interruptores de
/// Preferencias son otros cuatro (`NotificationCategory`).
const _consent = <(String, AppIconData, String, bool)>[
  (
    'obligations',
    LucideIcons.triangleAlert,
    'Obligaciones y vencimientos',
    true,
  ),
  ('security', LucideIcons.shield, 'Avisos de seguridad', true),
  ('official', LucideIcons.fileText, 'Comunicaciones oficiales', false),
  (
    'education',
    LucideIcons.bookOpen,
    'Información educativa tributaria',
    false,
  ),
  ('campaigns', LucideIcons.chartColumn, 'Campañas informativas', false),
];

String _consentDescription(String id) => switch (id) {
  'obligations' => 'Alertas de fechas límite y recordatorios fiscales',
  'security' => 'Actividad inusual, nuevos dispositivos y cambios de clave',
  'official' => 'Resoluciones, providencias y notificaciones del SENIAT',
  'education' => 'Guías, tutoriales y novedades del sistema fiscal',
  _ => 'Calendario fiscal, incentivos y nuevos beneficios',
};

/// Alta de notificaciones, una sola vez despues del primer inicio de sesion.
///
/// **No decide cuando aparecer ni a donde ir.** Aparece porque el guard del
/// router la impone mientras `AppPreferences.hasAnsweredNotifications` sea
/// `false`, y se va porque al responder ese flag pasa a `true` y el guard deja
/// pasar. Ver `docs/features/notifications.md`.
class NotificationSetupScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const NotificationSetupScreen({super.key, this.onConfigure});

  /// Enlace "Configurar qué recibir".
  ///
  /// Hoy no tiene destino disenado. Cuando exista la pantalla de preferencias
  /// detalladas, el router la cablea aca y esta pantalla no cambia.
  final VoidCallback? onConfigure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationSetupProvider);
    final notifier = ref.read(notificationSetupProvider.notifier);

    // Es el `notif-consent` del prototipo v3: las categorias se muestran,
    // no se marcan. "Activar" las enciende todas; el detalle se elige
    // despues en las preferencias.
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        // El encabezado va dentro del scroll: con tipografia al 160% en
        // 320px, encabezado y filas juntos no entran en pantalla.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: AppColors.brand50,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    LucideIcons.bell,
                    size: 40,
                    color: AppColors.brand900,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const TaskTitle(
                centered: true,
                title: 'Mantente al día',
                subtitle:
                    'Activa las notificaciones para recibir lo que más te '
                    'importa. Puedes cambiarlas cuando quieras.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.outcome != null &&
                  state.outcome != PermissionOutcome.granted) ...[
                NotificationPermissionNotice(
                  outcome: state.outcome!,
                  onOpenSettings: notifier.openSettings,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              GroupedList(
                rows: [
                  for (final (id, icon, title, recommended) in _consent)
                    ListRow(
                      key: Key('notification_category_$id'),
                      icon: icon,
                      title: title,
                      description: _consentDescription(id),
                      trailing: recommended
                          ? const StatusTag(label: 'Recomendado', dot: false)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Rechazarlas no bloquea ninguna función. Puedes cambiarlo en '
                'Mi perfil.',
                textAlign: TextAlign.center,
                style: AppTypography.cardDescription,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton.primary(
                key: const Key('notification_activate_button'),
                label: 'Activar notificaciones',
                icon: LucideIcons.bell,
                isLoading: state.isSubmitting,
                onPressed: notifier.activate,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton.secondary(
                key: const Key('notification_configure_button'),
                label: 'Configurar qué recibir',
                onPressed: onConfigure,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton.ghost(
                key: const Key('notification_skip_button'),
                label: 'Ahora no',
                expanded: true,
                onPressed: notifier.skip,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
