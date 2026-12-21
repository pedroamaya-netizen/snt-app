import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/support/data/support_demo_source.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/support/domain/support_repository.dart';

/// Implementacion de demostracion de [SupportRepository]: las sugerencias
/// del asistente.
class DemoSupportRepository implements SupportRepository {
  /// Crea el repositorio.
  DemoSupportRepository({this.latency = const Duration(milliseconds: 400)});

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  @override
  Future<Result<List<AssistantPreset>>> assistantPresets(
    ActiveProfile profile,
  ) async {
    await Future<void>.delayed(latency);

    return switch (profile) {
      PersonalProfile() => const Success(SupportDemoSource.personalPresets),
      CompanyProfileSelection() => const Success(
        SupportDemoSource.companyPresets,
      ),
    };
  }
}
