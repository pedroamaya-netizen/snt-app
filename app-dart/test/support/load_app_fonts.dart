import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_typography.dart';

const _fontDir = 'assets/fonts/Georama/static';

/// Pesos declarados en `pubspec.yaml`.
const _weights = [
  'Regular',
  'Medium',
  'SemiBold',
  'Bold',
  'ExtraBold',
];

/// Carga Georama en el entorno de tests.
///
/// Sin esto Flutter usa una fuente de reemplazo cuyas metricas no son las de la
/// app: el texto mide distinto y cualquier test de layout —si algo entra en
/// pantalla, si desborda, cuanto scroll hay— mide algo que no pasa en el
/// dispositivo. Llamalo en un `setUpAll` de los tests que verifiquen medidas.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();

  final loader = FontLoader(AppTypography.fontFamily);
  for (final weight in _weights) {
    loader.addFont(
      rootBundle.load('$_fontDir/Georama-$weight.ttf'),
    );
  }
  await loader.load();
}
