import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/home/data/contributor_types_api.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';
import 'package:seniat/features/home/data/home_carousel_api.dart';
import 'package:seniat/features/home/data/home_carousel_repository_impl.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/domain/home_carousel_repository.dart';
import 'package:seniat/features/home/domain/home_repository.dart';

part 'home_providers.g.dart';

/// Catalogo de tipos de contribuyente, real o falso segun el flavor.
///
/// `keepAlive`: la tabla es la misma para todas las sesiones y se pide una
/// vez por proceso.
@Riverpod(keepAlive: true)
ContributorTypesSource contributorTypesSource(Ref ref) {
  if (AppConfig.useFakeAuth) return const FakeContributorTypesSource();
  return ApiContributorTypesSource(ContributorTypesApi(ref.watch(dioProvider)));
}

/// Repositorio del Inicio.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo, y el Inicio —que observa este provider— se recarga.
@Riverpod(keepAlive: true)
HomeRepository homeRepository(Ref ref) => HomeRepositoryImpl(
  identity: ref.watch(sessionTaxpayerProvider),
  taxpayer: ref.watch(taxpayerProfileSourceProvider),
  contributorTypes: ref.watch(contributorTypesSourceProvider),
  links: ref.watch(sessionLinksProvider),
);

/// Carrusel de Inicio del backend, o uno vacio con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el
/// repositorio vacio no puede colarse fuera de `dev`.
@Riverpod(keepAlive: true)
HomeCarouselRepository homeCarouselRepository(Ref ref) => AppConfig.useFakeAuth
    ? const EmptyHomeCarouselRepository()
    : ApiHomeCarouselRepository(HomeCarouselApi(ref.watch(dioProvider)));
