import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';

import '../../../support/document_detail_fixtures.dart';

const _invoiceId = '3fa85f64-5717-4562-b3fc-2c963f66afa6';
const _key = '9b2c1e4a-7d3f-4a8e-b1c2-5e6f7a8b9c0d';
const _reason = 'Error en el precio (facturé de más)';

/// El vector compartido con la web: el mismo JSON y el mismo `d`.
const _vectorJson =
    '{"v":1,"t":"NC","f":"$_invoiceId","m":"$_reason","k":"$_key",'
    '"i":[[1,1000]],"c":1160}';
const _vectorD =
    'eyJ2IjoxLCJ0IjoiTkMiLCJmIjoiM2ZhODVmNjQtNTcxNy00NTYyLWIzZmMtMmM5NjNmNjZh'
    'ZmE2IiwibSI6IkVycm9yIGVuIGVsIHByZWNpbyAoZmFjdHVyw6kgZGUgbcOhcykiLCJrIjoi'
    'OWIyYzFlNGEtN2QzZi00YThlLWIxYzItNWU2ZjdhOGI5YzBkIiwiaSI6W1sxLDEwMDBdXSwi'
    'YyI6MTE2MH0';

/// El vector v2 compartido con la web (10/12): 2 unidades de la linea 2
/// (exenta) a 30,00 cada una.
// El JSON del QR no lleva espacios entre claves: cortar la linea no puede
// agregarlos.
const _vectorV2Json =
    '{"v":2,"t":"NC","f":"$_invoiceId",'
    // ignore: missing_whitespace_between_adjacent_strings, el JSON no lleva.
    '"m":"Devolución de bienes o servicios","k":"$_key",'
    '"i":[[2,2,3000]],"c":6000}';
const _vectorV2D =
    'eyJ2IjoyLCJ0IjoiTkMiLCJmIjoiM2ZhODVmNjQtNTcxNy00NTYyLWIzZmMtMmM5NjNmNjZh'
    'ZmE2IiwibSI6IkRldm9sdWNpw7NuIGRlIGJpZW5lcyBvIHNlcnZpY2lvcyIsImsiOiI5YjJj'
    'MWU0YS03ZDNmLTRhOGUtYjFjMi01ZTZmN2E4YjljMGQiLCJpIjpbWzIsMiwzMDAwXV0sImMi'
    'OjYwMDB9';

