import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/domain/other_addresses_repository.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'other_addresses_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod: hace I/O.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Otras direcciones de quien inicio sesion (B-30), para Domicilios.
///
/// Observa la identidad: con la sesion de una empresa son las de la
/// empresa, y al cambiar de perfil son otras.
///
/// Las escrituras devuelven la [OtherAddressReply] tal cual para que la
/// pantalla decida que decir, y recargan la lista cuando pudo cambiar: al
/// guardar, cuando la direccion ya no existia y cuando la respuesta no se
/// entendio (pudo haberse escrito). Ante un rechazo o un fallo de red no:
/// la lista sigue siendo la misma y recargarla podria cambiarla por un error.
@Riverpod(retry: _noAutoRetry)
class OtherAddressesNotifier extends _$OtherAddressesNotifier {
  /// Carga la lista.
  @override
  Future<List<OtherAddress>> build() async {
    ref.watch(sessionTaxpayerProvider);
    return switch (await _repository.otherAddresses()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  OtherAddressesRepository get _repository =>
      ref.read(otherAddressesRepositoryProvider);

  /// Registra una direccion de [type] en [address].
  Future<OtherAddressReply> add(
    OtherAddressType type,
    FiscalAddress address,
  ) => _write(_repository.add(type, address));

  /// Reemplaza la direccion [id] por [type] en [address].
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  ) => _write(_repository.replace(id, type, address));

  /// Borra la direccion [id].
  Future<OtherAddressReply> remove(int id) => _write(_repository.remove(id));

  Future<OtherAddressReply> _write(Future<OtherAddressReply> write) async {
    final reply = await write;
    final changed = switch (reply) {
      OtherAddressDone() => true,
      OtherAddressRejected(reason: OtherAddressRejection.notFound) => true,
      OtherAddressRejected() => false,
      OtherAddressFailed(:final failure) => failure is UnknownFailure,
    };
    if (changed && ref.mounted) ref.invalidateSelf();
    return reply;
  }
}
