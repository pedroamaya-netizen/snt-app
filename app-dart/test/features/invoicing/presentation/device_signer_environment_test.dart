import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/fake_signing_key_service.dart';

/// Un `Ref` para llamar a `conversionAuthorization` desde el test.
final _probeProvider = FutureProvider<Result<ConversionAuthorization>>(
  (ref) => conversionAuthorization(ref, key: '', fingerprint: 'huella'),
);

void main() {
  late FakeRuntimeEnvironment runtime;
  late FakeSigningKeyService keys;

  ProviderContainer build() {
    final c = ProviderContainer(
      overrides: [
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(
          FakeEnvironmentPrompter(),
        ),
        signingKeyServiceProvider.overrideWithValue(keys),
        hasDeviceCertificateProvider.overrideWith((ref) async => true),
        deviceSigningKeyProvider.overrideWith((ref) async => 'alias'),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    runtime = FakeRuntimeEnvironment();
    keys = FakeSigningKeyService();
  });

  test('con el entorno bloqueado devuelve el mensaje y no toca la '
      'llave', () async {
    runtime.signals = {EnvironmentSignal.hooking};

    final result = await build().read(_probeProvider.future);

    expect(result, isA<Error<ConversionAuthorization>>());
    final failure = (result as Error<ConversionAuthorization>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, environmentStoppedMessage);
    expect(keys.signed, isEmpty);
  });

  test('con el entorno limpio firma con la llave del telefono', () async {
    final result = await build().read(_probeProvider.future);

    expect(result, isA<Success<ConversionAuthorization>>());
    expect(keys.signed, hasLength(1));
  });
}
