import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// El SDK BCS 2.0.0 de iOS elige la camara frontal por el nombre que le da
// AVFoundation: se queda con la que empieza con "Front". iOS traduce ese
// nombre al idioma que resuelve la app, asi que si la app se declara en
// espanol, en un telefono en espanol la camara se llama "Camara frontal", el
// SDK no elige ninguna y la app se cae al abrir la captura. Estos tests
// impiden que el espanol vuelva a entrar por cualquiera de sus tres caminos.
// El idioma de lo que se ve en pantalla lo fija Flutter, no el Info.plist.
void main() {
  group('idioma que la app declara ante iOS', () {
    final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();

    test('no declara el espanol en CFBundleLocalizations', () {
      final localizations =
          RegExp(
            r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
            dotAll: true,
          ).firstMatch(infoPlist)?.group(1) ??
          '';

      expect(localizations, isNot(contains('<string>es')));
    });

    test('el idioma de desarrollo sigue siendo el ingles', () {
      final developmentRegion = RegExp(
        r'<key>CFBundleDevelopmentRegion</key>\s*<string>(.*?)</string>',
      ).firstMatch(infoPlist)?.group(1);
      final project = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();

      // `$(DEVELOPMENT_LANGUAGE)` sale del `developmentRegion` del proyecto.
      expect(developmentRegion, r'$(DEVELOPMENT_LANGUAGE)');
      expect(project, contains('developmentRegion = en;'));
    });

    test('no tiene carpetas de recursos en espanol', () {
      final spanishFolders = Directory('ios/Runner')
          .listSync()
          .whereType<Directory>()
          .map((folder) => folder.uri.pathSegments.lastWhere((s) => s != ''))
          .where((name) => name.startsWith('es') && name.endsWith('.lproj'));

      expect(spanishFolders, isEmpty);
    });
  });
}