String _d(Map<String, Object?> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

Map<String, Object?> _base() => {
  'v': 1,
  't': 'NC',
  'f': _invoiceId,
  'm': _reason,
  'k': _key,
  'i': [
    [1, 1000],
  ],
  'c': 1160,
};

/// La llave del vector v3 de credito compartido con la web (10/12).
const _v3Key = '0f6e2d1c-3b4a-4c5d-8e7f-a1b2c3d4e5f6';

/// El `d` de ese vector, tal cual lo emite la web.
const _v3D =
    'eyJ2IjozLCJ0IjoiTkMiLCJmIjoiM2ZhODVmNjQtNTcxNy00NTYyLWIzZmMtMmM5NjNmNjZh'
    'ZmE2IiwiaiI6IkVSUk9SX1BSRUNJTyIsIm0iOiJTZSBjb2Jyw7MgbGEgdGFyaWZhIHZpZWph'
    'IiwiayI6IjBmNmUyZDFjLTNiNGEtNGM1ZC04ZTdmLWExYjJjM2Q0ZTVmNiIsImkiOltbMSwx'
    'LDEwMDBdXSwiYyI6MTE2MH0';

/// Un QR v3 de nota de credito, con las claves en el orden del contrato: el
/// vector de credito compartido con la web.
Map<String, Object?> _v3() => {
  'v': 3,
  't': 'NC',
  'f': _invoiceId,
  'j': 'ERROR_PRECIO',
  'm': 'Se cobró la tarifa vieja',
  'k': _v3Key,
  'i': [
    [1, 1, 1000],
  ],
  'c': 1160,
};

NoteQrData _ok(String? payload) {
  final parsed = parseNoteQr(payload);
  expect(parsed, isA<NoteQrOk>());
  return (parsed as NoteQrOk).data;
}

void _rejected(String? payload, {String message = noteQrInvalidMessage}) {
  final parsed = parseNoteQr(payload);
  expect(parsed, isA<NoteQrBad>());
  expect((parsed as NoteQrBad).message, message);
}

FiscalDocument _invoice({
  List<FiscalDocumentLine>? lines,
  bool includesVat = false,
}) {
  final base = fullDoc(
    id: _invoiceId,
    lines:
        lines ??
        const [
          FiscalDocumentLine(
            line: 1,
            description: 'Servicio | diseño',
            quantity: 1,
            unitPriceCents: 5000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 5000,
          ),
          FiscalDocumentLine(
            line: 2,
            description: 'Taller',
            quantity: 2,
            unitPriceCents: 3000,
            rateCode: 'E',
            rateLabel: 'Exento',
            amountCents: 6000,
          ),
        ],
  );
  if (!includesVat) return base;
  return FiscalDocument(
    id: base.id,
    type: base.type,
    typeLabel: base.typeLabel,
    number: base.number,
    status: base.status,
    issuedAt: base.issuedAt,
    place: base.place,
    issuer: base.issuer,
    receiver: base.receiver,
    lines: base.lines,
    pricesIncludeVat: true,
    paymentForm: base.paymentForm,
    paymentCondition: base.paymentCondition,
    bcvRate: base.bcvRate,
    totals: base.totals,
  );
}

void main() {
  group('parseNoteQr', () {
    test('the vector shared with the web encodes to the same d', () {
      expect(_d(_base()), _vectorD);
      expect(jsonEncode(_base()), _vectorJson);
      final data = _ok(_vectorD);
      expect(data.kind, NoteKind.credit);
      expect(data.invoiceId, _invoiceId);
      expect(data.reason, _reason);
      // El QR no trae el tipo: sale del motivo heredado.
      expect(data.adjustmentType, NoteAdjustmentType.priceError);
      expect(data.key, _key);
      expect(data.totalCents, 1160);
      expect(data.annulment, isFalse);
      expect(data.lines.single.line, 1);
      expect(data.lines.single.cents, 1000);
    });

    test('the v2 vector shared with the web carries the quantity', () {
      expect(
        utf8.decode(base64Url.decode(base64Url.normalize(_vectorV2D))),
        _vectorV2Json,
      );
      final data = _ok(_vectorV2D);
      expect(data.reason, 'Devolución de bienes o servicios');
      expect(data.adjustmentType, NoteAdjustmentType.returned);
      expect(data.lines.single.line, 2);
      expect(data.lines.single.quantity, 2);
      expect(data.lines.single.cents, 3000);
      expect(data.totalCents, 6000);
    });

    test('v1 lines are pairs and v2 lines are triples', () {
      expect(_ok(_vectorD).lines.single.quantity, 1);
      _rejected(
        _d({
          ..._base(),
          'i': [
            [1, 2, 500],
          ],
        }),
      );
      _rejected(
        _d({
          ..._base(),
          'v': 2,
          'i': [
            [1, 1000],
          ],
        }),
      );
      _rejected(
        _d({
          ..._base(),
          'v': 2,
          'i': [
            [1, noteMaxQuantity + 1, 1],
          ],
        }),
      );
      _rejected(
        _d({
          ..._base(),
          'v': 2,
          'i': [
            [1, 0, 1000],
          ],
        }),
      );
    });

    test('the whole vector url is within the limit', () {
      expect(
        'seniat://app/nota?d=$_vectorD'.length,
        lessThanOrEqualTo(noteQrMaxUrlLength),
      );
    });

    test('a debit note and an annulment parse', () {
      final debit = _ok(
        _d({
          ..._base(),
          't': 'ND',
          'm': 'Intereses o cargos adicionales',
        }),
      );
      expect(debit.kind, NoteKind.debit);
      expect(debit.adjustmentType, isNull);
      final annul = _base()
        ..remove('i')
        ..['a'] = 1
        ..['m'] = noteAnnulmentReason;
      final data = _ok(_d(annul));
      expect(data.annulment, isTrue);
      expect(data.adjustmentType, NoteAdjustmentType.annulment);
      expect(data.lines, isEmpty);
    });

    test('v3: the credit carries its type in j and a free reason', () {
      expect(
        jsonEncode(_v3()),
        '{"v":3,"t":"NC","f":"$_invoiceId","j":"ERROR_PRECIO",'
        // ignore: missing_whitespace_between_adjacent_strings, el JSON no lleva.
        '"m":"Se cobró la tarifa vieja","k":"$_v3Key","i":[[1,1,1000]],'
        '"c":1160}',
      );
      expect(_d(_v3()), _v3D);
      expect(
        noteQrTarget('seniat://app/nota?d=$_v3D')?.queryParameters['d'],
        _v3D,
      );
      final data = _ok(_v3D);
      expect(data.key, _v3Key);
      expect(data.kind, NoteKind.credit);
      expect(data.adjustmentType, NoteAdjustmentType.priceError);
      expect(data.reason, 'Se cobró la tarifa vieja');
      expect(data.lines.single.quantity, 1);
      expect(data.lines.single.cents, 1000);

      final returned = _ok(_d({..._v3(), 'j': 'DEVOLUCION'}));
      expect(returned.adjustmentType, NoteAdjustmentType.returned);
      // El motivo libre llega tal cual, hasta 250 unidades UTF-16.
      expect(_ok(_d({..._v3(), 'm': 'a' * 250})).reason, hasLength(250));
    });

    test('v3: a debit has no j and keeps its fixed reasons', () {
      final debit = _ok(
        _d(
          {..._v3(), 't': 'ND', 'm': 'Intereses o cargos adicionales'}
            ..remove('j'),
        ),
      );
      expect(debit.kind, NoteKind.debit);
      expect(debit.adjustmentType, isNull);
      expect(debit.reason, 'Intereses o cargos adicionales');
      _rejected(
        _d({..._v3(), 't': 'ND', 'm': 'Intereses o cargos adicionales'}),
      );
      _rejected(_d({..._v3(), 't': 'ND'}..remove('j')));
    });

    test('v3: the annulment needs j ANULACION', () {
      Map<String, Object?> annul(String type) => {..._v3(), 'j': type}
        ..remove('i')
        ..remove('c')
        ..['a'] = 1
        ..['c'] = 1160;
      final data = _ok(_d(annul('ANULACION')));
      expect(data.annulment, isTrue);
      expect(data.adjustmentType, NoteAdjustmentType.annulment);
      expect(data.reason, 'Se cobró la tarifa vieja');
      _rejected(_d(annul('DEVOLUCION')));
    });

    test('v3: rejects a credit without a valid j or free reason', () {
      _rejected(_d(_v3()..remove('j')));
      _rejected(_d({..._v3(), 'j': 'DESCUENTO'}));
      _rejected(_d({..._v3(), 'j': 1}));
      _rejected(_d({..._v3(), 'm': ''}));
      _rejected(_d({..._v3(), 'm': '   '}));
      _rejected(_d({..._v3(), 'm': 'a' * 251}));
      // Un emoji ocupa dos unidades, como en Java.
      _rejected(_d({..._v3(), 'm': '😀' * 126}));
      _rejected(_d({..._v3(), 'm': 'una\nlinea'}));
      _rejected(_d({..._v3(), 'm': 'una\rlinea'}));
      _rejected(_d(_v3()..remove('m')));
    });

    test('v1 and v2 cannot carry j', () {
      _rejected(_d({..._base(), 'j': 'ERROR_PRECIO'}));
      _rejected(_d({..._base(), 'v': 2, 'j': 'ERROR_PRECIO'}));
    });

    test('the intent of a v3 credit signs j and the free reason', () {
      final qr = _ok(_d(_v3()));
      final ok = noteItemsFromQr(_invoice(), qr) as NoteQrItemsOk;
      final intent = noteSigningIntent(
        kind: qr.kind,
        invoiceId: qr.invoiceId,
        reason: qr.reason,
        adjustmentType: qr.adjustmentType,
        items: ok.items,
        idempotencyKey: qr.key,
        pricesIncludeVat: ok.pricesIncludeVat,
      );
      expect(
        intent,
        'NOTA_CREDITO\n'
        'factura=$_invoiceId\n'
        'tipoAjuste=ERROR_PRECIO\n'
        'motivo=Se cobró la tarifa vieja\n'
        'item=17:Servicio | diseño|1|10|G\n'
        'preciosIncluyenIva=false\n'
        'llave=$_v3Key',
      );
    });

    test('the invoice id is normalised to lowercase', () {
      final data = _ok(_d({..._base(), 'f': _invoiceId.toUpperCase()}));
      expect(data.invoiceId, _invoiceId);
    });

    test('an unknown version asks to update the app', () {
      _rejected(
        _d({..._base(), 'v': 4, 'extra': true}),
        message: noteQrUpdateAppMessage,
      );
    });

    test('rejects what is not base64url, utf-8 or a json object', () {
      _rejected(null);
      _rejected('');
      _rejected('abc+def/ghi=');
      _rejected('a'); // largo imposible
      _rejected('${_vectorD}x$_vectorD'.substring(0, 20));
      _rejected(base64Url.encode([0xff, 0xfe, 0xfd]).replaceAll('=', ''));
      _rejected(_d({'v': 1}).replaceFirst('e', 'e!'));
      _rejected(base64Url.encode(utf8.encode('[1]')).replaceAll('=', ''));
      _rejected(base64Url.encode(utf8.encode('nope')).replaceAll('=', ''));
    });

    test('rejects an unknown or missing key', () {
      _rejected(_d({..._base(), 'p': false}));
      for (final key in ['t', 'f', 'm', 'k', 'c']) {
        _rejected(_d(_base()..remove(key)));
      }
      _rejected(_d(_base()..remove('v')));
      _rejected(_d(_base()..remove('i')));
    });

    test('rejects a bad type, uuid, reason or key', () {
      _rejected(_d({..._base(), 't': 'XX'}));
      _rejected(_d({..._base(), 't': 1}));
      _rejected(_d({..._base(), 'f': 'abc'}));
      _rejected(_d({..._base(), 'f': 7}));
      _rejected(_d({..._base(), 'm': 'Otro motivo'}));
      // Un motivo de debito en una nota de credito.
      _rejected(_d({..._base(), 'm': 'Intereses o cargos adicionales'}));
      _rejected(_d({..._base(), 'k': 'corta'}));
      _rejected(_d({..._base(), 'k': 'a' * 101}));
      _rejected(_d({..._base(), 'k': 'con espacios en la llave'}));
    });

    test('rejects bad items', () {
      _rejected(_d({..._base(), 'i': <Object>[]}));
      _rejected(_d({..._base(), 'i': 'x'}));
      _rejected(
        _d({
          ..._base(),
          'i': [
            [1, 1000],
            [1, 500],
          ],
        }),
      );
      for (final entry in [
        [0, 1000],
        [1, 0],
        [-1, 10],
        [1, -5],
        [1, 1000000000001],
        [1, 10.5],
        [1.0, 10],
        ['1', 10],
        [1],
        [1, 10, 3],
      ]) {
        _rejected(
          _d({
            ..._base(),
            'i': [entry],
          }),
        );
      }
      _rejected(
        _d({
          ..._base(),
          'i': [1, 1000],
        }),
      );
    });

    test('rejects a bad total', () {
      _rejected(_d({..._base(), 'c': 0}));
      _rejected(_d({..._base(), 'c': -1}));
      _rejected(_d({..._base(), 'c': 11.6}));
      _rejected(_d({..._base(), 'c': '1160'}));
    });

    test('rejects a bad annulment', () {
      Map<String, Object?> annul() => _base()
        ..remove('i')
        ..['a'] = 1
        ..['m'] = noteAnnulmentReason;
      _rejected(_d({...annul(), 'i': <Object>[]}));
      _rejected(_d({..._base(), 'a': 1, 'm': noteAnnulmentReason}));
      _rejected(_d({...annul(), 'a': 0}));
      _rejected(_d({...annul(), 'a': true}));
      _rejected(_d({...annul(), 'm': 'Descuento posterior'}));
      _rejected(
        _d({
          ...annul(),
          't': 'ND',
          'm': 'Intereses o cargos adicionales',
        }),
      );
    });

    test('rejects a payload that makes the url longer than the limit', () {
      final long = {
        ..._base(),
        'i': [
          for (var i = 1; i <= 120; i++) [i, 1000000 + i],
        ],
      };
      _rejected(_d(long));
    });
  });

  group('noteQrTarget', () {
    test('accepts the nota link and keeps d', () {
      final target = noteQrTarget('seniat://app/nota?d=$_vectorD');
      expect(target, isNotNull);
      expect(target!.path, '/nota');
      expect(target.queryParameters, {'d': _vectorD});
      expect(noteQrTarget('  seniat://app/nota?d=$_vectorD \n'), isNotNull);
    });

    test('rejects other links, extra parameters and long urls', () {
      expect(noteQrTarget('seniat://app/factura?d=$_vectorD'), isNull);
      expect(noteQrTarget('https://app/nota?d=$_vectorD'), isNull);
      expect(noteQrTarget('seniat://otro/nota?d=$_vectorD'), isNull);
      expect(noteQrTarget('seniat://app/nota'), isNull);
      expect(noteQrTarget('seniat://app/nota?d=$_vectorD&x=1'), isNull);
      expect(noteQrTarget('seniat://app/nota?x=$_vectorD'), isNull);
      expect(noteQrTarget('seniat://app/nota?d=a&d=b'), isNull);
      expect(noteQrTarget('seniat://app/nota?d=ab%20cd'), isNull);
      expect(noteQrTarget('seniat://app/nota?d=${'a' * 1400}'), isNull);
    });

    test('the limit is 1370 characters, QR version 30 (10/12)', () {
      expect(noteQrMaxUrlLength, 1370);
      const prefix = 'seniat://app/nota?d=';
      final fits = '$prefix${'a' * (1370 - prefix.length)}';
      expect(fits, hasLength(1370));
      expect(noteQrTarget(fits), isNotNull);
      expect(noteQrTarget('${fits}a'), isNull);
      expect(noteQrTarget('no es un enlace'), isNull);
    });
  });

  group('noteItemsFromQr', () {
    NoteQrData data({
      List<NoteQrLine> lines = const [NoteQrLine(line: 1, cents: 1000)],
      int total = 1160,
      NoteKind kind = NoteKind.credit,
      bool annulment = false,
    }) => NoteQrData(
      kind: kind,
      invoiceId: _invoiceId,
      reason: annulment ? noteAnnulmentReason : _reason,
      key: _key,
      totalCents: total,
      lines: lines,
      annulment: annulment,
    );

    test('takes description and rate from the invoice line', () {
      final result = noteItemsFromQr(_invoice(), data());
      expect(result, isA<NoteQrItemsOk>());
      final ok = result as NoteQrItemsOk;
      expect(ok.items.single.description, 'Servicio | diseño');
      expect(ok.items.single.quantity, 1);
      expect(ok.items.single.priceCents, 1000);
      expect(ok.items.single.vat.code, 'G');
      expect(ok.pricesIncludeVat, isFalse);
      expect(ok.totalCents, 1160);
    });

    test('the intent built from the QR is the one the core builds', () {
      final qr = _ok(_vectorD);
      final ok = noteItemsFromQr(_invoice(), qr) as NoteQrItemsOk;
      final intent = noteSigningIntent(
        kind: qr.kind,
        invoiceId: qr.invoiceId,
        reason: qr.reason,
        adjustmentType: qr.adjustmentType,
        items: ok.items,
        idempotencyKey: qr.key,
        pricesIncludeVat: ok.pricesIncludeVat,
      );
      // Mismo formato que IntencionNotaTest.VECTOR_CON_TIPO del core.
      expect(
        intent,
        'NOTA_CREDITO\n'
        'factura=$_invoiceId\n'
        'tipoAjuste=ERROR_PRECIO\n'
        'motivo=$_reason\n'
        'item=17:Servicio | diseño|1|10|G\n'
        'preciosIncluyenIva=false\n'
        'llave=$_key',
      );
    });

    test('rejects a missing line, an unknown rate and an excess', () {
      const mismatch = NoteQrItemsRejected(noteQrMismatchMessage);
      expect(
        (noteItemsFromQr(
          _invoice(),
          data(lines: const [NoteQrLine(line: 9, cents: 10)]),
        ) as NoteQrItemsRejected).message,
        mismatch.message,
      );
      expect(
        noteItemsFromQr(
          _invoice(),
          // La linea 1 vale 50,00 y se acreditan 50,01.
          data(lines: const [NoteQrLine(line: 1, cents: 5001)], total: 5802),
        ),
        isA<NoteQrItemsRejected>(),
      );
      final odd = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'X',
            quantity: 1,
            unitPriceCents: 5000,
            rateCode: 'P',
            rateLabel: '',
            amountCents: 5000,
          ),
        ],
      );
      expect(noteItemsFromQr(odd, data()), isA<NoteQrItemsRejected>());
    });

    test('a debit may pass the line amount', () {
      final result = noteItemsFromQr(
        _invoice(),
        data(
          kind: NoteKind.debit,
          lines: const [NoteQrLine(line: 1, cents: 9000)],
          total: 10440,
        ),
      );
      expect(result, isA<NoteQrItemsOk>());
    });

    test('a v2 credit returns several units up to the invoiced ones', () {
      // La linea 2 son 2 x 30,00 exentos.
      final ok = noteItemsFromQr(
        _invoice(),
        data(
          lines: const [NoteQrLine(line: 2, quantity: 2, cents: 3000)],
          total: 6000,
        ),
      ) as NoteQrItemsOk;
      expect(ok.items.single.quantity, 2);
      expect(ok.items.single.priceCents, 3000);
      expect(
        noteItemsFromQr(
          _invoice(),
          data(
            lines: const [NoteQrLine(line: 2, quantity: 3, cents: 1000)],
            total: 3000,
          ),
        ),
        isA<NoteQrItemsRejected>(),
      );
      expect(
        noteItemsFromQr(
          _invoice(),
          data(
            lines: const [NoteQrLine(line: 2, quantity: 2, cents: 3001)],
            total: 6002,
          ),
        ),
        isA<NoteQrItemsRejected>(),
      );
    });

    test('rejects when the recalculated total is not c', () {
      expect(
        noteItemsFromQr(_invoice(), data(total: 1161)),
        isA<NoteQrItemsRejected>(),
      );
    });

    test('two lines add their own rates', () {
      final result = noteItemsFromQr(
        _invoice(),
        data(
          lines: const [
            NoteQrLine(line: 1, cents: 1000),
            NoteQrLine(line: 2, cents: 500),
          ],
          total: 1660,
        ),
      );
      expect(result, isA<NoteQrItemsOk>());
    });

    test('an annulment takes every line as it is', () {
      // 50,00 G + 2 x 30,00 E = 110,00 + 8,00 de IVA.
      final ok = noteItemsFromQr(
        _invoice(),
        data(annulment: true, total: 11800),
      ) as NoteQrItemsOk;
      expect(ok.items, hasLength(2));
      expect(ok.items[1].quantity, 2);
      expect(ok.items[1].priceCents, 3000);
      expect(ok.pricesIncludeVat, isFalse);
    });

    test('an annulment of an invoice with VAT included uses its flag and '
        'its total', () {
      final invoice = _invoice(includesVat: true);
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: invoice.totals.total),
      ) as NoteQrItemsOk;
      expect(ok.pricesIncludeVat, isTrue);
      expect(
        noteItemsFromQr(invoice, data(annulment: true, total: 1)),
        isA<NoteQrItemsRejected>(),
      );
      // Una nota normal sobre esa factura sigue firmando sin IVA incluido.
      expect(
        (noteItemsFromQr(invoice, data()) as NoteQrItemsOk).pricesIncludeVat,
        isFalse,
      );
    });

    test('an annulment credits the net of the lines with a discount', () {
      // Silla 2 x 100 G con descuento 50 + Mesa 1 x 300 G: total 522.
      final invoice = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Silla',
            quantity: 2,
            unitPriceCents: 10000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 20000,
            discountCents: 5000,
            discountDescription: 'Promoción 2x1',
          ),
          FiscalDocumentLine(
            line: 2,
            description: 'Mesa',
            quantity: 1,
            unitPriceCents: 30000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 30000,
          ),
        ],
      );
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: 52200),
      ) as NoteQrItemsOk;

      expect(ok.items[0].description, 'Silla');
      expect(ok.items[0].quantity, 2);
      expect(ok.items[0].priceCents, 7500);
      expect(ok.items[1].quantity, 1);
      expect(ok.items[1].priceCents, 30000);
      expect(ok.totalCents, 52200);
      final intent = noteSigningIntent(
        kind: NoteKind.credit,
        invoiceId: _invoiceId,
        reason: noteAnnulmentReason,
        items: ok.items,
        idempotencyKey: _key,
      );
      expect(intent, contains('Silla'));
      expect(intent, isNot(contains('100.00')));
    });

    test('an annulment of a net that does not split goes as 1 x net', () {
      final invoice = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Silla',
            quantity: 3,
            unitPriceCents: 10000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 30000,
            discountCents: 1000,
            discountDescription: 'Promo',
          ),
        ],
      );
      // 290,00 + 16 % = 336,40.
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: 33640),
      ) as NoteQrItemsOk;
      expect(ok.items.single.quantity, 1);
      expect(ok.items.single.priceCents, 29000);
    });

    test('an annulment leaves out a line given away entirely', () {
      final invoice = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Silla',
            quantity: 1,
            unitPriceCents: 10000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 10000,
          ),
          FiscalDocumentLine(
            line: 2,
            description: 'Regalo',
            quantity: 1,
            unitPriceCents: 2000,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 2000,
            discountCents: 2000,
            discountDescription: 'Obsequio',
          ),
        ],
      );
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: 11600),
      ) as NoteQrItemsOk;
      expect(ok.items.single.description, 'Silla');
    });

    test('a discounted line with a decimal quantity goes as 1 x net', () {
      final invoice = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Harina',
            quantity: 1.5,
            unitPriceCents: 1000,
            rateCode: 'E',
            rateLabel: '',
            amountCents: 1500,
            discountCents: 100,
            discountDescription: 'Promo',
          ),
        ],
      );
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: 1400),
      ) as NoteQrItemsOk;
      expect(ok.items.single.quantity, 1);
      expect(ok.items.single.priceCents, 1400);
    });

    test('an annulment with VAT included credits the net with its flag', () {
      final invoice = _invoice(
        includesVat: true,
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Silla',
            quantity: 1,
            unitPriceCents: 11600,
            rateCode: 'G',
            rateLabel: '16 %',
            amountCents: 11600,
            discountCents: 1160,
            discountDescription: 'Promo',
          ),
        ],
      );
      final ok = noteItemsFromQr(
        invoice,
        data(annulment: true, total: invoice.totals.total),
      ) as NoteQrItemsOk;
      expect(ok.pricesIncludeVat, isTrue);
      // 116,00 - 11,60 = 1 x 104,40.
      expect(ok.items.single.quantity, 1);
      expect(ok.items.single.priceCents, 10440);
      // El core la recalcula con IVA incluido: base 90,00 e IVA 14,40.
      final t = computeDraftTotals(ok.items, pricesIncludeVat: true);
      expect(t.baseOf(VatRate.general), 9000);
      expect(t.vatOf(VatRate.general), 1440);
    });

    test('an annulment with decimal quantities is not signed', () {
      final invoice = _invoice(
        lines: const [
          FiscalDocumentLine(
            line: 1,
            description: 'Harina',
            quantity: 1.5,
            unitPriceCents: 1000,
            rateCode: 'E',
            rateLabel: '',
            amountCents: 1500,
          ),
        ],
      );
      final result = noteItemsFromQr(
        invoice,
        data(annulment: true, total: 1500),
      );
      expect((result as NoteQrItemsRejected).message, noteQrFractionalMessage);
    });
  });

  test('the intent carries the VAT flag of an annulment', () {
    String intent({required bool includes}) => noteSigningIntent(
      kind: NoteKind.credit,
      invoiceId: _invoiceId,
      reason: noteAnnulmentReason,
      items: const [],
      idempotencyKey: _key,
      pricesIncludeVat: includes,
    );
    expect(intent(includes: true), contains('preciosIncluyenIva=true\n'));
    expect(intent(includes: false), contains('preciosIncluyenIva=false\n'));
  });
}
