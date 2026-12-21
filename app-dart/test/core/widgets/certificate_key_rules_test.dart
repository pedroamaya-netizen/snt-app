import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/certificate_key_rules.dart';

void main() {
  bool ok(CertificateKeyRule rule, String key) => rule.isSatisfiedBy(key);

  test('las reglas salen en el orden del prototipo, con sus textos', () {
    expect(CertificateKeyRule.values.map((rule) => rule.label), [
      'Mínimo 8 caracteres',
      'Al menos una letra mayúscula',
      'Al menos una letra minúscula',
      'Al menos un número',
      'Al menos un símbolo (por ejemplo . @ # * -)',
      'Sin repeticiones ni secuencias (aaa, 1234)',
      'Solo letras sin acentos, números y símbolos, sin espacios',
    ]);
  });

  test('las claves buenas cumplen todas las reglas', () {
    for (final key in [
      'Fact#2026x',
      'Kx9#Lm2!Qz',
      'Ab1#Ab1#',
      'Clave.2026x',
      'Fact@2026x',
      'Fact-2026x',
    ]) {
      expect(CertificateKeyRule.allSatisfiedBy(key), isTrue, reason: key);
    }
  });

  test('el largo va de 8 a 64 caracteres', () {
    expect(ok(CertificateKeyRule.length, 'Aa1#bcd'), isFalse);
    expect(ok(CertificateKeyRule.length, 'Aa1#bcde'), isTrue);
    expect(ok(CertificateKeyRule.length, 'a' * 64), isTrue);
    expect(ok(CertificateKeyRule.length, 'a' * 65), isFalse);
    final longest = 'Fa1#${'xy' * 30}';
    expect(longest.length, 64);
    expect(CertificateKeyRule.allSatisfiedBy(longest), isTrue);
    expect(CertificateKeyRule.allSatisfiedBy('${longest}q'), isFalse);
  });

  test('pide una mayúscula', () {
    expect(ok(CertificateKeyRule.uppercase, 'fact#2026x'), isFalse);
    expect(ok(CertificateKeyRule.uppercase, 'Fact#2026x'), isTrue);
  });

  test('pide una minúscula', () {
    expect(ok(CertificateKeyRule.lowercase, 'FACT#2026X'), isFalse);
    expect(ok(CertificateKeyRule.lowercase, 'Fact#2026x'), isTrue);
  });

  test('pide un número', () {
    expect(ok(CertificateKeyRule.digit, 'Fact#Lmnopx'), isFalse);
    expect(ok(CertificateKeyRule.digit, 'Fact#2026x'), isTrue);
  });

  test('pide un símbolo ASCII imprimible, cualquiera', () {
    expect(ok(CertificateKeyRule.symbol, 'Fact2026xy'), isFalse);
    expect(ok(CertificateKeyRule.symbol, 'Fact 2026x'), isFalse);
    expect(ok(CertificateKeyRule.symbol, 'Fact€2026x'), isFalse);
    expect(ok(CertificateKeyRule.symbol, 'Fáct2026x'), isFalse);
    for (final symbol in [
      '#',
      r'$',
      '*',
      '!',
      '.',
      '@',
      '-',
      '_',
      '/',
      ':',
      '[',
      '`',
      '{',
      '~',
    ]) {
      expect(
        ok(CertificateKeyRule.symbol, 'Fact${symbol}2026x'),
        isTrue,
        reason: symbol,
      );
    }
  });

  test('no admite tres caracteres iguales seguidos, sin mirar mayúsculas', () {
    expect(ok(CertificateKeyRule.notWeak, 'Faaact#20x'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'FaAact#20x'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'Fact#2000x'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'Fact#2020x'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, 'Faact#20x'), isTrue);
  });

  test('no admite cuatro seguidos que suban o bajen de uno en uno', () {
    expect(ok(CertificateKeyRule.notWeak, 'Abc#1234x'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'Fact#4321x'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'Dcba#9x1Q'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'xAbCd#7Q9'), isFalse);
    expect(ok(CertificateKeyRule.notWeak, 'Abc#123x9'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, 'Fact#1243x'), isTrue);
  });

  test('un símbolo o el paso de letra a número corta la serie', () {
    expect(ok(CertificateKeyRule.notWeak, 'ab#12cd3'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, 'ab#cd#12'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, 'ab12#Qz9'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, '12ab#Qz9'), isTrue);
    expect(ok(CertificateKeyRule.notWeak, 'x1ab2c#Q'), isTrue);
  });

  test('solo admite ASCII imprimible, sin espacios', () {
    expect(ok(CertificateKeyRule.charset, 'Fact#2026x'), isTrue);
    expect(ok(CertificateKeyRule.charset, 'Fact#2026x@'), isTrue);
    expect(ok(CertificateKeyRule.charset, 'Fact_2026x'), isTrue);
    expect(ok(CertificateKeyRule.charset, 'Clave.2026x'), isTrue);
    expect(ok(CertificateKeyRule.charset, 'Fact 2026#x'), isFalse);
    expect(ok(CertificateKeyRule.charset, 'Fáct#2026x'), isFalse);
    expect(ok(CertificateKeyRule.charset, 'Fañt#2026x'), isFalse);
    expect(ok(CertificateKeyRule.charset, 'Fact€2026x'), isFalse);
  });

  test('una clave vacía no cumple ninguna regla', () {
    for (final rule in CertificateKeyRule.values) {
      expect(rule.isSatisfiedBy(''), isFalse, reason: rule.name);
    }
  });

  test('una clave que falla una sola regla no pasa', () {
    for (final weak in [
      'Aa1#bcd',
      'fact#2026x',
      'FACT#2026X',
      'Fact#Lmnopx',
      'Fact2026xy',
      'Faaact#20x',
      'Abc#1234x',
      'Fact 2026#x',
      'Fáct#2026x',
      'Fact€2026x',
      'Fact 2026x',
    ]) {
      expect(CertificateKeyRule.allSatisfiedBy(weak), isFalse, reason: weak);
    }
  });
}
