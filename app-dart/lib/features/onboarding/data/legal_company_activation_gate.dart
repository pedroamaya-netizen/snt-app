import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';

/// [CompanyActivationGate] sobre `company-activation/{rif}`.
///
/// Una empresa que no esta en la base nueva (404) tampoco esta activada.
class LegalCompanyActivationGate implements CompanyActivationGate {
  /// Crea la implementacion.
  const LegalCompanyActivationGate(this._repository);

  final LegalOnboardingRepository _repository;

  @override
  Future<Result<bool>> isActivated(String rif) async =>
      switch (await _repository.companyRegistration(rif)) {
        Success(:final value) => Success(
          value == CompanyRegistration.activated,
        ),
        Error(:final failure) => Error(failure),
      };
}

/// Con `USE_FAKE_AUTH` las empresas de la demo no tienen onboarding: entran
/// siempre. Solo dev.
class DemoCompanyActivationGate implements CompanyActivationGate {
  /// Crea la implementacion de demo.
  const DemoCompanyActivationGate();

  @override
  Future<Result<bool>> isActivated(String rif) async => const Success(true);
}
