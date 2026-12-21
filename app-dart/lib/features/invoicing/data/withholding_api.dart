import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/withholding_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/domain/withholding_logic.dart';
import 'package:seniat/features/invoicing/domain/withholding_repository.dart';

/// [WithholdingRepository] contra el core-facturador por el api-gateway.
///
/// ⚠ **Rutas del gateway pendientes.** El core expone
/// `/api/v1/me/retenciones/**` y `/api/v1/me/libros/compras`, pero el
/// `RouteCatalog` del api-gateway (core-backend) todavia no tiene ninguna
/// ruta de retenciones ni del libro de compras. Las rutas de abajo siguen la
/// convencion de las demas (`/api/invoicing/...` en ingles, que el gateway
/// reescribe a `/api/v1/me/...`) y estan todas en [WithholdingPaths] para
/// cambiarlas en un solo lugar cuando el gateway las publique.
class WithholdingApi implements WithholdingRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  WithholdingApi(this._dio);

  final Dio _dio;

  /// Lo que puede traer un id: viene de una URL, asi que se valida antes.
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static final _validPeriod = RegExp(r'^\d{4}(0[1-9]|1[0-2])$');

  static const _invalidId = ValidationFailure(
    message: 'El comprobante no es válido.',
  );

  static const _invalidPeriod = ValidationFailure(
    message: 'El mes no es válido.',
  );

  @override
  Future<Result<List<WithholdingDocumentState>>> documentStates() =>
      _send<List<dynamic>, List<WithholdingDocumentState>>(
        () => _dio.get<List<dynamic>>(WithholdingPaths.documents),
        WithholdingDto.states,
      );

  @override
  Future<Result<WithholdingVoucher>> issue({
    required String documentId,
    required int? percentage,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validId.hasMatch(documentId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, WithholdingVoucher>(
      () => _dio.post<Map<String, dynamic>>(
        WithholdingPaths.vouchers,
        data: {
          'documentoId': documentId,
          'porcentaje': ?percentage,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      WithholdingDto.voucher,
      failureOf: facturadorSigningFailure,
    );
  }

  @override
  Future<Result<List<WithholdingVoucher>>> vouchers(WithholdingRole role) =>
      _send<List<dynamic>, List<WithholdingVoucher>>(
        () => _dio.get<List<dynamic>>(
          WithholdingPaths.vouchers,
          queryParameters: {'rol': role.code},
        ),
        WithholdingDto.vouchers,
      );

  @override
  Future<Result<WithholdingVoucher>> voucher(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, WithholdingVoucher>(
      () => _dio.get<Map<String, dynamic>>(WithholdingPaths.voucher(id)),
      WithholdingDto.voucher,
    );
  }

  @override
  Future<Result<String>> voucherXml(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<String, String>(
      () => _dio.get<String>(
        '${WithholdingPaths.voucher(id)}/xml',
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'application/xml'},
        ),
      ),
      (xml) => xml,
    );
  }

  @override
  Future<Result<WithholdingTxtFile>> form35Txt({
    required String period,
    Fortnight? fortnight,
  }) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    try {
      final response = await _dio.get<List<int>>(
        WithholdingPaths.txt,
        queryParameters: {'periodo': period, 'quincena': ?fortnight?.value},
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null) return const Error(UnknownFailure());
      return Success(
        WithholdingTxtFile(
          fileName:
              attachmentFileName(
                response.headers.value('content-disposition'),
              ) ??
              form35FallbackFileName(period, fortnight),
          bytes: Uint8List.fromList(data),
        ),
      );
    } on DioException catch (e) {
      return Error(facturadorFailure(withJsonBody(e)));
    }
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

/// Las rutas del gateway para los comprobantes de retencion y el libro de
/// compras. ⚠ Pendientes de publicar en el api-gateway (ver [WithholdingApi]):
/// a la derecha, la ruta real del core-facturador.
abstract final class WithholdingPaths {
  /// `GET` → `/api/v1/me/retenciones/documentos`.
  static const documents = '/api/invoicing/withholdings/documents';

  /// `GET ?rol=` y `POST` → `/api/v1/me/retenciones`.
  static const vouchers = '/api/invoicing/withholdings';

  /// `GET ?periodo=&quincena=` → `/api/v1/me/retenciones/txt`.
  static const txt = '/api/invoicing/withholdings/txt';

  /// `GET ?periodo=` → `/api/v1/me/libros/compras`.
  static const purchasesBook = '/api/invoicing/books/purchases';

  /// `GET` → `/api/v1/me/retenciones/{id}` (y `/xml`).
  static String voucher(String id) => '$vouchers/${Uri.encodeComponent(id)}';
}

/// El `filename` de un `Content-Disposition: attachment; filename="..."`,
/// o `null` si no viene. Se queda con el nombre sin ruta.
String? attachmentFileName(String? header) {
  if (header == null) return null;
  final match = RegExp('filename="?([^";]+)"?').firstMatch(header);
  final name = match?.group(1)?.trim();
  if (name == null || name.isEmpty) return null;
  return name.split(RegExp(r'[\\/]')).last;
}

/// [e] con el cuerpo de error ya decodificado: una peticion de bytes recibe
/// tambien el `problem+json` como bytes, y [facturadorFailure] solo lee
/// mapas. Si no es JSON, se devuelve [e] tal cual.
DioException withJsonBody(DioException e) {
  final response = e.response;
  final data = response?.data;
  if (response == null || data is! List<int>) return e;
  try {
    final decoded = jsonDecode(utf8.decode(data));
    if (decoded is! Map<String, dynamic>) return e;
    return e.copyWith(
      response: Response<dynamic>(
        requestOptions: response.requestOptions,
        statusCode: response.statusCode,
        headers: response.headers,
        data: decoded,
      ),
    );
  } on FormatException {
    return e;
  }
}
