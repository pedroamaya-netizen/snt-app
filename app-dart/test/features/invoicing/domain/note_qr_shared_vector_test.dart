import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';

import '../../../support/document_detail_fixtures.dart';
import '../../../support/fixtures.dart';

/// El vector del QR de notas que comparte la web
/// (`tests/modules/invoicing/fixtures/note-qr-vector.json` de
/// app-contribuyente-web), copiado tal cual. Si la web lo cambia, se vuelve a
/// copiar: estas pruebas dicen si la app lo sigue leyendo igual.
final Map<String, dynamic> _vector =
    fixture('invoicing/note_qr_vector.json') as Map<String, dynamic>;

Map<String, dynamic> _jsonMap(String text) =>
    jsonDecode(text) as Map<String, dynamic>;

String _decodeD(String d) =>
    utf8.decode(base64Url.decode(base64Url.normalize(d)));

/// Bolivares del vector (numero JSON) a centimos.
int _cents(num bolivares) => (bolivares * 100).round();

/// La factura del vector como la arma la app.
FiscalDocument _invoice() {
  final factura = _vector['factura'] as Map<String, dynamic>;
  return fullDoc(
    id: factura['id'] as String,
    lines: [
      for (final l in (factura['lineas'] as List).cast<Map<String, dynamic>>())
        FiscalDocumentLine(
          line: l['linea'] as int,
          description: l['descripcion'] as String,
          quantity: (l['cantidad'] as num).toDouble(),
          unitPriceCents: _cents(l['precio'] as num),
          rateCode: l['alicuota'] as String,
          rateLabel: l['alicuota'] as String,
          amountCents: _cents(l['monto'] as num),
        ),
    ],
  );
}

/// El numero como lo escribe el core (`stripTrailingZeros().toPlainString()`)
/// a partir del numero JSON del vector, que ya viene sin ceros sobrantes.
String _plain(num value) =>
    value == value.truncate() ? '${value.toInt()}' : '$value';

/// La linea `item=` de [item]: largo de la descripcion en UTF-16, como Java.
String _itemLine(Map<String, dynamic> item) {
  final description = item['descripcion'] as String;
  final price = _plain(item['precio'] as num);
  return 'item=${description.length}:$description|${item['cantidad']}|'
      '$price|${item['alicuota']}';
}

/// El texto que firma el telefono, armado a mano desde el vector (como lo
/// arma el core desde la solicitud), sin pasar por el codigo de la app.
String _expectedIntent(
  Map<String, dynamic> json,
  Map<String, dynamic> note,
) {
  final type = json['j'] as String?;
  return [
    if (json['t'] == 'NC') 'NOTA_CREDITO' else 'NOTA_DEBITO',
    'factura=${json['f']}',
    if (type != null) 'tipoAjuste=$type',
    'motivo=${json['m']}',
    for (final item in (note['items'] as List).cast<Map<String, dynamic>>())
      _itemLine(item),
    'preciosIncluyenIva=${note['preciosIncluyenIva']}',
    'llave=${json['k']}',
  ].join('\n');
}

void main() {
  test('the vector is the v3 contract with the 1370 limit', () {
    expect(_vector['topeCaracteres'], noteQrMaxUrlLength);
    expect(_vector['casos'], hasLength(3));
  });

  for (final c in (_vector['casos'] as List).cast<Map<String, dynamic>>()) {
    final name = c['nombre'] as String;
    final url = c['url'] as String;
    final json = _jsonMap(c['json'] as String);
    final note = c['nota'] as Map<String, dynamic>;

    test('$name: the url carries the json and fits the limit', () {
      expect(url.length, lessThanOrEqualTo(noteQrMaxUrlLength));
      final d = noteQrTarget(url)?.queryParameters['d'];
      expect(d, isNotNull);
      expect(
        _decodeD(d!),
        c['json'],
        reason: 'el d es el JSON del vector, byte a byte',
      );
    });

    test('$name: reads the type and the reason, and signs as the core', () {
      final d = noteQrTarget(url)!.queryParameters['d'];
      final parsed = parseNoteQr(d);
      expect(parsed, isA<NoteQrOk>(), reason: name);
      final data = (parsed as NoteQrOk).data;

      expect(data.kind, json['t'] == 'NC' ? NoteKind.credit : NoteKind.debit);
      expect(data.invoiceId, json['f']);
      expect(data.adjustmentType?.code, json['j']);
      expect(data.reason, json['m']);
      expect(data.key, json['k']);
      expect(data.totalCents, json['c']);
      expect(data.annulment, json['a'] == 1);

      final review = noteItemsFromQr(_invoice(), data);
      expect(review, isA<NoteQrItemsOk>(), reason: name);
      final ok = review as NoteQrItemsOk;
      final expected = (note['items'] as List).cast<Map<String, dynamic>>();
      expect(ok.items, hasLength(expected.length));
      for (final (i, item) in ok.items.indexed) {
        expect(item.description, expected[i]['descripcion']);
        expect(item.quantity, expected[i]['cantidad']);
        expect(item.priceCents, _cents(expected[i]['precio'] as num));
        expect(item.vat.code, expected[i]['alicuota']);
      }
      expect(ok.pricesIncludeVat, note['preciosIncluyenIva']);
      expect(ok.totalCents, json['c']);

      final intent = noteSigningIntent(
        kind: data.kind,
        invoiceId: data.invoiceId,
        reason: data.reason,
        adjustmentType: data.adjustmentType,
        items: ok.items,
        idempotencyKey: data.key,
        pricesIncludeVat: ok.pricesIncludeVat,
      );
      expect(intent, _expectedIntent(json, note));
    });
  }
}
