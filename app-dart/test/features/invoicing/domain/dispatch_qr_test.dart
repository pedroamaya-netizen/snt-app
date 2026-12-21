import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/dispatch_qr.dart';
import 'package:seniat/features/invoicing/domain/dispatch_signing.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../../../support/fixtures.dart';

/// El vector del QR de despacho que comparte la web
/// (`tests/modules/invoicing/fixtures/dispatch-qr-vector.json` de
/// app-contribuyente-web), copiado byte a byte. Si la web lo cambia, se
/// vuelve a copiar: estas pruebas dicen si la app lo sigue leyendo igual.
final Map<String, dynamic> _vector =
    fixture('invoicing/dispatch_qr_vector.json') as Map<String, dynamic>;

List<Map<String, dynamic>> get _cases =>
    (_vector['casos'] as List).cast<Map<String, dynamic>>();

String _decodeD(String d) =>
    utf8.decode(base64Url.decode(base64Url.normalize(d)));

String _encode(Map<String, dynamic> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

String _dOf(String url) => Uri.parse(url).queryParameters['d']!;

DispatchQrData _ok(String d) => switch (parseDispatchQr(d)) {
  DispatchQrOk(:final data) => data,
  DispatchQrBad(:final message) => fail('rechazado: $message'),
};

/// El JSON del primer caso (orden con factura), para variarlo.
Map<String, dynamic> _order() =>
    jsonDecode(_cases[0]['json'] as String) as Map<String, dynamic>;

/// El JSON del tercer caso (guia de venta sin factura), para variarlo.
Map<String, dynamic> _guide() =>
    jsonDecode(_cases[2]['json'] as String) as Map<String, dynamic>;

void main() {
  test('el tope es el de las notas', () {
    expect(_vector['topeCaracteres'], dispatchQrMaxUrlLength);
  });

  for (final c in _cases) {
    group('vector compartido: ${c['nombre']}', () {
      final url = c['url'] as String;

      test('el enlace cabe y lleva el JSON exacto', () {
        expect(url.length, lessThanOrEqualTo(dispatchQrMaxUrlLength));
        final target = dispatchQrTarget(url);
        expect(target?.path, '/despacho');
        expect(_decodeD(target!.queryParameters['d']!), c['json']);
      });

      test('la lectura arma el cuerpo del vector', () {
        final data = _ok(_dOf(url));
        final body = DispatchDto.requestBody(
          data.request,
          const ConversionAuthorization.device('firma'),
        )..remove('firmaDispositivo');

        expect(data.key, c['llave']);
        expect(body, c['cuerpo']);
      });

      test('el texto firmado es la intencion del vector, byte a byte', () {
        final data = _ok(_dOf(url));

        final intent = dispatchSigningIntent(data.request, data.key);

        expect(utf8.encode(intent), utf8.encode(c['intencion'] as String));
      });
    });
  }

  group('parseDispatchQr rechaza lo que no es del contrato', () {
    void rejects(Map<String, dynamic> json, {String? reason}) => expect(
      parseDispatchQr(_encode(json)),
      isA<DispatchQrBad>().having(
        (b) => b.message,
        'message',
        dispatchQrInvalidMessage,
      ),
      reason: reason,
    );

    test('una version nueva pide actualizar la app', () {
      final parsed = parseDispatchQr(_encode(_order()..['v'] = 3));

      expect(
        (parsed as DispatchQrBad).message,
        dispatchQrUpdateAppMessage,
      );
    });

    test('claves y tipos desconocidos', () {
      rejects(_order()..['x'] = 1, reason: 'clave extra');
      rejects(_order()..['t'] = 'NC', reason: 'tipo');
      rejects(_order()..remove('v'), reason: 'sin version');
      rejects(_order()..['m'] = 'REGALO', reason: 'motivo');
    });

    test('orden y guia citan factura; el emisor solo sin ella', () {
      final guideOfInvoice = _ok(
        _encode(
          _order()
            ..['t'] = 'GD'
            ..['cp'] = false,
        ),
      );
      expect(guideOfInvoice.request.type, DispatchType.dispatchGuide);
      expect(guideOfInvoice.request.invoiceId, _order()['f']);
      rejects(_order()..['e'] = ['A', 'B'], reason: 'emisor con factura');
      rejects(_guide()..remove('e'), reason: 'sin factura ni emisor');
      rejects(
        _order()..['f'] = (_order()['f'] as String).toUpperCase(),
        reason: 'factura en mayusculas',
      );
    });

    test('el destinatario va completo o no va (traslado)', () {
      rejects(_guide()..remove('dr'));
      rejects(_guide()..remove('dn'));
      final transfer = _ok(
        _encode(
          _guide()
            ..remove('dn')
            ..remove('dr'),
        ),
      );
      expect(transfer.request.recipient, isNull);
    });

    test('textos vacios, con saltos o largos', () {
      rejects(_order()..['d'] = '  ', reason: 'vacio');
      rejects(_order()..['cn'] = 'PEDRO\nPÉREZ', reason: 'salto');
      rejects(_order()..['p'] = 'A' * 16, reason: 'largo');
      rejects(_order()..remove('p'), reason: 'sin placa');
      rejects(_order()..['ft'] = '15/12/2026', reason: 'fecha');
    });

    test('cantidades que no son canonicas', () {
      for (final quantity in ['2.50', '1e3', '0', '-1', '01', '1.', '4,5']) {
        rejects(
          _order()
            ..['i'] = [
              [1, quantity, 'UND', null, null, null, null],
            ],
          reason: quantity,
        );
      }
      rejects(
        _order()
          ..['i'] = [
            [1, 4, 'UND', null, null, null, null],
          ],
        reason: 'numero en vez de texto',
      );
    });

    test('precios y pesos canonicos, y precio solo con cp', () {
      List<Object?> line({Object? price, Object? unit, Object? total}) => [
        null,
        '2',
        'UND',
        'Silla',
        price,
        unit,
        total,
      ];
      for (final price in ['25.50', '1e2', '0', '-1', '25,5', '1.234']) {
        rejects(
          _guide()..['i'] = [line(price: price)],
          reason: 'precio $price',
        );
      }
      for (final weight in ['1.20', '0', '1.2345', '1,2']) {
        rejects(
          _guide()..['i'] = [line(price: '1', unit: weight)],
          reason: 'peso $weight',
        );
      }
      rejects(
        _guide()
          ..['cp'] = false
          ..['i'] = [line(price: '1')],
        reason: 'precio sin cp',
      );
      rejects(_guide()..['cp'] = 'true', reason: 'cp no booleano');
      rejects(
        _guide()
          ..['i'] = [
            [null, '2', 'UND', 'Silla'],
          ],
        reason: 'linea v1 en un QR v2',
      );
    });

    test('la v1 se sigue leyendo y se firma como v2', () {
      final v1 = <String, dynamic>{
        'v': 1,
        't': 'OE',
        'f': _order()['f'],
        'd': 'Calle 2, Valencia',
        'p': 'AB123CD',
        'cc': 'V12345678',
        'cn': 'PEDRO PÉREZ',
        'i': [
          [1, '4', 'UND', null],
        ],
        'k': 'abc123',
      };
      final data = _ok(_encode(v1));

      expect(
        dispatchSigningIntent(data.request, data.key),
        _cases[0]['intencion'],
      );
      rejects(v1..['cp'] = false, reason: 'cp en la v1');
      rejects(
        v1
          ..remove('cp')
          ..['i'] = [
            [1, '4', 'UND', null, null, null, null],
          ],
        reason: 'linea v2 en un QR v1',
      );
    });

    test('lineas incoherentes con la factura', () {
      rejects(
        _order()
          ..['i'] = [
            [null, '4', 'UND', 'Silla', null, null, null],
          ],
        reason: 'con factura sin linea de factura',
      );
      rejects(
        _order()
          ..['i'] = [
            [1, '4', 'UND', null, null, null, null],
            [1, '2', 'UND', null, null, null, null],
          ],
        reason: 'linea repetida',
      );
      rejects(
        _guide()
          ..['i'] = [
            [1, '4', 'UND', 'Silla', '1', '1', null],
          ],
        reason: 'sin factura con linea de factura',
      );
      rejects(
        _guide()
          ..['i'] = [
            [null, '4', 'UND', null, '1', '1', null],
          ],
        reason: 'sin factura ni descripcion',
      );
      rejects(_order()..['i'] = <Object>[], reason: 'sin lineas');
    });

    test('la llave va en minusculas', () {
      rejects(_order()..['k'] = 'ABC123');
      rejects(_order()..remove('k'));
    });

    test('lo que no es base64url o es demasiado largo', () {
      expect(parseDispatchQr(null), isA<DispatchQrBad>());
      expect(parseDispatchQr('no+es/base64'), isA<DispatchQrBad>());
      expect(parseDispatchQr('A' * 1400), isA<DispatchQrBad>());
      expect(parseDispatchQr(_encode({'v': 1})), isA<DispatchQrBad>());
    });

    test('con todo en orden lee la descripcion del motivo', () {
      final data = _ok(
        _encode(
          _guide()
            ..['m'] = 'OTRO'
            ..['md'] = 'Exhibición en feria',
        ),
      );

      expect(data.request.reason, DispatchReason.other);
      expect(data.request.reasonDescription, 'Exhibición en feria');
    });
  });

  group('dispatchQrTarget', () {
    test('solo acepta la ruta /despacho con un unico d', () {
      final d = _encode(_order());
      expect(dispatchQrTarget('seniat://app/despacho?d=$d'), isNotNull);
      expect(dispatchQrTarget('seniat://app/nota?d=$d'), isNull);
      expect(dispatchQrTarget('https://app/despacho?d=$d'), isNull);
      expect(dispatchQrTarget('seniat://app/despacho?d=$d&x=1'), isNull);
      expect(dispatchQrTarget('seniat://app/despacho?d=a+b'), isNull);
      expect(
        dispatchQrTarget('seniat://app/despacho?d=${'A' * 1400}'),
        isNull,
      );
    });
  });
}
