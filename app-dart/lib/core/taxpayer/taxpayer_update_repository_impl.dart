import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_mapper.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';

/// Escrituras reales sobre el expediente propio.
///
/// La escritura del domicilio **reemplaza** lo que cubre: un campo que no
/// viaja se guarda vacio. Por eso lee antes la fila fiscal y reenvia lo que
/// la app no edita, como la pagina web. Si esa lectura falla no se escribe:
/// escribir a ciegas borraria esos datos sin que nadie lo pidiera.
///
/// Tras cada escritura exitosa se descarta el perfil cacheado de
/// [TaxpayerProfileSource]: Inicio y Perfil lo leen de ahi y ya no coincide
/// con el padron.
class ApiTaxpayerUpdateRepository implements TaxpayerUpdateRepository {
  /// Crea el repositorio.
  const ApiTaxpayerUpdateRepository(this._api, this._profile, this._catalogs);

  final TaxpayerUpdateApi _api;
  final TaxpayerProfileSource _profile;

  /// Traduce los codigos de tipo de la lectura. Es el mismo repositorio, con
  /// su cache, que despues llena los selectores del formulario.
  final AddressCatalogRepository _catalogs;

  /// 403 `TAXPAYER_ADDRESS_SIGNER_UNKNOWN`: el servidor no pudo saber quien
  /// hace el cambio (una cuenta antigua sin ese dato) y no escribe antes que
  /// auditar mal. No es un problema de permisos: no sirve pedirselo al
  /// titular.
  static const signerUnknownMessage =
      'No pudimos identificar quién hace el cambio, así que no se guardó. '
      'Comunícate con el SENIAT.';

  /// 403: la cuenta puede leer el expediente pero no escribirlo.
  ///
  /// Es el caso del autorizado por internet: el backend lo decidio asi a
  /// proposito, porque cambiar el domicilio fiscal mueve la dependencia a la
  /// que el contribuyente queda adscrito.
  static const forbiddenMessage =
      'Tu tipo de cuenta puede consultar estos datos, pero no modificarlos. '
      'Pide el cambio al titular o a su representante legal.';

  /// 404 al escribir la fila del domicilio: no hay domicilio fiscal.
  ///
  /// Desde backend `12887e1c` (develop, 2026-11-16) el `PUT` del titular
  /// crea la fila en vez de responder 404. Queda para un ambiente que todavia
  /// no tenga ese cambio.
  static const missingFiscalAddressMessage =
      'No encontramos tu domicilio fiscal en el padrón. Comunícate con el '
      'SENIAT para registrarlo.';

  /// 409: otro canal cambio la fila entre la lectura y la escritura.
  ///
  /// Dev no lo emite todavia —la lectura no trae `version`—, pero la
  /// documentacion lo describe y el cuerpo ya reenvia la huella si llega.
  /// El 409 de la ventana de 48 horas lleva su propio texto y sale como
  /// `RateLimitedFailure`: ver [_cooldownMessage].
  static const conflictMessage =
      'Tu domicilio cambió mientras lo editabas. Revisa los datos e intenta '
      'de nuevo.';

  /// 400 del domicilio: faltan los codigos geograficos.
  static const incompleteAddressMessage =
      'Faltan datos obligatorios del domicilio: estado, municipio, parroquia '
      'y ciudad.';

