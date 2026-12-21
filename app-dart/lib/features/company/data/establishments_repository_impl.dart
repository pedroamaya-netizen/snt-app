import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_dtos.dart';
import 'package:seniat/features/company/data/company_branches_api.dart';
import 'package:seniat/features/company/data/establishment_mapper.dart';
import 'package:seniat/features/company/data/new_branch_request_dto.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/establishments_repository.dart';

/// [EstablishmentsRepository] sobre `GET /api/taxpayers/addresses/me`.
///
/// Esa ruta devuelve **todas** las direcciones del padron, no solo el
/// domicilio fiscal: la sede (tipo `00`) y las sucursales (tipo `02`). Es la
/// misma lectura que usa el domicilio del Perfil, con los mismos catalogos
/// para traducir los tipos de via, edificacion, local y sector.
class ApiEstablishmentsRepository implements EstablishmentsRepository {
  /// Crea el repositorio.
  const ApiEstablishmentsRepository(this._api, this._catalogs, this._branches);

  final TaxpayerUpdateApi _api;

  /// El alta de sucursales.
  final CompanyBranchesApi _branches;

  /// Traduce los codigos de tipo. Comparte la cache con el formulario del
  /// domicilio.
  final AddressCatalogRepository _catalogs;

  /// Respuesta que no encaja con el contrato.
  static const unexpectedResponseMessage =
      'La respuesta del servidor no tiene el formato esperado.';

  /// 403 del alta: la cuenta no es la de la empresa ni su representante
  /// legal. El texto del servicio habla de las «tareas» de la empresa.
  static const forbiddenBranchMessage =
      'Tu tipo de cuenta no puede agregar sucursales. Pídeselo a la cuenta '
      'de la empresa o a su representante legal.';

  /// El alta no dio respuesta: pudo quedar registrada. El servidor rechaza
  /// una sucursal repetida, asi que reintentar no la duplica.
  static const unconfirmedBranchMessage =
      'No pudimos confirmar si la sucursal quedó registrada. Revisa la lista '
      'de establecimientos antes de intentarlo de nuevo.';

  /// Un 5xx sin texto del servicio.
  static const branchServerMessage =
      'No pudimos registrar la sucursal. Intenta de nuevo más tarde.';

  /// Cuanto se espera la respuesta del alta: el servicio puede tardar hasta
  /// 30 s y el gateway corta a los 35.
  static const addBranchTimeout = Duration(seconds: 40);

  @override
  Future<Result<List<Establishment>>> establishments() async {
    final List<TaxpayerAddressDto> rows;
    try {
      rows = await _api.addresses();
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
    if (rows.isEmpty) return const Success(<Establishment>[]);

    // Sin el texto de un tipo no se muestra una direccion a medias: el fallo
    // se ofrece reintentar, como en el domicilio del Perfil.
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

    final establishments = [
      for (final (index, row) in rows.indexed)
        row.toEstablishment(types: types, fallbackId: 'row-$index'),
    ];
    // La sede primero; el resto, en el orden del padron (`id_direccion`).
    return Success(
      List.unmodifiable([
        ...establishments.where((e) => e.isMain),
        ...establishments.where((e) => !e.isMain),
      ]),
    );
  }

  @override
  Future<Result<void>> addBranch(
    FiscalAddress address, {
    String? phoneDigits,
  }) async {
    try {
      await _branches.addBranch(
        NewBranchRequestDto.from(address, phoneDigits: phoneDigits),
        Options(receiveTimeout: addBranchTimeout),
      );
      return const Success(null);
    } on DioException catch (exception) {
      return Error(switch (failureFrom(exception)) {
        // El 401 ya cerro la sesion; aca solo llega el 403.
        UnauthorizedFailure() => const UnauthorizedFailure(
          message: forbiddenBranchMessage,
        ),
        NetworkFailure(:final cause) => NetworkFailure(
          message: unconfirmedBranchMessage,
          cause: cause,
        ),
        ServerFailure(:final statusCode, :final serverMessage, :final cause) =>
          ServerFailure(
            statusCode: statusCode,
            message: serverMessage ?? branchServerMessage,
            cause: cause,
          ),
        // 400 y 409 traen el texto del servicio: que falta, o que la
        // sucursal ya existe.
        final failure => failure,
      });
    }
  }
}

/// [EstablishmentsRepository] del modo `USE_FAKE_AUTH`: la sede y la
/// sucursal del prototipo, y las que se agreguen, en memoria.
///
/// Con el login falso no hay un token que el backend acepte.
class DemoEstablishmentsRepository implements EstablishmentsRepository {
  /// Crea el repositorio. [latency] simula la red; cero en los tests.
  DemoEstablishmentsRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada.
  final Duration latency;

  final _added = <Establishment>[];

  /// Los establecimientos del prototipo.
  static const demo = [
    Establishment(
      id: 'demo-main',
      name: 'Sede principal',
      isMain: true,
      kind: 'Principal',
      address:
          'AVENIDA LIBERTADOR, EDIFICIO TORRE PLAZA, PISO 8, CARACAS, '
          'DISTRITO CAPITAL',
    ),
    Establishment(
      id: 'demo-branch',
      name: 'Sucursal, Maracay',
      isMain: false,
      kind: 'Sucursal',
      address:
          'AVENIDA LAS DELICIAS, CENTRO COMERCIAL LA CUMBRE, LOCAL 4, '
          'MARACAY, ARAGUA',
      phone: '02435551234',
    ),
  ];

  @override
  Future<Result<List<Establishment>>> establishments() async {
    await Future<void>.delayed(latency);
    return Success(List.unmodifiable([...demo, ..._added]));
  }

  @override
  Future<Result<void>> addBranch(
    FiscalAddress address, {
    String? phoneDigits,
  }) async {
    await Future<void>.delayed(latency);
    final city = address.city?.label;
    final phone = phoneDigits?.trim() ?? '';
    final reference = address.reference.trim();
    _added.add(
      Establishment(
        id: 'demo-added-${_added.length}',
        name: city == null ? 'Sucursal' : 'Sucursal, $city',
        isMain: false,
        kind: 'Sucursal',
        address: address.oneLine,
        reference: reference.isEmpty ? null : reference,
        phone: phone.isEmpty ? null : phone,
      ),
    );
    return const Success(null);
  }
}
