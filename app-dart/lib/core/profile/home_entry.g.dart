// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_entry.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `true` mientras se ve la pantalla de paso al entrar al Inicio.
///
/// La anuncia el router al llegar al Inicio desde el login o el alta; la
/// borra `HomeEntryOverlay` al terminar. Guarda solo que se ve y no el texto:
/// al llegar desde el login, `/me` todavia no respondio, y el nombre se arma
/// cuando llega la identidad (ver [homeEntryText]).

@ProviderFor(HomeEntry)
final homeEntryProvider = HomeEntryProvider._();

/// `true` mientras se ve la pantalla de paso al entrar al Inicio.
///
/// La anuncia el router al llegar al Inicio desde el login o el alta; la
/// borra `HomeEntryOverlay` al terminar. Guarda solo que se ve y no el texto:
/// al llegar desde el login, `/me` todavia no respondio, y el nombre se arma
/// cuando llega la identidad (ver [homeEntryText]).
final class HomeEntryProvider extends $NotifierProvider<HomeEntry, bool> {
  /// `true` mientras se ve la pantalla de paso al entrar al Inicio.
  ///
  /// La anuncia el router al llegar al Inicio desde el login o el alta; la
  /// borra `HomeEntryOverlay` al terminar. Guarda solo que se ve y no el texto:
  /// al llegar desde el login, `/me` todavia no respondio, y el nombre se arma
  /// cuando llega la identidad (ver [homeEntryText]).
  HomeEntryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeEntryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeEntryHash();

  @$internal
  @override
  HomeEntry create() => HomeEntry();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$homeEntryHash() => r'5042d332d03dcf35d6c60e1acce5c195d06068c5';

/// `true` mientras se ve la pantalla de paso al entrar al Inicio.
///
/// La anuncia el router al llegar al Inicio desde el login o el alta; la
/// borra `HomeEntryOverlay` al terminar. Guarda solo que se ve y no el texto:
/// al llegar desde el login, `/me` todavia no respondio, y el nombre se arma
/// cuando llega la identidad (ver [homeEntryText]).

abstract class _$HomeEntry extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
