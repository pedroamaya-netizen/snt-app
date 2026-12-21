import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/invoicing_module_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';

import '../../../support/fixtures.dart';

InvoicingModule _module(
  String path, [
  void Function(Map<String, dynamic> m)? tweak,
]) {
  final json = Map<String, dynamic>.from(fixture(path) as Map);
  tweak?.call(json);
  return InvoicingModuleDto.fromJson(json).toEntity();
}

void main() {
  group('InvoicingModuleDto', () {
    test('active module exposes the four actions and canIssue', () {
      final m = _module('invoicing/module_active.json');

      expect(m.certificateStatus, CertificateStatus.active);
      expect(m.certificateSerial, 'FE-2026-9C41D7E2');
      expect(
        m.certificateValidUntil,
        DateTime.parse('2027-09-01T10:00:00-04:00'),
      );
      expect(m.lockedUntil, isNull);
      expect(m.actions, {
        InvoicingAction.createProforma,
        InvoicingAction.viewIssued,
        InvoicingAction.viewReceived,
        InvoicingAction.viewCertificate,
      });
      expect(m.canIssue, isTrue);
    });

    test('module without certificate only allows generating it', () {
      final m = _module('invoicing/module_none.json');

      expect(m.certificateStatus, CertificateStatus.none);
      expect(m.actions, {InvoicingAction.generateCertificate});
      expect(m.canIssue, isFalse);
    });

    test('unknown action codes are dropped', () {
      final m = _module(
        'invoicing/module_active.json',
        (json) => json['accionesDisponibles'] = ['VER_EMITIDAS', 'VOLAR'],
      );

      expect(m.actions, {InvoicingAction.viewIssued});
    });

    test('lockedUntil in the future means locked', () {
      final m = _module(
        'invoicing/module_active.json',
        (json) => (json['certificado'] as Map)['bloqueadoHasta'] =
            '2026-11-20T10:00:00-04:00',
      );

      expect(m.isLocked(DateTime.parse('2026-11-16T10:00:00-04:00')), isTrue);
      expect(m.isLocked(DateTime.parse('2026-11-21T10:00:00-04:00')), isFalse);
    });

    test('tieneLogo (11/12) says whether to ask for the logo', () {
      expect(_module('invoicing/module_active.json').hasLogo, isNull);
      expect(
        _module(
          'invoicing/module_active.json',
          (m) => m['tieneLogo'] = true,
        ).hasLogo,
        isTrue,
      );
      expect(
        _module(
          'invoicing/module_active.json',
          (m) => m['tieneLogo'] = false,
        ).hasLogo,
        isFalse,
      );
    });

    test('condicionIva and especial (11/12) come from the padron', () {
      final before = _module('invoicing/module_active.json');
      final formal = _module(
        'invoicing/module_active.json',
        (m) => m
          ..['condicionIva'] = 'FORMAL'
          ..['especial'] = true,
      );
      final unknown = _module(
        'invoicing/module_active.json',
        (m) => m
          ..['condicionIva'] = null
          ..['especial'] = null,
      );

      expect(before.vatCondition, isNull);
      expect(before.special, isNull);
      expect(formal.vatCondition, IssuerVatCondition.formal);
      expect(formal.special, isTrue);
      expect(unknown.vatCondition, isNull);
      expect(unknown.special, isNull);
    });
  });
}
