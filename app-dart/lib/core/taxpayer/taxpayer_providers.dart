import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository_impl.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';

part 'taxpayer_providers.g.dart';

/// Cliente REST de `tax-payer` sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
TaxpayerApi taxpayerApi(Ref ref) => TaxpayerApi(ref.watch(dioProvider));

/// Fuente activa del perfil del padron, real o falsa segun el flavor.
///
/// `keepAlive` porque la cache es justamente lo que evita pedir el perfil una
/// vez por pantalla. `AppConfig.useFakeAuth` ya cruza la bandera con el
/// flavor, asi que el fake no puede colarse fuera de `dev`.
@Riverpod(keepAlive: true)
TaxpayerProfileSource taxpayerProfileSource(Ref ref) {
  if (AppConfig.useFakeAuth) return const FakeTaxpayerProfileSource();

  final source = ApiTaxpayerProfileSource(
    ref.watch(taxpayerApiProvider),
    ref.watch(sessionControllerProvider),
  );
  ref.onDispose(source.dispose);
  return source;
}

/// Cliente de los catalogos del domicilio.
@Riverpod(keepAlive: true)
CatalogApi catalogApi(Ref ref) => CatalogApi(ref.watch(dioProvider));

/// Catalogos del domicilio.
///
/// Siempre los reales, tambien con `USE_FAKE_AUTH`: son anonimos y existen en
/// dev, y un catalogo inventado probaria un formulario que no es el de la app.
/// `keepAlive` porque la cache del repositorio es lo que evita repetirlos.
@Riverpod(keepAlive: true)
AddressCatalogRepository addressCatalogRepository(Ref ref) =>
    ApiAddressCatalogRepository(ref.watch(catalogApiProvider));

/// Cliente de las escrituras del expediente propio.
@Riverpod(keepAlive: true)
TaxpayerUpdateApi taxpayerUpdateApi(Ref ref) =>
    TaxpayerUpdateApi(ref.watch(dioProvider));

/// Escrituras reales del correo, el telefono y el domicilio fiscal, y la
/// lectura del domicilio.
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
/// En el onboarding, que un recorrido use esta o
/// [demoTaxpayerUpdateRepository] lo decide `OnboardingData.writesToRegistry`,
/// no este provider.
@Riverpod(keepAlive: true)
TaxpayerUpdateRepository taxpayerUpdateRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoTaxpayerUpdateRepository()
    : ApiTaxpayerUpdateRepository(
        ref.watch(taxpayerUpdateApiProvider),
        ref.watch(taxpayerProfileSourceProvider),
        ref.watch(addressCatalogRepositoryProvider),
      );

/// Escrituras de demo, para los recorridos sin una sesion real del
/// contribuyente. Es un provider y no una constante para que los tests la
/// reemplacen sin latencia.
@Riverpod(keepAlive: true)
TaxpayerUpdateRepository demoTaxpayerUpdateRepository(Ref ref) =>
    const DemoTaxpayerUpdateRepository();
