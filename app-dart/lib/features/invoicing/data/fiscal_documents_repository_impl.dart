import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_enrollment_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/document_tracking_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/invoicing_module_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';
import 'package:seniat/features/invoicing/domain/quantity_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// [FiscalDocumentsRepository] contra el facturador por el api-gateway
/// (`/api/invoicing/**`, con el JWT del usuario: el RIF sale del token), y
/// contra tax-payer para los datos del cliente (`/api/taxpayers/...`).
///
/// Los errores llegan como `problem+json` del facturador (`detail`, `codigo`)
/// o como `{message, code}` de tax-payer; ver [facturadorFailure].
class FiscalDocumentsRepositoryImpl implements FiscalDocumentsRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la llave.
  FiscalDocumentsRepositoryImpl(this._dio);

  final Dio _dio;

  static final _validRif = RegExp(r'^[VEJPGC]\d{9}$');

  /// Lo que puede traer un id de documento: viene de una URL o un QR, asi
  /// que se valida antes de llamar al servidor.
  static final _validId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  static const _invalidRif = ValidationFailure(
    message: 'El RIF no tiene un formato válido.',
  );
  static const _invalidId = ValidationFailure(
    message: 'El documento no es válido.',
  );

  /// El RIF sin espacios, en mayusculas y sin guiones, o `null` si no tiene
  /// el formato del core (`[VEJPGC]` y nueve digitos).
  static String? _normalizeRif(String raw) {
    final rif = raw.trim().toUpperCase().replaceAll('-', '');
    return _validRif.hasMatch(rif) ? rif : null;
  }

  @override
  Future<Result<InvoicingModule>> module() =>
      _send<Map<String, dynamic>, InvoicingModule>(
        () => _dio.get<Map<String, dynamic>>('/api/invoicing/module'),
        (json) => InvoicingModuleDto.fromJson(json).toEntity(),
      );

  @override
  Future<Result<ExchangeRate?>> exchangeRate() async {
    final result = await _send<Map<String, dynamic>, ExchangeRate?>(
      () => _dio.get<Map<String, dynamic>>('/api/invoicing/exchange-rate'),
      _rate,
    );
    return switch (result) {
      Error(:final failure) when failure.code == exchangeRateUnavailableCode =>
        const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<List<ExchangeRate>>> exchangeRates() =>
      _send<List<dynamic>, List<ExchangeRate>>(
        () => _dio.get<List<dynamic>>('/api/invoicing/exchange-rates'),
        (json) => [
          for (final item in json)
            if (item is Map<String, dynamic>) _rate(item),
        ],
      );

  /// Una tasa del core: `{moneda, nombre, tasa, fechaValor, fuente}`. Sin
  /// `moneda` (respuesta anterior al 11/12) es la del dolar.
  static ExchangeRate _rate(Map<String, dynamic> json) => ExchangeRate(
    currency: (json['moneda'] as String?) ?? 'USD',
    name: json['nombre'] as String?,
    rate: (json['tasa']! as num).toDouble(),
    valueDate: DateTime.parse(json['fechaValor']! as String),
    source: json['fuente'] as String?,
  );

  @override
  Future<Result<CertificateEnrollment>> certificate() =>
      _send<Map<String, dynamic>, CertificateEnrollment>(
        () => _dio.get<Map<String, dynamic>>('/api/invoicing/certificate'),
        (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
      );

  @override
  Future<Result<CertificateEnrollment>> syncCertificate() =>
      _send<Map<String, dynamic>, CertificateEnrollment>(
        () => _dio.post<Map<String, dynamic>>(
          '/api/invoicing/certificate/sync',
        ),
        (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
      );

  @override
  Future<Result<CertificateEnrollment>> markLiveness(RegistryUse use) =>
      _send<Map<String, dynamic>, CertificateEnrollment>(
        () => _dio.post<Map<String, dynamic>>(
          '/api/invoicing/certificate/liveness',
          data: {'uso': use.code},
        ),
        (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
      );

  @override
  Future<Result<CertificateEnrollment>> correctCertificate(
    Uint8List idDocument,
  ) => _send<Map<String, dynamic>, CertificateEnrollment>(
    () => _dio.post<Map<String, dynamic>>(
      '/api/invoicing/certificate/correction',
      data: FormData.fromMap({
        'cedula': MultipartFile.fromBytes(
          idDocument,
          filename: 'cedula.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      }),
      // Reenvia los registros a Apacuana: repetirlo duplicaria el envio. Sube
      // la foto de la cedula: necesita mas que el limite general de envio.
      options: Options(
        sendTimeout: kUploadSendTimeout,
        extra: {RetryInterceptor.noRetryFlag: true},
      ),
    ),
    (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
  );

  @override
  Future<Result<CertificateEnrollment>> requestRevocation(String reason) =>
      _send<Map<String, dynamic>, CertificateEnrollment>(
        () => _dio.post<Map<String, dynamic>>(
          '/api/invoicing/certificate/revocation',
          data: {'motivo': reason},
        ),
        (json) => CertificateEnrollmentDto.fromJson(json).toEntity(),
      );

  @override
  Future<Result<List<FiscalDocument>>> documents({
    required DocumentDirection direction,
    FiscalDocumentType? type,
  }) {
    final query = <String, dynamic>{
      'rol': switch (direction) {
        DocumentDirection.issued => 'EMITIDOS',
        DocumentDirection.received => 'RECIBIDOS',
      },
      'tipo': ?type?.code,
    };
    return _send<List<dynamic>, List<FiscalDocument>>(
      () => _dio.get<List<dynamic>>(
        '/api/invoicing/documents',
        queryParameters: query,
      ),
      (list) => [
        for (final item in list)
          if (_hasKnownType(item as Map<String, dynamic>))
            FiscalDocumentDto.fromJson(item).toEntity(),
      ],
    );
  }

  /// Un tipo que esta version no conoce se descarta antes de mapear.
  static bool _hasKnownType(Map<String, dynamic> item) {
    final tipo = item['tipo'];
    return tipo is String && FiscalDocumentType.fromCode(tipo) != null;
  }

  @override
  Future<Result<FiscalDocument>> document(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, FiscalDocument>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/invoicing/documents/${Uri.encodeComponent(id)}',
      ),
      (json) => FiscalDocumentDto.fromJson(json).toEntity(),
    );
  }

  @override
  Future<Result<Map<String, dynamic>>> documentAcknowledgement(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/invoicing/documents/${Uri.encodeComponent(id)}/acknowledgement',
      ),
      (json) => json,
    );
  }

  @override
  Future<Result<DocumentTracking>> tracking(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<Map<String, dynamic>, DocumentTracking>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/invoicing/documents/${Uri.encodeComponent(id)}/tracking',
      ),
      (json) => DocumentTrackingDto.fromJson(json).toEntity(),
    );
  }

  @override
  Future<Result<String>> documentXml(String id) {
    if (!_validId.hasMatch(id)) return Future.value(const Error(_invalidId));
    return _send<String, String>(
      () => _dio.get<String>(
        '/api/invoicing/documents/${Uri.encodeComponent(id)}/xml',
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'application/xml'},
        ),
      ),
      (xml) => xml,
    );
  }

  @override
  Future<Result<FiscalParty>> taxpayer(String taxId) {
    final rif = _normalizeRif(taxId);
    if (rif == null) return Future.value(const Error(_invalidRif));
    return _send<Map<String, dynamic>, FiscalParty>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/taxpayers/billing-parties/${Uri.encodeComponent(rif)}',
      ),
      (json) => BillingPartyDto.fromJson(json).toEntity(),
    );
  }

  @override
  Future<Result<FiscalDocument>> issueNote({
    required String invoiceId,
    required NoteKind kind,
    required String reason,
    required List<ContingencyItem> items,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
    NoteAdjustmentType? adjustmentType,
    bool pricesIncludeVat = false,
  }) {
    if (!_validId.hasMatch(invoiceId)) {
      return Future.value(const Error(_invalidId));
    }
    final path =
        '/api/invoicing/invoices/${Uri.encodeComponent(invoiceId)}'
        '/${kind.pathSegment}';
    return _send<Map<String, dynamic>, FiscalDocument>(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: {
          'tipoAjuste': ?adjustmentType?.code,
          'motivo': reason,
          'items': [
            for (final item in items)
              {
                'descripcion': noteItemDescription(item.description),
                'cantidad': itemQuantityJson(item.quantity),
                'precio': item.priceCents / 100,
                'alicuota': item.vat.code,
              },
          ],
          'preciosIncluyenIva': pricesIncludeVat,
          ...switch (authorization) {
            KeyAuthorization(:final key) => {'pin': key},
            DeviceAuthorization(:final signature) => {
              'firmaDispositivo': signature,
            },
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (json) => FiscalDocumentDto.fromJson(json).toEntity(),
      failureOf: facturadorSigningFailure,
    );
  }

  @override
  Future<Result<FiscalDocument>> createProforma(
    ProformaRequest request, {
    required String idempotencyKey,
  }) => _send<Map<String, dynamic>, FiscalDocument>(
    () => _dio.post<Map<String, dynamic>>(
      '/api/invoicing/proformas',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (json) => FiscalDocumentDto.fromJson(json).toEntity(),
  );

  @override
  Future<Result<FiscalDocument>> convertProforma(
    String proformaId, {
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  }) {
    if (!_validId.hasMatch(proformaId)) {
      return Future.value(const Error(_invalidId));
    }
    return _send<Map<String, dynamic>, FiscalDocument>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/invoicing/proformas/${Uri.encodeComponent(proformaId)}'
        '/conversion',
        data: switch (authorization) {
          KeyAuthorization(:final key) => {'pin': key},
          DeviceAuthorization(:final signature) => {
            'firmaDispositivo': signature,
          },
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (json) => FiscalDocumentDto.fromJson(json).toEntity(),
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
