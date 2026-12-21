import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/identity/identity_conflict.dart';

void main() {
  group('identityRetakeResult', () {
    test('lee POOR_QUALITY y NOT_VERIFIABLE', () {
      expect(identityRetakeResult({'result': 'POOR_QUALITY'}), 'POOR_QUALITY');
      expect(
        identityRetakeResult({'result': 'NOT_VERIFIABLE'}),
        'NOT_VERIFIABLE',
      );
    });

    test('un valor desconocido, ausente o de otro tipo es null', () {
      expect(identityRetakeResult({'result': 'VERIFIED'}), isNull);
      expect(identityRetakeResult({'message': 'x'}), isNull);
      expect(identityRetakeResult({'result': 1}), isNull);
      expect(identityRetakeResult('<html>'), isNull);
      expect(identityRetakeResult(null), isNull);
    });
  });

  group('hasIdentityInProgressCode', () {
    test('reconoce el code del 409 de identidad', () {
      expect(
        hasIdentityInProgressCode({'code': 'ONBOARDING_IDENTITY_IN_PROGRESS'}),
        isTrue,
      );
      expect(hasIdentityInProgressCode({'code': 'OTRO'}), isFalse);
      expect(hasIdentityInProgressCode(null), isFalse);
    });
  });
}
