import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/preferences/app_preferences.dart';

import '../../support/in_memory_device_flags.dart';
import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late AppPreferences preferences;

  setUp(() {
    storage = InMemorySecureStorage();
    preferences = AppPreferences(storage, deviceFlags: InMemoryDeviceFlags());
  });

  group('AppPreferences', () {
    test('sin nada guardado, nada esta respondido ni recordado', () async {
      await preferences.restore();

      expect(preferences.hasAnsweredNotifications, isFalse);
      expect(preferences.notificationCategories, isEmpty);
      expect(preferences.rememberedUsername, isNull);
    });

    test('guardar la eleccion de notificaciones marca respondido', () async {
      await preferences.restore();
      var notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.saveNotificationChoice(
        categories: {'obligations', 'security'},
      );

      expect(preferences.hasAnsweredNotifications, isTrue);
      expect(
        preferences.notificationCategories,
        {'obligations', 'security'},
      );
      expect(notifications, 1);
    });

    test('"Ahora no" tambien queda respondido, con el set vacio', () async {
      // Si no marcara el flag, la pantalla volveria en el siguiente arranque y
      // no habria forma de entrar a la app sin contestarla.
      await preferences.restore();

      await preferences.saveNotificationChoice(categories: const {});

      expect(preferences.hasAnsweredNotifications, isTrue);
      expect(preferences.notificationCategories, isEmpty);
    });

    test('lo guardado sobrevive a una instancia nueva', () async {
      await preferences.restore();
      await preferences.saveNotificationChoice(categories: {'campaigns'});
      await preferences.saveRememberedUsername('vgonzalez12345678');

      final reopened = AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await reopened.restore();

      expect(reopened.hasAnsweredNotifications, isTrue);
      expect(reopened.notificationCategories, {'campaigns'});
      expect(reopened.rememberedUsername, 'vgonzalez12345678');
    });

    test('guardar null borra el usuario recordado', () async {
      await preferences.restore();
      await preferences.saveRememberedUsername('vgonzalez12345678');

      await preferences.saveRememberedUsername(null);

      expect(preferences.rememberedUsername, isNull);
      expect(storage.values.containsKey('prefs.remembered_username'), isFalse);
    });

    test('un JSON corrupto no rompe el arranque', () async {
      storage.values['prefs.notification_categories'] = 'no soy json';
      storage.values['prefs.notifications_answered'] = 'true';

      await preferences.restore();

      expect(preferences.notificationCategories, isEmpty);
      expect(preferences.hasAnsweredNotifications, isTrue);
    });

    test('un storage que falla deja los valores por defecto', () async {
      // Es el caso del Keychain sin entitlement. `restore()` corre antes del
      // primer frame: si propagara, la app arrancaria en pantalla negra.
      final failing = AppPreferences(
        ThrowingSecureStorage(),
        deviceFlags: InMemoryDeviceFlags(),
      );
      final reported = <Object>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = previousOnError);

      await failing.restore();

      expect(failing.hasAnsweredNotifications, isFalse);
      expect(failing.rememberedUsername, isNull);
      // El fallo no se traga en silencio: se reporta para que aparezca en los
      // logs de crash aunque el usuario no vea nada.
      expect(reported, hasLength(1));
    });
  });

  group('permiso de notificaciones perdido', () {
    Future<AppPreferences> answered(Set<String> categories) async {
      await preferences.restore();
      await preferences.saveNotificationChoice(categories: categories);
      // Instancia nueva: es lo que pasa al reabrir la app reinstalada.
      final reopened = AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await reopened.restore();
      return reopened;
    }

    test('activadas y sin permiso del sistema, vuelve a preguntar', () async {
      // Reinstalar en iOS: el Keychain recuerda la respuesta, el sistema
      // olvido el permiso.
      final reopened = await answered({'obligations'});

      await reopened.reconcileNotificationPermission(PermissionOutcome.denied);

      expect(reopened.hasAnsweredNotifications, isFalse);
      final again = AppPreferences(storage, deviceFlags: InMemoryDeviceFlags());
      await again.restore();
      expect(
        again.hasAnsweredNotifications,
        isFalse,
        reason: 'tiene que persistir, o la pregunta se pierde al reabrir',
      );
    });

    test('con el permiso concedido, no cambia nada', () async {
      final reopened = await answered({'obligations'});

      await reopened.reconcileNotificationPermission(PermissionOutcome.granted);

      expect(reopened.hasAnsweredNotifications, isTrue);
    });

    test('con el permiso bloqueado, no insiste', () async {
      // El dialogo ya no aparece: preguntar de nuevo seria un boton muerto.
      final reopened = await answered({'obligations'});

      await reopened.reconcileNotificationPermission(
        PermissionOutcome.permanentlyDenied,
      );

      expect(reopened.hasAnsweredNotifications, isTrue);
    });

    test('quien eligio "Ahora no" no vuelve a ser preguntado', () async {
      final reopened = await answered(const {});

      await reopened.reconcileNotificationPermission(PermissionOutcome.denied);

      expect(reopened.hasAnsweredNotifications, isTrue);
    });
  });

  group('onboarding completado', () {
    test('la marca sobrevive a una instancia nueva', () async {
      await preferences.restore();
      await preferences.saveOnboardingCompleted('V178555509');

      final reopened = AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await reopened.restore();

      expect(reopened.hasCompletedOnboarding('V178555509'), isTrue);
      expect(reopened.hasCompletedOnboarding('J400054435'), isFalse);
    });

    test('se puede borrar sin tocar las demas', () async {
      await preferences.restore();
      await preferences.saveOnboardingCompleted('V178555509');
      await preferences.saveOnboardingCompleted('J400054435');

      await preferences.saveOnboardingCompleted(
        'V178555509',
        completed: false,
      );

      expect(preferences.hasCompletedOnboarding('V178555509'), isFalse);
      expect(preferences.hasCompletedOnboarding('J400054435'), isTrue);
    });

    test('no notifica: el guard decide con la sesion', () async {
      await preferences.restore();
      var notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.saveOnboardingCompleted('V178555509');

      expect(notifications, 0);
    });
  });

  group('marca de la bienvenida', () {
    test('sin nada guardado no esta vista', () async {
      await preferences.restore();

      expect(preferences.hasSeenWelcome, isFalse);
    });

    test('se guarda en las marcas del telefono, no en el Keychain', () async {
      final flags = InMemoryDeviceFlags();
      final first = AppPreferences(storage, deviceFlags: flags);
      await first.restore();

      await first.markWelcomeSeen();

      expect(first.hasSeenWelcome, isTrue);
      expect(flags.values[InMemoryDeviceFlags.welcomeSeenKey], isTrue);
      expect(storage.values, isEmpty);

      final reopened = AppPreferences(storage, deviceFlags: flags);
      await reopened.restore();
      expect(reopened.hasSeenWelcome, isTrue);
    });

    test('se pierde con el telefono, aunque el Keychain sobreviva', () async {
      // Reinstalar en iOS: el Keychain sigue, las marcas del telefono no.
      final first = AppPreferences(storage, deviceFlags: InMemoryDeviceFlags());
      await first.restore();
      await first.markWelcomeSeen();
      await first.saveNotificationChoice(categories: const {});

      final reinstalled = AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      );
      await reinstalled.restore();

      expect(reinstalled.hasSeenWelcome, isFalse);
      expect(reinstalled.hasAnsweredNotifications, isTrue);
    });

    test('si las marcas fallan, se muestra y el resto se conserva', () async {
      await AppPreferences(
        storage,
        deviceFlags: InMemoryDeviceFlags(),
      ).saveRememberedUsername('ezequiel');
      final failing = AppPreferences(
        storage,
        deviceFlags: ThrowingDeviceFlags(),
      );

      await failing.restore();
      await failing.markWelcomeSeen();

      expect(failing.rememberedUsername, 'ezequiel');
      expect(failing.hasSeenWelcome, isTrue, reason: 'vale para esta vez');
    });

    test('marcarla no avisa al router', () async {
      await preferences.restore();
      var notifications = 0;
      preferences.addListener(() => notifications++);

      await preferences.markWelcomeSeen();

      expect(notifications, 0);
    });
  });
}
