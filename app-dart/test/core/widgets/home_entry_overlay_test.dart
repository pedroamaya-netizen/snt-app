import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/widgets/home_entry_overlay.dart';

class _Switching extends ProfileSwitchNotifier {
  @override
  ProfileSwitchState build() => const ProfileSwitchInProgress('Cambiando a X');

  @override
  Future<bool> select(ActiveProfile target, {bool entering = false}) async =>
      true;
}

/// Identidad que el test cambia, como la que llega de `/me` tras el login.
class _Identity extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => null;

  // Un metodo y no un setter: se lee como la respuesta de `/me`.
  // ignore: use_setters_to_change_properties
  void resolve(TaxpayerIdentity? identity) => state = identity;
}

final _identityProvider = NotifierProvider<_Identity, TaxpayerIdentity?>(
  _Identity.new,
);

void main() {
  const person = TaxpayerIdentity(
    rif: 'V123456783',
    displayName: 'MARIANA SALAS',
    personhood: Personhood.natural,
  );

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    bool disableAnimations = false,
    bool switching = false,
  }) async {
    final container = ProviderContainer(
      overrides: [
        sessionTaxpayerProvider.overrideWithValue(person),
        if (switching) profileSwitchProvider.overrideWith(_Switching.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: HomeEntryOverlay(child: child!),
          ),
          home: const Scaffold(body: Text('inicio')),
        ),
      ),
    );
    return container;
  }

  testWidgets('dura 1,4 s y se desvanece', (tester) async {
    final container = await pump(tester);

    container.read(homeEntryProvider.notifier).announce();
    await tester.pump();
    expect(find.text('Preparando tu inicio, Mariana'), findsOneWidget);
    expect(find.text('inicio').hitTestable(), findsNothing);

    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.text('Preparando tu inicio, Mariana'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Preparando tu inicio, Mariana'), findsNothing);
    expect(container.read(homeEntryProvider), isFalse);
  });

  testWidgets('el nombre llega aunque la identidad se resuelva despues', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        sessionTaxpayerProvider.overrideWith(
          (ref) => ref.watch(_identityProvider),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => HomeEntryOverlay(child: child!),
          home: const Scaffold(body: Text('inicio')),
        ),
      ),
    );

    // Al llegar al Inicio desde el login, `/me` todavia no respondio.
    container.read(homeEntryProvider.notifier).announce();
    await tester.pump();
    expect(find.text('Preparando tu inicio'), findsOneWidget);

    container.read(_identityProvider.notifier).resolve(person);
    await tester.pump();

    expect(find.text('Preparando tu inicio, Mariana'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('con animaciones reducidas no se muestra', (tester) async {
    final container = await pump(tester, disableAnimations: true);

    container.read(homeEntryProvider.notifier).announce();
    await tester.pump();

    expect(find.text('Preparando tu inicio, Mariana'), findsNothing);
    await tester.pumpAndSettle();
    expect(container.read(homeEntryProvider), isFalse);
  });

  testWidgets('no se muestra mientras hay un cambio de perfil', (tester) async {
    final container = await pump(tester, switching: true);

    container.read(homeEntryProvider.notifier).announce();
    await tester.pump();

    expect(container.read(homeEntryProvider), isFalse);
    expect(find.text('Preparando tu inicio, Mariana'), findsNothing);
  });
}
