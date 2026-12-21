import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/config/flavor.dart';
import 'package:seniat/core/router/pending_deep_link.dart';
import 'package:seniat/core/router/routes.dart';

void main() {
  group('PendingDeepLink', () {
    test('recuerda el enlace del certificado y lo entrega una vez', () {
      final link = PendingDeepLink()
        ..remember(Uri.parse('/certificado?solicitud=sol-1'));

      expect(link.hasPending, isTrue);
      expect(link.take(), '/certificado?solicitud=sol-1');
      expect(link.take(), isNull);
      expect(link.hasPending, isFalse);
    });

    test(
      'recuerda /facturas/nueva del acceso rapido del ingreso vinculado',
      () {
        final link = PendingDeepLink()..remember(Uri.parse('/facturas/nueva'));

        expect(link.hasPending, isTrue);
        expect(link.take(), '/facturas/nueva');
        expect(link.hasPending, isFalse);
      },
    );

    test('recuerda el enlace de firma de una proforma', () {
      const location = '/factura?proforma=3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';
      final link = PendingDeepLink()..remember(Uri.parse(location));

      expect(link.hasPending, isTrue);
      expect(link.take(), location);
      expect(link.take(), isNull);
    });

    test('recuerda el enlace de una nota y lo entrega una vez', () {
      const location = '/nota?d=eyJ2IjoxfQ';
      final link = PendingDeepLink()..remember(Uri.parse(location));

      expect(link.hasPending, isTrue);
      expect(link.take(), location);
      expect(link.take(), isNull);
    });

    test('recuerda el enlace de un despacho y lo entrega una vez', () {
      const location = '/despacho?d=eyJ2IjoxfQ';
      final link = PendingDeepLink()..remember(Uri.parse(location));

      expect(link.take(), location);
      expect(link.take(), isNull);
    });

    test('recuerda el certificado al que manda la web para revocar', () {
      final link = PendingDeepLink()
        ..remember(Uri.parse('/facturas/certificado'));

      expect(link.take(), '/facturas/certificado');
      expect(link.hasPending, isFalse);
    });

    test('no recuerda otras rutas', () {
      final link = PendingDeepLink()
        ..remember(Uri.parse('/login'))
        ..remember(Uri.parse('/home/perfil'))
        ..remember(Uri.parse('/certificadox'))
        ..remember(Uri.parse('/notas'))
        ..remember(Uri.parse('/nota/x'))
        ..remember(Uri.parse('/facturas'))
        ..remember(Uri.parse('/facturas/documento/x'))
        ..remember(Uri.parse('/facturas/certificado/x'));

      expect(link.hasPending, isFalse);
    });

    test('clear descarta un destino pendiente', () {
      final link = PendingDeepLink()
        ..remember(Uri.parse('/facturas/nueva'))
        ..clear();

      expect(link.hasPending, isFalse);
      expect(link.take(), isNull);
    });
  });

  test('Mi RIF del ingreso vinculado es publico', () {
    expect(Routes.isPublic(Routes.savedRif), isTrue);
    expect(Routes.isPublic(Routes.savedRifReceipt), isTrue);
  });

  group('AppConfig.invoicingApiBaseUrlProblem', () {
    String? problem(Flavor flavor, String url) =>
        AppConfig.invoicingApiBaseUrlProblem(flavor, url);

    test('vacia o https sirve en cualquier flavor', () {
      for (final flavor in Flavor.values) {
        expect(problem(flavor, ''), isNull);
        expect(problem(flavor, 'https://facturador.seniat.gob.ve'), isNull);
      }
    });

    test('http solo en dev y solo hacia la maquina de desarrollo', () {
      expect(problem(Flavor.dev, 'http://10.0.2.2:8090'), isNull);
      expect(problem(Flavor.dev, 'http://localhost:8090'), isNull);
      expect(problem(Flavor.dev, 'http://facturador.example.com'), isNotNull);
      expect(problem(Flavor.staging, 'http://10.0.2.2:8090'), isNotNull);
      expect(problem(Flavor.prod, 'http://10.0.2.2:8090'), isNotNull);
    });
  });
}
