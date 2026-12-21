import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/support/presentation/support_providers.dart';

part 'support_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Sugerencias del asistente para el perfil activo.
///
/// **Si observa el perfil**: la v10 exige que el asistente responda sobre el
/// contribuyente activo, no sobre la persona.
@Riverpod(retry: _noAutoRetry)
class AssistantPresetsNotifier extends _$AssistantPresetsNotifier {
  /// Carga las sugerencias del perfil activo.
  @override
  Future<List<AssistantPreset>> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(supportRepositoryProvider);

    return switch (await repository.assistantPresets(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
