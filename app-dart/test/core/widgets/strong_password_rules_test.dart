import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/strong_password_rules.dart';

void main() {
  // 8 a 16, al menos una minuscula, una mayuscula, un digito y uno de los
  // especiales del portal (`_ * - +`), y nada fuera de eso.

  test('strong rules accept the limits and the portal specials', () {
    for (final accepted in [
      'Abcdef1_',
      'Abcdefgh1_Abcdef',
      'Abcdef1*',
      'Abcdef1-',
      'Abcdef1+',
      'Abc_*-+1',
    ]) {
      expect(
        StrongPasswordRule.allSatisfiedBy(accepted),
        isTrue,
        reason: accepted,
      );
    }
  });

  test('strong rules reject what misses a rule', () {
    for (final rejected in [
      'Abcde1_',
      'Abcdefgh1_Abcdefg',
      'abcdef1_',
      'ABCDEF1_',
      'Abcdefg_',
      'Abcdefg1',
      'Abcdef 1',
      // Una letra con acento o una ene no son especiales.
      'Abcdéf12',
      'Abcñef12',
      // El portal no admite otros simbolos, ni solos ni junto a uno valido.
      'Abcdef1@',
      'Abcdef1#',
      'Abcdef1.',
      'Abcdef1!',
      r'Abcdef1$',
      'Abcdef1~',
      'Abcdef1_@',
      'Abcdéf1_',
      'Abcñef1_',
    ]) {
      expect(
        StrongPasswordRule.allSatisfiedBy(rejected),
        isFalse,
        reason: rejected,
      );
    }
  });

  testWidgets('the strong checklist shows the design rules', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PasswordRulesChecklist.strong(password: 'Abcdef1_'),
        ),
      ),
    );

    for (final label in [
      'Entre 8 y 16 caracteres',
      'Al menos una letra mayúscula y una minúscula',
      'Al menos un número',
      'Al menos un carácter especial (_ * - +)',
      'Solo letras sin acento, números y _ * - +',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.textContaining('sin acentos'), findsNothing);
  });

  test('another symbol fails only the charset rule', () {
    const password = 'Abcdef1_@';
    final failed = StrongPasswordRule.values
        .where((rule) => !rule.isSatisfiedBy(password))
        .toList();
    expect(failed, [StrongPasswordRule.charset]);
  });

  test('an empty password does not satisfy the charset rule', () {
    expect(StrongPasswordRule.charset.isSatisfiedBy(''), isFalse);
  });
}
