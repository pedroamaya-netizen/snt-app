import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';

void main() {
  test('el encabezado usa el azul de marca del prototipo', () {
    // La luz del prototipo (`#4E5BA3` al 55 %) mezclada sobre `brand950`.
    expect(AppColors.headerGradient.colors, const [
      Color(0xFF323A72),
      AppColors.brand950,
    ]);
  });
}
