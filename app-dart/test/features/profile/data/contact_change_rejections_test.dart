import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/profile/data/contact_change_rejections.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';

void main() {
  // Los textos son los de la coleccion Bruno de auth-service
  // (`cambio-de-contacto/`). Si backend cambia la redaccion, estos tests son
  // los que avisan.
  const cases = <(int, String, ContactChangeRejection)>[
    (
      400,
      'El código es incorrecto. Intentos restantes: 2.',
      ContactChangeRejection.retryCode,
    ),
    (
      400,
      'El código ingresado no tiene un formato válido. Verifíquelo e intenta '
          'de nuevo.',
      ContactChangeRejection.retryCode,
    ),
    (
      400,
      'El código venció o ya no es válido. Solicite uno nuevo.',
      ContactChangeRejection.newCode,
    ),
    (
      400,
      'El código no corresponde al dato de contacto que intenta registrar.',
      ContactChangeRejection.newCode,
    ),
    (
      400,
      'Debe validar el nuevo dato de contacto con el código que se le envió.',
      ContactChangeRejection.newCode,
    ),
    (
      429,
      'Se agotaron los intentos con este código. Solicite uno nuevo.',
      ContactChangeRejection.newCode,
    ),
    (
      429,
      'Se solicitaron demasiados códigos. Intenta de nuevo más tarde.',
      ContactChangeRejection.newCode,
    ),
    (
      500,
      'No se pudieron guardar sus datos de contacto. Intente nuevamente.',
      ContactChangeRejection.newCode,
    ),
    (
      503,
      'El servicio de verificación no está disponible por ahora. Intenta de '
          'nuevo más tarde.',
      ContactChangeRejection.retrySave,
    ),
    (
      409,
      'Ya actualizó sus datos recientemente. Podrá modificarlos nuevamente a '
          'partir del 13/11/2026 a las 10:15.',
      ContactChangeRejection.stop,
    ),
    (
      409,
      'Ese dato de contacto ya está asociado a otro contribuyente.',
      ContactChangeRejection.stop,
    ),
    (
      404,
      'No es posible guardar su número de teléfono porque su cuenta no tiene '
          'una dirección registrada.',
      ContactChangeRejection.stop,
    ),
    (
      400,
      'No se aceptan correos de dominios temporales. Use una dirección '
          'personal o de trabajo.',
      ContactChangeRejection.invalid,
    ),
    (
      403,
      'Su tipo de cuenta no puede cambiar los datos de contacto.',
      ContactChangeRejection.invalid,
    ),
  ];

  group('recognizeContactChangeRejection', () {
    for (final (status, message, expected) in cases) {
      test('$status «$message» es $expected', () {
        expect(
          recognizeContactChangeRejection(status: status, message: message),
          expected,
        );
      });
    }

    for (final (code, expected) in const [
      ('CONTACT_CHANGE_OTP_INVALID', ContactChangeRejection.retryCode),
      ('CONTACT_CHANGE_OTP_MALFORMED', ContactChangeRejection.retryCode),
      ('CONTACT_CHANGE_OTP_EXPIRED', ContactChangeRejection.newCode),
      ('CONTACT_CHANGE_OTP_MISMATCH', ContactChangeRejection.newCode),
      ('CONTACT_CHANGE_OTP_REQUIRED', ContactChangeRejection.newCode),
      ('CONTACT_CHANGE_OTP_ATTEMPTS_EXHAUSTED', ContactChangeRejection.newCode),
      ('OTP_TOO_MANY_REQUESTS', ContactChangeRejection.newCode),
      ('OTP_TOO_SOON', ContactChangeRejection.newCode),
      ('CONTACT_CHANGE_ALREADY_LINKED', ContactChangeRejection.stop),
      ('CONTACT_CHANGE_COOLDOWN', ContactChangeRejection.stop),
      ('OTP_TOO_MANY_SENDS', ContactChangeRejection.stop),
    ]) {
      test('el code $code decide sin mirar el texto', () {
        expect(
          recognizeContactChangeRejection(
            status: 400,
            message: 'Un texto que la app no conoce.',
            code: code,
          ),
          expected,
        );
      });
    }

    test('un code desconocido cae en el estado y el texto', () {
      expect(
        recognizeContactChangeRejection(
          status: 400,
          message: 'El código ingresado no es válido. Intentos restantes: 2',
          code: 'SOMETHING_NEW',
        ),
        ContactChangeRejection.retryCode,
      );
    });

    test('sin texto no reconoce nada', () {
      expect(
        recognizeContactChangeRejection(status: 503, message: null),
        isNull,
      );
    });

    test('sin estado no reconoce nada', () {
      expect(
        recognizeContactChangeRejection(status: null, message: 'x'),
        isNull,
      );
    });

    test('compara sin acentos ni mayusculas', () {
      expect(
        recognizeContactChangeRejection(
          status: 400,
          message: 'EL CODIGO VENCIO O YA NO ES VALIDO.',
        ),
        ContactChangeRejection.newCode,
      );
    });
  });
}
