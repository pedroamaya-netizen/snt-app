import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/widgets/profile_switch_overlay.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

/// Notifier con el estado que pide cada test.
class _Fixed extends ProfileSwitchNotifier {
  _Fixed(this.initial);

  final ProfileSwitchState initial;
  int retries = 0;

  @override
  ProfileSwitchState build() => initial;

  @override
  Future<bool> retry() async {
    retries++;
    return true;
  }

  // Accesores propios y no `notifier.state = ...`: `state` es protegido.
  ProfileSwitchState get forced => state;
  set forced(ProfileSwitchState value) => state = value;
}

Future<(ProviderContainer, List<int>)> _pump(
  WidgetTester tester,
  ProfileSwitchState state, {
  ValueChanged<String>? onNeedsActivation,
}) async {
  final switched = <int>[];
  final container = ProviderContainer(
    overrides: [profileSwitchProvider.overrideWith(() => _Fixed(state))],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        builder: (context, child) => ProfileSwitchOverlay(
          onSwitched: () => switched.add(1),
          onNeedsActivation: onNeedsActivation ?? (_) {},
          child: child!,
        ),
        home: const Scaffold(body: Text('debajo')),
      ),
    ),
  );
  return (container, switched);
}

_Fixed _notifier(ProviderContainer container) =>
    container.read(profileSwitchProvider.notifier) as _Fixed;

void main() {
  testWidgets('en reposo no tapa nada', (tester) async {
    await _pump(tester, const ProfileSwitchIdle());

    expect(find.byKey(const Key('profile_switch_progress')), findsNothing);
    expect(find.byKey(const Key('profile_switch_error')), findsNothing);
    await tester.tap(find.text('debajo'));
  });

  testWidgets('en vuelo bloquea y dice a donde va', (tester) async {
    await _pump(
      tester,
      const ProfileSwitchInProgress(
        'Cambiando a EXICOL',
        detail: 'RIF J-31337166-1, perfil de empresa',
      ),
    );

    expect(find.byKey(const Key('profile_switch_progress')), findsOneWidget);
    // La pantalla completa de carga del kit, como el prototipo.
    expect(find.byType(SeniatLoadingView), findsOneWidget);
    expect(find.text('Cambiando a EXICOL'), findsOneWidget);
    expect(find.text('RIF J-31337166-1, perfil de empresa'), findsOneWidget);
    // Lo de abajo no recibe toques mientras el token esta por cambiar.
    expect(
      find.text('debajo').hitTestable(),
      findsNothing,
    );
  });

  testWidgets('un fallo muestra el mensaje y se descarta', (tester) async {
    final (container, _) = await _pump(
      tester,
      const ProfileSwitchFailed(
        UnauthorizedFailure(message: 'La empresa no está asociada.'),
        CompanyProfileSelection('J-1'),
      ),
    );

    expect(find.text('La empresa no está asociada.'), findsOneWidget);
    expect(find.byKey(const Key('profile_switch_retry')), findsNothing);
    await tester.tap(find.byKey(const Key('profile_switch_dismiss')));
    await tester.pump();
    expect(container.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  testWidgets('sin red ofrece reintentar', (tester) async {
    final (container, _) = await _pump(
      tester,
      const ProfileSwitchFailed(
        NetworkFailure(),
        CompanyProfileSelection('J-1'),
      ),
    );

    await tester.tap(find.byKey(const Key('profile_switch_retry')));
    await tester.pump();

    expect(_notifier(container).retries, 1);
  });

  testWidgets('sin saber si esta activada ofrece reintentar', (tester) async {
    await _pump(
      tester,
      const ProfileSwitchFailed(
        UnknownFailure(),
        CompanyProfileSelection('J-1'),
        atActivationCheck: true,
      ),
    );

    expect(find.byKey(const Key('profile_switch_retry')), findsOneWidget);
  });

  testWidgets('sin activar abre su pantalla una vez y vuelve a reposo', (
    tester,
  ) async {
    final opened = <String>[];
    final (container, switched) = await _pump(
      tester,
      const ProfileSwitchIdle(),
      onNeedsActivation: opened.add,
    );

    _notifier(container).forced = const ProfileSwitchNeedsActivation(
      'J401084400',
    );
    await tester.pump();

    expect(opened, ['J401084400']);
    expect(switched, isEmpty);
    expect(container.read(profileSwitchProvider), const ProfileSwitchIdle());
    expect(find.text('debajo').hitTestable(), findsOneWidget);
  });

  testWidgets('al terminar bien navega una vez y vuelve a reposo', (
    tester,
  ) async {
    final (container, switched) = await _pump(
      tester,
      const ProfileSwitchIdle(),
    );

    _notifier(container).forced = const ProfileSwitchSucceeded();
    await tester.pump();

    expect(switched, [1]);
    expect(container.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  testWidgets('320px al 160 % no desborda', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      const ProfileSwitchFailed(
        NetworkFailure(),
        CompanyProfileSelection('J-1'),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
