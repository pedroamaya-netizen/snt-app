import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/domain/certificate_qr.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';

const _id = '3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c';

void main() {
  group('proformaQrTarget', () {
    test('un QR de proforma lleva a /factura?proforma=', () {
      expect(
        proformaQrTarget('seniat://app/factura?proforma=$_id'),
        Uri.parse('/factura?proforma=$_id'),
      );
    });

    test('el id se normaliza a minusculas y se ignoran los espacios', () {
      expect(
        proformaQrTarget(
          '  seniat://app/factura?proforma=${_id.toUpperCase()}\n',
        ),
        Uri.parse('/factura?proforma=$_id'),
      );
    });

    test('lo que no es el QR de firma da null', () {
      final rejected = [
        '',
        'hola',
        'https://app/factura?proforma=$_id',
        'seniat://otro/factura?proforma=$_id',
        'seniat://app/facturas?proforma=$_id',
        'seniat://app/factura/extra?proforma=$_id',
        'seniat://app/factura',
        'seniat://app/factura?proforma=',
        'seniat://app/factura?proforma=123',
        'seniat://app/factura?proforma=${_id}0',
        'seniat://app/factura?proforma=${_id.replaceFirst('3f', 'zz')}',
        'seniat://app/factura?proforma=$_id&otro=1',
        'seniat://app/factura?otro=$_id',
        'seniat://app/factura?proforma=$_id&proforma=$_id',
        'seniat://app/certificado?proforma=$_id',
      ];
      for (final raw in rejected) {
        expect(proformaQrTarget(raw), isNull, reason: raw);
      }
    });

    test('el QR del certificado no se rompe ni lo toma este parser', () {
      const certificate = 'seniat://app/certificado?rif=V123456789';

      expect(proformaQrTarget(certificate), isNull);
      expect(
        certificateQrTarget(certificate),
        Uri.parse('/certificado?rif=V123456789'),
      );
      expect(certificateQrTarget('seniat://app/factura?proforma=$_id'), isNull);
    });
  });

  group('proformaIdFrom', () {
    test('acepta un UUID y lo devuelve en minusculas', () {
      expect(proformaIdFrom(_id), _id);
      expect(proformaIdFrom(_id.toUpperCase()), _id);
    });

    test('rechaza lo demas', () {
      for (final raw in [null, '', ' $_id', '$_id ', 'abc', '$_id/x']) {
        expect(proformaIdFrom(raw), isNull, reason: '$raw');
      }
    });
  });
}
