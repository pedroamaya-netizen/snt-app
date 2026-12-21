import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_totals_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';

const _items = [
  ContingencyItem(
    description: 'Consultoría',
    quantity: 1,
    priceCents: 10000,
    vat: VatRate.general,
  ),
];

ProformaRequest _request({
  PaymentForm form = PaymentForm.bolivares,
}) => ProformaRequest(
  issuer: const FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
  receiver: const FiscalParty(taxId: 'J403456789', name: 'CLIENTE C.A.'),
  place: 'Caracas',
  items: _items,
  form: form,
  condition: PaymentCondition.cash,
);

void main() {
  group('igtfCents', () {
    test('is 3 % half-up in foreign currency', () {
      expect(igtfCents(10000, PaymentForm.foreign), 300);
      // 3 % de 1,50 = 0,045 → sube a 0,05.
      expect(igtfCents(150, PaymentForm.foreign), 5);
      // 3 % de 1,49 = 0,0447 → baja a 0,04.
      expect(igtfCents(149, PaymentForm.foreign), 4);
    });

    test('is zero in bolivares', () {
      expect(igtfCents(10000, PaymentForm.bolivares), 0);
    });
  });

  group('ProformaRequest.toJson', () {
    test('omits the optional payment fields when they do not apply', () {
      final json = _request().toJson();

      expect(json, isNot(contains('banco')));
      expect(json, isNot(contains('diasCredito')));
      expect(json, isNot(contains('tasaBcv')));
      expect(json['emisor'] as Map, isNot(contains('rif')));
    });

    test('sends the BCV rate only when there is one', () {
      const withRate = ProformaRequest(
        issuer: FiscalParty(taxId: 'J000000011', name: 'EMISOR'),
        receiver: FiscalParty(taxId: 'J403456789', name: 'CLIENTE'),
        place: 'Caracas',
        items: [],
        form: PaymentForm.foreign,
        condition: PaymentCondition.cash,
        bcvRate: 918.7662,
      );

      expect(withRate.toJson()['tasaBcv'], 918.7662);
    });

    test('formatExchangeRate uses four decimals and dots for thousands', () {
      expect(formatExchangeRate(918.7662), '918,7662');
      expect(formatExchangeRate(1234.5), '1.234,5000');
    });

    test(
      'never sends medioPago or banco and sends the receiver as not special',
      () {
        final json = _request().toJson();

        expect(json.containsKey('medioPago'), isFalse);
        expect(json.containsKey('banco'), isFalse);
        expect((json['receptor'] as Map)['especial'], isFalse);
      },
    );
  });

  group('ProformaRequest.toJson limits', () {
    test('trims issuer, receiver and item text to the core limits', () {
      final long = 'á' * 400;
      final json = ProformaRequest(
        issuer: FiscalParty(
          taxId: 'J000000011',
          name: long,
          address: long,
          email: long,
          phone: long,
        ),
        receiver: FiscalParty(
          taxId: 'J403456789',
          name: long,
          address: long,
          email: long,
          phone: long,
        ),
        place: long,
        items: [
          ContingencyItem(
            description: long,
            quantity: 1,
            priceCents: 100,
            vat: VatRate.general,
          ),
        ],
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      ).toJson();

      final issuer = json['emisor'] as Map;
      expect((issuer['nombre'] as String).length, 150);
      expect((issuer['domicilio'] as String).length, 250);
      expect((issuer['correo'] as String).length, 100);
      expect((issuer['telefono'] as String).length, 30);
      final receiver = json['receptor'] as Map;
      expect((receiver['nombre'] as String).length, 150);
      // 08/12: del cliente juridico viaja el domicilio (250); correo y
      // telefono no (07/12).
      expect((receiver['domicilio'] as String).length, 250);
      expect(
        receiver.keys,
        unorderedEquals(['rif', 'nombre', 'domicilio', 'especial']),
      );
      final item = (json['items'] as List).single as Map;
      expect((item['descripcion'] as String).length, 250);
      expect((json['lugarEmision'] as String).length, 80);
    });

    test('leaves short text untouched and never splits a surrogate pair', () {
      expect(limitText('corto', 150), 'corto');
      expect(limitText('ab😀', 3), 'ab');
    });
  });

  group('draftDocument', () {
    test('computes totals and the IGTF in foreign currency', () {
      final doc = draftDocument(
        _request(form: PaymentForm.foreign),
        proforma: false,
        now: DateTime.utc(2026, 11, 18),
      );

      expect(doc.totals.total, 11600);
      expect(doc.totals.igtf, 348);
      expect(doc.totals.totalToPay, 11948);
      expect(doc.type, FiscalDocumentType.invoice);
    });

    test(
      'computes the additional rate A like the core (guide 5.6 example)',
      () {
        // 1 item A de 1.000 + 1 item G de 100 + 2 exentos de 50, en divisas.
        const request = ProformaRequest(
          issuer: FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
          receiver: FiscalParty(taxId: 'J403456789', name: 'CLIENTE'),
          place: 'Caracas',
          items: [
            ContingencyItem(
              description: 'Caviar importado 50 g',
              quantity: 1,
              priceCents: 100000,
              vat: VatRate.additional,
            ),
            ContingencyItem(
              description: 'Flete',
              quantity: 1,
              priceCents: 10000,
              vat: VatRate.general,
            ),
            ContingencyItem(
              description: 'Harina',
              quantity: 2,
              priceCents: 5000,
              vat: VatRate.exempt,
            ),
          ],
          form: PaymentForm.foreign,
          condition: PaymentCondition.cash,
        );

        final doc = draftDocument(
          request,
          proforma: false,
          now: DateTime.utc(2026, 11, 24),
        );

        expect(doc.totals.additionalBase, 100000);
        expect(doc.totals.additionalVat, 31000);
        expect(doc.totals.generalVat, 1600);
        expect(doc.totals.totalVat, 32600);
        expect(doc.totals.total, 152600);
        expect(doc.totals.igtf, 4578);
        expect(doc.totals.totalToPay, 157178);
        expect(doc.lines.first.rateCode, 'A');
        expect(
          doc.lines.first.rateLabel,
          'IVA 16 % + 15 % (adicional suntuario)',
        );
        expect(
          request.toJson()['items'],
          contains(containsPair('alicuota', 'A')),
        );
      },
    );

    test('rounds the additional VAT half up on its own base', () {
      // 0,50 * 31 % = 0,155 -> 0,16.
      final totals = computeTotals(const [
        ContingencyItem(
          description: 'x',
          quantity: 1,
          priceCents: 50,
          vat: VatRate.additional,
        ),
      ]);

      expect(totals.vatCents, 16);
      expect(totals.totalCents, 66);
    });
  });

  test('the rates offered: A in documents, not in contingency', () {
    expect(VatRate.documentRates.map((r) => r.code), ['G', 'R', 'A', 'E']);
    expect(VatRate.contingencyRates.map((r) => r.code), ['G', 'R', 'E']);
    expect(VatRate.fromCode('A'), VatRate.additional);
    expect(VatRate.additional.optionLabel, '16 % + 15 % (adicional suntuario)');
    expect(baseRowLabel(VatRate.additional), 'Base imponible 16 % + 15 %');
  });

  group('clientTaxIdOf', () {
    test('nine digits are the RIF as written', () {
      expect(clientTaxIdOf('J', '000000011'), 'J000000011');
      expect(clientTaxIdOf('V', '123456789'), 'V123456789');
    });

    test('a V or E cedula gets its check digit', () {
      expect(clientTaxIdOf('V', '13854622'), 'V138546221');
      expect(
        clientTaxIdOf('V', ' 1234567 '),
        personRifOf('V-1234567')!.replaceAll('-', ''),
      );
      expect(isValidTaxId(clientTaxIdOf('E', '81234567')), isTrue);
    });

    test('other letters and lengths are left for taxIdProblem', () {
      expect(clientTaxIdOf('J', '1234'), 'J1234');
      expect(taxIdProblem(clientTaxIdOf('J', '1234')), isNotNull);
      expect(taxIdProblem(clientTaxIdOf('V', '')), isNotNull);
    });
  });

  group('factura general y personalizada', () {
    test('the general invoice sends clienteGeneral and no receptor', () {
      final json = const ProformaRequest(
        issuer: FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
        receiver: generalClient,
        place: 'Caracas',
        items: _items,
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      ).toJson();

      expect(json['clienteGeneral'], isTrue);
      expect(json.containsKey('receptor'), isFalse);
      expect(isGeneralClient(generalClient), isTrue);
      expect(generalClient.name, 'Cliente');
      expect(generalClient.taxId, '-1');
    });

    test('a personalized invoice sends only name, RIF and special', () {
      final json = _request().toJson();

      expect(json.containsKey('clienteGeneral'), isFalse);
      expect(json['receptor'], {
        'rif': 'J403456789',
        'nombre': 'CLIENTE C.A.',
        'especial': false,
      });
    });
  });

  group('pago mixto', () {
    test('bolivarCentsOfUsd rounds half up like the core', () {
      // 10,00 US\$ × 650 = 6.500,00 Bs.
      expect(bolivarCentsOfUsd(1000, 650), 650000);
      // 10,33 × 36,5871 = 377,944743 -> 377,94
      expect(bolivarCentsOfUsd(1033, 36.5871), 37794);
    });

    test('the IGTF is 3 % of the foreign part only', () {
      expect(
        igtfCents(1924000, PaymentForm.mixed, foreignBolivarCents: 650000),
        19500,
      );
      expect(igtfCents(1924000, PaymentForm.foreign), 57720);
      expect(igtfCents(1924000, PaymentForm.bolivares), 0);
    });

    test('usdCentsOf reads comma or dot decimals and rejects the rest', () {
      expect(usdCentsOf('10'), 1000);
      expect(usdCentsOf('10,5'), 1050);
      expect(usdCentsOf('1.250,75'), 125075);
      expect(usdCentsOf('10.25'), 1025);
      expect(usdCentsOf(''), isNull);
      expect(usdCentsOf('10,123'), isNull);
      expect(usdCentsOf('abc'), isNull);
    });

    test(
      'mixedAmountProblem needs a rate, an amount and less than the total',
      () {
        expect(
          mixedAmountProblem(usdCents: 1000, totalCents: 11600, rate: null),
          isNotNull,
        );
        expect(
          mixedAmountProblem(usdCents: null, totalCents: 11600, rate: 650),
          'Escribe cuánto paga en divisas.',
        );
        // 1 US\$ × 650 = 650 Bs. cubre 116 Bs.: eso es pagar en divisas.
        expect(
          mixedAmountProblem(usdCents: 100, totalCents: 11600, rate: 650),
          'Eso cubre todo el total: elige Divisas.',
        );
        expect(
          mixedAmountProblem(usdCents: 10, totalCents: 11600, rate: 650),
          isNull,
        );
      },
    );

    test('toJson sends montoDivisas only with the mixed form', () {
      final mixed = const ProformaRequest(
        issuer: FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
        receiver: generalClient,
        place: 'Caracas',
        items: _items,
        form: PaymentForm.mixed,
        condition: PaymentCondition.cash,
        bcvRate: 650,
        foreignPaidCents: 1050,
      ).toJson();
      expect(mixed['formaPago'], 'MIXTO');
      expect(mixed['montoDivisas'], 10.5);
      expect(_request().toJson().containsKey('montoDivisas'), isFalse);
    });

    test('draftDocument charges the IGTF on the foreign part', () {
      final doc = draftDocument(
        const ProformaRequest(
          issuer: FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
          receiver: generalClient,
          place: 'Caracas',
          items: _items,
          form: PaymentForm.mixed,
          condition: PaymentCondition.cash,
          bcvRate: 10,
          foreignPaidCents: 500,
        ),
        proforma: false,
        now: DateTime.utc(2026, 12, 7),
      );

      // 5 US\$ × 10 = 50 Bs.; IGTF 3 % = 1,50 Bs.
      expect(doc.totals.igtf, 150);
      expect(doc.totals.totalToPay, 11600 + 150);
      expect(doc.foreignPaidCents, 500);
      expect(doc.paymentForm, 'MIXTO');
    });
  });

  group('domicilio del cliente (08/12)', () {
    test('isLegalEntityRif is true only for J, G and C', () {
      for (final rif in ['J403456789', 'g-20000000-1', ' C123456789']) {
        expect(isLegalEntityRif(rif), isTrue, reason: rif);
      }
      for (final rif in ['V123456789', 'E81234567', 'P123456789', '-1', '']) {
        expect(isLegalEntityRif(rif), isFalse, reason: rif);
      }
    });

    test('receiverAddressOf keeps only the address of a legal entity', () {
      expect(
        receiverAddressOf(
          const FiscalParty(
            taxId: 'J403456789',
            name: 'C.A.',
            address: '  CALLE 5, VALENCIA ',
          ),
        ),
        'CALLE 5, VALENCIA',
      );
      expect(
        receiverAddressOf(
          const FiscalParty(taxId: 'J403456789', name: 'C.A.', address: ' '),
        ),
        isNull,
      );
      expect(
        receiverAddressOf(
          const FiscalParty(
            taxId: 'V123456789',
            name: 'MARIA',
            address: 'CARACAS',
          ),
        ),
        isNull,
      );
    });

    test('receiverAddressProblem asks the address only of a legal entity', () {
      expect(receiverAddressProblem('J403456789', '  '), isNotNull);
      expect(receiverAddressProblem('G200000001', ''), contains('domicilio'));
      expect(receiverAddressProblem('J403456789', 'VALENCIA'), isNull);
      expect(receiverAddressProblem('V123456789', ''), isNull);
      expect(receiverAddressProblem(generalClientTaxId, ''), isNull);
    });

    test('receiverWithAddress sets the typed address of a legal entity', () {
      const company = FiscalParty(
        taxId: 'J403456789',
        name: 'EDITORIAL C.A.',
        address: 'DEL REGISTRO',
        special: true,
      );
      expect(
        receiverWithAddress(company, '  AV. BOLIVAR '),
        const FiscalParty(
          taxId: 'J403456789',
          name: 'EDITORIAL C.A.',
          address: 'AV. BOLIVAR',
          special: true,
        ),
      );
      expect(receiverWithAddress(company, ' ').address, isNull);
      const person = FiscalParty(
        taxId: 'V123456789',
        name: 'MARIA',
        address: 'CARACAS',
      );
      expect(receiverWithAddress(person, 'CARACAS').address, isNull);
      expect(receiverWithAddress(generalClient, 'X'), generalClient);
    });

    test('toJson sends domicilio only for a legal entity receiver', () {
      ProformaRequest withReceiver(FiscalParty receiver) => ProformaRequest(
        issuer: const FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
        receiver: receiver,
        place: 'Caracas',
        items: _items,
        form: PaymentForm.bolivares,
        condition: PaymentCondition.cash,
      );

      final company = withReceiver(
        const FiscalParty(
          taxId: 'J403456789',
          name: 'CLIENTE C.A.',
          address: 'CALLE 5, VALENCIA',
        ),
      ).toJson();
      expect(
        (company['receptor'] as Map)['domicilio'],
        'CALLE 5, VALENCIA',
      );

      final person = withReceiver(
        const FiscalParty(
          taxId: 'V123456789',
          name: 'MARIA PEREZ',
          address: 'CARACAS',
          email: 'maria@example.test',
          phone: '0414',
        ),
      ).toJson();
      expect(
        (person['receptor'] as Map).keys,
        unorderedEquals(['rif', 'nombre', 'especial']),
      );
    });
  });

  group('promociones y regalos como linea en negativo (18/12)', () {
    const items = [
      ContingencyItem(
        description: 'Silla',
        quantity: 2,
        priceCents: 10000,
        vat: VatRate.general,
      ),
      ContingencyItem(
        description: 'Mesa',
        quantity: 1,
        priceCents: 30000,
        vat: VatRate.general,
      ),
    ];
    const promotions = [
      DocumentPromotion(
        description: '  Promoción 2x1 ',
        amountCents: 5000,
        giftLine: 1,
      ),
    ];

    ProformaRequest request({
      List<DocumentPromotion> promos = promotions,
    }) => ProformaRequest(
      issuer: const FiscalParty(taxId: 'J000000011', name: 'EMISOR C.A.'),
      receiver: const FiscalParty(taxId: 'J403456789', name: 'CLIENTE C.A.'),
      place: 'Caracas',
      items: items,
      promotions: promos,
      form: PaymentForm.bolivares,
      condition: PaymentCondition.cash,
    );

    test('toJson sends promociones apart and no descuento in the items', () {
      final json = request().toJson();
      final lines = json['items'] as List<dynamic>;

      expect(lines[0], {
        'descripcion': 'Silla',
        'cantidad': 2,
        'precio': 100.0,
        'alicuota': 'G',
      });
      expect(json['promociones'], [
        {
          'descripcion': 'Promoción 2x1',
          'monto': 50.0,
          'lineaRegalo': 1,
        },
      ]);
    });

    test('without promotions the key does not travel', () {
      expect(
        request(promos: const []).toJson(),
        isNot(contains('promociones')),
      );
    });

    test('toJson cuts the text of the promotion to 250', () {
      final long = request(
        promos: [
          DocumentPromotion(
            description: 'a' * 300,
            amountCents: 10,
            giftLine: 1,
          ),
        ],
      );
      final promo =
          (long.toJson()['promociones'] as List<dynamic>).single as Map;
      expect((promo['descripcion'] as String).length, 250);
    });

    test('draftDocument carries the promotion like the core response', () {
      final doc = draftDocument(
        request(),
        proforma: true,
        now: DateTime.utc(2026, 12, 18),
      );

      // Base 500 y IVA 80 no se rebajan; el total si: 580 - 50.
      expect(doc.totals.generalBase, 50000);
      expect(doc.totals.generalVat, 8000);
      expect(doc.totals.promotions, 5000);
      expect(doc.totals.total, 53000);
      expect(doc.promotions.single.giftLine, 1);
      expect(doc.lines[0].amountCents, 20000);
      expect(doc.lines[0].discountCents, isNull);
    });

    test('the credit days travel only on credit', () {
      const credit = ProformaRequest(
        issuer: FiscalParty(taxId: 'J000000011', name: 'E'),
        receiver: FiscalParty(taxId: 'J403456789', name: 'C'),
        place: 'Caracas',
        items: items,
        form: PaymentForm.bolivares,
        condition: PaymentCondition.credit,
        creditDays: 30,
      );
      expect(credit.toJson(), containsPair('condicionPago', 'CREDITO'));
      expect(credit.toJson(), containsPair('diasCredito', 30));
      expect(request().toJson(), isNot(contains('diasCredito')));
    });
  });
}
