import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/islr_withholding_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/domain/islr_withholding_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Las rutas de la retencion de ISLR.
///
/// ⚠ **Propuestas, por acordar con el equipo del core** (C5): el core no
/// publica todavia la retencion de ISLR. Estan juntas aqui para cambiarlas
/// en un solo lugar.
abstract final class IslrWithholdingPaths {
  /// `POST` emite el comprobante.
  static const vouchers = '/api/invoicing/withholdings/islr';

  /// `GET` el estado del documento [id].
  static String document(String id) => '$vouchers/documents/$id';

  /// `GET ?concepto=&porcentaje=` el calculo del documento [id].
  static String calculation(String id) => '${document(id)}/calculation';
}

/// [IslrWithholdingRepository] contra el core por el api-gateway.
class IslrWithholdingApi implements IslrWithholdingRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  IslrWithholdingApi(this._dio);

  final Dio _dio;

  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');
  static final _validConcept = RegExp(r'^[A-Za-z0-9]{1,12}$');

  static const _invalidId = ValidationFailure(
    message: 'El documento no es válido.',
  );
  static const _invalidInput = ValidationFailure(
    message: 'El concepto o el porcentaje no son válidos.',
  );

  @override
  Future<Result<IslrWithholdingState?>> state(String documentId) async {
    if (!_validId.hasMatch(documentId)) return const Error(_invalidId);
    final result = await _send<Map<String, dynamic>, IslrWithholdingState?>(
      () => _dio.get<Map<String, dynamic>>(
        IslrWithholdingPaths.document(documentId),
      ),
      IslrWithholdingDto.state,
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<IslrCalculation>> calculate({
    required String documentId,
    required String concept,
    required int percentage,
  }) {
    if (!_validId.hasMatch(documentId)) {
      return Future.value(const Error(_invalidId));
    }
    if (!_validConcept.hasMatch(concept) || percentage <= 0) {
      return Future.value(const Error(_invalidInput));
    }
    return _send<Map<String, dynamic>, IslrCalculation>(
      () => _dio.get<Map<String, dynamic>>(
        IslrWithholdingPaths.calculation(documentId),
        queryParameters: {'concepto': concept, 'porcentaje': percentage},
      ),
      IslrWithholdingDto.calculation,
    );
  }

  @override
  Future<Result<IslrVoucher>> issue({
    required String documentId,
    required String concept,
    required int percentage,
    required int withheldCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validId.hasMatch(documentId)) {
      return Future.value(const Error(_invalidId));
    }
    if (!_validConcept.hasMatch(concept) || percentage <= 0) {
      return Future.value(const Error(_invalidInput));
    }
    return _send<Map<String, dynamic>, IslrVoucher>(
      () => _dio.post<Map<String, dynamic>>(
        IslrWithholdingPaths.vouchers,
        data: {
          'documentoId': documentId,
          'concepto': concept,
          'porcentaje': percentage,
          'retenido': withheldCents / 100,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      IslrWithholdingDto.voucher,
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
