import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/features/notifications/domain/entities/notification_category.dart';
import 'package:seniat/features/notifications/presentation/widgets/notification_permission_notice.dart';

/// Que avisos quiere recibir el usuario.
///
/// **Lee y escribe directamente en `AppPreferences`**, sin notifier propio: la
/// preferencia ya vive ahi porque el alta inicial la guarda, y duplicarla en un
/// provider daria dos fuentes de verdad para el mismo dato.
///
/// Cambiar un conmutador guarda al instante, sin boton de confirmar. Es lo
/// correcto para un ajuste reversible de un toque: un boton "Guardar" solo
/// agrega la posibilidad de salir sin guardar sin darse cuenta.
///
/// **Encender una categoria pide el permiso del sistema**, y solo se guarda si
/// queda concedido. Es el unico camino de vuelta para quien eligio "Ahora no"
/// en el alta: si esta pantalla guardara sin pedirlo, el usuario veria la
/// categoria encendida y no le llegaria nada nunca. Con el permiso ya
/// concedido el sistema no muestra nada. Apagar no pide nada.
class NotificationPreferencesScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const NotificationPreferencesScreen({super.key, this.onBack});

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  @override
  ConsumerState<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends ConsumerState<NotificationPreferencesScreen> {
  /// Como termino el ultimo pedido de permiso que no se concedio, o `null`.
  ///
  /// Estado de la pantalla y no de `AppPreferences`: es una explicacion de lo
  /// que acaba de pasar, no una preferencia, y no tiene que sobrevivir a salir.
  PermissionOutcome? _refused;

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesProvider);

    // `ListenableBuilder` y no solo `ref.watch`: el provider devuelve el
    // `ChangeNotifier` en si, asi que observarlo no reconstruye nada cuando
    // notifica. Sin esto el conmutador guarda el cambio pero la pantalla sigue
    // mostrando el estado anterior. Es la misma trampa que obligo al router a
    // usar `Listenable.merge`.
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => _build(context, preferences),
    );
  }

  Widget _build(BuildContext context, AppPreferences preferences) {
    final refused = _refused;
    final active = preferences.notificationCategories;

    return InternalScaffold(
      title: 'Preferencias de notificaciones',
      onBack: widget.onBack,
      children: [
        if (refused != null)
          NotificationPermissionNotice(
            outcome: refused,
            deniedMessage:
                'El sistema rechazó el permiso. Puedes intentarlo de nuevo '
                'cuando quieras.',
            onOpenSettings: () async {
              await ref.read(permissionServiceProvider).openSystemSettings();
            },
          ),
        // Lo que dice el diseno (INI-31): la bandeja recibe todo y aca solo
        // se elige que suena en el telefono.
        const InfoBanner.info(
          key: Key('notification_prefs_notice'),
          message:
              'Todas las notificaciones llegan a tu bandeja de '
              '**Notificaciones**. Aquí eliges cuáles te avisan también en el '
              'teléfono.',
        ),
        GroupedList(
          rows: [
            for (final category in NotificationCategory.values)
              ListRow(
                icon: category.icon,
                title: category.title,
                description: category.description,
                trailing: Switch(
                  key: Key('notification_pref_${category.name}'),
                  value: active.contains(category.name),
                  onChanged: (enabled) => _toggle(
                    active: active,
                    category: category,
                    enabled: enabled,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _toggle({
    required Set<String> active,
    required NotificationCategory category,
    required bool enabled,
  }) async {
    if (enabled) {
      final outcome = await ref
          .read(permissionServiceProvider)
          .requestNotifications();
      if (!mounted) return;
      if (outcome != PermissionOutcome.granted) {
        setState(() => _refused = outcome);
        return;
      }
    }
    if (_refused != null) setState(() => _refused = null);

    final next = {...active};
    if (enabled) {
      next.add(category.name);
    } else {
      next.remove(category.name);
    }

    // El `await` no interesa: `AppPreferences` es un ChangeNotifier y la
    // pantalla se redibuja sola cuando termina de escribir.
    unawaited(
      ref
          .read(appPreferencesProvider)
          .saveNotificationChoice(
            categories: next,
          ),
    );
  }
}
