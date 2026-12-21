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
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/domain/other_addresses_repository.dart';

/// Otras direcciones reales (`addresses/me/others`, B-30).
///
/// La lista sale de `GET addresses/me`, que ya devolvia todas las filas: se
/// quita la fiscal. Los rechazos se reconocen por `code`, nunca por el
/// texto, y se muestran con textos de la app (el servicio responde sin
/// acentos). Tras cada escritura se descarta el perfil cacheado: renuevan el
/// certificado electronico, igual que el domicilio fiscal.
class ApiOtherAddressesRepository implements OtherAddressesRepository {
  /// Crea el repositorio.
  const ApiOtherAddressesRepository(this._api, this._profile, this._catalogs);

  final TaxpayerUpdateApi _api;
  final TaxpayerProfileSource _profile;
  final AddressCatalogRepository _catalogs;

  /// `ADDRESS_DUPLICATED`. Es el texto del diseno.
  static const duplicatedMessage = 'Esta dirección ya está registrada.';

  /// `TAXPAYER_OTHER_ADDRESS_NOT_FOUND`.
  static const notFoundMessage =
      'Esa dirección ya no está registrada. Actualizamos la lista.';

  /// `TAXPAYER_OTHER_ADDRESS_FISCAL_PROTECTED`.
  static const fiscalProtectedMessage =
      'Esa es tu dirección fiscal: se cambia con «Actualizar domicilio '
      'fiscal».';

  /// `TAXPAYER_OTHER_ADDRESS_TYPE_NOT_MANAGED`.
  static const typeNotManagedMessage =
      'Esa dirección no se puede modificar desde la app.';

  /// `TAXPAYER_OTHER_ADDRESS_TYPE_INVALID`.
  static const typeInvalidMessage = 'Elige un tipo de dirección de la lista.';

  /// Rotulo de una fila sin tipo ni descripcion.
  static const untypedLabel = 'Dirección';

  @override
  Future<Result<List<OtherAddress>>> otherAddresses() async {
    final List<TaxpayerAddressDto> rows;
    switch (await _read()) {
      case Error(:final failure):
        return Error(failure);
      case Success(:final value):
        // Sin `id` no se puede editar, borrar ni usar como clave: no se
        // muestra. El padron siempre lo manda.
        rows = [
          for (final row in value)
            if (!row.fiscal && row.id != null) row,
        ];
    }
    if (rows.isEmpty) return const Success(<OtherAddress>[]);

    // Sin el texto de un tipo no se muestra una direccion a medias: el fallo
    // se ofrece reintentar, como el domicilio fiscal.
    final (roads, buildings, premises, sectors) = await (
      _catalogs.roadTypes(),
      _catalogs.buildingTypes(),
      _catalogs.premisesTypes(),
      _catalogs.sectorTypes(),
    ).wait;
    for (final result in [roads, buildings, premises, sectors]) {
      if (result case Error(:final failure)) return Error(failure);
    }
    List<CatalogOption> options(Result<List<CatalogOption>> result) =>
        result.valueOrNull ?? const [];
    final types = (
      roads: options(roads),
      buildings: options(buildings),
      premises: options(premises),
      sectors: options(sectors),
    );

    // El padron no guarda etiquetas: el rotulo es el tipo, numerado desde el
    // segundo de los repetidos («Sucursal comercial 2»).
    final seen = <String, int>{};
    return Success(
      List.unmodifiable([
        for (final row in rows)
          () {
            final type = OtherAddressType.fromCode(row.addressType?.code);
            final base =
                type?.label ??
                _sentenceCase(row.addressType?.description) ??
                untypedLabel;
            final count = seen[base] = (seen[base] ?? 0) + 1;
            return OtherAddress(
              id: row.id!,
              type: type,
              label: count == 1 ? base : '$base $count',
              address: row.toFiscalAddress(types: types),
            );
          }(),
      ]),
    );
  }

  @override
  Future<OtherAddressReply> add(
    OtherAddressType type,
    FiscalAddress address,
  ) async {
    final location = address.toLocationRequest();
    if (location == null) return _incomplete;
    return _write(
      () => _api.addOtherAddress(
        OtherAddressRequestDto(addressTypeCode: type.code, location: location),
      ),
    );
  }

