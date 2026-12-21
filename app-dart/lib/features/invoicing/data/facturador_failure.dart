import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// El `codigo` con que el core rechaza la proforma a un cliente persona
/// juridica (RIF `J`, `G` o `C`) sin su domicilio fiscal (08/12).
const receiverAddressRequiredCode = 'DOMICILIO_RECEPTOR_REQUERIDO';

/// Los `codigo` con que el core rechaza el tipo de ajuste o el motivo de una
/// nota de credito (10/12). La pantalla los valida antes de enviar, asi que
/// solo llegan si algo se salto esa validacion.
const noteAdjustmentTypeRequiredCode = 'TIPO_AJUSTE_REQUERIDO';

/// Ver [noteAdjustmentTypeRequiredCode].
const noteReasonRequiredCode = 'MOTIVO_REQUERIDO';

/// Ver [noteAdjustmentTypeRequiredCode].
const noteReasonTooLongCode = 'MOTIVO_MUY_LARGO';

/// Textos propios de la app para los `codigo` del facturador que se
/// explican mejor desde la pantalla que con el `detail` del core.
const Map<String, String> facturadorCodeMessages = {
  receiverAddressRequiredCode:
      'Falta el domicilio fiscal del cliente. Es obligatorio en la factura '
      'a una persona jurídica: escríbelo en el paso del cliente.',
  noteAdjustmentTypeRequiredCode:
      'Elige el tipo de ajuste de la nota de crédito.',
  noteReasonRequiredCode: 'Escribe el motivo de la nota de crédito.',
  noteReasonTooLongCode: 'El motivo admite hasta 250 caracteres.',
  discountExceedsItemCode:
      'Una promoción pasa del monto de su producto. Bájala o quítala en '
      'Promociones y regalos.',
  discountInvalidCode:
      'El monto de una promoción tiene que ser mayor que '
      'cero.',
  discountWithoutDescriptionCode:
      'Escribe cómo sale cada promoción en la factura.',
  discountNotAllowedCode:
      'Las notas de crédito y de débito no llevan promociones ni regalos.',
  unsupportedCurrencyCode:
      'Esa moneda de referencia no está disponible. Elige USD, EUR, CNY, '
      'TRY o RUB en «Moneda de referencia».',
  logoInvalidFormatCode: logoFormatMessage,
  logoTooLargeCode:
      'El logo pasa de 2 MB o de 4096 × 4096 píxeles. Elige una imagen más '
      'pequeña.',
  referenceRateGoneCode:
      'La moneda de referencia que elegiste ya no tiene tasa BCV vigente. '
      'Elige otra en «Moneda de referencia» o vuelve a intentarlo.',
};

/// El [Failure] de [e] con el `detail` y el `codigo` del facturador.
///
/// El facturador responde `problem+json` (RFC 9457): `detail` es un texto en
/// español pensado para el usuario y `codigo` es estable. El mapeo comun solo
/// lee `message` y `code` del formato del gateway, asi que aca se parte del
/// failure comun y se reemplazan esos dos campos cuando vienen. Si no viene
/// ninguno, se devuelve el failure comun sin tocar. Los codigos de
/// [facturadorCodeMessages] llevan el texto de la app en vez del `detail`.
///
/// Por el gateway llegan dos formatos: el del facturador (`{detail, codigo}`)
/// y el de tax-payer (`{message, code}`). Este ultimo ya lo lee el mapeo
/// comun (`mapDioException`), asi que el resultado es `detail ?? message` y
/// `codigo ?? code` en los dos casos.
Failure facturadorFailure(DioException e) {
  final failure = failureFrom(e);
  final body = e.response?.data;
  if (body is! Map<String, dynamic>) return failure;
  final detail = body['detail'];
  final codigo = body['codigo'];
  final hasDetail = detail is String && detail.isNotEmpty;
  final hasCode = codigo is String && codigo.isNotEmpty;
  if (!hasDetail && !hasCode) return failure;
  final code = hasCode ? codigo : failure.code;
  final message =
      facturadorCodeMessages[code] ?? (hasDetail ? detail : failure.message);
  return switch (failure) {
    ValidationFailure(:final fieldErrors) => ValidationFailure(
      message: message,
      fieldErrors: fieldErrors,
      cause: e,
      code: code,
    ),
    NotFoundFailure() => NotFoundFailure(
      message: message,
      cause: e,
      code: code,
    ),
    UnauthorizedFailure() => UnauthorizedFailure(
      message: message,
      cause: e,
      code: code,
    ),
    // El statusCode se toma del failure ya mapeado, no de la respuesta.
    ServerFailure(:final statusCode, :final serverMessage) => ServerFailure(
      statusCode: statusCode,
      message: message,
      cause: e,
      code: code,
      serverMessage: serverMessage,
    ),
    RateLimitedFailure() => RateLimitedFailure(
      message: message,
      cause: e,
      code: code,
    ),
    UnknownFailure() => UnknownFailure(message: message, cause: e, code: code),
    NetworkFailure() || DeviceKeyFailure() => failure,
  };
}

/// Como [facturadorFailure], y si es un fallo de la clave de firma
/// (`PIN_INVALIDO`, `PIN_BLOQUEADO`) deja en `cause` un
/// [SigningErrorDetail] con los intentos que quedan o el fin del bloqueo.
///
/// Lo usan todas las emisiones que firman: conversion, notas y comprobantes
/// de retencion.
Failure facturadorSigningFailure(DioException e) {
  final base = facturadorFailure(e);
  final body = e.response?.data;
  if (body is! Map<String, dynamic>) return base;
  final detail = switch (body['codigo']) {
    'PIN_INVALIDO' => SigningErrorDetail(
      attemptsLeft: (body['intentosRestantes'] as num?)?.toInt(),
    ),
    'PIN_BLOQUEADO' => SigningErrorDetail(
      lockedUntil: DateTime.tryParse('${body['bloqueadoHasta']}'),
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
