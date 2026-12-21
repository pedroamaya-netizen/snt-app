import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_app_request_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_enrollment_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/certificate_request_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';

/// [CertificateRequestRepository] contra el facturador.
///
/// El alta va por el api-gateway (`POST /api/invoicing/certificate/requests`,
/// guia `docs/GUIA_INTEGRACION_MOVIL.md` del core) con el JWT del usuario: el
/// RIF sale del token. La solicitud del QR, en cambio, solo existe en el mock
/// local del prototipo web (`~/seniat/local-mock`).
///
/// Los errores llegan en `problem+json` con un `detail` en español: el mapeo
/// comun solo lee `message` (el `detail` del gateway viene en ingles), asi
/// que aca se toma el `detail` del facturador.
class CertificateRequestRepositoryImpl implements CertificateRequestRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion.
  CertificateRequestRepositoryImpl(this._dio);

  final Dio _dio;

  /// Lo que puede traer un id de solicitud: el QR lo pone en una URL que
  /// cualquiera puede armar, asi que se valida antes de llamar al servidor.
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static const _appRequests = '/api/v1/certificados/solicitudes-app';
  static const _applications = '/api/invoicing/certificate/requests';

  @override
  Future<Result<CertificateAppRequest>> fetch(String id) async {
    if (!_validId.hasMatch(id)) {
      return const Error(
        ValidationFailure(message: invalidCertificateQrMessage),
      );
    }
    return _send(
      () => _dio.get<Map<String, dynamic>>(
        '$_appRequests/${Uri.encodeComponent(id)}',
      ),
      (json) => CertificateAppRequestDto.fromJson(json).toEntity(),
    );
  }

  @override
  Future<Result<CertificateEnrollment>> apply(
    CertificateApplication application,
  ) => _send(
    () => _dio.post<Map<String, dynamic>>(
      _applications,
      data: applicationForm(application),
      // Sube la foto de la cedula: necesita mas que el limite general.
      options: Options(sendTimeout: kUploadSendTimeout),
    ),
    (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
  );

  @override
  Future<Result<CertificateEnrollment>> activateCompany() => _send(
    () => _dio.post<Map<String, dynamic>>(
      _applications,
      data: companyActivationForm(),
    ),
    (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
  );

  /// Cuerpo de la activacion de una empresa: solo la aceptacion de la
  /// custodia. El core arma el resto con el padron y la persona del token.
  @visibleForTesting
  static FormData companyActivationForm() => FormData.fromMap({
    'datos': MultipartFile.fromString(
      jsonEncode({'aceptaCustodia': true}),
      contentType: DioMediaType('application', 'json'),
    ),
  });

  /// Cuerpo multipart del alta, como lo pide el core: una parte `datos` en
  /// JSON (`pin`, `pinConfirmacion`, `aceptaCustodia` y, si hay llave del
  /// telefono, `csrDispositivo`; el RIF sale del token)
  /// y el archivo `cedula`, y nada mas. La confirmacion de la clave ya la
  /// valido la pantalla, asi que va igual a la clave. La solicitud va sin fe
  /// de vida (decision del 18-nov): no hay parte `feDeVida`.
  @visibleForTesting
  static FormData applicationForm(CertificateApplication application) =>
      FormData.fromMap({
        'datos': MultipartFile.fromString(
          jsonEncode({
            'pin': application.pin,
            'pinConfirmacion': application.pin,
            'aceptaCustodia': application.acceptsCustody,
            'csrDispositivo': ?application.deviceCsrPem,
          }),
          contentType: DioMediaType('application', 'json'),
        ),
        'cedula': MultipartFile.fromBytes(
          application.idDocument,
          filename: 'cedula.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      });

  Future<Result<T>> _send<T>(
    Future<Response<Map<String, dynamic>>> Function() request,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}
