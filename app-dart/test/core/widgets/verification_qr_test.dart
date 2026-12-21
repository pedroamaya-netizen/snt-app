import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/verification_qr.dart';

void main() {
  testWidgets('pinta el QR con su rotulo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: VerificationQr(
          data: 'https://seniat.gob.ve/verificar',
          semanticLabel: 'Código QR verificable.',
        ),
      ),
    );

    expect(find.bySemanticsLabel('Código QR verificable.'), findsOneWidget);
  });
}
