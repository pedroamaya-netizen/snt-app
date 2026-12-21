import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _error(int status, Object? body) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      statusCode: status,
      requestOptions: options,
      data: body,
    ),
  );
  return exception.copyWith(error: failureFrom(exception));
}

void main() {
  group('facturadorFailure', () {
    test('takes detail and codigo from problem+json', () {
      final failure = facturadorFailure(
        _error(404, {'detail': 'No existe el documento.', 'codigo': 'NO_ENC'}),
      );

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'No existe el documento.');
      expect(failure.code, 'NO_ENC');
    });

    test('takes message and code from the tax-payer format', () {
      final failure = facturadorFailure(
        _error(404, {
          'message': 'No existe el contribuyente.',
          'status': 404,
          'error': 'Not Found',
          'code': 'TAXPAYER_NOT_FOUND',
          'timestamp': '2026-11-18T10:00:00',
        }),
      );

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'No existe el contribuyente.');
      expect(failure.code, 'TAXPAYER_NOT_FOUND');
    });

    test('explains DOMICILIO_RECEPTOR_REQUERIDO with the app text', () {
      final failure = facturadorFailure(
        _error(422, {
          'detail': 'El domicilio del receptor es obligatorio.',
          'codigo': 'DOMICILIO_RECEPTOR_REQUERIDO',
        }),
      );

      expect(failure, isA<ValidationFailure>());
      expect(failure.code, receiverAddressRequiredCode);
      expect(
        failure.message,
        facturadorCodeMessages[receiverAddressRequiredCode],
      );
      expect(failure.message, contains('domicilio fiscal del cliente'));
    });

    test('explains the credit note type and reason codes (10/12)', () {
      for (final (code, text) in [
        ('TIPO_AJUSTE_REQUERIDO', 'tipo de ajuste'),
        ('MOTIVO_REQUERIDO', 'Escribe el motivo'),
        ('MOTIVO_MUY_LARGO', '250 caracteres'),
      ]) {
        final failure = facturadorSigningFailure(
          _error(422, {'detail': 'Texto del core.', 'codigo': code}),
        );

        expect(failure, isA<ValidationFailure>(), reason: code);
        expect(failure.code, code);
        expect(failure.message, contains(text), reason: code);
      }
    });

    test('explains the promotion codes (10/12)', () {
      for (final (code, text) in [
        ('DESCUENTO_EXCEDE_ITEM', 'pasa del monto'),
        ('DESCUENTO_INVALIDO', 'mayor que cero'),
        ('DESCUENTO_SIN_DESCRIPCION', 'cómo sale'),
        ('DESCUENTO_NO_APLICA', 'no llevan promociones'),
      ]) {
        final failure = facturadorFailure(
          _error(422, {'detail': 'Texto del core.', 'codigo': code}),
        );

        expect(failure, isA<ValidationFailure>(), reason: code);
        expect(failure.code, code);
        expect(failure.message, contains(text), reason: code);
      }
    });

    test('keeps the mapped failure when the body has neither', () {
      final e = _error(404, {'status': 404});
      final failure = facturadorFailure(e);

      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, failureFrom(e).message);
      expect(failure.code, failureFrom(e).code);
    });

    test('keeps statusCode for server failures', () {
      final failure = facturadorFailure(
        _error(503, {
          'detail': 'No pudimos firmar.',
          'codigo': 'FIRMA_FALLIDA',
        }),
      );

      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).statusCode, 503);
      expect(failure.code, 'FIRMA_FALLIDA');
      expect(failure.message, 'No pudimos firmar.');
    });
  });
}
