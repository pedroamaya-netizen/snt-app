import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';

import '../../support/in_memory_secure_storage.dart';

/// Switcher que registra lo pedido y responde lo que diga el test.
class _RecordingSwitcher implements ProfileSwitcher {
  final calls = <String>[];
  Result<void> next = const Success(null);
  Completer<void>? gate;

  /// Se corre antes de responder; simula el logout del interceptor.
  Future<void> Function()? beforeAnswer;

  @override
  Future<Result<void>> switchTo(String rif) async {
    calls.add('switch:$rif');
    await gate?.future;
    await beforeAnswer?.call();
    return next;
  }

  @override
  Future<Result<void>> back() async {
    calls.add('back');
    await gate?.future;
    await beforeAnswer?.call();
    return next;
  }
}

/// Activacion que responde lo que diga el test.
class _Gate implements CompanyActivationGate {
  Result<bool> next = const Success(true);
  final asked = <String>[];

  /// Se corre antes de responder.
  Future<void> Function()? beforeAnswer;

  @override
  Future<Result<bool>> isActivated(String rif) async {
    asked.add(rif);
    await beforeAnswer?.call();
    return next;
  }
}

/// Estado de la identidad que el test cambia a mitad de camino.
class _Status {
  SessionTaxpayerStatus value = SessionTaxpayerStatus.ready;
}

const _person = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ PÉREZ',
  personhood: Personhood.natural,
);
const _company = TaxpayerIdentity(
  rif: 'J401084400',
  displayName: 'MEDICAL & SAFETY GROUP, C.A',
  personhood: Personhood.legal,
);
const _companies = [
  SessionCompany(
    rif: 'J401084400',
    legalName: 'MEDICAL & SAFETY GROUP, C.A',
    relations: ['Directivo'],
  ),
];
const _medical = CompanyProfileSelection('J401084400');

Future<ProviderContainer> _container(
  _RecordingSwitcher switcher, {
  TaxpayerIdentity identity = _person,
  SessionOrigin? origin,
  Duration pause = Duration.zero,
  _Gate? gate,
  _Status? status,
}) async {
  final container = ProviderContainer(
    overrides: [
      profileSwitchPauseProvider.overrideWithValue(pause),
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      profileSwitcherProvider.overrideWithValue(switcher),
      companyActivationGateProvider.overrideWithValue(gate ?? _Gate()),
      sessionTaxpayerProvider.overrideWithValue(identity),
      sessionLinksProvider.overrideWithValue(
        SessionLinks(companies: _companies, origin: origin),
      ),
      sessionTaxpayerStatusProvider.overrideWith(
        (_) => status?.value ?? SessionTaxpayerStatus.ready,
      ),
    ],
  );
  addTearDown(container.dispose);
  await container
      .read(sessionControllerProvider)
      .onAuthenticated(const AuthTokens(accessToken: 'jwt'));
  return container;
}