  /// Respuesta que no encaja con el contrato.
  static const unexpectedResponseMessage =
      'La respuesta del servidor no tiene el formato esperado.';

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async {
    final TaxpayerAddressDto? row;
    switch (await _read(_api.addresses)) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final value):
        row = _fiscal(value, (row) => row.fiscal);
    }
    if (row == null) return const Success(null);

    // Los cuatro a la vez: comparten la cache con el formulario, que los
    // pedira igual al abrirse. Sin el texto de un tipo no se muestra el
    // domicilio a medias: el fallo se ofrece reintentar.
    final (roads, buildings, premises, sectors) = await (
      _catalogs.roadTypes(),
      _catalogs.buildingTypes(),
      _catalogs.premisesTypes(),
      _catalogs.sectorTypes(),
    ).wait;
    final catalogs = [roads, buildings, premises, sectors];
    for (final result in catalogs) {
      if (result case Error(:final failure)) return Error(failure);
    }
    List<CatalogOption> options(Result<List<CatalogOption>> result) =>
        result.valueOrNull ?? const [];

    return Success(
      row.toFiscalAddress(
        types: (
          roads: options(roads),
          buildings: options(buildings),
          premises: options(premises),
          sectors: options(sectors),
        ),
      ),
    );
  }

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    if (address.toLocationRequest() == null) {
      return const Error(ValidationFailure(message: incompleteAddressMessage));
    }

    final TaxpayerAddressDto? current;
    switch (await _read(_api.addresses)) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final value):
        current = _fiscal(value, (row) => row.fiscal);
    }

    return _write(
      () => _api.updateFiscalAddress(
        address.toLocationRequest(
          webPage: current?.webPage,
          version: current?.version,
        )!,
      ),
      invalidMessage: incompleteAddressMessage,
      notFoundMessage: missingFiscalAddressMessage,
    );
  }

  /// La fila del domicilio fiscal, o `null` si el padron no tiene ninguna.
  static T? _fiscal<T>(List<T> rows, bool Function(T row) isFiscal) {
    for (final row in rows) {
      if (isFiscal(row)) return row;
    }
    return null;
  }

  /// Lectura previa a una escritura. Nunca lanza.
  Future<Result<List<T>>> _read<T>(Future<List<T>> Function() request) async {
    try {
      return Success(await request());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: unexpectedResponseMessage,
          cause: (error, stackTrace),
        ),
      );
    }
  }

  /// Ejecuta una escritura, descarta el perfil cacheado si sale bien y
  /// traduce el fallo. Nunca lanza.
  Future<Result<void>> _write(
    Future<Object?> Function() request, {
    required String invalidMessage,
    required String notFoundMessage,
  }) async {
    try {
      await request();
    } on DioException catch (exception) {
      return Error(
        _failureFor(
          exception,
          invalidMessage: invalidMessage,
          notFoundMessage: notFoundMessage,
        ),
      );
    } on Object catch (error, stackTrace) {
      // La escritura pudo haberse hecho aunque la respuesta no se entienda:
      // el perfil cacheado ya no es confiable.
      _profile.invalidate();
      return Error(
        UnknownFailure(
          message: unexpectedResponseMessage,
          cause: (error, stackTrace),
        ),
      );
    }

    _profile.invalidate();
    return const Success(null);
  }

  /// Reemplaza el mensaje del servidor donde no sirve para mostrarse.
  ///
  /// El servicio responde en español pero **sin acentos**, y en el 400 del
  /// domicilio repite la misma frase una vez por campo faltante (verificado
  /// contra dev el 2026-10-01). El resto —401, 5xx, red— queda como lo
  /// tradujo `ErrorInterceptor`.
  ///
  /// Primero decide el `code` de tax-payer (backend `f7264be4`, 2026-11-17);
  /// un codigo que no esta aca, o su ausencia, cae en el estado, como antes.
  Failure _failureFor(
    DioException exception, {
    required String invalidMessage,
    required String notFoundMessage,
  }) {
    final general = failureFrom(exception);
    final byCode = switch (general.code) {
      'TAXPAYER_UPDATE_COOLDOWN' => RateLimitedFailure(
        message: _cooldownMessage(exception) ?? general.message,
        cause: exception,
      ),
      'TAXPAYER_ADDRESS_SIGNER_UNKNOWN' => UnauthorizedFailure(
        message: signerUnknownMessage,
        cause: exception,
      ),
      'TAXPAYER_ADDRESS_UPDATE_FORBIDDEN' => UnauthorizedFailure(
        message: forbiddenMessage,
        cause: exception,
      ),
      'TAXPAYER_ADDRESS_NOT_FOUND' => ValidationFailure(
        message: notFoundMessage,
        cause: exception,
      ),
      _ => null,
    };
    if (byCode != null) return byCode;
    return switch (exception.response?.statusCode) {
      400 => ValidationFailure(message: invalidMessage, cause: exception),
      403 => UnauthorizedFailure(message: forbiddenMessage, cause: exception),
      404 => ValidationFailure(message: notFoundMessage, cause: exception),
      // La ventana de 48 h es una espera que pone el servidor: reintentar
      // no sirve hasta la fecha del texto. Por eso va como
      // [RateLimitedFailure], que es lo que mira quien tiene que ofrecer
      // otra salida («Recuperar mis datos»).
      409 => switch (_cooldownMessage(exception)) {
        final String message => RateLimitedFailure(
          message: message,
          cause: exception,
        ),
        null => ValidationFailure(message: conflictMessage, cause: exception),
      },
      _ => failureFrom(exception),
    };
  }

  /// El texto del 409 de la ventana de 48 horas, que tax-payer aplica desde
  /// 2026-11-06 a toda actualizacion del expediente. Se reconoce por
  /// `retryAvailableAt`, y su texto ya trae la fecha a partir de la cual se
  /// puede reintentar. `null` si el 409 es otro.
  static String? _cooldownMessage(DioException exception) {
    final data = exception.response?.data;
    if (data is! Map<String, dynamic>) return null;
    if (data['retryAvailableAt'] == null) return null;
    final message = data['message'];
    return message is String && message.trim().isNotEmpty ? message : null;
  }
}

/// Escrituras de demo: no llaman a ningun servidor.
///
/// Las usan los caminos que no tienen una sesion real del contribuyente —"soy
/// nuevo", el que llega desde el panel de una empresa y `USE_FAKE_AUTH`—.
/// Mandar ahi una escritura `me` saldria con un token que el backend rechaza,
/// o peor, con el de otra persona.
class DemoTaxpayerUpdateRepository implements TaxpayerUpdateRepository {
  /// Crea el repositorio con [latency] simulada.
  const DemoTaxpayerUpdateRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Demora simulada de la red.
  final Duration latency;

  /// Domicilio de la demo.
  ///
  /// Con codigos reales de dev (verificados el 2026-10-07): los catalogos no
  /// tienen demo, y un codigo inventado dejaria el selector vacio al editar.
  static const demoAddress = FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '03', label: 'LA CANDELARIA'),
    city: CatalogOption(code: '001', label: 'CARACAS'),
    postalZone: CatalogOption(code: '1010', label: '1010'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'LA CANDELARIA',
    roadType: CatalogOption(code: '02', label: 'AVENIDA'),
    roadName: 'URDANETA',
    buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
    buildingName: 'TORRE SUR',
    premisesType: CatalogOption(code: '03', label: 'OFICINA'),
    premisesName: 'PISO 4, OFICINA 4-B',
    reference: 'FRENTE A LA PLAZA LA CANDELARIA',
  );

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async {
    await _ok();
    return const Success(demoAddress);
  }

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) => _ok();

  Future<Result<void>> _ok() async {
    // Sin latencia no se crea timer: en el reloj falso de un test de widgets
    // un `Future.delayed(Duration.zero)` que nadie bombea no termina nunca.
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return const Success(null);
  }
}
