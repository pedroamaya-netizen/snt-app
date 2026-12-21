import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_enrollment_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';

CertificateEnrollment _enrollment({
  RegistryReview? server,
  RegistryReview? device,
}) => CertificateEnrollment(
  taxId: 'V987088008',
  status: CertificateEnrollmentStatus.inProcess,
  customerId: 'srv-1',
  review: server,
  device: DeviceCertificate(
    status: CertificateEnrollmentStatus.inProcess,
    customerId: 'dev-1',
    review: device,
  ),
);

void main() {
  group('pendingLiveness', () {
    test('solo el registro del telefono lleva fe de vida', () {
      final e = _enrollment(
        server: const RegistryReview(liveness: RegistryLiveness.notRequired),
        device: const RegistryReview(liveness: RegistryLiveness.pending),
      );

      expect(e.pendingLiveness, [(RegistryUse.device, 'dev-1')]);
    });

    test('ya enviada no se vuelve a pedir', () {
      final e = _enrollment(
        server: const RegistryReview(liveness: RegistryLiveness.notRequired),
        device: const RegistryReview(liveness: RegistryLiveness.sent),
      );

      expect(e.pendingLiveness, isEmpty);
    });

    test('una rechazada se vuelve a pedir', () {
      final e = _enrollment(
        device: const RegistryReview(liveness: RegistryLiveness.rejected),
      );

      expect(e.pendingLiveness, [(RegistryUse.device, 'dev-1')]);
    });

    test('aunque el de facturacion diga pendiente, no se pide', () {
      final e = _enrollment(
        server: const RegistryReview(liveness: RegistryLiveness.pending),
        device: const RegistryReview(liveness: RegistryLiveness.validated),
      );

      expect(e.pendingLiveness, isEmpty);
    });
  });

  test('las observaciones de los dos registros salen sin repetir', () {
    const note = ReviewNote(
      name: 'Documento de identidad',
      isDocument: true,
      comment: 'se ve borroso',
    );
    final e = _enrollment(
      server: const RegistryReview(
        liveness: RegistryLiveness.sent,
        dataRequested: true,
        notes: [note],
      ),
      device: const RegistryReview(
        liveness: RegistryLiveness.sent,
        dataRequested: true,
        notes: [
          note,
          ReviewNote(name: 'Fecha de nacimiento', isDocument: false),
        ],
      ),
    );

    expect(e.dataRequested, isTrue);
    expect(e.notes.map((n) => n.name), [
      'Documento de identidad',
      'Fecha de nacimiento',
    ]);
  });

  test('el DTO lee la revision de cada registro', () {
    final e = CertificateEnrollmentDto.fromJson({
      'rif': 'V987088008',
      'estado': 'EN_TRAMITE',
      'customerId': 'srv-1',
      'revision': {
        'feDeVida': 'NO_REQUERIDA',
        'datosSolicitados': true,
        'observaciones': [
          {
            'tipo': 'DOCUMENTO',
            'nombre': 'Documento de identidad',
            'comentario': 'se ve borroso',
          },
          {'tipo': 'DATO', 'nombre': 'Nombre', 'comentario': ''},
        ],
        'revocacionSolicitada': false,
      },
      'dispositivo': {
        'estado': 'EN_TRAMITE',
        'customerId': 'dev-1',
        'revision': {'feDeVida': 'PENDIENTE', 'revocacionSolicitada': true},
      },
    }).toEntity();

    expect(e.review?.liveness, RegistryLiveness.notRequired);
    expect(e.notes.first.comment, 'se ve borroso');
    expect(e.notes.last.isDocument, isFalse);
    expect(e.notes.last.comment, isNull);
    expect(e.pendingLiveness, [(RegistryUse.device, 'dev-1')]);
    expect(e.revocationRequested, isTrue);
  });

  test('un estado de fe de vida desconocido no rompe', () {
    expect(
      reviewFromJson({'feDeVida': 'OTRO'})?.liveness,
      RegistryLiveness.unknown,
    );
    expect(reviewFromJson(null), isNull);
  });
}
