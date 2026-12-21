import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/note_signing.dart';

/// El mismo vector esta en el core-facturador (`IntencionNotaTest.VECTOR`):
/// si uno cambia, el otro tambien, o la firma del telefono deja de verificar.
const _vector =
    'NOTA_CREDITO\n'
    'factura=3fa85f64-5717-4562-b3fc-2c963f66afa6\n'
    'motivo=Descuento posterior\n'
    'item=17:Servicio | diseño|1|100.5|G\n'
    'item=6:Taller|2|15000|E\n'
    'preciosIncluyenIva=false\n'
    'llave=abc123';

/// `IntencionNotaTest.VECTOR_CON_TIPO` del core: la nota de credito con
/// `tipoAjuste` (10/12) agrega esa linea entre `factura` y `motivo`.
const _vectorWithType =
    'NOTA_CREDITO\n'
    'factura=3fa85f64-5717-4562-b3fc-2c963f66afa6\n'
    'tipoAjuste=ERROR_PRECIO\n'
    'motivo=Se cobró la tarifa vieja\n'
    'item=6:Taller|2|15000|E\n'
    'preciosIncluyenIva=false\n'
    'llave=abc123';

const _items = [
  ContingencyItem(
    description: 'Servicio | diseño',
    quantity: 1,
    priceCents: 10050,
    vat: VatRate.general,
  ),
  ContingencyItem(
    description: 'Taller',
    quantity: 2,
    priceCents: 1500000,
    vat: VatRate.exempt,
  ),
];

String _intent({
  NoteKind kind = NoteKind.credit,
  List<ContingencyItem> items = _items,
  String key = 'abc123',
}) => noteSigningIntent(
  kind: kind,
  invoiceId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
  reason: 'Descuento posterior',
  items: items,
  idempotencyKey: key,
);

void main() {
  test('the intent matches the vector shared with the core', () {
    expect(_intent(), _vector);
  });

  test('the intent with the adjustment type matches VECTOR_CON_TIPO', () {
    final intent = noteSigningIntent(
      kind: NoteKind.credit,
      invoiceId: '3fa85f64-5717-4562-b3fc-2c963f66afa6',
      adjustmentType: NoteAdjustmentType.priceError,
      reason: 'Se cobró la tarifa vieja',
      items: const [
        ContingencyItem(
          description: 'Taller',
          quantity: 2,
          priceCents: 1500000,
          vat: VatRate.exempt,
        ),
      ],
      idempotencyKey: 'abc123',
    );

    expect(intent, _vectorWithType);
    expect(intent, isNot(endsWith('\n')));
  });

  test('without the adjustment type the intent has no tipoAjuste line', () {
    expect(_intent(), isNot(contains('tipoAjuste')));
    expect(_intent(kind: NoteKind.debit), isNot(contains('tipoAjuste')));
  });

  test('each adjustment type signs its own code', () {
    for (final type in NoteAdjustmentType.values) {
      final intent = noteSigningIntent(
        kind: NoteKind.credit,
        invoiceId: 'f',
        adjustmentType: type,
        reason: 'm',
        items: _items,
        idempotencyKey: 'k',
      );
      expect(
        intent,
        contains('\nfactura=f\ntipoAjuste=${type.code}\nmotivo=m\n'),
      );
    }
  });

  test('any change in the note changes the intent', () {
    expect(_intent(kind: NoteKind.debit), startsWith('NOTA_DEBITO\n'));
    expect(_intent(key: 'otra'), isNot(_vector));
    expect(
      _intent(
        items: const [
          ContingencyItem(
            description: 'Servicio | diseño',
            quantity: 1,
            priceCents: 10051,
            vat: VatRate.general,
          ),
        ],
      ),
      isNot(_vector),
    );
  });

  test('an additional line signs only the letter A (IntencionNotaTest)', () {
    final intent = _intent(
      items: const [
        ContingencyItem(
          description: 'Caviar 50 g',
          quantity: 1,
          priceCents: 13100,
          vat: VatRate.additional,
        ),
      ],
    );

    expect(intent, contains('item=11:Caviar 50 g|1|131|A\n'));
    expect(intent, isNot(contains('31 %')));
    expect(intent, isNot(contains('adicional')));
    // El vector compartido no cambia.
    expect(_intent(), _vector);
  });

  test('the intent signs the description as sent, cut to 250', () {
    final long = 'a' * 300;
    final intent = _intent(
      items: [
        ContingencyItem(
          description: long,
          quantity: 1,
          priceCents: 100,
          vat: VatRate.general,
        ),
      ],
    );

    expect(intent, contains('item=250:${'a' * 250}|1|1|G'));
    expect(noteItemDescription(long), hasLength(250));
  });

  test('centsAsDecimal drops trailing zeros like the core', () {
    expect(centsAsDecimal(10050), '100.5');
    expect(centsAsDecimal(1500000), '15000');
    expect(centsAsDecimal(5), '0.05');
    expect(centsAsDecimal(10), '0.1');
    expect(centsAsDecimal(1234), '12.34');
  });
}