  @override
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  ) async {
    if (address.toLocationRequest() == null) return _incomplete;

    // Es un reemplazo: lo que la app no edita, como la pagina web, se lee de
    // la fila y se reenvia. Sin esa lectura no se escribe a ciegas.
    final TaxpayerAddressDto? current;
    switch (await _read()) {
      case Error(:final failure):
        return OtherAddressFailed(failure);
      case Success(:final value):
        current = value.where((row) => row.id == id).firstOrNull;
    }
    if (current == null) {
      return const OtherAddressRejected(
        OtherAddressRejection.notFound,
        notFoundMessage,
      );
    }

    return _write(
      () => _api.replaceOtherAddress(
        id,
        OtherAddressRequestDto(
          addressTypeCode: type.code,
          location: address.toLocationRequest(
            webPage: current?.webPage,
            version: current?.version,
          )!,
        ),
      ),
    );
  }

  @override
  Future<OtherAddressReply> remove(int id) =>
      _write(() => _api.removeOtherAddress(id));

  static const _incomplete = OtherAddressFailed(
    ValidationFailure(
      message: ApiTaxpayerUpdateRepository.incompleteAddressMessage,
    ),
  );

  Future<Result<List<TaxpayerAddressDto>>> _read() async {
    try {
      return Success(await _api.addresses());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: ApiTaxpayerUpdateRepository.unexpectedResponseMessage,
          cause: (error, stackTrace),
        ),
      );
    }
  }

  Future<OtherAddressReply> _write(Future<void> Function() request) async {
    try {
      await request();
    } on DioException catch (exception) {
      return _replyFor(exception);
    } on Object catch (error, stackTrace) {
      // Pudo haberse escrito aunque la respuesta no se entienda.
      _profile.invalidate();
      return OtherAddressFailed(
        UnknownFailure(
          message: ApiTaxpayerUpdateRepository.unexpectedResponseMessage,
          cause: (error, stackTrace),
        ),
      );
    }
    _profile.invalidate();
    return const OtherAddressDone();
  }

  /// Primero el `code` de B-30; despues los del domicilio fiscal, que
  /// aplican igual (mismas reglas de quien puede modificar); y por ultimo el
  /// estado.
  static OtherAddressReply _replyFor(DioException exception) {
    final general = failureFrom(exception);
    final rejection = switch (general.code) {
      'ADDRESS_DUPLICATED' => (
        OtherAddressRejection.duplicated,
        duplicatedMessage,
      ),
      'TAXPAYER_OTHER_ADDRESS_NOT_FOUND' => (
        OtherAddressRejection.notFound,
        notFoundMessage,
      ),
      'TAXPAYER_OTHER_ADDRESS_FISCAL_PROTECTED' => (
        OtherAddressRejection.fiscalProtected,
        fiscalProtectedMessage,
      ),
      'TAXPAYER_OTHER_ADDRESS_TYPE_NOT_MANAGED' => (
        OtherAddressRejection.typeNotManaged,
        typeNotManagedMessage,
      ),
      'TAXPAYER_OTHER_ADDRESS_TYPE_INVALID' => (
        OtherAddressRejection.typeInvalid,
        typeInvalidMessage,
      ),
      _ => null,
    };
    if (rejection case (final reason, final message)) {
      return OtherAddressRejected(reason, message);
    }

    return OtherAddressFailed(switch ((
      general.code,
      exception.response?.statusCode,
    )) {
      ('TAXPAYER_ADDRESS_SIGNER_UNKNOWN', _) => UnauthorizedFailure(
        message: ApiTaxpayerUpdateRepository.signerUnknownMessage,
        cause: exception,
      ),
      ('TAXPAYER_ADDRESS_UPDATE_FORBIDDEN', _) ||
      (_, 403) => UnauthorizedFailure(
        message: ApiTaxpayerUpdateRepository.forbiddenMessage,
        cause: exception,
      ),
      (_, 400) => ValidationFailure(
        message: ApiTaxpayerUpdateRepository.incompleteAddressMessage,
        cause: exception,
      ),
      _ => general,
    });
  }

  static String? _sentenceCase(String? text) {
    final trimmed = text?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }
}

/// Otras direcciones en memoria, para `USE_FAKE_AUTH`: el token falso no
/// existe en dev. Arranca vacia, como el diseno.
class DemoOtherAddressesRepository implements OtherAddressesRepository {
  /// Crea el repositorio vacio.
  DemoOtherAddressesRepository();

  final _items = <OtherAddress>[];
  var _nextId = 1;

  @override
  Future<Result<List<OtherAddress>>> otherAddresses() async =>
      Success(List.unmodifiable(_items));

  @override
  Future<OtherAddressReply> add(
    OtherAddressType type,
    FiscalAddress address,
  ) async {
    _items.add(
      OtherAddress(
        id: _nextId++,
        type: type,
        label: type.label,
        address: address,
      ),
    );
    return const OtherAddressDone();
  }

  @override
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  ) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      return const OtherAddressRejected(
        OtherAddressRejection.notFound,
        ApiOtherAddressesRepository.notFoundMessage,
      );
    }
    _items[index] = OtherAddress(
      id: id,
      type: type,
      label: type.label,
      address: address,
    );
    return const OtherAddressDone();
  }

  @override
  Future<OtherAddressReply> remove(int id) async {
    _items.removeWhere((item) => item.id == id);
    return const OtherAddressDone();
  }
}
