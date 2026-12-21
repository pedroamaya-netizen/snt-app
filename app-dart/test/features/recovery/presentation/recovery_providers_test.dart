import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/identity_recovery_api.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';

class _MockReactivationApi extends Mock implements ReactivationApi {}

class _MockIdentityRecoveryApi extends Mock implements IdentityRecoveryApi {}

/// Cada proceso le dice al SAIME de que flujo viene: los dos comparten
/// repositorio, asi que lo que los distingue es como lo arma su provider.
void main() {
  setUpAll(() {
    registerFallbackValue(
      const StartCertificationRequestDto(
        identificationSerial: 'V-1',
        referenceCode: 'r',
        operation: CertificationOperation.onboarding,
      ),
    );
  });

  const certification = CertificationDto(code: 'bcs-1');

  test('la reactivacion certifica como ONBOARDING', () async {
    final api = _MockReactivationApi();
    when(
      () => api.startCertification(any()),
    ).thenAnswer((_) async => certification);
    final container = ProviderContainer(
      overrides: [reactivationApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);

    await container
        .read(reactivationRepositoryProvider)!
        .startFaceCheck(serial: 'V-1', referenceCode: 'N-ref');

    final body =
        verify(() => api.startCertification(captureAny())).captured.single
            as StartCertificationRequestDto;
    expect(body.toJson()['operation'], 'ONBOARDING');
  });

  test('"Recuperar mis datos" certifica como DATA_RECOVERY', () async {
    final api = _MockIdentityRecoveryApi();
    when(
      () => api.startCertification(any()),
    ).thenAnswer((_) async => certification);
    final container = ProviderContainer(
      overrides: [identityRecoveryApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);

    await container
        .read(identityRecoveryRepositoryProvider)!
        .startFaceCheck(serial: 'V-1', referenceCode: 'R-ref');

    final body =
        verify(() => api.startCertification(captureAny())).captured.single
            as StartCertificationRequestDto;
    expect(body.toJson()['operation'], 'DATA_RECOVERY');
  });
}
