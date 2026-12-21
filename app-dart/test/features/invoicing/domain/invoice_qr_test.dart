import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/invoice_qr.dart';

void main() {
  group('invoiceQrCode', () {
    test('lleva el prefijo y el RIF sin guiones', () {
      expect(invoiceQrCode('V-12345678-9'), 'SENIAT:RIF:V123456789');
    });

    test('pasa el RIF a mayusculas', () {
      expect(invoiceQrCode('j-00000002-2'), 'SENIAT:RIF:J000000022');
    });
  });

  group('rifFromInvoiceQr', () {
    test('lee el codigo con prefijo', () {
      expect(rifFromInvoiceQr('SENIAT:RIF:V123456789'), 'V123456789');
    });

    test('acepta el prefijo en minusculas', () {
      expect(rifFromInvoiceQr('seniat:rif:v123456789'), 'V123456789');
    });

    test('quita guiones y espacios del RIF con prefijo', () {
      expect(rifFromInvoiceQr('  SENIAT:RIF:J-00000002-2 '), 'J000000022');
    });

    test('acepta un RIF suelto, con o sin guiones', () {
      expect(rifFromInvoiceQr('J-00000002-2'), 'J000000022');
      expect(rifFromInvoiceQr('v123456789'), 'V123456789');
    });

    test('rechaza texto que no es un RIF', () {
      expect(rifFromInvoiceQr('hola mundo'), isNull);
      expect(rifFromInvoiceQr('X-123'), isNull);
      expect(rifFromInvoiceQr(''), isNull);
    });

    test('rechaza el QR del certificado', () {
      expect(
        rifFromInvoiceQr('seniat://app/certificado?rif=J000000022'),
        isNull,
      );
    });

    test('rechaza el prefijo sin RIF', () {
      expect(rifFromInvoiceQr('SENIAT:RIF:'), isNull);
      expect(rifFromInvoiceQr('SENIAT:RIF:  '), isNull);
    });

    test('es la inversa de invoiceQrCode', () {
      expect(rifFromInvoiceQr(invoiceQrCode('G-20000001-0')), 'G200000010');
    });
  });
}
