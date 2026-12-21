import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/credentials/data/credentials_repository_impl.dart';
import 'package:seniat/features/credentials/data/tax_id_receipt_codec.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';

part 'credentials_providers.g.dart';

/// Repositorio de credenciales.
///
/// Observa la identidad de sesion.
@Riverpod(keepAlive: true)
CredentialsRepository credentialsRepository(Ref ref) =>
    CredentialsRepositoryImpl(
      source: ref.watch(taxpayerProfileSourceProvider),
      identity: ref.watch(sessionTaxpayerProvider),
      catalogs: ref.watch(addressCatalogRepositoryProvider),
      // El analizador lee USE_FAKE_AUTH como false y ve `null`, el valor por
      // defecto. Va en linea y no en un helper para que el compilador saque la
      // demo del binario de release (pentest 2026-11, SENIAT-MOV-006).
      // ignore: avoid_redundant_argument_values
      demo: AppConfig.useFakeAuth ? const DemoCredentialsRepository() : null,
    );

/// Implementacion real de [SavedRifFetcher] para inyectar desde `bootstrap`:
/// descarga el comprobante del perfil y lo serializa como JSON opaco.
@Riverpod(keepAlive: true)
SavedRifFetcher credentialsSavedRifFetcher(Ref ref) {
  final repository = ref.watch(credentialsRepositoryProvider);
  return (profile) async => switch (await repository.taxIdReceipt(profile)) {
    Success(:final value) => Success(TaxIdReceiptCodec.toJson(value)),
    Error(:final failure) => Error(failure),
  };
}
