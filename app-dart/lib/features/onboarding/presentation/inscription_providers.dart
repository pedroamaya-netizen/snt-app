import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/onboarding/data/country_catalog_impl.dart';
import 'package:seniat/features/onboarding/data/inscription_api.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/country_catalog.dart';
import 'package:seniat/features/onboarding/domain/registry_repository.dart';

part 'inscription_providers.g.dart';

/// Cliente de la busqueda en el padron del onboarding.
///
/// Los catalogos del domicilio y las escrituras del expediente propio viven
/// en `core/taxpayer/taxpayer_providers.dart`: Perfil tambien los usa.
@Riverpod(keepAlive: true)
InscriptionApi inscriptionApi(Ref ref) =>
    InscriptionApi(ref.watch(dioProvider));

/// Busqueda en el padron, real o de demo segun el flavor.
@Riverpod(keepAlive: true)
RegistryRepository registryRepository(Ref ref) => AppConfig.useFakeAuth
    ? const FakeRegistryRepository()
    : ApiRegistryRepository(ref.watch(inscriptionApiProvider));

/// Paises del padron, para la nacionalidad de una cedula `E`. Anonimo y real
/// en todos los flavors.
@Riverpod(keepAlive: true)
CountryCatalog countryCatalog(Ref ref) =>
    ApiCountryCatalog(ref.watch(catalogApiProvider));
