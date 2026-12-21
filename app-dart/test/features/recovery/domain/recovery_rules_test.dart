import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_document.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';

RecoveryDocument _ci(String number) =>
    RecoveryDocument(type: RecoveryDocumentType.cedula, number: number);

RecoveryDocument _rif(String number) =>
    RecoveryDocument(type: RecoveryDocumentType.rif, number: number);

void main() {
  test('normalizeDocument drops spaces, dashes and dots', () {
    expect(normalizeDocument(' v-12.345.678 '), 'V12345678');
    expect(normalizeDocument('j-12345678-9'), 'J123456789');
  });

  group('isValidDocument', () {
    test('a cedula takes a V or E and 6 to 8 digits', () {
      expect(isValidDocument(_ci('V12345678')), isTrue);
      expect(isValidDocument(_ci('V-26848693')), isTrue);
      expect(isValidDocument(_ci('e-1.234.567')), isTrue);
      expect(isValidDocument(_ci('12345678')), isFalse);
      expect(isValidDocument(_ci('J12345678')), isFalse);
      expect(isValidDocument(_ci('V12345')), isFalse);
    });

    test('a RIF takes a letter and 9 digits', () {
      expect(isValidDocument(_rif('J123456789')), isTrue);
      expect(isValidDocument(_rif('V-27079672-5')), isTrue);
      expect(isValidDocument(_rif('J12345678')), isFalse);
      expect(isValidDocument(_rif('123456789')), isFalse);
    });
  });

  test('wireDocumentNumber sends a cedula with its letter', () {
    // core-backend 3b56aeca (2026-10-29): la cedula es `[VE][0-9]{1,8}`, sin
    // guiones ni puntos.
    expect(wireDocumentNumber(_ci('V-26848693')), 'V26848693');
    expect(wireDocumentNumber(_ci('e-1.234.567')), 'E1234567');
    expect(wireDocumentNumber(_rif('v-27079672-5')), 'V270796725');
  });

  group('isCompanyDocument', () {
    test('J, G and C RIFs are companies', () {
      for (final letter in ['J', 'G', 'C']) {
        expect(isCompanyDocument(_rif('${letter}123456789')), isTrue);
      }
    });

    test('V, E and P RIFs and any cedula are not', () {
      for (final letter in ['V', 'E', 'P']) {
        expect(isCompanyDocument(_rif('${letter}123456789')), isFalse);
      }
      expect(isCompanyDocument(_ci('V12345678')), isFalse);
    });
  });

  test('displayDestination formats a Venezuelan mobile', () {
    expect(displayDestination('+584141234567'), '+58 414-123-4567');
    expect(
      displayDestination('valeria.gonzalez@correo.com'),
      'valeria.gonzalez@correo.com',
    );
    expect(displayDestination('+5841412345'), '+5841412345');
  });

  test('the company mode masks like the design', () {
    expect(maskName('Bruno Salcedo'), 'Br••• Sa•••••');
    expect(maskName('Ana de Paz'), 'An••• de Pa•••');
    expect(maskRif('V222222222'), 'V22•••••22');
    expect(maskIdNumber('V', '22222222'), 'V-22.•••.222');
    expect(maskIdNumber('E', '845123'), 'E-845.123');
  });
}
