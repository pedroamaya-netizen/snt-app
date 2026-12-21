@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/hmac_signer.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_api.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

/// `onboarding/legal` en el ambiente de desarrollo real.
///
/// Se corre con `make test-live`. **Solo lee**: identificar la empresa no
/// escribe nada, y la inscripcion se manda vacia para que el servicio la
/// rechace antes de tocar el padron. `join-person` y `activate-company` no
/// se prueban aca: escriben vinculos que no se deshacen.
void main() {
  late ApiLegalOnboardingRepository repository;

  setUp(() {
    final dio = buildBareDio(baseUrl: AppConfig.apiBaseUrl)
      ..interceptors.insert(
        0,
        HmacInterceptor(
          signer: HmacSigner(
            clientId: AppConfig.hmacClientId,
            secret: AppConfig.hmacClientSecretSaime,
          ),
        ),
      );
    repository = ApiLegalOnboardingRepository(LegalOnboardingApi(dio));
  });

  test('identifica a exicol con su usuario del portal', () async {
    final result = await repository.identifyCompany(
      username: 'exicol',
      password: 'User123*',
    );

    final company = result.valueOrNull;
    expect(company, isNotNull, reason: '${result.failureOrNull}');
    expect(company!.rif, 'J313371661');
    expect(company.token, isNotEmpty);
  });

  test('un token de inscripcion inventado esta vencido', () async {
    final result = await repository.inscriptionStatus('token-inventado');

    expect(result.failureOrNull, isA<NotFoundFailure>());
    expect(isExpiredLegalSession(result.failureOrNull!), isTrue);
  });

  test('la firma de la app pasa el gateway de la inscripcion', () async {
    // Vacia a proposito: el servicio la rechaza por datos (400) sin
    // inscribir nada. Un 401 seria el gateway rechazando la firma.
    final result = await repository.submitNewCompany(
      const NewCompanyApplication(rif: ''),
    );

    expect(result.failureOrNull, isA<ValidationFailure>());
  });
}
