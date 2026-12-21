import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/liveness_simulated/domain/liveness_challenges.dart';

/// Resultado de `faceliveness/validate`, con los estados del SDK de Apacuana.
enum LivenessValidation {
  /// 200 `verified`.
  verified,

  /// 402 `waitingForScan`: la captura no ha llegado.
  waitingForScan,

  /// 406 `processing`: Apacuana la esta procesando.
  processing,

  /// 403 `rejected`.
  rejected,

  /// 408 `expired`.
  expired,
}

/// Cliente de la fe de vida con el contrato de `apacuana_sdk_core_dart` 0.3.2,
/// contra la Apacuana SIMULADA (`~/seniat/apacuana-mock`).
///
/// - `POST /services/api/register/init` `{verificationid, customerid}` →
///   `sessionid` del SDK (Bearer);
/// - `POST /services/api/faceliveness/create` → `sessionid` de la captura;
/// - `POST /mock/amplify/liveness/:sessionid`: los frames y los retos. En el
///   SDK real esto lo hace AWS Amplify dentro de la web de Apacuana; aqui es
///   una simulacion y NO es parte del contrato publico;
/// - `POST /services/api/faceliveness/validate` `{sessionid}`.
///
/// Las cabeceras `apacuana-api-key` y `apacuana-secret-key` las pone el
/// provider en el [Dio], como hace el SDK.
class ApacuanaLivenessClient {
  /// Crea el cliente.
  ApacuanaLivenessClient(this._dio, {required this.verificationId});

  final Dio _dio;

  /// `verificationId` del integrador (config del SDK).
  final String verificationId;

  static const _api = '/services/api';

  /// Abre una sesion de captura para el registro [customerId].
  Future<Result<String>> openSession(String customerId) async {
    try {
      final init = await _dio.post<Map<String, dynamic>>(
        '$_api/register/init',
        data: {'verificationid': verificationId, 'customerid': customerId},
      );
      final token = init.data?['sessionid'];
      if (token is! String || token.isEmpty) return _malformed();
      final created = await _dio.post<Map<String, dynamic>>(
        '$_api/faceliveness/create',
        data: const <String, Object>{},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final session = created.data?['sessionid'];
      if (session is! String || session.isEmpty) return _malformed();
      return Success(session);
    } on DioException catch (e) {
      return Error(_withApacuanaMessage(failureFrom(e), e));
    }
  }

  /// Envia los [frames] (JPEG) y los [challenges] de la sesion [sessionId].
  Future<Result<void>> upload(
    String sessionId,
    List<Uint8List> frames,
    List<ChallengeResult> challenges,
  ) async {
    try {
      final form = FormData.fromMap({
        'retos': jsonEncode([for (final c in challenges) c.toJson()]),
        for (var i = 0; i < frames.length; i++)
          'frame${i + 1}': MultipartFile.fromBytes(
            frames[i],
            filename: 'frame${i + 1}.jpg',
            contentType: DioMediaType('image', 'jpeg'),
          ),
      });
      await _dio.post<Map<String, dynamic>>(
        '/mock/amplify/liveness/${Uri.encodeComponent(sessionId)}',
        data: form,
      );
      return const Success(null);
    } on DioException catch (e) {
      return Error(_withApacuanaMessage(failureFrom(e), e));
    }
  }

  /// Valida la sesion [sessionId].
  ///
  /// El SDK traduce el codigo HTTP; aqui se lee el `code` del cuerpo de
  /// Apacuana, que dice lo mismo, porque el estado HTTP solo se interpreta en
  /// `error_mapper.dart` (regla del proyecto) y ahi 403 es "sesion expirada".
  Future<Result<LivenessValidation>> validate(String sessionId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '$_api/faceliveness/validate',
        data: {'sessionid': sessionId},
      );
      return const Success(LivenessValidation.verified);
    } on DioException catch (e) {
      final body = e.response?.data;
      final code = body is Map<String, dynamic> ? body['code'] : null;
      return switch (code) {
        'WAITING_FOR_SCAN' => const Success(LivenessValidation.waitingForScan),
        'PROCESSING' => const Success(LivenessValidation.processing),
        'LIVENESS_REJECTED' => const Success(LivenessValidation.rejected),
        'SESSION_EXPIRED' => const Success(LivenessValidation.expired),
        _ => Error(_withApacuanaMessage(failureFrom(e), e)),
      };
    }
  }

  static Result<String> _malformed() => const Error(
    UnknownFailure(message: 'Apacuana respondió sin la sesión esperada.'),
  );

  /// Apacuana manda su texto en `msg` (no en `message`, que es lo que lee el
  /// mapeo comun). Si viene, es el mejor texto para mostrar.
  static Failure _withApacuanaMessage(Failure failure, DioException e) {
    final body = e.response?.data;
    final msg = body is Map<String, dynamic> ? body['msg'] : null;
    if (msg is! String || msg.isEmpty) return failure;
    return switch (failure) {
      NetworkFailure() || ServerFailure() => failure,
      _ => UnknownFailure(message: msg, cause: e),
    };
  }
}
