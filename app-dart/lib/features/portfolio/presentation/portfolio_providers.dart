import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/tax_account/tax_account_providers.dart';
import 'package:seniat/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:seniat/features/portfolio/domain/portfolio_repository.dart';

part 'portfolio_providers.g.dart';

/// Repositorio de la Cartelera.
///
/// Observa la identidad de la sesion: las obligaciones del contribuyente que
/// inicio sesion —persona o empresa— salen de la cuenta tributaria real. Sin
/// datos de demostracion salvo con `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
PortfolioRepository portfolioRepository(Ref ref) => PortfolioRepositoryImpl(
  identity: ref.watch(sessionTaxpayerProvider),
  taxAccount: ref.watch(taxAccountSourceProvider),
  // El analizador lee USE_FAKE_AUTH como false y ve `null`, el valor por
  // defecto. Va en linea y no en un helper para que el compilador saque la
  // demo del binario de release (pentest 2026-11, SENIAT-MOV-006).
  // ignore: avoid_redundant_argument_values
  demo: AppConfig.useFakeAuth ? const DemoPortfolioRepository() : null,
);
