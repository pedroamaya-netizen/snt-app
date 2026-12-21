import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/data/invoicing_access_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_logic.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'invoicing_access_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio del acceso a la facturacion.
@Riverpod(keepAlive: true)
InvoicingAccessRepository invoicingAccessRepository(Ref ref) =>
    InvoicingAccessRepositoryImpl(ref.watch(invoicingDioProvider));

/// El acceso de la persona a la facturacion de la empresa con la que entro,
/// o `null` si el core no lo publica.
///
/// - Se pide una vez por cuenta (`keepAlive`) y se vuelve a pedir si cambia
///   la cuenta o la sesion (un cambio de empresa no pasa por «sin sesion»).
/// - Sin reintento automatico: un fallo deja la app sin restricciones (ver
///   [invoicingCan]) y el core valida cada accion de todos modos.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class InvoicingAccessNotifier extends _$InvoicingAccessNotifier {
  @override
  Future<InvoicingAccess?> build() async {
    ref
      ..watch(invoicingAccountProvider)
      ..watch(sessionUsernameProvider);
    final result = await ref
        .watch(invoicingAccessRepositoryProvider)
        .myAccess();
    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Vuelve a leer el acceso (el representante pudo aprobarlo).
  void reload() => ref.invalidateSelf();

  /// Vuelve a pedir acceso tras un rechazo. Devuelve el fallo si no se pudo.
  Future<Failure?> requestAgain() async {
    final result = await ref
        .read(invoicingAccessRepositoryProvider)
        .requestAgain();
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        return null;
      case Error(:final failure):
        return failure;
    }
  }
}

/// `true` si la persona puede [permission] en la facturacion de la empresa.
///
/// Es comodidad de UX, no seguridad: el core responde 403 a quien no puede.
/// Por eso, sin dato (cargando, con error o con un core que no publica el
/// acceso) **no se restringe**: igual que la web, un boton que el core
/// rechazaria se explica con su mensaje; esconder de mas deja a una persona
/// sin poder trabajar por un fallo de red.
@riverpod
bool invoicingCan(Ref ref, InvoicingPermission permission) {
  final access = ref.watch(invoicingAccessProvider).asData?.value;
  return firstMissingPermission(access, [permission]) == null;
}
