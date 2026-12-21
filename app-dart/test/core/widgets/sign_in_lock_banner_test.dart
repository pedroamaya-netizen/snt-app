import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/sign_in_lock_banner.dart';

void main() {
  final until = DateTime(2026, 11, 25, 10, 20, 40);
  late DateTime now;

  Future<void> pumpBanner(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [signInClockProvider.overrideWithValue(() => now)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SignInLockBanner(
            lock: SignInLock(username: 'exicol', until: until),
          ),
        ),
      ),
    ),
  );

  testWidgets('muestra el titulo y lo que falta', (tester) async {
    now = until.subtract(const Duration(minutes: 4, seconds: 32));
    await pumpBanner(tester);

    expect(find.byKey(const Key('sign_in_lock_banner')), findsOneWidget);
    expect(find.text('Cuenta bloqueada temporalmente'), findsOneWidget);
    expect(
      find.text(
        'Hubo demasiados intentos fallidos. Podrás intentar de nuevo en 4:32.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('avanza con el reloj', (tester) async {
    now = until.subtract(const Duration(minutes: 4, seconds: 32));
    await pumpBanner(tester);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('en 4:31.'), findsOneWidget);
  });

  testWidgets('menos de un minuto se escribe 0:07', (tester) async {
    now = until.subtract(const Duration(seconds: 7));
    await pumpBanner(tester);

    expect(find.textContaining('en 0:07.'), findsOneWidget);
  });

  testWidgets('el lector de pantalla lo oye en minutos, no cada segundo', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    now = until.subtract(const Duration(minutes: 4, seconds: 32));
    await pumpBanner(tester);

    const label =
        'Cuenta bloqueada temporalmente. Hubo demasiados intentos fallidos. '
        'Podrás intentar de nuevo en 5 minutos.';
    expect(find.bySemanticsLabel(label), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('4:32')), findsNothing);

    // Un segundo despues el anuncio no cambia.
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel(label), findsOneWidget);

    now = until.subtract(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.bySemanticsLabel(RegExp(r'en 1 minuto\.$')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('al llegar a cero no baja de 0:00', (tester) async {
    now = until.add(const Duration(seconds: 3));
    await pumpBanner(tester);

    expect(find.textContaining('en 0:00.'), findsOneWidget);
  });
}
