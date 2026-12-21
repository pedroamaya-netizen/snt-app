import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/profile/presentation/screens/change_password_screen.dart';

void main() {
  late List<(String, String)> calls;
  late String? Function(String current) answer;
  late int done;

  setUp(() {
    calls = [];
    answer = (_) => null;
    done = 0;
  });

  final now = DateTime(2026, 12, 8, 14, 47);

  Future<void> pump(
    WidgetTester tester, {
    String? blockedMessage,
    DateTime? lockedUntil,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentPasswordClockProvider.overrideWithValue(() => now)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ChangePasswordScreen(
            blockedMessage: blockedMessage,
            lockedUntil: lockedUntil,
            username: 'msalas1985',
            onDone: () => done++,
            onSubmit: (current, next) async {
              calls.add((current, next));
              return answer(current);
            },
          ),
        ),
      ),
    );
  }

  Future<void> fill(
    WidgetTester tester, {
    String current = 'Actual_123',
    String next = 'Nueva_123',
    String? confirmation,
  }) async {
    await tester.enterText(
      find.byKey(const Key('change_password_current')),
      current,
    );
    await tester.enterText(find.byKey(const Key('change_password_new')), next);
    await tester.enterText(
      find.byKey(const Key('change_password_confirm')),
      confirmation ?? next,
    );
    await tester.pump();
  }

  AppButtonFinder submit() =>
      AppButtonFinder(find.byKey(const Key('change_password_submit')));

  testWidgets('no deja enviar hasta cumplir las reglas y coincidir', (
    tester,
  ) async {
    await pump(tester);
    expect(submit().enabled(tester), isFalse);

    await fill(tester, next: 'corta');
    expect(submit().enabled(tester), isFalse);

    await fill(tester, confirmation: 'Otra_1234');
    expect(submit().enabled(tester), isFalse);

    await fill(tester);
    expect(submit().enabled(tester), isTrue);
  });

  testWidgets('con el freno de la clave no deja enviar y cuenta lo que falta', (
    tester,
  ) async {
    answer = (_) => 'Ha superado el número de intentos permitidos.';
    await pump(tester, lockedUntil: now.add(const Duration(minutes: 42)));
    await fill(tester);

    expect(submit().enabled(tester), isFalse);
    expect(
      find.byKey(const Key('current_password_lock_banner')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Escribiste mal tu clave 3 veces. Por tu seguridad, podrás '
        'intentarlo de nuevo en 42:00. Puedes seguir entrando a la app con '
        'tu clave.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('change_password_error')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cambia la clave y confirma que sirve en la app y la web', (
    tester,
  ) async {
    await pump(tester);
    expect(
      find.byKey(const Key('change_password_username')),
      findsOneWidget,
    );
    await fill(tester);

    await tester.tap(submit().finder);
    await tester.pumpAndSettle();

    expect(calls, [('Actual_123', 'Nueva_123')]);
    expect(
      find.text('Tu clave nueva sirve en la app y en la web'),
      findsOneWidget,
    );
    expect(find.text('SeniatApp'), findsOneWidget);
    expect(find.text('Portal web'), findsOneWidget);
    expect(find.byKey(const Key('password_ready_username')), findsOneWidget);
    expect(
      find.text(
        'Desde ahora entras con esta clave en la app y en el portal web.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('change_password_done')));
    expect(done, 1);
  });

  testWidgets('un rechazo muestra el mensaje y borra la clave actual', (
    tester,
  ) async {
    answer = (_) => 'Clave incorrecta, verifica e intenta de nuevo.';
    await pump(tester);
    await fill(tester);

    await tester.tap(submit().finder);
    await tester.pumpAndSettle();

    expect(
      find.text('Clave incorrecta, verifica e intenta de nuevo.'),
      findsOneWidget,
    );
    final current = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('change_password_current')),
        matching: find.byType(EditableText),
      ),
    );
    expect(current.controller.text, isEmpty);

    // Al escribir otra vez, el error se va.
    await tester.enterText(
      find.byKey(const Key('change_password_current')),
      'Otra_123',
    );
    await tester.pump();
    expect(find.byKey(const Key('change_password_error')), findsNothing);
  });

  testWidgets('con la sesion de una empresa no deja cambiarla', (
    tester,
  ) async {
    await pump(tester, blockedMessage: 'Vuelva a tu perfil personal.');

    expect(find.text('Vuelva a tu perfil personal.'), findsOneWidget);
    expect(find.byKey(const Key('change_password_current')), findsNothing);
    expect(find.byKey(const Key('change_password_submit')), findsNothing);
  });
}

/// Lee si un `AppButton` esta habilitado mirando su boton interno.
class AppButtonFinder {
  /// Envuelve [finder].
  AppButtonFinder(this.finder);

  /// El boton.
  final Finder finder;

  /// `true` si se puede tocar.
  bool enabled(WidgetTester tester) {
    final button = tester.widget<ButtonStyleButton>(
      find.descendant(
        of: finder,
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    return button.onPressed != null;
  }
}
