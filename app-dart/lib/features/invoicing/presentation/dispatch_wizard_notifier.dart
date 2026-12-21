import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/signing_key_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/dispatch_signing.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_module_cache.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'dispatch_wizard_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Lo que necesita el asistente de un despacho nuevo.
class DispatchWizardData {
  /// Crea los datos.
  const DispatchWizardData({
    required this.certificateActive,
    this.deviceCertificateStatus,
    this.issuer,
    this.deliveries,
    this.issued,
  });

  /// Si el certificado de facturacion (el del servidor) esta activo: el
  /// core firma el XML del despacho con el.
  final bool certificateActive;

  /// El estado del certificado del telefono; `null` si la cuenta no firma
  /// con la llave del telefono. El QR de la web solo se firma con ella.
  final CertificateStatus? deviceCertificateStatus;

  /// Los datos de la cuenta que emite (nombre y domicilio): viajan en un
  /// despacho sin factura. `null` en la orden de una factura.
  final FiscalParty? issuer;

  /// Lo pendiente de la factura en la orden de una factura; `null` en la
  /// guia y en el traslado interno.
  final InvoiceDeliveries? deliveries;

  /// El despacho recien emitido en esta pantalla.
  final Dispatch? issued;

  /// Los mismos datos con el despacho emitido.
  DispatchWizardData withIssued(Dispatch dispatch) => DispatchWizardData(
    certificateActive: certificateActive,
    deviceCertificateStatus: deviceCertificateStatus,
    issuer: issuer,
    deliveries: deliveries,
    issued: dispatch,
  );
}

/// El asistente de la orden de entrega o la guia de despacho.
///
/// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
/// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
/// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
/// la llave del telefono sobre `dispatchSigningIntent` o con la clave.
@Riverpod(retry: _noAutoRetry)
class DispatchWizardNotifier extends _$DispatchWizardNotifier {
  /// Una llave por solicitud: un reintento igual tras un fallo la reusa (el
  /// core solo repite despachos emitidos con exito) y una solicitud editada
  /// estrena otra.
  String? _idempotencyKey;
  String? _requestBody;

  @override
  Future<DispatchWizardData> build(String? invoiceId) async {
    final account = requireInvoicingAccount(ref);
    final module = _valueOrThrow(
      await ref.watch(invoicingModuleCacheProvider).read(),
    );
    final certificate =
        module.serverCertificateStatus ?? module.certificateStatus;
    InvoiceDeliveries? deliveries;
    FiscalParty? issuer;
    if (invoiceId != null) {
      deliveries = _valueOrThrow(
        await ref
            .watch(dispatchRepositoryProvider)
            .invoiceDeliveries(invoiceId),
      );
    } else {
      issuer = _valueOrThrow(
        await ref
            .watch(fiscalDocumentsRepositoryProvider)
            .taxpayer(account.taxId),
      );
    }
    return DispatchWizardData(
      certificateActive: certificate == CertificateStatus.active,
      deviceCertificateStatus: module.deviceCertificateStatus,
      issuer: issuer,
      deliveries: deliveries,
    );
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };

  /// Pide la biometria antes de firmar. Con la llave del telefono no pide
  /// nada aqui: el dialogo del sistema sale al firmar.
  Future<String?> confirmBiometrics(DispatchType type) =>
      confirmBiometricsBeforeSigning(
        ref,
        reason:
            'Confirma que eres tú para firmar la ${type.label.toLowerCase()}',
      );

  /// Firma y emite [request]. Si el core exige la firma del telefono, [key]
  /// se ignora y se firma `dispatchSigningIntent` (con la llave de
  /// idempotencia); si no, autoriza la clave [key], que no se guarda.
  ///
  /// Con [idempotencyKey] (la del QR de la web) se usa esa llave tal cual.
  /// Al emitir deja el despacho en el estado y devuelve `SignAccepted`.
  Future<SignResult> issue(
    DispatchRequest request, {
    required String key,
    String? idempotencyKey,
  }) async {
    final external = idempotencyKey != null;
    if (!external) {
      final body = jsonEncode(
        DispatchDto.requestBody(request, const ConversionAuthorization.key('')),
      );
      if (_requestBody != body) _idempotencyKey = null;
      _requestBody = body;
    }
    final usedKey = idempotencyKey ?? (_idempotencyKey ??= newIdempotencyKey());
    final label = request.type.label.toLowerCase();
    final ConversionAuthorization authorization;
    switch (await conversionAuthorization(
      ref,
      key: key,
      fingerprint: dispatchSigningIntent(request, usedKey),
      reconfirmReason: 'Confirma que eres tú para firmar la $label',
      prompt: SigningKeyPrompt(
        title: 'Firmar la $label',
        subtitle: 'Confirma que eres tú con tu huella o tu rostro',
      ),
    )) {
      case Success(:final value):
        authorization = value;
      case Error(:final failure):
        return SignFailed(failure.message);
    }
    final result = await ref
        .read(dispatchRepositoryProvider)
        .issue(request, authorization: authorization, idempotencyKey: usedKey);
    switch (result) {
      case Success(:final value):
        if (!external) {
          _idempotencyKey = null;
          _requestBody = null;
        }
        final current = state.value;
        if (current != null) state = AsyncData(current.withIssued(value));
        ref
          ..invalidate(dispatchListProvider)
          ..invalidate(invoiceableDispatchesProvider);
        if (request.invoiceId case final invoiceId?) {
          ref.invalidate(invoiceDeliveriesProvider(invoiceId));
        }
        return const SignAccepted();
      case Error(:final failure):
        onSigningFailure(ref, failure);
        final detail = signingErrorDetail(failure.cause);
        return switch (failure.code) {
          'PIN_INVALIDO' => SignWrongKey(
            message: failure.message,
            attemptsLeft: detail?.attemptsLeft,
          ),
          'PIN_BLOQUEADO' => SignLocked(
            message: failure.message,
            until: detail?.lockedUntil,
          ),
          _ => SignFailed(failure.message),
        };
    }
  }
}
