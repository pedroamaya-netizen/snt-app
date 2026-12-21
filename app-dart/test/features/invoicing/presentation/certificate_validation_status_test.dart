import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_certificate_screen.dart';

void main() {
  CertificateStatus combined(
    CertificateStatus server,
    CertificateStatus device,
  ) => certificateValidationStatus(server: server, device: device);

  test('activo solo si los dos estan activos', () {
    expect(
      combined(CertificateStatus.active, CertificateStatus.active),
      CertificateStatus.active,
    );
    expect(
      combined(CertificateStatus.active, CertificateStatus.inProcess),
      CertificateStatus.inProcess,
    );
    expect(
      combined(CertificateStatus.inProcess, CertificateStatus.active),
      CertificateStatus.inProcess,
    );
  });

  test('un rechazo o una revocacion de cualquiera de los dos manda', () {
    expect(
      combined(CertificateStatus.active, CertificateStatus.rejected),
      CertificateStatus.rejected,
    );
    expect(
      combined(CertificateStatus.revoked, CertificateStatus.inProcess),
      CertificateStatus.revoked,
    );
    expect(
      combined(CertificateStatus.inProcess, CertificateStatus.expired),
      CertificateStatus.expired,
    );
  });

  test('sin ninguno no hay certificado', () {
    expect(
      combined(CertificateStatus.none, CertificateStatus.none),
      CertificateStatus.none,
    );
  });
}
