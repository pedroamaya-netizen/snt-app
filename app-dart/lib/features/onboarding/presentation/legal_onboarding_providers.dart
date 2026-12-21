import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/onboarding/data/company_catalog_repository_impl.dart';
import 'package:seniat/features/onboarding/data/fake_legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/data/legal_company_activation_gate.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_api.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/company_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';

part 'legal_onboarding_providers.g.dart';

/// Cliente de `/api/onboarding/legal/**`.
@Riverpod(keepAlive: true)
LegalOnboardingApi legalOnboardingApi(Ref ref) =>
    LegalOnboardingApi(ref.watch(dioProvider));

/// Inscripcion y activacion de empresas, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las inscripciones en memoria.
@Riverpod(keepAlive: true)
LegalOnboardingRepository legalOnboardingRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? FakeLegalOnboardingRepository()
    : ApiLegalOnboardingRepository(ref.watch(legalOnboardingApiProvider));

/// Si una empresa esta activada, real o de demo segun el flavor.
/// `bootstrap()` sobreescribe `companyActivationGateProvider` con esto.
@Riverpod(keepAlive: true)
CompanyActivationGate legalCompanyActivationGate(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCompanyActivationGate()
    : LegalCompanyActivationGate(ref.watch(legalOnboardingRepositoryProvider));

/// Catalogos de la inscripcion de una empresa. Anonimos y reales en todos
/// los flavors, como los del domicilio.
@Riverpod(keepAlive: true)
CompanyCatalogRepository companyCatalogRepository(Ref ref) =>
    ApiCompanyCatalogRepository(ref.watch(catalogApiProvider));
