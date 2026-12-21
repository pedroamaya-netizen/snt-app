import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/presentation/home_dashboard.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';

part 'home_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod para este provider.
///
/// Igual que en `AuthNotifier`: el default de Riverpod 3 son reintentos
/// ilimitados ante cualquier fallo, y sobre un `build()` que pega a la red eso
/// significa golpear la red para siempre en segundo plano. La recuperacion es
/// explicita: el boton "Reintentar" de la pantalla invalida el provider.
Duration? _noAutoRetry(int retryCount, Object error) => null;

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
@Riverpod(retry: _noAutoRetry)
class HomeNotifier extends _$HomeNotifier {
  /// Carga el dashboard del perfil activo.
  @override
  Future<HomeDashboard> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(homeRepositoryProvider);
    final origin = ref.watch(sessionLinksProvider).origin;

    return switch (profile) {
      PersonalProfile() => switch (await repository.personalDashboard()) {
        Success(:final value) => PersonalHomeData(value),
        Error(:final failure) => throw FailureException(failure),
      },
      CompanyProfileSelection(:final rif) => switch (await repository
          .companyDashboard(rif)) {
        Success(:final value) => CompanyHomeData(
          data: value,
          // Salen de la sesion: no hace falta pedir el panel personal para
          // armar el selector.
          companies: repository.linkedCompanies(),
          // Quien opera es el origen del switch. Sin origen es la propia
          // empresa, y la vista usa la razon social.
          personName: origin == null || origin.isLegalEntity
              ? null
              : TaxpayerFormat.givenName(origin.displayName) ?? origin.label,
          personFullName: origin?.label,
        ),
        Error(:final failure) => throw FailureException(failure),
      },
    };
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
@Riverpod(retry: _noAutoRetry)
class HomeCarouselNotifier extends _$HomeCarouselNotifier {
  /// Carga las tarjetas.
  @override
  Future<List<HomeCard>> build() async {
    ref.watch(sessionTaxpayerProvider);
    if (ref.read(sessionControllerProvider).status !=
        SessionStatus.authenticated) {
      return const <HomeCard>[];
    }
    return switch (await ref.watch(homeCarouselRepositoryProvider).cards()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
