import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/support/data/support_demo_source.dart';
import 'package:seniat/features/support/data/support_repository_impl.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';

DemoSupportRepository _repository() =>
    DemoSupportRepository(latency: Duration.zero);

void main() {
  group('asistente', () {
    test('cada perfil recibe sus propias sugerencias', () async {
      final repository = _repository();

      final personal = (await repository.assistantPresets(
        const PersonalProfile(),
      ) as Success<List<AssistantPreset>>).value;
      final company = (await repository.assistantPresets(
        const CompanyProfileSelection('J-00000002-2'),
      ) as Success<List<AssistantPreset>>).value;

      expect(personal, isNot(company));
      expect(personal, SupportDemoSource.personalPresets);
      expect(company, SupportDemoSource.companyPresets);
    });

    test('las sugerencias personales no hablan de la empresa', () {
      // La v10 lo exige: preguntar "¿que tengo pendiente?" en el espacio
      // personal y recibir el IVA de una empresa es justo la confusion que la
      // separacion busca evitar.
      final answers = SupportDemoSource.personalPresets
          .map((p) => p.answer)
          .join(' ');

      expect(answers, isNot(contains('Inversiones Orinoco')));
      expect(answers, isNot(contains('IVA')));
    });

    test('la respuesta de reserva remite a un especialista', () {
      expect(SupportDemoSource.fallbackAnswer, contains('especialista'));
    });
  });
}
