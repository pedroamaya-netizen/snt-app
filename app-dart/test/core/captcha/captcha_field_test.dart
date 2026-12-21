import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';

import '../../support/tiny_png.dart';

class _Captchas implements CaptchaRepository {
  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() async =>
      Success(CaptchaChallenge(token: 't', image: kTinyPng));

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) async => const Success(true);
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 640) * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [captchaRepositoryProvider.overrideWithValue(_Captchas())],
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 640),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CaptchaField(controller: TextEditingController()),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Rect _frame(WidgetTester tester) =>
    tester.getRect(find.byKey(const Key('login_captcha_image_frame')));

void main() {
  testWidgets('etiqueta arriba y una fila: imagen, refrescar y campo', (
    tester,
  ) async {
    await _pump(tester, width: 390);

    final label = tester.getRect(find.text('Código de verificación'));
    final image = _frame(tester);
    final refresh = tester.getRect(
      find.byKey(const Key('login_captcha_refresh')),
    );
    final input = tester.getRect(find.byType(TextField));

    expect(label.bottom, lessThanOrEqualTo(image.top));
    expect(image.size, const Size(172, 48));
    expect(refresh.center.dy, closeTo(image.center.dy, 1));
    expect(refresh.width, greaterThanOrEqualTo(48));
    expect(refresh.height, greaterThanOrEqualTo(48));
    expect(input.center.dy, closeTo(image.center.dy, 1));
    expect(find.text('Código'), findsOneWidget);
  });

  testWidgets('la imagen no recorta los extremos del codigo', (tester) async {
    await _pump(tester, width: 360);

    final image = tester.widget<Image>(
      find.byKey(const Key('login_captcha_image')),
    );
    expect(image.fit, BoxFit.contain);
  });

  testWidgets('a 320 px la imagen cede ancho y el campo conserva el codigo', (
    tester,
  ) async {
    await _pump(tester, width: 320);

    final image = _frame(tester);
    final input = tester.getRect(find.byType(TextField));

    expect(input.center.dy, closeTo(image.center.dy, 1));
    expect(image.width, greaterThanOrEqualTo(112));
    expect(input.width, greaterThanOrEqualTo(96));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a 320 px con texto al 160 % el campo baja a su propia linea', (
    tester,
  ) async {
    await _pump(tester, width: 320, textScale: 1.6);

    final image = _frame(tester);
    final input = tester.getRect(find.byType(TextField));

    expect(input.top, greaterThanOrEqualTo(image.bottom));
    expect(input.width, 288);
    expect(image.width, greaterThanOrEqualTo(112));
    expect(tester.takeException(), isNull);
  });
}
