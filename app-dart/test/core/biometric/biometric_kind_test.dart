import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';

void main() {
  test('Android dice huella; iOS dice rostro (Gd() de Vercel)', () {
    expect(biometricKindFor(TargetPlatform.android), BiometricKind.fingerprint);
    expect(biometricKindFor(TargetPlatform.android).label, 'huella');
    expect(biometricKindFor(TargetPlatform.iOS), BiometricKind.face);
    expect(biometricKindFor(TargetPlatform.iOS).label, 'rostro');
  });
}
