import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/fiscal_document_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/issuer_condition.dart';

import '../../../support/document_detail_fixtures.dart';

const _igtf = 'El IGTF del 3 % se calcula ...';
const _providencia = 'Providencia SNAT/2024/000102';
const _seniat = 'Av. Urdaneta';
const _range = 'Rango de control 00000001 al 00001000';

void main() {
  group('FiscalPartyDto.condicionIva', () {
    test('maps ORDINARIO, FORMAL and null', () {
      FiscalParty party(Object? code) => FiscalPartyDto.fromJson({
        'rif': 'V123456789',
        'nombre': 'Ana',
        'especial': null,
        'condicionIva': code,
      }).toEntity();

      expect(party('ORDINARIO').vatCondition, IssuerVatCondition.ordinary);
      expect(party('FORMAL').vatCondition, IssuerVatCondition.formal);
      expect(party(null).vatCondition, isNull);
      expect(party('OTRO').vatCondition, isNull);
      expect(party(null).special, isNull);
    });
  });

  group('documentLegends', () {
    test('a formal issuer: the core legend goes apart, once', () {
      final d = fullDoc(
        issuerVatCondition: IssuerVatCondition.formal,
        legends: const [
          'CONTRIBUYENTE FORMAL · SIN DERECHO A CRÉDITO FISCAL',
          _igtf,
          _providencia,
          _seniat,
          _range,
        ],
      );

      final split = documentLegends(d);

      expect(split.formal, formalIssuerLegend);
      // Las demas conservan su orden y su posicion para el PDF.
      expect(split.legends, [_igtf, _providencia, _seniat, _range]);
    });

    test('an ordinary issuer has no formal legend', () {
      final d = fullDoc(
        issuerVatCondition: IssuerVatCondition.ordinary,
        legends: const [_igtf, _providencia],
      );

      final split = documentLegends(d);

      expect(split.formal, isNull);
      expect(split.legends, [_igtf, _providencia]);
    });

    test('a proforma of a formal issuer takes it from condicionIva', () {
      final d = fullDoc(
        type: FiscalDocumentType.proforma,
        issuerVatCondition: IssuerVatCondition.formal,
      );

      expect(documentLegends(d).formal, formalIssuerLegend);
      expect(documentLegends(d).legends, isEmpty);
    });

    test('without condicionIva and without legends there is none', () {
      final d = fullDoc(type: FiscalDocumentType.proforma);

      expect(documentLegends(d).formal, isNull);
    });

    test('a draft of a formal issuer without legends gets it once', () {
      final d = fullDoc(issuerVatCondition: IssuerVatCondition.formal);

      final split = documentLegends(d);

      expect(split.formal, formalIssuerLegend);
      expect(split.legends, isEmpty);
    });
  });

  test('the IGTF notice applies to every issuer and partial payments', () {
    expect(foreignCurrencyIgtfNotice, contains('total o parcial'));
    expect(foreignCurrencyIgtfNotice, contains('3 %'));
  });

  group('issuerWithCondition', () {
    const issuer = FiscalParty(
      taxId: 'J000000011',
      name: 'COMERCIO',
      address: 'Caracas',
      email: 'a@b.ve',
      phone: '0212',
      special: true,
      vatCondition: IssuerVatCondition.ordinary,
    );

    test('only the condition changes', () {
      final formal = issuerWithCondition(issuer, IssuerVatCondition.formal);

      expect(formal.vatCondition, IssuerVatCondition.formal);
      expect(
        issuerWithCondition(formal, IssuerVatCondition.ordinary),
        issuer,
      );
      expect(issuerWithCondition(issuer, null).vatCondition, isNull);
    });
  });
}
