import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/data/inscription_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

void main() {
  group('PreregistrationSearchDto.toEntity', () {
    test('inscrito: la respuesta real de vriverov en dev', () {
      final dto = PreregistrationSearchDto.fromJson(const {
        'puedeInscribir': false,
        'yaInscrito': true,
        'contribuyenteId': 32436195,
        'yaPreinscrito': false,
      });

      expect(
        dto.toEntity(),
        const RegistryStatus.registered(taxpayerId: 32436195),
      );
    });

    test('preinscrito trae expediente y situacion', () {
      const dto = PreregistrationSearchDto(
        yaPreinscrito: true,
        expedienteId: 77,
        situacionExpediente: '91',
      );

      expect(
        dto.toEntity(),
        const RegistryStatus.preregistered(fileId: 77, situation: '91'),
      );
    });

    test('inscrito y preinscrito a la vez gana el expediente', () {
      // Es el unico que trae donde escribir.
      const dto = PreregistrationSearchDto(
        yaInscrito: true,
        contribuyenteId: 1,
        yaPreinscrito: true,
        expedienteId: 2,
      );

      expect(dto.toEntity(), isA<PreregisteredTaxpayer>());
    });

    test('un flag sin su id no se toma por bueno', () {
      expect(
        const PreregistrationSearchDto(yaInscrito: true).toEntity(),
        const RegistryStatus.notFound(),
      );
    });

    test('puedeInscribir es notFound', () {
      expect(
        const PreregistrationSearchDto(puedeInscribir: true).toEntity(),
        const RegistryStatus.notFound(),
      );
    });
  });
}
