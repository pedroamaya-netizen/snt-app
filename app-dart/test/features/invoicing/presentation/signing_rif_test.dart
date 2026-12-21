import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';

void main() {
  test('una persona firma con su propio RIF', () {
    expect(signingRifFor('V236898810', null), 'V236898810');
    expect(signingRifFor('V236898810', 'V111111111'), 'V236898810');
  });

  test('con la cuenta de una empresa firma la persona que entro', () {
    expect(signingRifFor('J306254420', 'V-23689881-0'), 'V236898810');
  });

  test('sin persona de origen la empresa queda con su RIF', () {
    expect(signingRifFor('J306254420', null), 'J306254420');
    expect(signingRifFor('J306254420', ''), 'J306254420');
    expect(signingRifFor('J306254420', 'G200003030'), 'J306254420');
  });
}
