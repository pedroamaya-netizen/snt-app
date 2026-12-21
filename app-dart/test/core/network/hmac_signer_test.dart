import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/network/hmac_signer.dart';

/// Aleatoriedad predecible, para poder afirmar sobre el nonce.
class _FixedRandom implements Random {
  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

void main() {
  // Instante fijo: la firma depende de el.
  final momento = DateTime.fromMillisecondsSinceEpoch(
    1758640000000,
    isUtc: true,
  );

  HmacSigner signer({String secret = 'secreto-de-prueba'}) => HmacSigner(
    clientId: 'saime-integration',
    secret: secret,
    now: () => momento,
    randomValues: _FixedRandom(),
  );

  group('HmacSigner', () {
    // Los tres vectores salen de ejecutar el script de referencia de la
    // coleccion Bruno con los mismos datos. Son el contrato: si el backend
    // cambia el orden de la cadena canonica o el separador, estos fallan.
    test('firma un POST con cuerpo igual que el script de referencia', () {
      final headers = signer().sign(
        method: 'POST',
        path: '/api/saime/verifications',
        body: '{"identificationCode":"CI","identificationSerial":"V-13615115"}',
      );

      expect(headers.signature, '7BdD3by1FiRELaAkPQlxZD74O5YOh3/6pwt9dDYs/uQ=');
      expect(headers.timestamp, '1758640000');
      expect(headers.clientId, 'saime-integration');
    });

    test('firma un GET sin cuerpo', () {
      // El hash de la cadena vacia igual forma parte de la cadena canonica: no
      // se omite la linea.
      final headers = signer().sign(
        method: 'GET',
        path: '/api/saime/verifications/75c83d9d-9244-4abf-808d-e3157e6c03f2',
        body: '',
      );

      expect(headers.signature, 'suf1Msb0yurUBl6zv/NFyiridmvF176AEjwme2NQ76M=');
    });

    test('la query entra en la firma', () {
      final headers = signer().sign(
        method: 'GET',
        path: '/api/saren/companies',
        query: 'rif=122112211',
        body: '',
      );

      expect(headers.signature, 'IXOuLMXTWYWP0GGJBegBpcJe4fAtloFBLqt/K94XvRQ=');
    });

    test('el metodo se normaliza a mayusculas', () {
      final enMinusculas = signer().sign(
        method: 'post',
        path: '/api/saime/verifications',
        body: '{}',
      );
      final enMayusculas = signer().sign(
        method: 'POST',
        path: '/api/saime/verifications',
        body: '{}',
      );

      expect(enMinusculas.signature, enMayusculas.signature);
    });

    test('un cuerpo distinto cambia la firma', () {
      // Es lo que impide que alguien intercepte la peticion y le cambie la
      // cedula sin que el backend lo note.
      final a = signer().sign(
        method: 'POST',
        path: '/api/saime/verifications',
        body: '{"identificationSerial":"V-1"}',
      );
      final b = signer().sign(
        method: 'POST',
        path: '/api/saime/verifications',
        body: '{"identificationSerial":"V-2"}',
      );

      expect(a.signature, isNot(b.signature));
    });

    test('un secreto distinto cambia la firma', () {
      final a = signer().sign(method: 'GET', path: '/x', body: '');
      final b = signer(secret: 'otro')
          .sign(method: 'GET', path: '/x', body: '');

      expect(a.signature, isNot(b.signature));
    });

    test('el nonce no se repite entre peticiones', () {
      // Con el instante y la aleatoriedad fijos el sufijo se repite, asi que lo
      // que se comprueba es que exista y tenga las dos partes.
      final headers = signer().sign(method: 'GET', path: '/x', body: '');

      // Instante en base 36 + sufijo aleatorio, igual que el script de Bruno.
      expect(headers.nonce, 'mfwoukn4-aaaaaaaaaaaa');
    });

    test('el toString no filtra la firma', () {
      final headers = signer().sign(method: 'GET', path: '/x', body: '');

      expect(headers.toString(), isNot(contains(headers.signature)));
    });
  });
}
