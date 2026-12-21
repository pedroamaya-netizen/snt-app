import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_repository.dart';

/// [InvoiceLogoRepository] contra el facturador por el api-gateway
/// (`/api/invoicing/customization/logo`, con el JWT de la sesion).
///
/// - `GET` responde los bytes con su `Content-Type`; sin logo, 404.
/// - `PUT` es multipart con la parte `logo`. Un multipart no se puede volver
///   a mandar tal cual, asi que no lo reintenta el `RetryInterceptor`: ante
///   un 409 `CONFLICTO` (dos cambios a la vez) se arma otro y se reintenta
///   una vez.
/// - `DELETE` responde 204, tambien si no habia logo.
class InvoiceLogoRepositoryImpl implements InvoiceLogoRepository {
  /// Crea el repositorio sobre el cliente del facturador.
  InvoiceLogoRepositoryImpl(this._dio);

  final Dio _dio;

  /// La ruta del logo en el gateway.
  static const path = '/api/invoicing/customization/logo';

  @override
  Future<Result<InvoiceLogo?>> logo() async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) return const Success(null);
      final bytes = Uint8List.fromList(data);
      final header = response.headers.value(Headers.contentTypeHeader);
      return Success(
        InvoiceLogo(
          bytes: bytes,
          contentType:
              logoContentTypeOf(bytes) ?? header?.split(';').first ?? '',
        ),
      );
    } on DioException catch (e) {
      // Sin logo: el core responde 404 `LOGO_NO_CONFIGURADO`.
      if (e.response?.statusCode == 404) return const Success(null);
      return Error(facturadorFailure(_withJsonBody(e)));
    }
  }

  @override
  Future<Result<InvoiceLogo>> upload(Uint8List bytes) async {
    final first = await _put(bytes);
    final result = switch (first) {
      Error(:final failure) when failure.code == logoConflictCode => await _put(
        bytes,
      ),
      _ => first,
    };
    return switch (result) {
      Success(:final value) => Success(
        InvoiceLogo(bytes: bytes, contentType: value),
      ),
      Error(:final failure) => Error(failure),
    };
  }

  /// Un `PUT`; devuelve el tipo que reconocio el core (`tipo`).
  Future<Result<String>> _put(Uint8List bytes) async {
    final type = logoContentTypeOf(bytes) ?? 'image/png';
    final parts = type.split('/');
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: FormData.fromMap({
          'logo': MultipartFile.fromBytes(
            bytes,
            filename: logoFileName(type),
            contentType: DioMediaType(parts[0], parts[1]),
          ),
        }),
        options: Options(
          sendTimeout: kUploadSendTimeout,
          extra: {RetryInterceptor.noRetryFlag: true},
        ),
      );
      final tipo = response.data?['tipo'];
      return Success(tipo is String && tipo.isNotEmpty ? tipo : type);
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    }
  }

  @override
  Future<Result<void>> delete() async {
    try {
      await _dio.delete<void>(path);
      return const Success(null);
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    }
  }

  /// Con `ResponseType.bytes` el cuerpo del error tambien llega en bytes: se
  /// lee como JSON para que [facturadorFailure] encuentre `detail` y
  /// `codigo`.
  static DioException _withJsonBody(DioException e) {
    final response = e.response;
    final data = response?.data;
    if (response == null || data is! List<int>) return e;
    try {
      final json = jsonDecode(utf8.decode(data));
      return e.copyWith(
        response: Response<dynamic>(
          data: json,
          statusCode: response.statusCode,
          headers: response.headers,
          requestOptions: response.requestOptions,
        ),
      );
    } on FormatException {
      return e;
    }
  }
}
