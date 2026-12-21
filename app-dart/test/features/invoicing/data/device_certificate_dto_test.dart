import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/certificate_request_repository_impl.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_enrollment_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/invoicing_module_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';

import '../../../support/fixtures.dart';

void main() {
  group('CertificateEnrollmentDto dispositivo', () {
    test('parses the device certificate', () {
      final enrollment = CertificateEnrollmentDto.fromJson({
        'rif': 'J000000011',
        'estado': 'ACTIVO',
        'dispositivo': {
          'estado': 'ACTIVO',
          'customerId': 'c-2',
          'serie': 'FE-DEV-1',
          'validoDesde': '2026-11-18T10:00:00-04:00',
          'validoHasta': '2027-11-18T10:00:00-04:00',
          'huellaCertificado': 'AB:CD',
          'certificadoPem': '-----BEGIN CERTIFICATE-----\nX\n',
        },
      }).toEntity();

      final device = enrollment.device!;
      expect(device.status, CertificateEnrollmentStatus.active);
      expect(device.serial, 'FE-DEV-1');
      expect(device.customerId, 'c-2');
      expect(device.fingerprint, 'AB:CD');
      expect(device.validUntil, DateTime.parse('2027-11-18T10:00:00-04:00'));
      expect(device.hasActivePem, isTrue);
    });

    test('is null when the request had no CSR', () {
      final enrollment = CertificateEnrollmentDto.fromJson({
        'rif': 'J000000011',
        'estado': 'ACTIVO',
        'dispositivo': null,
      }).toEntity();

      expect(enrollment.device, isNull);
    });

    test('an in-process device certificate has nothing to store', () {
      final enrollment = CertificateEnrollmentDto.fromJson({
        'rif': 'J000000011',
        'estado': 'EN_TRAMITE',
        'dispositivo': {'estado': 'EN_TRAMITE', 'certificadoPem': 'PEM'},
      }).toEntity();

      expect(enrollment.device!.hasActivePem, isFalse);
    });
  });

  group('InvoicingModuleDto estados', () {
    InvoicingModule module(Map<String, Object?> cert) {
      final json = Map<String, dynamic>.from(
        fixture('invoicing/module_active.json') as Map,
      );
      json['certificado'] = {
        ...Map<String, dynamic>.from(json['certificado'] as Map),
        ...cert,
      };
      return InvoicingModuleDto.fromJson(json).toEntity();
    }

    test('parses estadoServidor and estadoDispositivo', () {
      final m = module({
        'estado': 'EN_TRAMITE',
        'estadoServidor': 'ACTIVO',
        'estadoDispositivo': 'EN_TRAMITE',
      });

      expect(m.certificateStatus, CertificateStatus.inProcess);
      expect(m.serverCertificateStatus, CertificateStatus.active);
      expect(m.deviceCertificateStatus, CertificateStatus.inProcess);
      expect(m.hasDeviceCertificate, isTrue);
    });

    test('without estadoDispositivo there is no device certificate', () {
      final m = module({'estadoDispositivo': null});

      expect(m.deviceCertificateStatus, isNull);
      expect(m.hasDeviceCertificate, isFalse);
    });
  });

  group('applicationForm csrDispositivo', () {
    Future<Map<String, dynamic>> datos(CertificateApplication a) async {
      final form = CertificateRequestRepositoryImpl.applicationForm(a);
      final text = await utf8.decodeStream(
        form.files.firstWhere((f) => f.key == 'datos').value.finalize(),
      );
      return jsonDecode(text) as Map<String, dynamic>;
    }

    final base = CertificateApplication(
      idDocument: Uint8List.fromList([1]),
      pin: 'Fact#2026x',
      acceptsCustody: true,
    );

    test('is sent when the application carries a CSR', () async {
      final json = await datos(base.withDeviceCsr('CSR-PEM'));

      expect(json['csrDispositivo'], 'CSR-PEM');
      expect(json['pin'], 'Fact#2026x');
    });

    test('is omitted without a CSR', () async {
      expect(await datos(base), isNot(contains('csrDispositivo')));
    });
  });
}
