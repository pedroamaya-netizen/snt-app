import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';

import '../dispatch_test_support.dart';

/// Una guia emitida en [issuedAt] (ISO con zona) y con [lines].
Dispatch _guide({
  String issuedAt = '2026-12-11T09:30:00-04:00',
  List<Map<String, dynamic>>? lines,
  String recipient = 'J412345678',
}) {
  final json = dispatchJson(lines: lines)
    ..['fechaEmision'] = issuedAt
    ..['destinatario'] = {'rif': recipient, 'nombre': 'DESTINO C.A.'};
  return DispatchDto.dispatch(json);
}

Map<String, dynamic> _line(int n, num quantity, String description) => {
  'linea': n,
  'lineaFactura': null,
  'cantidad': quantity,
  'unidad': 'UND',
  'descripcion': description,
};

void main() {
  group('guideFromClosedPeriod (A3, mes en Caracas)', () {
    test('del mes en curso no esta cerrada', () {
      expect(
        guideFromClosedPeriod(_guide(), DateTime.utc(2026, 12, 14, 15)),
        isFalse,
      );
    });

    test('de un mes anterior esta cerrada', () {
      expect(
        guideFromClosedPeriod(
          _guide(issuedAt: '2026-11-20T10:00:00-04:00'),
          DateTime.utc(2026, 12, 14, 15),
        ),
        isTrue,
      );
    });

    test('de diciembre vista en enero esta cerrada', () {
      expect(
        guideFromClosedPeriod(_guide(), DateTime.utc(2027, 1, 2, 12)),
        isTrue,
      );
    });

    test('el 01/12 a las 02:00 UTC todavia es noviembre en Caracas', () {
      // Emitida el 30/11 a las 22:00 en Caracas (02:00 UTC del 01/12).
      final guide = _guide(issuedAt: '2026-12-01T02:00:00Z');
      expect(guideIssueMonthLabel(guide), 'noviembre de 2026');
      // El 01/12 a las 03:59 UTC sigue siendo noviembre en Caracas.
      expect(
        guideFromClosedPeriod(guide, DateTime.utc(2026, 12, 1, 3, 59)),
        isFalse,
      );
      // A las 04:00 UTC ya es diciembre en Caracas: noviembre cerro.
      expect(
        guideFromClosedPeriod(guide, DateTime.utc(2026, 12, 1, 4)),
        isTrue,
      );
    });

    test('el mes se lee en minusculas con su año', () {
      expect(guideIssueMonthLabel(_guide()), 'diciembre de 2026');
    });
  });

  group('dispatchUnitOptions (A4)', () {
    test('ofrece las diez unidades con UND primero', () {
      final options = dispatchUnitOptions();
      expect(options, hasLength(10));
      expect(options.first, ('UND', 'UND · Unidad'));
      expect(options.last, ('M3', 'M3 · Metro cúbico'));
      expect(options.map((o) => o.$1), contains(dispatchDefaultUnit));
    });

    test('una unidad conocida no se repite', () {
      expect(dispatchUnitOptions('KG'), hasLength(10));
    });

    test('una unidad que no esta en la lista se conserva al final', () {
      final options = dispatchUnitOptions('GALON');
      expect(options, hasLength(11));
      expect(options.last, ('GALON', 'GALON'));
    });

    test('ningun codigo pasa del largo que acepta el core', () {
      for (final (code, _) in dispatchUnits) {
        expect(code.length, lessThanOrEqualTo(dispatchUnitMax));
      }
    });
  });

  group('factura desde la guia (A1)', () {
    test('un item por linea, 1:1, aun sin descripcion o con decimales', () {
      final guide = _guide(
        lines: [
          _line(1, 10, ' Silla '),
          _line(2, 2.5, 'Tornillos'),
          _line(3, 1, '  '),
        ],
      );
      expect(guideInvoiceItems(guide), [
        (description: 'Silla', quantity: '10', priceCents: null),
        (description: 'Tornillos', quantity: '2,5', priceCents: null),
        (description: '', quantity: '1', priceCents: null),
      ]);
    });

    test('el cliente es el destinatario, sin guiones', () {
      expect(
        guideInvoiceClientTaxId(_guide(recipient: 'J-41234567-8')),
        'J412345678',
      );
    });

    test('el propio emisor no se carga como cliente', () {
      expect(guideInvoiceClientTaxId(_guide(recipient: 'J000000011')), isNull);
    });

    test('un RIF sin forma valida no se carga', () {
      expect(guideInvoiceClientTaxId(_guide(recipient: 'XYZ')), isNull);
    });
  });
}
