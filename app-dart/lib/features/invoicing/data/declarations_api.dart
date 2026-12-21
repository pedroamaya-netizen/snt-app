import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/vat_declaration_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/declarations_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/igtf_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/domain/entities/vat_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_declaration.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// [DeclarationsRepository] contra el core, detras del api-gateway.
///
/// ⚠ **Propuesta, por acordar con el core.** Ni el core ni el gateway
/// publican hoy estas rutas; estan en [DeclarationPaths] para cambiarlas en
/// un solo lugar. Con 404 en la consulta la app oculta la presentacion.
class DeclarationsApi implements DeclarationsRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  DeclarationsApi(this._dio);

  final Dio _dio;

  static final _validPeriod = RegExp(r'^\d{4}(0[1-9]|1[0-2])$');

  static const _invalidPeriod = ValidationFailure(
    message: 'El mes no es válido.',
  );

  @override
  Future<Result<VatDeclarationState?>> vat(String period) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result = await _send<Map<String, dynamic>, VatDeclarationState?>(
      () => _dio.get<Map<String, dynamic>>(
        DeclarationPaths.vat,
        queryParameters: {'periodo': period},
      ),
      (body) => VatDeclarationDto.state(body, period),
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<VatDeclaration>> presentVat({
    required String period,
    required int amountCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _send<Map<String, dynamic>, VatDeclaration>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.vat,
        data: {
          'periodo': period,
          'montoAPagar': amountCents / 100,
          'sustitutiva': substitute,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      VatDeclarationDto.declarationOf,
      failureOf: facturadorSigningFailure,
    );
  }

  @override
  Future<Result<WithholdingDeclarationState?>> withholdings(
    String period,
    Fortnight fortnight,
  ) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result =
        await _send<Map<String, dynamic>, WithholdingDeclarationState?>(
          () => _dio.get<Map<String, dynamic>>(
            DeclarationPaths.withholdings,
            queryParameters: {'periodo': period, 'quincena': fortnight.value},
          ),
          (body) => VatDeclarationDto.withholdings(body, period, fortnight),
        );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<VatDeclaration>> presentWithholdings({
    required String period,
    required Fortnight fortnight,
    required int voucherCount,
    required int withheldCents,
    required bool substitute,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _send<Map<String, dynamic>, VatDeclaration>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.withholdings,
        data: {
          'periodo': period,
          'quincena': fortnight.value,
          'comprobantes': voucherCount,
          'montoRetenido': withheldCents / 100,
          'sustitutiva': substitute,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      VatDeclarationDto.declarationOf,
      failureOf: facturadorSigningFailure,
    );
  }

  @override
  Future<Result<DppDeclarationState?>> dpp(String period) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result = await _send<Map<String, dynamic>, DppDeclarationState?>(
      () => _dio.get<Map<String, dynamic>>(
        DeclarationPaths.dpp,
        queryParameters: {'periodo': period},
      ),
      (body) => VatDeclarationDto.dpp(body, period),
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<DppCalculation>> calculateDpp({
    required String period,
    required int employees,
    int? declaredSalariesCents,
  }) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _send<Map<String, dynamic>, DppCalculation>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.dppCalculation,
        data: {
          'periodo': period,
          'numeroEmpleados': employees,
          if (declaredSalariesCents != null)
            'sueldosDeclarados': declaredSalariesCents / 100,
        },
      ),
      VatDeclarationDto.dppCalculation,
    );
  }

  @override
  Future<Result<VatDeclaration>> presentDpp({
    required String period,
    required int employees,
    required int? declaredSalariesCents,
    required int taxCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _send<Map<String, dynamic>, VatDeclaration>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.dpp,
        data: {
          'periodo': period,
          'numeroEmpleados': employees,
          if (declaredSalariesCents != null)
            'sueldosDeclarados': declaredSalariesCents / 100,
          'impuesto': taxCents / 100,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      VatDeclarationDto.declarationOf,
      failureOf: facturadorSigningFailure,
    );
  }

  static final _validDraft = RegExp(r'^[A-Za-z0-9-]{1,64}$');
  static final _validCasilla = RegExp(r'^[A-Za-z0-9]{1,8}$');

  static const _invalidDraft = ValidationFailure(
    message: 'La declaración no es válida.',
  );

  @override
  Future<Result<List<IslrReturnOption>?>> islrReturnOptions() async {
    final result = await _send<Map<String, dynamic>, List<IslrReturnOption>?>(
      () => _dio.get<Map<String, dynamic>>(DeclarationPaths.islrOptions),
      VatDeclarationDto.islrReturnOptions,
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<IslrReturnDraft>> startIslrReturn({
    required int year,
    required IslrReturnForm form,
  }) => _send<Map<String, dynamic>, IslrReturnDraft>(
    () => _dio.post<Map<String, dynamic>>(
      DeclarationPaths.islr,
      data: {'ejercicio': year, 'forma': form.code},
    ),
    VatDeclarationDto.islrReturnDraft,
  );

  @override
  Future<Result<IslrReturnDraft>> saveIslrReturn({
    required String draftId,
    required Map<String, int> valuesCents,
  }) {
    if (!_validDraft.hasMatch(draftId) ||
        !valuesCents.keys.every(_validCasilla.hasMatch)) {
      return Future.value(const Error(_invalidDraft));
    }
    return _send<Map<String, dynamic>, IslrReturnDraft>(
      () => _dio.put<Map<String, dynamic>>(
        DeclarationPaths.islrItems(draftId),
        data: {
          'items': {
            for (final entry in valuesCents.entries)
              entry.key: entry.value / 100,
          },
        },
      ),
      VatDeclarationDto.islrReturnDraft,
    );
  }

  @override
  Future<Result<VatDeclaration>> presentIslrReturn({
    required String draftId,
    required int totalCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validDraft.hasMatch(draftId)) {
      return Future.value(const Error(_invalidDraft));
    }
    return _send<Map<String, dynamic>, VatDeclaration>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.islrRegister(draftId),
        data: {
          'totalAPagar': totalCents / 100,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      VatDeclarationDto.declarationOf,
      failureOf: facturadorSigningFailure,
    );
  }

  @override
  Future<Result<IgtfDeclarationState?>> igtf(
    String period,
    Fortnight fortnight,
  ) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result = await _send<Map<String, dynamic>, IgtfDeclarationState?>(
      () => _dio.get<Map<String, dynamic>>(
        DeclarationPaths.igtf,
        queryParameters: {'periodo': period, 'quincena': fortnight.value},
      ),
      (body) => VatDeclarationDto.igtf(body, period, fortnight),
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<VatDeclaration>> presentIgtf({
    required String period,
    required Fortnight fortnight,
    required int operations,
    required int taxCents,
    required bool supplement,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _send<Map<String, dynamic>, VatDeclaration>(
      () => _dio.post<Map<String, dynamic>>(
        DeclarationPaths.igtf,
        data: {
          'periodo': period,
          'quincena': fortnight.value,
          'cantidadOperaciones': operations,
          'impuesto': taxCents / 100,
          'complementaria': supplement,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      VatDeclarationDto.declarationOf,
      failureOf: facturadorSigningFailure,
    );
  }

  Future<Result<T>> _send<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse, {
    Failure Function(DioException e) failureOf = facturadorFailure,
  }) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(failureOf(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // Un campo ausente o de otro tipo salta como TypeError al castear.
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}

/// Las rutas de las declaraciones. ⚠ Propuestas: a la derecha, la ruta que
/// tendria el core-facturador.
abstract final class DeclarationPaths {
  /// `GET ?periodo=` (estado) y `POST` (presentar) →
  /// `/api/v1/me/declaraciones/iva`.
  static const vat = '/api/invoicing/declarations/vat';

  /// `GET ?periodo=&quincena=` (estado) y `POST` (presentar la forma 35) →
  /// `/api/v1/me/declaraciones/retenciones`. Solo agentes.
  static const withholdings = '/api/invoicing/declarations/withholdings';

  /// `GET ?periodo=&quincena=` (planilla) y `POST` (presentar la forma
  /// 99021) → `/api/v1/me/declaraciones/igtf`. Solo quien percibe IGTF.
  static const igtf = '/api/invoicing/declarations/igtf';

  /// `GET ?periodo=` (estado) y `POST` (presentar la forma 99019, aporte DPP)
  /// → `/api/v1/me/declaraciones/dpp`.
  static const dpp = '/api/invoicing/declarations/dpp';

  /// `GET` las declaraciones de renta que el core ofrece (ejercicio y forma).
  static const islrOptions = '/api/invoicing/declarations/islr/options';

  /// `POST` inicia (o retoma) una declaracion de renta → borrador.
  static const islr = '/api/invoicing/declarations/islr';

  /// `PUT` las casillas escritas del borrador [id] → borrador recalculado.
  static String islrItems(String id) => '$islr/$id/items';

  /// `POST` presenta el borrador [id] (firmado).
  static String islrRegister(String id) => '$islr/$id/register';

  /// `POST` el calculo del aporte DPP → `/api/v1/me/declaraciones/dpp/calculo`.
  static const dppCalculation = '/api/invoicing/declarations/dpp/calculation';
}
