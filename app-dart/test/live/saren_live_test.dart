@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/hmac_signer.dart';
import 'package:seniat/features/onboarding/data/saren_api.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';

/// Consulta SAREN en el ambiente de desarrollo real.
///
/// Se corre con `make test-live`, que inyecta `config/dev.json`. Solo lee: la
/// consulta no crea ni cambia nada. Los RIF son de empresas que dev devolvio
/// el 2026-10-27; si SAREN las borra, estos tests lo van a decir.
void main() {
  late ApiSarenRepository repository;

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
    repository = ApiSarenRepository(SarenApi(dio));
  });

  test('encuentra la empresa con sus personas', () async {
    final result = await repository.findCompany(
      letter: 'J',
      number: '500733780',
    );

    final company = result.valueOrNull;
    expect(company, isNotNull, reason: '${result.failureOrNull}');
    expect(company!.profile.rif, 'J-50073378-0');
    expect(company.people, isNotEmpty);
    expect(company.people.first.idNumber, matches(RegExp(r'^\d+$')));
  });

  test('una empresa sin personas llega con la lista vacia', () async {
    final result = await repository.findCompany(
      letter: 'J',
      number: '313371661',
    );

    expect(result.valueOrNull?.profile.legalName, 'EXICOL');
    expect(result.valueOrNull?.people, isEmpty);
  });

  test('un RIF que SAREN no tiene es NotFoundFailure', () async {
    final result = await repository.findCompany(
      letter: 'G',
      number: '000000010',
    );

    expect(result.failureOrNull, isA<NotFoundFailure>());
  });
}
