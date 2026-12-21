import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'rif_update_notifier.g.dart';

/// El asistente "Actualizar RIF": que se pide y el envio.
///
/// Es `autoDispose`: al cerrarse el asistente se descarta, asi el proximo
/// arranca limpio.
///
/// El envio usa la misma escritura del domicilio que el onboarding. Audita y
/// renueva el certificado, asi que reintentar escribe solo si no quedo
/// guardado.
@riverpod
class RifUpdateNotifier extends _$RifUpdateNotifier {
  /// Sin pedido.
  @override
  RifUpdate build() => const RifUpdate();

  /// Fija lo que se va a pedir al pasar a la confirmacion.
  void setRequest({FiscalAddress? address}) {
    if (state.isSubmitting) return;
    state = RifUpdate(address: address);
  }

  /// Escribe lo pedido que no este guardado. Devuelve el estado final.
  ///
  /// No hace nada si no hay nada pedido o si ya esta escribiendo. Si guardo
  /// algo, recarga el perfil y el domicilio: el repositorio ya descarto su
  /// cache de `profile/me`.
  Future<RifUpdate> submit() async {
    final request = state;
    if (request.isSubmitting || request.requested.isEmpty) return request;

    state = request.copyWith(isSubmitting: true);
    final repository = ref.read(profileAddressRepositoryProvider);
    var savedAny = false;

    for (final field in request.requested) {
      if (state.outcomeOf(field) is WriteSaved) continue;
      String? failure;
      try {
        final result = await switch (field) {
          RifUpdateField.address => repository.updateFiscalAddress(
            request.address!,
          ),
        };
        failure = result.failureOrNull?.message;
      } on Object {
        // El repositorio promete no lanzar. Si igual lo hace, el dato cuenta
        // como fallido: un `isSubmitting` que nunca vuelve a `false` deja a
        // la persona trabada en la confirmacion, sin poder salir.
        failure = const UnknownFailure().message;
      }
      // `ref.mounted`: un `ref` usado despues de descartado lanza.
      if (!ref.mounted) return request;

      final outcome = failure == null
          ? const WriteSaved()
          : WriteFailed(failure);
      state = switch (field) {
        RifUpdateField.address => state.copyWith(addressOutcome: outcome),
      };
      if (failure != null) break;
      savedAny = true;
    }

    state = state.copyWith(isSubmitting: false);
    if (savedAny) {
      ref
        ..invalidate(profileProvider)
        ..invalidate(fiscalAddressProvider);
    }
    return state;
  }
}
