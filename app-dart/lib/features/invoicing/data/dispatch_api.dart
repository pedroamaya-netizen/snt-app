import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/dispatch_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// [DispatchRepository] contra el core-facturador por el api-gateway, que
/// reescribe `/api/invoicing/dispatches/**` a `/api/v1/me/despachos/**`
/// (rutas en [DispatchPaths]).
class DispatchApi implements DispatchRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  DispatchApi(this._dio);

  final Dio _dio;

  /// Lo que puede traer un id: viene de una URL, asi que se valida antes.
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static const _invalidId = ValidationFailure(
    message: 'El documento no es válido.',
  );

  @override
  Future<Result<List<Dispatch>>> dispatches({
    DispatchType? type,
    DispatchStatus? status,
    DispatchBilling? billing,
  }) => _send<List<dynamic>, List<Dispatch>>(
    () => _dio.get<List<dynamic>>(
      DispatchPaths.dispatches,
      queryParameters: {
        'tipo': ?type?.code,
        'estado': ?status?.code,
        'facturacion': ?billing?.code,
      },
    ),
    DispatchDto.dispatches,
  );

  @override
  Future<Result<Dispatch>> dispatch(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, Dispatch>(
      () => _dio.get<Map<String, dynamic>>(DispatchPaths.dispatch(id)),
      DispatchDto.dispatch,
    );
  }

  @override
  Future<Result<String>> dispatchXml(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<String, String>(
      () => _dio.get<String>(
        '${DispatchPaths.dispatch(id)}/xml',
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'application/xml'},
        ),
      ),
      (xml) => xml,
    );
  }

  @override
  Future<Result<Dispatch>> issue(
    DispatchRequest request, {
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    final invoiceId = request.invoiceId;
    if (invoiceId != null && !_validId.hasMatch(invoiceId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, Dispatch>(
      () => _dio.post<Map<String, dynamic>>(
        DispatchPaths.dispatches,
        data: DispatchDto.requestBody(request, authorization),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      DispatchDto.dispatch,
      signing: true,
    );
  }

  @override
  Future<Result<Dispatch>> registerInvoice(
    String guideId, {
    required String invoiceId,
  }) {
    if (!_validId.hasMatch(guideId) || !_validId.hasMatch(invoiceId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, Dispatch>(
      () => _dio.post<Map<String, dynamic>>(
        '${DispatchPaths.dispatch(guideId)}/invoice',
        data: {'facturaId': invoiceId},
      ),
      DispatchDto.dispatch,
    );
  }

  @override
  Future<Result<Dispatch>> markDelivered(String guideId) {
    if (!_validId.hasMatch(guideId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, Dispatch>(
      () => _dio.post<Map<String, dynamic>>(
        '${DispatchPaths.dispatch(guideId)}/delivery',
      ),
      DispatchDto.dispatch,
    );
  }

  @override
  Future<Result<Dispatch>> voidDispatch(String id, {required String reason}) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, Dispatch>(
      () => _dio.post<Map<String, dynamic>>(
        '${DispatchPaths.dispatch(id)}/void',
        data: {'motivo': reason},
      ),
      DispatchDto.dispatch,
    );
  }

  @override
  Future<Result<InvoiceDeliveries>> invoiceDeliveries(String invoiceId) {
    if (!_validId.hasMatch(invoiceId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, InvoiceDeliveries>(
      () => _dio.get<Map<String, dynamic>>(
        DispatchPaths.invoiceDeliveries(invoiceId),
      ),
      DispatchDto.deliveries,
    );
  }

  Future<Result<T>> _send<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse, {
    bool signing = false,
  }) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(
        dispatchFailure(
          signing ? facturadorSigningFailure(e) : facturadorFailure(e),
        ),
      );
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // Un campo ausente o de otro tipo salta como TypeError al castear.
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}

/// [failure] con el texto de la app para los `codigo` de los despachos
/// ([dispatchErrorText]). Los de la clave de firma conservan su `detail` y
/// su detalle (intentos, bloqueo).
Failure dispatchFailure(Failure failure) {
  final code = failure.code;
  if (code == null) return failure;
  final message = dispatchErrorText(code, failure.message);
  if (message == failure.message) return failure;
  return switch (failure) {
    ValidationFailure(:final fieldErrors) => ValidationFailure(
      message: message,
      fieldErrors: fieldErrors,
      cause: failure.cause,
      code: code,
    ),
    NotFoundFailure() => NotFoundFailure(
      message: message,
      cause: failure.cause,
      code: code,
    ),
    _ => failure,
  };
}

/// Las rutas del gateway para los despachos; a la derecha, la ruta real del
/// core-facturador.
abstract final class DispatchPaths {
  /// `GET ?tipo=&estado=&facturacion=` y `POST` →
  /// `/api/v1/me/despachos`.
  static const dispatches = '/api/invoicing/dispatches';

  /// `GET` → `/api/v1/me/despachos/{id}` (y `/xml`, `/invoice` →
  /// `/factura`, `/delivery` → `/entrega`, `/void` → `/anulacion`; esta
  /// ultima es la ruta propuesta al gateway, sin desplegar al 15/12).
  static String dispatch(String id) => '$dispatches/${Uri.encodeComponent(id)}';

  /// `GET` → `/api/v1/me/documentos/{id}/despachos`.
  static String invoiceDeliveries(String invoiceId) =>
      '/api/invoicing/documents/${Uri.encodeComponent(invoiceId)}/dispatches';
}
