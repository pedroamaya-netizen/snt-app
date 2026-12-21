import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/invoicing_access_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_repository.dart';

/// [InvoicingAccessRepository] contra el core (`/api/v1/accesos/mi-acceso`),
/// con el JWT de la sesion.
class InvoicingAccessRepositoryImpl implements InvoicingAccessRepository {
  /// Crea el repositorio sobre el cliente del facturador.
  InvoicingAccessRepositoryImpl(this._dio);

  final Dio _dio;

  /// La ruta de «mi acceso».
  static const path = '/api/v1/accesos/mi-acceso';

  @override
  Future<Result<InvoicingAccess?>> myAccess() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);
      final data = response.data;
      return Success(data == null ? null : InvoicingAccessDto.access(data));
    } on DioException catch (e) {
      // El core no publica el acceso: sin restricciones en la app.
      final status = e.response?.statusCode;
      if (status == 404 || status == 501) return const Success(null);
      return Error(facturadorFailure(e));
    }
  }

  @override
  Future<Result<InvoicingAccess>> requestAgain() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$path/solicitud',
        // Un POST repetido pediria acceso dos veces.
        options: Options(extra: {RetryInterceptor.noRetryFlag: true}),
      );
      final data = response.data;
      if (data == null) {
        return const Error(
          UnknownFailure(message: 'No pudimos enviar tu solicitud.'),
        );
      }
      return Success(InvoicingAccessDto.access(data));
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    }
  }
}
