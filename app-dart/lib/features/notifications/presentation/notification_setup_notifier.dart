import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/features/notifications/domain/entities/notification_category.dart';
import 'package:seniat/features/notifications/presentation/notification_setup_state.dart';

part 'notification_setup_notifier.g.dart';

/// Maneja el permiso del sistema y la respuesta al alta.
///
/// **No navega.** Al terminar escribe el flag de `AppPreferences`, y el guard
/// del router es el que saca al usuario de esta pantalla. Es el mismo mecanismo
/// con el que el login sale hacia el Inicio.
@riverpod
class NotificationSetupNotifier extends _$NotificationSetupNotifier {
  /// Estado inicial de la pantalla.
  @override
  NotificationSetupState build() => const NotificationSetupState();

  /// Pide el permiso del sistema y, si lo conceden, enciende **todas** las
  /// categorias (DECISIONES §8, INI-30). Cada una se apaga despues en
  /// Preferencias.
  ///
  /// Si el permiso **no** se concede no se marca nada como respondido: la
  /// pantalla muestra que paso y ofrece Ajustes o "Ahora no". Marcarlo aca
  /// dejaria al usuario fuera de la pantalla sin haber activado nada y sin
  /// entender por que.
  Future<void> activate() async {
    state = state.copyWith(isSubmitting: true, outcome: null);

    final outcome = await ref
        .read(permissionServiceProvider)
        .requestNotifications();

    state = state.copyWith(isSubmitting: false, outcome: outcome);
    if (outcome != PermissionOutcome.granted) return;

    await ref
        .read(appPreferencesProvider)
        .saveNotificationChoice(
          categories: NotificationCategory.allNames,
        );
  }

  /// "Ahora no": no activa nada, pero **si** deja constancia de la respuesta.
  ///
  /// Sin escribir el flag, la pantalla volveria a aparecer en el siguiente
  /// arranque y no habria forma de entrar a la app sin contestarla.
  ///
  /// Las deja apagadas, aunque el diseno las deje encendidas: sin el permiso
  /// del sistema no llega nada al telefono, y Preferencias mostraria
  /// interruptores encendidos que no avisan. Encender uno pide el permiso.
  /// Ademas, con categorias guardadas `reconcileNotificationPermission`
  /// volveria a mostrar el alta en cada arranque.
  Future<void> skip() async {
    await ref
        .read(appPreferencesProvider)
        .saveNotificationChoice(categories: const {});
  }

  /// Abre los Ajustes del sistema. Unica salida con el permiso bloqueado.
  Future<void> openSettings() async {
    await ref.read(permissionServiceProvider).openSystemSettings();
  }
}
