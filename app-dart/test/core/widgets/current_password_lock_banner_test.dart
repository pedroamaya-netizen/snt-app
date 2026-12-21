import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/current_password_lock_banner.dart';
import 'package:seniat/core/widgets/lock_countdown_banner.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  final until = DateTime(2026, 12, 8, 15, 47);
  late DateTime now;

  Future<ProviderContainer> pumpBanner(WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        currentPasswordClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: CurrentPasswordLockBanner(until: until)),
        ),
      ),
    );
    return container;
  }

  testWidgets('explica el freno, lo que falta y que la clave sigue sirviendo', (
    tester,
  ) async {
    now = until.subtract(const Duration(minutes: 58, seconds: 12));
    await pumpBanner(tester);

    expect(find.text(CurrentPasswordLockBanner.title), findsOneWidget);
    expect(
      find.text(
        'Escribiste mal tu clave 3 veces. Por tu seguridad, podrás '
        'intentarlo de nuevo en 58:12. Puedes seguir entrando a la app con '
        'tu clave.',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('el lector de pantalla lo oye en minutos', (tester) async {
    final semantics = tester.ensureSemantics();
    now = until.subtract(const Duration(minutes: 58, seconds: 12));
    await pumpBanner(tester);

    expect(
      find.bySemanticsLabel(RegExp(r'de nuevo en 59 minutos\.')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('58:12')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('al llegar a cero quita el freno vencido', (tester) async {
    now = DateTime(2026, 12, 8, 14, 47);
    final container = await pumpBanner(tester);
    await tester.runAsync(
      () => container
          .read(currentPasswordLockoutProvider.notifier)
          .lock('msalas1985', const Duration(hours: 1)),
    );
    expect(
      container.read(currentPasswordLockoutProvider).value,
      contains('msalas1985'),
    );

    // El telefono durmio: el timer del freno no llego, el reloj si.
    now = until.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {});

    expect(container.read(currentPasswordLockoutProvider).value, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  test('una hora entera se escribe 60:00', () {
    expect(LockCountdownBanner.format(const Duration(hours: 1)), '60:00');
    expect(LockCountdownBanner.spoken(const Duration(hours: 1)), '60 minutos');
  });
}
