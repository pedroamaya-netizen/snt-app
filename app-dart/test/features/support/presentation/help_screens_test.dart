import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/support/domain/entities/report_kind.dart';
import 'package:seniat/features/support/domain/seniat_offices.dart';
import 'package:seniat/features/support/presentation/screens/help_center_screen.dart';
import 'package:seniat/features/support/presentation/screens/offices_screen.dart';
import 'package:seniat/features/support/presentation/screens/report_problem_screen.dart';
import 'package:seniat/features/support/presentation/screens/support_chat_screen.dart';
import 'package:seniat/features/support/presentation/screens/support_contact_screen.dart';
import 'package:seniat/features/support/presentation/screens/terms_screen.dart';
import 'package:seniat/features/support/presentation/widgets/chat_parts.dart';

import '../../../support/catalog_select.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

Future<void> pumpHelp(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pump();
}

void expectDisabled(WidgetTester tester, String key) => expect(
  tester.widget<AppButton>(find.byKey(Key(key))).onPressed,
  isNull,
);

void main() {
  group('Centro de ayuda', () {
    testWidgets('abre una respuesta y la vuelve a cerrar', (tester) async {
      await pumpHelp(tester, const HelpCenterScreen());
      const answer =
          'Si ya tenías cuenta en el SENIAT, es tu usuario de siempre. Si eres '
          'nuevo, lo creas al registrarte, junto con tu clave. Si no lo '
          'recuerdas, usa Recuperar mis datos.';

      expect(find.text(answer), findsNothing);
      await tester.tap(find.text('¿Cuál es mi usuario para ingresar?'));
      await tester.pumpAndSettle();
      expect(find.text(answer), findsOneWidget);
      // El nombre del boton va en negrita, sin comillas (DECISIONES 10).
      final rich = tester.widget<Text>(find.text(answer)).textSpan!;
      final strong = <String>[];
      rich.visitChildren((span) {
        if (span is TextSpan && span.style?.fontWeight == FontWeight.w600) {
          strong.add(span.text!);
        }
        return true;
      });
      expect(strong, ['Recuperar mis datos']);

      await tester.tap(find.text('¿Cuál es mi usuario para ingresar?'));
      await tester.pumpAndSettle();
      expect(find.text(answer), findsNothing);
    });

    testWidgets('las preguntas de la cuenta hablan de Activa tu cuenta', (
      tester,
    ) async {
      await pumpHelp(tester, const HelpCenterScreen());
      const portal =
          'En el inicio de sesión presiona Activa tu cuenta y escribe tu '
          'cédula. Te identificamos con tu rostro y te mostramos tu usuario de '
          'siempre; luego creas tu clave nueva, que sirve para la app y el '
          'portal web.';
      const web =
          'Sí. Tu usuario y tu clave son los mismos en SeniatApp y en el '
          'portal web del SENIAT. Si cambias la clave en uno, cambia en los '
          'dos. Al activar tu cuenta en la app creas tu clave nueva para los '
          'dos.';

      const question = 'Ya tenía usuario del SENIAT, ¿cómo entro?';
      await tester.tap(find.text(question));
      await tester.pumpAndSettle();
      expect(find.text(portal), findsOneWidget);

      await tester.tap(find.text('¿Mi clave de la app sirve en la web?'));
      await tester.pumpAndSettle();
      expect(find.text(web), findsOneWidget);
    });

    testWidgets('busca sin distinguir acentos ni mayúsculas', (tester) async {
      await pumpHelp(tester, const HelpCenterScreen());

      await tester.enterText(
        find.byKey(const Key('help_search')),
        'COMO ACTIVO',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('¿Cómo activo el ingreso con huella o rostro?'),
        findsOneWidget,
      );
      expect(find.text('¿Mi clave de la app sirve en la web?'), findsNothing);
    });

    testWidgets('sin videos que ver, no hay fila de videos', (tester) async {
      await pumpHelp(tester, const HelpCenterScreen());

      expect(find.text('Videos cortos'), findsNothing);
      expect(find.byKey(const Key('help_search')), findsOneWidget);
    });

    testWidgets('arriba van los videos cortos, sin la bienvenida', (
      tester,
    ) async {
      debugAvailableHelpVideos = helpVideos;
      addTearDown(() => debugAvailableHelpVideos = null);
      final opened = <String>[];
      var all = 0;
      await pumpHelp(
        tester,
        HelpCenterScreen(onOpenVideo: opened.add, onAllVideos: () => all++),
      );

      // PER-21: «Videos cortos» y sin «Ver de nuevo qué cambia».
      expect(find.text('Videos cortos'), findsOneWidget);
      expect(find.text('Ver de nuevo qué cambia'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Videos cortos')).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('help_search'))).dy),
      );

      await tester.tap(find.byKey(const Key('help_video_card_usuario')));
      await tester.tap(find.text('Ver todos'));
      expect(opened, ['usuario']);
      expect(all, 1);
    });

    testWidgets('las preguntas y respuestas del 21/11', (tester) async {
      await pumpHelp(
        tester,
        const HelpCenterScreen(),
        surfaceSize: const Size(400, 4000),
      );

      for (final question in [
        '¿Cómo le doy acceso a mi contador u otra persona?',
        'Olvidé la clave de la empresa, ¿qué hago?',
      ]) {
        expect(find.text(question), findsOneWidget, reason: question);
      }

      await tester.tap(find.text('¿Qué es la cartelera fiscal?'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Es donde consultas lo que tienes por pagar y lo que ya pagaste. En '
          'una empresa, también las obligaciones que ya declaró y pagó.',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('sin resultados lleva a soporte', (tester) async {
      var contacted = 0;
      await pumpHelp(
        tester,
        HelpCenterScreen(onContactSupport: () => contacted++),
      );

      await tester.enterText(find.byKey(const Key('help_search')), 'xyzzy');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No encontramos respuestas. Escríbenos desde Ayuda y soporte.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Contactar soporte'));
      await tester.tap(find.text('Contactar soporte'));
      expect(contacted, 1);
    });

    testWidgets('no pregunta por la fiscalización, que no existe', (
      tester,
    ) async {
      await pumpHelp(tester, const HelpCenterScreen());
      await tester.enterText(
        find.byKey(const Key('help_search')),
        'fiscalización',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('recibí una fiscalización'), findsNothing);
    });
  });

  group('Ayuda y soporte', () {
    testWidgets('cada fila abre su destino', (tester) async {
      final opened = <String>[];
      await pumpHelp(
        tester,
        SupportContactScreen(
          onOffices: () => opened.add('offices'),
          onHelpCenter: () => opened.add('help'),
        ),
      );

      for (final title in ['Oficinas del SENIAT', 'Centro de ayuda']) {
        await tester.ensureVisible(find.text(title));
        await tester.tap(find.text(title));
      }

      expect(opened, ['offices', 'help']);
      expect(find.text('Dónde están y su horario'), findsOneWidget);
    });

    testWidgets('sin chat ni reporte, que no tienen servicio', (tester) async {
      await pumpHelp(tester, const SupportContactScreen());

      expect(find.text('Chat con un asesor'), findsNothing);
      expect(find.text('Reportar un problema'), findsNothing);
    });

    testWidgets('Llamar abre el marcador con el número', (tester) async {
      final dialed = <String>[];
      await pumpHelp(
        tester,
        SupportContactScreen(
          onCall: (number) async {
            dialed.add(number);
            return true;
          },
        ),
      );

      // PER-27: «Llamar al…», sin «Presiona para copiarlo».
      expect(
        find.text('De lunes a viernes, de 8:00 a. m. a 5:00 p. m.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Llamar al 0800-SENIAT-1'));
      await tester.pump();

      expect(dialed, ['08007364281']);
      expect(find.text('Número copiado'), findsNothing);
    });

    testWidgets('sin marcador, el teléfono se copia', (tester) async {
      final copied = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String?);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpHelp(
        tester,
        SupportContactScreen(onCall: (_) async => false),
      );

      await tester.tap(find.text('Llamar al 0800-SENIAT-1'));
      await tester.pump();

      expect(copied, ['0800-SENIAT-1']);
      expect(find.text('Número copiado'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('no ofrece un correo sin dirección', (tester) async {
      await pumpHelp(tester, const SupportContactScreen());
      expect(find.text('Escribir un correo'), findsNothing);
    });
  });

  group('Chat con un asesor', () {
    testWidgets('responde en orden y repite la última', (tester) async {
      await pumpHelp(tester, const SupportChatScreen());
      expect(
        find.text(
          'Hola, te habla Andreína, asesora del SENIAT. ¿En qué te puedo '
          'ayudar?',
        ),
        findsOneWidget,
      );

      Future<void> say(String text) async {
        await tester.enterText(find.byKey(const Key('chat_input')), text);
        await tester.pump();
        await tester.tap(find.byKey(const Key('chat_send')));
        await tester.pump();
        expect(find.byType(ChatTyping), findsOneWidget);
        await tester.pump(SupportChatScreen.defaultReplyDelay);
        await tester.pumpAndSettle();
      }

      await say('Hola');
      expect(
        find.text(
          'Con gusto te ayudo. ¿Me indicas tu RIF y el trámite que quieres '
          'hacer?',
        ),
        findsOneWidget,
      );
      await say('V123456789');
      await say('Gracias');
      await say('Otra cosa');
      expect(
        find.text('¿Hay algo más en lo que te pueda ayudar?'),
        findsNWidgets(2),
      );
    });

    testWidgets('no envía un mensaje vacío', (tester) async {
      await pumpHelp(tester, const SupportChatScreen());
      await tester.enterText(find.byKey(const Key('chat_input')), '   ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('chat_send')));
      await tester.pump();
      expect(find.byType(ChatTyping), findsNothing);
    });

    testWidgets('salir mientras responde no deja un temporizador', (
      tester,
    ) async {
      await pumpHelp(tester, const SupportChatScreen());
      await tester.enterText(find.byKey(const Key('chat_input')), 'Hola');
      await tester.pump();
      await tester.tap(find.byKey(const Key('chat_send')));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  group('Términos y privacidad', () {
    testWidgets('empieza con la primera sección abierta', (tester) async {
      await pumpHelp(tester, const TermsScreen());
      expect(find.textContaining('canal móvil del SENIAT'), findsOneWidget);
      expect(find.textContaining('No los compartimos'), findsNothing);

      await tester.tap(find.text('Privacidad de tus datos'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No los compartimos'), findsOneWidget);
      expect(find.textContaining('canal móvil del SENIAT'), findsNothing);
    });
  });

  group('Reportar', () {
    Future<void> fill(WidgetTester tester, String reason) async {
      await chooseCatalogOption(tester, 'report_reason', reason);
      await tester.enterText(
        find.byKey(const Key('report_text')),
        'La pantalla se queda en blanco.',
      );
      await tester.pump();
    }

    testWidgets('cada tipo trae su título y sus motivos', (tester) async {
      expect(ReportKind.problem.title, 'Reportar un problema');
      expect(ReportKind.discrepancy.title, 'Reportar discrepancia');
      expect(ReportKind.discrepancy.reasons, contains('Otro dato'));
      expect(ReportKind.correction.title, 'Solicitar corrección');
      expect(ReportKind.correction.reasons, contains('Monto incorrecto'));
    });

    testWidgets('pide motivo y diez caracteres', (tester) async {
      await pumpHelp(
        tester,
        const ReportProblemScreen(
          kind: ReportKind.problem,
          sendDelay: Duration.zero,
        ),
      );
      expectDisabled(tester, 'report_send');

      await chooseCatalogOption(tester, 'report_reason', 'Otro motivo');
      await tester.enterText(find.byKey(const Key('report_text')), 'corto');
      await tester.pump();
      expectDisabled(tester, 'report_send');

      await tester.enterText(
        find.byKey(const Key('report_text')),
        '   diez      ',
      );
      await tester.pump();
      expectDisabled(tester, 'report_send');
    });

    testWidgets('al enviar da el número de caso y vuelve', (tester) async {
      var done = 0;
      await pumpHelp(
        tester,
        ReportProblemScreen(
          kind: ReportKind.discrepancy,
          sendDelay: const Duration(milliseconds: 10),
          onDone: () => done++,
        ),
      );
      await fill(tester, 'Otro dato');

      await tester.tap(find.byKey(const Key('report_send')));
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pumpAndSettle();

      expect(find.text('Recibimos tu caso'), findsOneWidget);
      expect(find.textContaining('SNT-2026-004512'), findsOneWidget);
      expect(find.text('Otro dato'), findsOneWidget);
      expect(find.text('48 horas hábiles'), findsOneWidget);

      await tester.tap(find.byKey(const Key('report_done')));
      expect(done, 1);
    });

    testWidgets('salir mientras envía no deja un temporizador', (tester) async {
      await pumpHelp(
        tester,
        const ReportProblemScreen(
          kind: ReportKind.problem,
          sendDelay: Duration(seconds: 1),
        ),
      );
      await fill(tester, 'Otro motivo');
      await tester.tap(find.byKey(const Key('report_send')));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  group('Oficinas del SENIAT', () {
    testWidgets('las cinco oficinas con horario, sin agendar nada', (
      tester,
    ) async {
      await pumpHelp(tester, const OfficesScreen());

      expect(find.text('Oficinas del SENIAT'), findsOneWidget);
      for (final office in seniatOffices) {
        await tester.ensureVisible(find.text(office.name));
        expect(find.text(office.name), findsOneWidget);
      }
      expect(find.text('Región Los Andes, San Cristóbal'), findsOneWidget);
      expect(find.text(seniatOfficeHours), findsNWidgets(5));
      expect(find.textContaining('cita'), findsNothing);
      expect(find.textContaining('CITA-'), findsNothing);
    });

    testWidgets('Cómo llegar avisa la oficina', (tester) async {
      final asked = <SeniatOffice>[];
      await pumpHelp(tester, OfficesScreen(onDirections: asked.add));

      await tester.tap(find.text('Cómo llegar').first);

      expect(asked.single.name, 'Región Capital, Caracas');
      expect(asked.single.mapsUri.host, 'www.google.com');
      expect(
        asked.single.mapsUri.queryParameters['query'],
        startsWith('SENIAT Torre SENIAT'),
      );
    });
  });

  group('responsive', () {
    const size = Size(320, 640);
    final screens = <String, Widget>{
      'Centro de ayuda': const HelpCenterScreen(),
      'Soporte': const SupportContactScreen(),
      'Chat': const SupportChatScreen(),
      'Términos': const TermsScreen(),
      'Reportar': const ReportProblemScreen(kind: ReportKind.problem),
      'Oficinas': const OfficesScreen(),
    };

    for (final MapEntry(key: name, value: screen) in screens.entries) {
      testWidgets('$name no desborda con letra grande', (tester) async {
        await pumpHelp(tester, screen, textScale: 1.6, surfaceSize: size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('las listas no quedan bajo la barra del sistema', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await pumpHelp(
        tester,
        const HelpCenterScreen(),
        surfaceSize: const Size(360, 640),
      );
      expectListsClearNavigationBar(tester);
    });
  });
}
