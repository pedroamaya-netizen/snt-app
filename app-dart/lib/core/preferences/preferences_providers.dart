import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/providers.dart';

part 'preferences_providers.g.dart';

/// Preferencias de la app, compartidas por todo el arbol.
///
/// `keepAlive` porque las lee el guard del router, que vive tanto como la app.
@Riverpod(keepAlive: true)
AppPreferences appPreferences(Ref ref) {
  final preferences = AppPreferences(
    ref.watch(secureStorageProvider),
    deviceFlags: ref.watch(deviceFlagsProvider),
  );
  ref.onDispose(preferences.dispose);
  return preferences;
}
