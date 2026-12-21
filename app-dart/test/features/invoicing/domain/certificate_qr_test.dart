import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/certificate_qr.dart';

void main() {
  group('certificateQrTarget', () {
    test('un QR con rif lleva a /certificado?rif=', () {
      expect(
        certificateQrTarget('seniat://app/certificado?rif=V123456789'),
        Uri.parse('/certificado?rif=V123456789'),
      );
    });

    test('un QR con solicitud lleva a /certificado?solicitud=', () {
      expect(
        certificateQrTarget('seniat://app/certificado?solicitud=abc-1'),
        Uri.parse('/certificado?solicitud=abc-1'),
      );
    });

    test('lo que no es de la app SENIAT da null', () {
      const rejected = [
        '',
        'hola',
        'https://app/certificado?rif=V123456789',
        'seniat://otro/certificado?rif=V123456789',
        'seniat://app/otra?rif=V123456789',
        'seniat://app/certificado',
        'seniat://app/certificado?rif=',
        'seniat://app/certificado?solicitud=',
        'seniat://app/certificado?rif=V1&solicitud=abc',
        'seniat://app/certificado?otro=1',
        'seniat://app/certificado?rif=V1&rif=V2',
      ];
      for (final raw in rejected) {
        expect(certificateQrTarget(raw), isNull, reason: raw);
      }
    });
  });
}
