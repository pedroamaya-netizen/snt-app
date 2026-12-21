import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'invoicing_module_cache.g.dart';

/// Cuanto vale una lectura del modulo antes de volver a pedirlo.
///
/// Corto a proposito: alcanza para que el inicio, la hoja de firma y el
/// asistente que se abre enseguida compartan una sola lectura, y no tanto
/// como para que un cambio hecho en otro lado (la web, el ente
/// certificador) tarde en verse.
const invoicingModuleTtl = Duration(seconds: 30);

/// Una lectura compartida y corta de `GET /api/invoicing/module`.
///
/// El inicio, el asistente, la nota, la pantalla del certificado y el modo
/// de firma (`hasDeviceCertificate`) leen el mismo modulo; sin esto cada uno
/// lo pedia por su cuenta, varias veces al abrir una pantalla.
///
/// - Las lecturas simultaneas comparten la misma peticion.
/// - Un resultado bueno se reusa durante [ttl], contado desde que llego.
/// - Un fallo **no** se guarda: el siguiente que lea vuelve a pedirlo, asi
///   que «Reintentar» siempre va a la red.
/// - [invalidate] lo descarta. Se llama cuando el modulo cambia de verdad:
///   al pedir el certificado, al sincronizarlo (tambien tras revocar) y
///   cuando el core rechaza la firma por el modo del telefono.
///
/// No es un provider asincrono a proposito: un `AsyncNotifier` con
/// `keepAlive` no puede vencer mientras alguien lo escucha (el inicio queda
/// montado), e invalidarlo reconstruiria en cascada pantallas con estado
/// (el asistente a mitad de una factura).
class InvoicingModuleCache {
  /// Crea la cache sobre la funcion que lee el modulo. `now` y [ttl] los
  /// fijan los tests.
  InvoicingModuleCache(
    this._load, {
    DateTime Function()? now,
    this.ttl = invoicingModuleTtl,
  }) : _now = now ?? DateTime.now;

  final Future<Result<InvoicingModule>> Function() _load;
  final DateTime Function() _now;

  /// Cuanto se reusa un resultado bueno.
  final Duration ttl;

  Future<Result<InvoicingModule>>? _current;

  /// Cuando llego el resultado guardado; `null` mientras la peticion sigue
  /// en vuelo.
  DateTime? _loadedAt;

  /// Cambia con cada [invalidate]: una respuesta vieja que llega despues no
  /// pisa lo nuevo.
  int _generation = 0;

  /// El modulo: el guardado si sigue vigente o en vuelo, o uno nuevo.
  Future<Result<InvoicingModule>> read() {
    final current = _current;
    final loadedAt = _loadedAt;
    if (current != null &&
        (loadedAt == null || _now().difference(loadedAt) < ttl)) {
      return current;
    }
    return _current = _fetch(_generation);
  }

  /// Descarta lo guardado: la proxima lectura va a la red.
  void invalidate() {
    _generation++;
    _current = null;
    _loadedAt = null;
  }

  Future<Result<InvoicingModule>> _fetch(int generation) async {
    _loadedAt = null;
    Result<InvoicingModule> result;
    try {
      result = await _load();
    } on Object catch (error) {
      result = Error(UnknownFailure(cause: error));
    }
    if (generation == _generation) {
      switch (result) {
        case Success():
          _loadedAt = _now();
        case Error():
          _current = null;
      }
    }
    return result;
  }
}

/// La [InvoicingModuleCache] de la cuenta activa.
///
/// Observa la cuenta y el usuario de la sesion: un cambio de identidad o de
/// perfil arma una cache nueva y vacia. `keepAlive` para que la lectura
/// sobreviva entre pantallas, que es justo lo que se quiere compartir.
@Riverpod(keepAlive: true)
InvoicingModuleCache invoicingModuleCache(Ref ref) {
  ref
    ..watch(invoicingAccountProvider)
    ..watch(sessionUsernameProvider);
  return InvoicingModuleCache(
    ref.watch(fiscalDocumentsRepositoryProvider).module,
  );
}