void main() {
  test('elegir una empresa pide switch con el RIF crudo', () async {
    final switcher = _RecordingSwitcher();
    final c = await _container(switcher);

    final ok = await c.read(profileSwitchProvider.notifier).select(_medical);

    expect(ok, isTrue);
    expect(switcher.calls, ['switch:J401084400']);
    expect(c.read(profileSwitchProvider), const ProfileSwitchSucceeded());
  });

  test('mientras vuela muestra a donde va', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = await _container(switcher);

    final pending = c.read(profileSwitchProvider.notifier).select(_medical);

    expect(
      c.read(profileSwitchProvider),
      // Solo el nombre, sin RIF (diseño del 21/11).
      const ProfileSwitchInProgress('Cambiando a MEDICAL & SAFETY GROUP, C.A'),
    );
    switcher.gate!.complete();
    await pending;
  });

  test('sin el nombre de la empresa no muestra su RIF', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = await _container(switcher);

    final pending = c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J999999990'));

    expect(
      c.read(profileSwitchProvider),
      const ProfileSwitchInProgress('Cambiando a la empresa'),
    );
    switcher.gate!.complete();
    await pending;
  });

  test('volver a la persona dice su nombre y perfil personal', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = await _container(
      switcher,
      identity: _company,
      origin: const SessionOrigin(
        username: 'jperez',
        displayName: 'JOSÉ PÉREZ',
        rif: 'V000000019',
      ),
    );

    final pending = c
        .read(profileSwitchProvider.notifier)
        .select(const PersonalProfile());

    expect(
      c.read(profileSwitchProvider),
      const ProfileSwitchInProgress('Cambiando a JOSÉ PÉREZ'),
    );
    switcher.gate!.complete();
    await pending;
  });

  test('al entrar a la empresa prepara su inicio, sin detalle', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = await _container(switcher);

    final pending = c
        .read(profileSwitchProvider.notifier)
        .select(_medical, entering: true);

    expect(
      c.read(profileSwitchProvider),
      const ProfileSwitchInProgress('Preparando el inicio de la empresa'),
    );
    switcher.gate!.complete();
    await pending;
  });

  test('si sale bien espera la pausa antes de terminar', () async {
    final switcher = _RecordingSwitcher();
    final c = await _container(
      switcher,
      pause: const Duration(milliseconds: 300),
    );

    final pending = c.read(profileSwitchProvider.notifier).select(_medical);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(c.read(profileSwitchProvider), isA<ProfileSwitchInProgress>());
    expect(await pending, isTrue);
    expect(c.read(profileSwitchProvider), const ProfileSwitchSucceeded());
  });

  test('si falla avisa enseguida, sin esperar la pausa', () async {
    final switcher = _RecordingSwitcher()..next = const Error(NetworkFailure());
    final c = await _container(switcher, pause: const Duration(seconds: 30));

    final ok = await c
        .read(profileSwitchProvider.notifier)
        .select(_medical)
        .timeout(const Duration(seconds: 2));

    expect(ok, isFalse);
    expect(c.read(profileSwitchProvider), isA<ProfileSwitchFailed>());
  });

  test('un segundo pedido en vuelo se ignora', () async {
    final switcher = _RecordingSwitcher()..gate = Completer<void>();
    final c = await _container(switcher);
    final notifier = c.read(profileSwitchProvider.notifier);

    final first = notifier.select(_medical);
    final second = await notifier.select(_medical);
    switcher.gate!.complete();
    await first;

    expect(second, isFalse);
    expect(switcher.calls, hasLength(1));
  });

  test('el perfil actual no dispara nada', () async {
    final switcher = _RecordingSwitcher();
    final c = await _container(switcher);

    expect(
      await c
          .read(profileSwitchProvider.notifier)
          .select(const PersonalProfile()),
      isTrue,
    );
    expect(switcher.calls, isEmpty);
  });

  test('desde una empresa, elegir el perfil personal vuelve', () async {
    final switcher = _RecordingSwitcher();
    final c = await _container(
      switcher,
      identity: _company,
      origin: const SessionOrigin(username: 'pnatural', displayName: 'JOSÉ'),
    );

    await c
        .read(profileSwitchProvider.notifier)
        .select(const PersonalProfile());

    expect(switcher.calls, ['back']);
    expect(c.read(profileSwitchProvider), const ProfileSwitchSucceeded());
  });

  test('origen empresa: elegir su RIF tambien vuelve', () async {
    final switcher = _RecordingSwitcher();
    final c = await _container(
      switcher,
      identity: _company,
      origin: const SessionOrigin(
        username: 'exicol',
        displayName: 'EXICOL C.A',
        rif: 'J313371661',
        isLegalEntity: true,
      ),
    );

    await c
        .read(profileSwitchProvider.notifier)
        .select(const CompanyProfileSelection('J313371661'));

    expect(switcher.calls, ['back']);
  });

  test('un fallo queda con su mensaje y se puede reintentar', () async {
    const failure = UnknownFailure(
      message: 'La empresa seleccionada no tiene un usuario habilitado.',
    );
    final switcher = _RecordingSwitcher()..next = const Error(failure);
    final c = await _container(switcher);
    final notifier = c.read(profileSwitchProvider.notifier);

    expect(await notifier.select(_medical), isFalse);
    final state = c.read(profileSwitchProvider);
    expect(state, isA<ProfileSwitchFailed>());
    expect((state as ProfileSwitchFailed).failure, failure);

    switcher.next = const Success(null);
    expect(await notifier.retry(), isTrue);
    expect(switcher.calls, hasLength(2));
  });

  test(
    'un 403 (UnauthorizedFailure con la sesion viva) se muestra',
    () async {
      // El mapper central traduce 403 y 401 al mismo tipo. El 403 de
      // "empresa no asociada" no cierra la sesion, y tragarlo dejaria al
      // usuario tocando una empresa que no responde.
      const failure = UnauthorizedFailure(
        message: 'La empresa seleccionada no está asociada a tu usuario.',
      );
      final switcher = _RecordingSwitcher()..next = const Error(failure);
      final c = await _container(switcher);

      await c.read(profileSwitchProvider.notifier).select(_medical);

      expect(c.read(profileSwitchProvider), isA<ProfileSwitchFailed>());
    },
  );

  test('un 401 que ya cerro la sesion termina en silencio', () async {
    final switcher = _RecordingSwitcher()
      ..next = const Error(UnauthorizedFailure());
    final c = await _container(switcher);
    // Lo que hace el AuthInterceptor ante un 401 antes de propagarlo.
    switcher.beforeAnswer = () =>
        c.read(sessionControllerProvider).forceLogout();

    await c.read(profileSwitchProvider.notifier).select(_medical);

    expect(c.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  test('dismiss vuelve a reposo', () async {
    final switcher = _RecordingSwitcher()..next = const Error(NetworkFailure());
    final c = await _container(switcher);
    final notifier = c.read(profileSwitchProvider.notifier);
    await notifier.select(_medical);

    notifier.dismiss();

    expect(c.read(profileSwitchProvider), const ProfileSwitchIdle());
  });

  group('la activacion de la empresa', () {
    test('se pregunta por el RIF crudo antes del switch', () async {
      final switcher = _RecordingSwitcher();
      final gate = _Gate()
        ..beforeAnswer = () async => expect(switcher.calls, isEmpty);
      final c = await _container(switcher, gate: gate);

      expect(
        await c.read(profileSwitchProvider.notifier).select(_medical),
        isTrue,
      );
      expect(gate.asked, ['J401084400']);
      expect(switcher.calls, ['switch:J401084400']);
    });

    test('sin activar no entra', () async {
      final switcher = _RecordingSwitcher();
      final gate = _Gate()..next = const Success(false);
      final c = await _container(switcher, gate: gate);

      expect(
        await c.read(profileSwitchProvider.notifier).select(_medical),
        isFalse,
      );
      expect(switcher.calls, isEmpty);
      expect(
        c.read(profileSwitchProvider),
        const ProfileSwitchNeedsActivation('J401084400'),
      );
    });

    test('sin saberlo no entra, y reintentar vuelve a preguntar', () async {
      final switcher = _RecordingSwitcher();
      // Un fallo que en el cambio no se reintenta.
      final gate = _Gate()..next = const Error(UnknownFailure());
      final c = await _container(switcher, gate: gate);
      final notifier = c.read(profileSwitchProvider.notifier);

      expect(await notifier.select(_medical), isFalse);
      expect(switcher.calls, isEmpty);
      final failed = c.read(profileSwitchProvider) as ProfileSwitchFailed;
      expect(failed.canRetry, isTrue);

      gate.next = const Success(true);
      expect(await notifier.retry(), isTrue);
      expect(gate.asked, hasLength(2));
      expect(switcher.calls, ['switch:J401084400']);
    });

    test('un fallo del cambio que no es de red no se reintenta', () async {
      final switcher = _RecordingSwitcher()
        ..next = const Error(UnknownFailure());
      final c = await _container(switcher);

      await c.read(profileSwitchProvider.notifier).select(_medical);

      final failed = c.read(profileSwitchProvider) as ProfileSwitchFailed;
      expect(failed.canRetry, isFalse);
    });

    test('una activada se pregunta una sola vez', () async {
      final gate = _Gate();
      final c = await _container(_RecordingSwitcher(), gate: gate);
      final notifier = c.read(profileSwitchProvider.notifier);

      await notifier.select(_medical);
      notifier.dismiss();
      await notifier.select(_medical);

      expect(gate.asked, hasLength(1));
    });

    test('una sin activar se pregunta cada vez', () async {
      final gate = _Gate()..next = const Success(false);
      final switcher = _RecordingSwitcher();
      final c = await _container(switcher, gate: gate);
      final notifier = c.read(profileSwitchProvider.notifier);

      await notifier.select(_medical);
      notifier.dismiss();
      gate.next = const Success(true);
      expect(await notifier.select(_medical), isTrue);

      expect(gate.asked, hasLength(2));
      expect(switcher.calls, hasLength(1));
    });

    test('al cerrar la sesion se olvida lo que se sabia', () async {
      final gate = _Gate();
      final status = _Status();
      final c = await _container(
        _RecordingSwitcher(),
        gate: gate,
        status: status,
      );
      // En la app lo observa el overlay: sin oyentes, Riverpod lo pausa.
      c.listen(profileSwitchProvider, (_, _) {});
      final notifier = c.read(profileSwitchProvider.notifier);
      await notifier.select(_medical);
      notifier.dismiss();

      // Releer `/me` no es cerrar la sesion.
      for (final next in [
        SessionTaxpayerStatus.resolving,
        SessionTaxpayerStatus.ready,
      ]) {
        status.value = next;
        c.invalidate(sessionTaxpayerStatusProvider);
        await c.pump();
      }
      await notifier.select(_medical);
      notifier.dismiss();
      expect(gate.asked, hasLength(1));

      for (final next in [
        SessionTaxpayerStatus.signedOut,
        SessionTaxpayerStatus.ready,
      ]) {
        status.value = next;
        c.invalidate(sessionTaxpayerStatusProvider);
        await c.pump();
      }
      await notifier.select(_medical);

      expect(gate.asked, hasLength(2));
    });

    test('si la sesion se cierra mientras pregunta, termina en '
        'silencio', () async {
      final switcher = _RecordingSwitcher();
      final gate = _Gate()..next = const Success(false);
      final c = await _container(switcher, gate: gate);
      gate.beforeAnswer = () => c.read(sessionControllerProvider).forceLogout();

      await c.read(profileSwitchProvider.notifier).select(_medical);

      expect(c.read(profileSwitchProvider), const ProfileSwitchIdle());
      expect(switcher.calls, isEmpty);
    });

    test('volver a la cuenta de origen no pregunta', () async {
      final gate = _Gate()..next = const Success(false);
      final switcher = _RecordingSwitcher();
      final c = await _container(
        switcher,
        gate: gate,
        identity: _company,
        origin: const SessionOrigin(username: 'jperez', rif: 'V000000019'),
      );

      expect(
        await c
            .read(profileSwitchProvider.notifier)
            .select(const PersonalProfile()),
        isTrue,
      );
      expect(gate.asked, isEmpty);
      expect(switcher.calls, ['back']);
    });

    test('sin cablear no deja pasar', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final result = await container
          .read(companyActivationGateProvider)
          .isActivated('J401084400');

      expect(result.isSuccess, isFalse);
    });
  });

  group('leaveCompany', () {
    const origin = SessionOrigin(username: 'jperez', rif: 'V000000019');

    test('vuelve a la cuenta personal sin pedir el Inicio', () async {
      final switcher = _RecordingSwitcher()..gate = Completer<void>();
      final c = await _container(switcher, identity: _company, origin: origin);

      final pending = c.read(profileSwitchProvider.notifier).leaveCompany();
      expect(c.read(profileSwitchProvider), isA<ProfileSwitchInProgress>());
      switcher.gate!.complete();

      expect(await pending, isTrue);
      expect(switcher.calls, ['back']);
      // No `ProfileSwitchSucceeded`: el overlay iria al Inicio.
      expect(c.read(profileSwitchProvider), const ProfileSwitchIdle());
    });

    test('un fallo avisa y reintentar vuelve a la cuenta personal', () async {
      final switcher = _RecordingSwitcher()
        ..next = const Error(NetworkFailure());
      final c = await _container(switcher, identity: _company, origin: origin);
      final notifier = c.read(profileSwitchProvider.notifier);

      expect(await notifier.leaveCompany(), isFalse);
      final failed = c.read(profileSwitchProvider) as ProfileSwitchFailed;
      expect(failed.target, const PersonalProfile());
    });

    test('en la cuenta personal no hace nada', () async {
      final switcher = _RecordingSwitcher();
      final c = await _container(switcher);

      expect(
        await c.read(profileSwitchProvider.notifier).leaveCompany(),
        isTrue,
      );
      expect(switcher.calls, isEmpty);
    });

    test('con un cambio en vuelo se ignora', () async {
      final switcher = _RecordingSwitcher()..gate = Completer<void>();
      final c = await _container(switcher, identity: _company, origin: origin);
      final notifier = c.read(profileSwitchProvider.notifier);

      final pending = notifier.select(const PersonalProfile());
      expect(await notifier.leaveCompany(), isFalse);
      switcher.gate!.complete();
      await pending;

      expect(switcher.calls, ['back']);
    });
  });

  test('sin cablear, el switcher por defecto falla en vez de callar', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final result = await container
        .read(profileSwitcherProvider)
        .switchTo('J401084400');

    expect(result.isSuccess, isFalse);
  });
}
