import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/company_requests_actions.dart';

void main() {
  group('companyWaitingSummary', () {
    test('sin nada que esperar no dice nada', () {
      expect(companyWaitingSummary(invitations: 0, requests: 0), isNull);
    });

    test('primero lo que pide respuesta', () {
      expect(
        companyWaitingSummary(invitations: 1, requests: 1),
        'Una invitación por responder y una solicitud en espera de '
        'aprobación',
      );
    });

    test('en plural y solo solicitudes', () {
      expect(
        companyWaitingSummary(invitations: 3, requests: 0),
        '3 invitaciones por responder',
      );
      expect(
        companyWaitingSummary(invitations: 0, requests: 2),
        '2 solicitudes en espera de aprobación',
      );
      expect(
        companyWaitingSummary(invitations: 0, requests: 1),
        'Una solicitud en espera de aprobación',
      );
    });
  });
}
