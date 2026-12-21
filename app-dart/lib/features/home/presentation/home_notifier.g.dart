// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Trae el dashboard que corresponde al perfil activo.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil reconstruye
/// el provider. Eso es lo que se quiere: la vista nueva entra por su estado de
/// carga en vez de mostrar por un frame los datos del perfil anterior, que es
/// de los errores mas confusos que puede ver alguien con dos empresas.
///
/// No es `keepAlive`: el dashboard es de una pantalla y conviene que se
/// refresque al volver a ella. La contrapartida —una consulta extra— es lo
/// correcto en un panel cuyos numeros cambian.

@ProviderFor(HomeNotifier)
final homeProvider = HomeNotifierProvider._();

/// Trae el dashboard que corresponde al perfil activo.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil reconstruye
/// el provider. Eso es lo que se quiere: la vista nueva entra por su estado de
/// carga en vez de mostrar por un frame los datos del perfil anterior, que es
/// de los errores mas confusos que puede ver alguien con dos empresas.
///
/// No es `keepAlive`: el dashboard es de una pantalla y conviene que se
/// refresque al volver a ella. La contrapartida —una consulta extra— es lo
/// correcto en un panel cuyos numeros cambian.
final class HomeNotifierProvider
    extends $AsyncNotifierProvider<HomeNotifier, HomeDashboard> {
  /// Trae el dashboard que corresponde al perfil activo.
  ///
  /// **Observa `activeProfileProvider`**, asi que cambiar de perfil reconstruye
  /// el provider. Eso es lo que se quiere: la vista nueva entra por su estado de
  /// carga en vez de mostrar por un frame los datos del perfil anterior, que es
  /// de los errores mas confusos que puede ver alguien con dos empresas.
  ///
  /// No es `keepAlive`: el dashboard es de una pantalla y conviene que se
  /// refresque al volver a ella. La contrapartida —una consulta extra— es lo
  /// correcto en un panel cuyos numeros cambian.
  HomeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'homeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeNotifierHash();

  @$internal
  @override
  HomeNotifier create() => HomeNotifier();
}

String _$homeNotifierHash() => r'8467810e773661f538172d13a87e98edda5fee3d';

/// Trae el dashboard que corresponde al perfil activo.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil reconstruye
/// el provider. Eso es lo que se quiere: la vista nueva entra por su estado de
/// carga en vez de mostrar por un frame los datos del perfil anterior, que es
/// de los errores mas confusos que puede ver alguien con dos empresas.
///
/// No es `keepAlive`: el dashboard es de una pantalla y conviene que se
/// refresque al volver a ella. La contrapartida —una consulta extra— es lo
/// correcto en un panel cuyos numeros cambian.

abstract class _$HomeNotifier extends $AsyncNotifier<HomeDashboard> {
  FutureOr<HomeDashboard> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<HomeDashboard>, HomeDashboard>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<HomeDashboard>, HomeDashboard>,
              AsyncValue<HomeDashboard>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Tarjetas del carrusel de Inicio, tal como las arma el backend.
///
/// Las pide con el token de la sesion: en el perfil personal son las de la
/// persona, y en el de una empresa —al que siempre se entra con
/// `signin-switch`— las de la empresa. **Observa la identidad** para volver a
/// pedirlas al cambiar de perfil o de cuenta. Sin sesion iniciada no pide
/// nada y queda vacio.
///
/// No es `keepAlive` y no guarda nada: el contrato pide pedirlas en cada
/// entrada al Inicio (`HomeShell` lo invalida al volver a la pestaña). Va
/// aparte del panel: si tarda o falla, el Inicio se muestra igual. Sin
/// reintento automatico, por el mismo motivo que [HomeNotifier].

@ProviderFor(HomeCarouselNotifier)
final homeCarouselProvider = HomeCarouselNotifierProvider._();

/// Tarjetas del carrusel de Inicio, tal como las arma el backend.
///
/// Las pide con el token de la sesion: en el perfil personal son las de la
/// persona, y en el de una empresa —al que siempre se entra con
/// `signin-switch`— las de la empresa. **Observa la identidad** para volver a
/// pedirlas al cambiar de perfil o de cuenta. Sin sesion iniciada no pide
/// nada y queda vacio.
///
/// No es `keepAlive` y no guarda nada: el contrato pide pedirlas en cada
/// entrada al Inicio (`HomeShell` lo invalida al volver a la pestaña). Va
/// aparte del panel: si tarda o falla, el Inicio se muestra igual. Sin
/// reintento automatico, por el mismo motivo que [HomeNotifier].
final class HomeCarouselNotifierProvider
    extends $AsyncNotifierProvider<HomeCarouselNotifier, List<HomeCard>> {
  /// Tarjetas del carrusel de Inicio, tal como las arma el backend.
  ///
  /// Las pide con el token de la sesion: en el perfil personal son las de la
  /// persona, y en el de una empresa —al que siempre se entra con
  /// `signin-switch`— las de la empresa. **Observa la identidad** para volver a
  /// pedirlas al cambiar de perfil o de cuenta. Sin sesion iniciada no pide
  /// nada y queda vacio.
  ///
  /// No es `keepAlive` y no guarda nada: el contrato pide pedirlas en cada
  /// entrada al Inicio (`HomeShell` lo invalida al volver a la pestaña). Va
  /// aparte del panel: si tarda o falla, el Inicio se muestra igual. Sin
  /// reintento automatico, por el mismo motivo que [HomeNotifier].
  HomeCarouselNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'homeCarouselProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeCarouselNotifierHash();

  @$internal
  @override
  HomeCarouselNotifier create() => HomeCarouselNotifier();
}

String _$homeCarouselNotifierHash() =>
    r'c62ed62fc10b17c60432734619c17e4855a03a62';

/// Tarjetas del carrusel de Inicio, tal como las arma el backend.
///
/// Las pide con el token de la sesion: en el perfil personal son las de la
/// persona, y en el de una empresa —al que siempre se entra con
/// `signin-switch`— las de la empresa. **Observa la identidad** para volver a
/// pedirlas al cambiar de perfil o de cuenta. Sin sesion iniciada no pide
/// nada y queda vacio.
///
/// No es `keepAlive` y no guarda nada: el contrato pide pedirlas en cada
/// entrada al Inicio (`HomeShell` lo invalida al volver a la pestaña). Va
/// aparte del panel: si tarda o falla, el Inicio se muestra igual. Sin
/// reintento automatico, por el mismo motivo que [HomeNotifier].

abstract class _$HomeCarouselNotifier extends $AsyncNotifier<List<HomeCard>> {
  FutureOr<List<HomeCard>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<HomeCard>>, List<HomeCard>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<HomeCard>>, List<HomeCard>>,
              AsyncValue<List<HomeCard>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
