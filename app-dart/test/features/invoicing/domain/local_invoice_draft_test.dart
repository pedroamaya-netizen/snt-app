import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/local_draft_store.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/local_invoice_draft.dart';

import '../../../support/in_memory_secure_storage.dart';

LocalInvoiceDraft _draft({bool proforma = false}) => LocalInvoiceDraft(
  savedAt: DateTime.utc(2026, 12, 18, 15),
  proforma: proforma,
  general: false,
  clientTaxId: 'J403456789',
  place: 'Caracas',
  items: const [
    LocalDraftItem(
      description: 'Reloj',
      quantity: '2',
      price: '2150000',
      vat: VatRate.additional,
    ),
    LocalDraftItem(
      description: '',
      quantity: '1',
      price: '',
      vat: VatRate.general,
    ),
  ],
  promotions: const [
    LocalDraftPromotion(itemIndex: 0, amount: '500', description: 'Promo'),
  ],
);

void main() {
  group('LocalInvoiceDraft', () {
    test('survives a round trip through its JSON', () {
      final back = LocalInvoiceDraft.decode(_draft().encode())!;

      expect(back.savedAt, DateTime.utc(2026, 12, 18, 15));
      expect(back.proforma, isFalse);
      expect(back.clientTaxId, 'J403456789');
      expect(back.place, 'Caracas');
      expect(back.items, hasLength(2));
      expect(back.items.first.vat, VatRate.additional);
      expect(back.items.first.price, '2150000');
      expect(back.promotions.single.itemIndex, 0);
      expect(back.itemCount, 1);
      expect(back.hasContent, isTrue);
    });

    test('an empty draft has nothing worth saving', () {
      final empty = LocalInvoiceDraft(
        savedAt: DateTime.utc(2026),
        proforma: false,
        general: true,
        clientTaxId: '',
        place: '',
        items: const [
          LocalDraftItem(
            description: ' ',
            quantity: '1',
            price: '',
            vat: VatRate.general,
          ),
        ],
        promotions: const [],
      );

      expect(empty.hasContent, isFalse);
    });

    test('a damaged value is ignored, never thrown', () {
      expect(LocalInvoiceDraft.decode(null), isNull);
      expect(LocalInvoiceDraft.decode(''), isNull);
      expect(LocalInvoiceDraft.decode('no es json'), isNull);
      expect(LocalInvoiceDraft.decode('{"version":2}'), isNull);
      expect(LocalInvoiceDraft.decode('{"version":1}'), isNull);
      expect(LocalInvoiceDraft.decode('[1,2]'), isNull);
    });

    test('an unknown rate falls back to the general one', () {
      final item = LocalDraftItem.fromJson({'alicuota': 'ZZ'})!;

      expect(item.vat, VatRate.general);
    });
  });

  group('LocalDraftStore', () {
    test('keeps one draft per account and per kind', () async {
      final storage = InMemorySecureStorage();
      final store = LocalDraftStore(storage);

      await store.write('J1', _draft());
      await store.write('J1', _draft(proforma: true));
      await store.write('J2', _draft());

      expect(storage.values, hasLength(3));
      expect((await store.read('J1', proforma: false))!.proforma, isFalse);
      expect((await store.read('J1', proforma: true))!.proforma, isTrue);
      expect(await store.read('J3', proforma: false), isNull);

      await store.delete('J1', proforma: false);
      expect(await store.read('J1', proforma: false), isNull);
      expect(await store.read('J2', proforma: false), isNotNull);
    });

    test('a failing storage never throws', () async {
      final store = LocalDraftStore(ThrowingSecureStorage());

      expect(await store.write('J1', _draft()), isFalse);
      expect(await store.read('J1', proforma: false), isNull);
      await store.delete('J1', proforma: false);
    });
  });
}
