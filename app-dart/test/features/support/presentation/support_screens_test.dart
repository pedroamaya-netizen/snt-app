import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/support/data/support_repository_impl.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/support/domain/support_repository.dart';
import 'package:seniat/features/support/presentation/screens/assistant_screen.dart';
import 'package:seniat/features/support/presentation/support_providers.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  ActiveProfile profile = const PersonalProfile(),
  double textScale = 1,
  Size? surfaceSize,
  SupportRepository? repository,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      supportRepositoryProvider.overrideWithValue(
        repository ?? DemoSupportRepository(latency: Duration.zero),
      ),
    ],
  );
  addTearDown(container.dispose);

  if (profile is CompanyProfileSelection) {
    container.read(activeProfileProvider.notifier).debugProfile =
        CompanyProfileSelection(profile.rif);
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  group('AssistantScreen', () {
    const instant = AssistantScreen(replyDelay: Duration.zero);

    Future<void> ask(WidgetTester tester, String text) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('assistant_input')),
          matching: find.byType(TextField),
        ),
        text,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('assistant_send')));
    }

    testWidgets('saluda en usted y ofrece las preguntas del perfil', (
      tester,
    ) async {
      await pumpScreen(tester, instant);

      expect(find.text('Asesor tributario'), findsOneWidget);
      expect(
        find.text('En línea, solo orientación informativa'),
        findsOneWidget,
      );
      expect(
        find.textContaining('soy tu asesor tributario digital'),
        findsOneWidget,
      );
      expect(find.text('¿Qué tengo pendiente?'), findsOneWidget);
    });

    testWidgets('en empresa cambian el saludo y las sugerencias', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        instant,
        profile: const CompanyProfileSelection('J-00000002-2'),
      );

      expect(
        find.textContaining('en nombre de una empresa'),
        findsOneWidget,
      );
      expect(find.text('¿Qué tiene pendiente la empresa?'), findsOneWidget);
      expect(find.text('¿Qué tengo pendiente?'), findsNothing);
    });

    testWidgets('enviar muestra la espera y luego la respuesta', (
      tester,
    ) async {
      await pumpScreen(tester, const AssistantScreen());

      await tester.tap(find.byKey(const Key('assistant_preset_0')));
      await tester.pump();

      expect(find.byKey(const Key('assistant_typing')), findsOneWidget);
      expect(find.textContaining('2 obligaciones personales'), findsNothing);

      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('assistant_typing')), findsNothing);
      expect(find.textContaining('2 obligaciones personales'), findsOneWidget);
    });

    testWidgets('no acepta otra pregunta mientras espera', (tester) async {
      await pumpScreen(tester, const AssistantScreen());

      await tester.tap(find.byKey(const Key('assistant_preset_0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('assistant_preset_1')));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.textContaining('2 obligaciones personales'), findsOneWidget);
      expect(find.textContaining('Su próxima declaración'), findsNothing);
    });

    testWidgets('Enviar se apaga con el campo vacio', (tester) async {
      await pumpScreen(tester, instant);

      final button = tester.widget<IconButton>(
        find.byKey(const Key('assistant_send')),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('la respuesta con destino ofrece Ir a la pantalla', (
      tester,
    ) async {
      AssistantAction? action;
      await pumpScreen(
        tester,
        AssistantScreen(
          replyDelay: Duration.zero,
          onAction: (a) => action = a,
        ),
      );

      await tester.tap(find.byKey(const Key('assistant_preset_0')));
      await tester.pumpAndSettle();

      expect(find.text('Ir a la pantalla'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('assistant_action_portfolio')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('assistant_action_portfolio')));
      await tester.pumpAndSettle();

      expect(action, AssistantAction.portfolio);
    });

    testWidgets('las sugerencias salen tras la primera respuesta', (
      tester,
    ) async {
      await pumpScreen(tester, instant);

      await tester.tap(find.byKey(const Key('assistant_preset_0')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('assistant_preset_0')), findsNothing);
    });

    testWidgets('una pregunta libre cae en la respuesta de reserva', (
      tester,
    ) async {
      await pumpScreen(tester, instant);

      await ask(tester, '¿me conviene constituir una empresa?');
      await tester.pumpAndSettle();

      expect(find.textContaining('especialista del SENIAT'), findsOneWidget);
      expect(find.text('¿me conviene constituir una empresa?'), findsOneWidget);
    });

    testWidgets('salir mientras espera no revienta', (tester) async {
      await pumpScreen(tester, const AssistantScreen());

      await tester.tap(find.byKey(const Key('assistant_preset_0')));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
    });
  });

  group('responsive', () {
    const cases = <String, Widget>{
      'AssistantScreen': AssistantScreen(replyDelay: Duration.zero),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }

    for (final entry in cases.entries) {
      testWidgets('${entry.key} no queda bajo la barra de navegación', (
        tester,
      ) async {
        simulateNavigationBar(tester);
        await pumpScreen(
          tester,
          entry.value,
          surfaceSize: const Size(360, 640),
        );

        expectListsClearNavigationBar(tester);
      });
    }
  });
}
