import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/data/legal_company_activation_gate.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';

class _MockLegal extends Mock implements LegalOnboardingRepository {}

void main() {
  late _MockLegal legal;

  setUp(() => legal = _MockLegal());

  Future<Result<bool>> ask(Result<CompanyRegistration> answer) {
    when(
      () => legal.companyRegistration('J313371661'),
    ).thenAnswer((_) async => answer);
    return LegalCompanyActivationGate(legal).isActivated('J313371661');
  }

  for (final (registration, activated) in [
    (CompanyRegistration.activated, true),
    (CompanyRegistration.registered, false),
    // No esta en la base nueva (404): tampoco hizo su onboarding.
    (CompanyRegistration.notRegistered, false),
  ]) {
    test('$registration → $activated', () async {
      expect((await ask(Success(registration))).valueOrNull, activated);
    });
  }

  test('un fallo no es «sin activar»', () async {
    const failure = NetworkFailure();
    final result = await ask(const Error(failure));

    expect(result.failureOrNull, failure);
  });
}
