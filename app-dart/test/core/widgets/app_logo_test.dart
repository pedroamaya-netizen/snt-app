import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/app_logo.dart';

const _positiveAsset = 'assets/logos/logo-seniat-positive.png';

/// La etiqueta semantica del logo necesita una direccion de texto.
Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: child),
);

String _assetOf(WidgetTester tester) {
  final image = tester.widget<Image>(find.byType(Image));
  return (image.image as AssetImage).assetName;
}

void main() {
  testWidgets('por defecto va en negativo, para fondos oscuros', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const AppLogo()));

    expect(_assetOf(tester), 'assets/logos/logo-seniat.png');
  });

  testWidgets('positive va en color, para fondos claros', (tester) async {
    await tester.pumpWidget(_host(const AppLogo.positive()));

    expect(_assetOf(tester), _positiveAsset);
  });

  testWidgets('las dos versiones ocupan el mismo espacio', (tester) async {
    await tester.pumpWidget(
      _host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(width: 88, key: Key('negative')),
            AppLogo.positive(width: 88, key: Key('positive')),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const Key('positive'))),
      tester.getSize(find.byKey(const Key('negative'))),
    );
  });

  test('el asset positivo esta declarado en el pubspec', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final data = await rootBundle.load(_positiveAsset);

    expect(data.lengthInBytes, greaterThan(0));
  });
}
