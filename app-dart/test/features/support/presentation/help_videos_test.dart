import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/features/support/presentation/screens/help_video_screen.dart';
import 'package:seniat/features/support/presentation/screens/help_videos_screen.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  Size surfaceSize = const Size(400, 2400),
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: screen,
    ),
  );
  await tester.pump();
}

Future<bool> _missing(String path) async => false;

void main() {
  group('catalogo', () {
    test('sin los videos de lo que la app no hace', () {
      final ids = [for (final video in helpVideos) video.id];
      // El chat esta apagado y «Mis pagos» paso a Estado de cuenta.
      expect(ids, isNot(contains('soporte')));
      expect(ids, isNot(contains('pagos')));
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids repetidos');
    });

    test('los siete destacados del diseño, en su orden', () {
      expect(
        [
          for (final video in helpVideos)
            if (video.featured) video.id,
        ],
        [
          'usuario',
          'registro',
          'clave',
          'datos',
          'biometria',
          'rif',
          'cambiar-perfil',
        ],
      );
    });

    test('registro y reactivar empiezan con la cédula (diseño 26/11)', () {
      final byId = {for (final video in helpVideos) video.id: video};
      expect(byId['registro']!.title, 'Activar tu cuenta por primera vez');
      expect(byId['registro']!.steps, [
        'Toca **Activa tu cuenta**.',
        'Escribe tu cédula y toca **Continuar**.',
        'Confirma que eres tú con tu rostro.',
        'La app te dice que vas a crear tu cuenta.',
        'Confirma tu correo y tu teléfono con un código.',
        'Crea tu usuario y tu clave.',
        'Listo: tu cuenta está activa y ves tu usuario.',
      ]);
      expect(byId['reactivar']!.title, 'Ya tenía usuario del SENIAT');
      expect(byId['reactivar']!.steps, [
        'Toca **Activa tu cuenta**.',
        'Escribe tu cédula y toca **Continuar**.',
        'Confirma que eres tú con tu rostro.',
        'Aquí ves tu usuario de siempre.',
        'Confirma tu correo y tu teléfono con un código.',
        'Crea tu clave nueva: sirve para la app y el portal web.',
        'Listo: entras con tu usuario de siempre.',
      ]);
    });

    test('formatVideoTime corta los segundos', () {
      expect(formatVideoTime(const Duration(milliseconds: 29100)), '0:29');
      expect(formatVideoTime(const Duration(seconds: 75)), '1:15');
    });
  });

  group('HelpVideosScreen', () {
    // Como si hubieran llegado todos los videos.
    setUp(() => debugAvailableHelpVideos = helpVideos);
    tearDown(() => debugAvailableHelpVideos = null);

    testWidgets('los tres temas con su total, sin Facturación', (
      tester,
    ) async {
      await _pump(tester, HelpVideosScreen(onOpen: (_) {}));

      expect(find.text('Videos de ayuda'), findsOneWidget);
      expect(
        find.text('Cada proceso de la app, paso a paso, en un video corto.'),
        findsOneWidget,
      );
      expect(find.text('8 videos'), findsOneWidget);
      expect(find.text('5 videos'), findsNWidgets(2));
      expect(find.text('Facturación'), findsNothing);
      // Dos: «Cambiar tu clave» tambien dura 0:29 y quedo en 5 pasos al
      // quitar la pantalla intermedia de Seguridad (2026-12-02).
      expect(find.text('0:29, 5 pasos'), findsNWidgets(2));
    });

    testWidgets('busca sin tildes en el título, los pasos y las claves', (
      tester,
    ) async {
      await _pump(tester, HelpVideosScreen(onOpen: (_) {}));

      await tester.enterText(
        find.byKey(const Key('help_videos_search')),
        'contrasena',
      );
      await tester.pump();

      expect(find.text('Olvidé mi contraseña'), findsOneWidget);
      // Por la clave «contraseña».
      expect(find.text('Cambiar tu clave'), findsOneWidget);
      expect(find.text('Descargar mi RIF'), findsNothing);
      expect(find.text('2 resultados'), findsOneWidget);
    });

    testWidgets('un tema filtra y Limpiar filtros vuelve a todos', (
      tester,
    ) async {
      await _pump(tester, HelpVideosScreen(onOpen: (_) {}));

      final companies = find.byKey(const Key('help_videos_topic_companies'));
      await tester.scrollUntilVisible(
        companies,
        100,
        scrollable: find.descendant(
          of: find.byType(QuickFilterRow),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(companies);
      await tester.pump();
      await tester.tap(companies);
      await tester.pump();
      expect(find.text('Cambiar a tu empresa'), findsOneWidget);
      expect(find.text('Descargar mi RIF'), findsNothing);
      expect(find.text('5 resultados'), findsOneWidget);

      await tester.tap(find.byKey(const Key('help_videos_clear')));
      await tester.pump();
      expect(find.text('Descargar mi RIF'), findsOneWidget);
    });

    testWidgets('?tema= abre filtrada', (tester) async {
      await _pump(
        tester,
        HelpVideosScreen(
          onOpen: (_) {},
          initialTopic: HelpVideoTopic.rif,
        ),
      );

      expect(find.text('Descargar mi RIF'), findsOneWidget);
      expect(find.text('Tu usuario del SENIAT'), findsNothing);
    });

    testWidgets('sin resultados lo dice y ofrece limpiar', (tester) async {
      await _pump(tester, HelpVideosScreen(onOpen: (_) {}));

      await tester.enterText(
        find.byKey(const Key('help_videos_search')),
        'factura',
      );
      await tester.pump();
      expect(find.text('No hay videos con esta búsqueda'), findsOneWidget);

      await tester.tap(find.byKey(const Key('help_videos_clear_empty')));
      await tester.pump();
      expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
    });

    testWidgets('tocar un video lo abre', (tester) async {
      final opened = <String>[];
      await _pump(tester, HelpVideosScreen(onOpen: opened.add));

      await tester.tap(find.byKey(const Key('help_videos_row_calendario')));
      expect(opened, ['calendario']);
    });

    testWidgets('320px con tipografía al 160% no desborda', (tester) async {
      await _pump(
        tester,
        HelpVideosScreen(onOpen: (_) {}),
        textScale: 1.6,
        surfaceSize: const Size(320, 900),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('disponibles', () {
    tearDown(() => debugAvailableHelpVideos = null);

    test('sin URL no hay videos que ver: no se simula ninguno', () {
      // Hoy no llego ningun video.
      expect(availableHelpVideos, isEmpty);
      expect(helpVideoById('rif'), isNull);
    });

    test('un video con URL https se puede ver', () {
      final withUrl = _withUrl(helpVideos.firstWhere((v) => v.id == 'rif'));
      debugAvailableHelpVideos = [withUrl];

      expect(helpVideoById('rif'), withUrl);
    });
  });

  group('HelpVideoScreen sin el video', () {
    final rif = helpVideos.firstWhere((video) => video.id == 'rif');

    testWidgets('dice que no está disponible y no simula pasos', (
      tester,
    ) async {
      await _pump(tester, HelpVideoScreen(video: rif, availability: _missing));
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('Video de ayuda'), findsOneWidget);
      expect(find.text('Descargar mi RIF'), findsOneWidget);
      expect(
        find.text('Este video todavía no está disponible.'),
        findsOneWidget,
      );
      expect(find.textContaining('Paso '), findsNothing);
      expect(find.byKey(const Key('help_video_toggle')), findsNothing);
    });

    testWidgets('pregunta por el archivo del video', (tester) async {
      final asked = <String>[];
      await _pump(
        tester,
        HelpVideoScreen(
          video: rif,
          availability: (path) async {
            asked.add(path);
            return false;
          },
        ),
      );

      expect(asked, ['assets/videos/ayuda/ayuda-rif.mp4']);
    });

    testWidgets('con URL no busca el archivo, y si no carga lo dice', (
      tester,
    ) async {
      final asked = <String>[];
      await _pump(
        tester,
        HelpVideoScreen(
          video: _withUrl(rif),
          availability: (path) async {
            asked.add(path);
            return true;
          },
        ),
      );
      // En los tests no hay reproductor nativo: la URL falla.
      await tester.pump(const Duration(seconds: 5));

      expect(asked, isEmpty);
      expect(
        find.text('Este video todavía no está disponible.'),
        findsOneWidget,
      );
    });

    testWidgets('320px con tipografía al 160% no desborda', (tester) async {
      await _pump(
        tester,
        HelpVideoScreen(video: rif, availability: _missing),
        textScale: 1.6,
        surfaceSize: const Size(320, 640),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}

HelpVideo _withUrl(HelpVideo video) => HelpVideo(
  id: video.id,
  title: video.title,
  duration: video.duration,
  icon: video.icon,
  topic: video.topic,
  steps: video.steps,
  url: Uri.parse('https://videos.example.test/ayuda-${video.id}.mp4'),
);
