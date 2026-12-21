import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/contingency_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/contingency_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// [ContingencyRepository] contra el facturador (`/api/v1/contingencias`).
///
/// El core real no tiene estos endpoints: viven en el mock local
/// (`local-mock`, seccion «Contingencia (A1)»). **La foto no se envia ni se
/// guarda**: el OCR es simulado y del archivo solo viajan `nombre`, `tamano`
/// y `sha256`.
///
/// Los errores `CONTINGENCIA_DUPLICADA`, `PIN_INVALIDO` y `PIN_BLOQUEADO`
/// salen como [ValidationFailure] con el `codigo` del facturador y un
/// [ContingencyErrorDetail] en `cause`.
class ContingencyApi implements ContingencyRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la llave.
  ContingencyApi(this._dio);

  final Dio _dio;

  static final _validRif = RegExp(r'^[VEJPGC]\d{9}$');
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static const _invalidRif = ValidationFailure(
    message: 'El RIF no tiene un formato válido.',
  );
  static const _invalidId = ValidationFailure(
    message: 'La firma no es válida.',
  );

  static String? _rif(String raw) {
    final rif = raw.trim().toUpperCase().replaceAll('-', '');
    return _validRif.hasMatch(rif) ? rif : null;
  }

  @override
  Future<Result<List<FiscalDocument>>> registered(String taxId) {
    final rif = _rif(taxId);
    if (rif == null) return Future.value(const Error(_invalidRif));
    return _send<List<dynamic>, List<FiscalDocument>>(
      () => _dio.get<List<dynamic>>(
        '/api/v1/contingencias',
        queryParameters: {'emisorRif': rif},
      ),
      (list) => [
        for (final item in list)
          if (_isInvoice(item as Map<String, dynamic>))
            FiscalDocumentDto.fromJson(item).toEntity(),
      ],
    );
  }

  static bool _isInvoice(Map<String, dynamic> item) =>
      item['tipo'] is String &&
      FiscalDocumentType.fromCode(item['tipo']! as String) != null;

  @override
  Future<Result<PhotoReference?>> lastRegisteredPhoto(String taxId) {
    final rif = _rif(taxId);
    if (rif == null) return Future.value(const Error(_invalidRif));
    return _send<List<dynamic>, PhotoReference?>(
      () => _dio.get<List<dynamic>>(
        '/api/v1/contingencias',
        queryParameters: {'emisorRif': rif},
      ),
      (list) {
        for (final item in list) {
          final c = (item as Map<String, dynamic>)['contingencia'];
          final foto = c is Map<String, dynamic> ? c['foto'] : null;
          if (foto is Map<String, dynamic>) {
            return PhotoReference(
              name: foto['nombre']! as String,
              size: (foto['tamano']! as num).toInt(),
              sha256: foto['sha256']! as String,
            );
          }
        }
        return null;
      },
    );
  }

  @override
  Future<Result<ContingencySample>> sample(String taxId, String id) {
    final rif = _rif(taxId);
    if (rif == null) return Future.value(const Error(_invalidRif));
    return _send<Map<String, dynamic>, ContingencySample>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/contingencias/muestras/${Uri.encodeComponent(id)}',
        queryParameters: {'emisorRif': rif},
      ),
      ContingencyDto.sample,
    );
  }

  @override
  Future<Result<PaperReadingResult>> read(
    String taxId,
    PhotoReference photo, {
    String? sampleId,
  }) {
    final rif = _rif(taxId);
    if (rif == null) return Future.value(const Error(_invalidRif));
    return _send<Map<String, dynamic>, PaperReadingResult>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/contingencias/lecturas',
        data: ContingencyDto.readingBody(rif, photo, sampleId),
      ),
      ContingencyDto.readingResult,
    );
  }

  @override
  Future<Result<ContingencySignature>> startSignature(
    ContingencyRequest request,
  ) => _send<Map<String, dynamic>, ContingencySignature>(
    () => _dio.post<Map<String, dynamic>>(
      '/api/v1/firmas',
      data: ContingencyDto.signatureBody(request),
    ),
    ContingencyDto.signature,
  );

  @override
  Future<Result<ContingencyRegistered>> confirmWithPin(
    String signatureId,
    String pin,
  ) {
    if (!_validId.hasMatch(signatureId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, ContingencyRegistered>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/firmas/${Uri.encodeComponent(signatureId)}/confirmacion-pin',
        data: {'pin': pin},
      ),
      ContingencyDto.registered,
    );
  }

  /// El fallo de [e]: el del facturador y, si trae datos extra, su detalle.
  static Failure _failure(DioException e) {
    final base = facturadorFailure(e);
    final body = e.response?.data;
    if (body is! Map<String, dynamic>) return base;
    final detail = switch (body['codigo']) {
      'PIN_INVALIDO' => ContingencyErrorDetail(
        attemptsLeft: (body['intentosRestantes'] as num?)?.toInt(),
      ),
      'PIN_BLOQUEADO' => ContingencyErrorDetail(
        lockedUntil: DateTime.tryParse('${body['bloqueadoHasta']}'),
      ),
      'CONTINGENCIA_DUPLICADA' => ContingencyErrorDetail(
        duplicate: ContingencyDto.duplicateOfError(body),
      ),
      _ => null,
    };
    if (detail == null) return base;
    return ValidationFailure(
      message: base.message,
      code: base.code,
      cause: detail,
    );
  }

  Future<Result<T>> _send<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse,
  ) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(_failure(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // Un campo ausente o de otro tipo salta como TypeError al castear.
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}
