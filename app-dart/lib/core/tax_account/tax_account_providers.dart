import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/tax_account/tax_account_api.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';

part 'tax_account_providers.g.dart';

/// Cliente REST de `tax-account-service` sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
TaxAccountApi taxAccountApi(Ref ref) => TaxAccountApi(ref.watch(dioProvider));

/// Fuente activa de la cuenta tributaria, real o falsa segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el fake
/// no puede colarse fuera de `dev`: con el login falso no hay un JWT que el
/// backend acepte, y la fuente real responderia 401 en cada pantalla.
@Riverpod(keepAlive: true)
TaxAccountSource taxAccountSource(Ref ref) {
  if (AppConfig.useFakeAuth) return const FakeTaxAccountSource();
  return ApiTaxAccountSource(ref.watch(taxAccountApiProvider));
}
