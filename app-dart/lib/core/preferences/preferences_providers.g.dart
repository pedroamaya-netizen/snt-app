// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preferences_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Preferencias de la app, compartidas por todo el arbol.
///
/// `keepAlive` porque las lee el guard del router, que vive tanto como la app.

@ProviderFor(appPreferences)
final appPreferencesProvider = AppPreferencesProvider._();

/// Preferencias de la app, compartidas por todo el arbol.
///
/// `keepAlive` porque las lee el guard del router, que vive tanto como la app.

final class AppPreferencesProvider
    extends $FunctionalProvider<AppPreferences, AppPreferences, AppPreferences>
    with $Provider<AppPreferences> {
  /// Preferencias de la app, compartidas por todo el arbol.
  ///
  /// `keepAlive` porque las lee el guard del router, que vive tanto como la app.
  AppPreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appPreferencesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appPreferencesHash();

  @$internal
  @override
  $ProviderElement<AppPreferences> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppPreferences create(Ref ref) {
    return appPreferences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppPreferences>(value),
    );
  }
}

String _$appPreferencesHash() => r'dac603b5a8efffde09b427ccd08c0ab6b43a8a63';
