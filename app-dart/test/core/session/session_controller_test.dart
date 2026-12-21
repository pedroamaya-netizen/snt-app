import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_origin_store.dart';
import 'package:seniat/core/session/session_revoker.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late TokenStore tokenStore;
  late SessionController controller;

  // Token opaco como los que entrega api-gateway: 43 caracteres sin
  // contenido.
  const opaque = 'Qx7Lm2Pa9Rt4Vb8Nc1Zd6Hk3Ws5Yf0Ej-g_TuOiBnMs';

  List<String> captureDebugPrints() {
    final messages = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) messages.add(message);
    };
    addTearDown(() => debugPrint = previous);
    return messages;
  }

  setUp(() {
    storage = InMemorySecureStorage();
    tokenStore = TokenStore(storage);
    controller = SessionController(tokenStore);
  });

  group('TokenStore', () {
    test('guarda y recupera el token', () async {
      await tokenStore.save(const AuthTokens(accessToken: 'a'));

      expect((await tokenStore.read())?.accessToken, 'a');
    });

    test('sin access token no hay sesion', () async {
      // Un refresh token suelto de una version anterior no abre sesion.
      await storage.write('auth.refresh_token', 'solo-refresh');

      expect(await tokenStore.read(), isNull);
    });

    test('guardar borra el refresh token de una version anterior', () async {
      // El Keychain sobrevive a la desinstalacion: el residuo no se queda.
      await storage.write('auth.refresh_token', 'viejo');

      await tokenStore.save(const AuthTokens(accessToken: 'b'));

      expect(await storage.read('auth.refresh_token'), isNull);
    });

    test('clear borra el token y el residuo', () async {
      await tokenStore.save(const AuthTokens(accessToken: 'a'));
      await storage.write('auth.refresh_token', 'viejo');

      await tokenStore.clear();

      expect(await tokenStore.read(), isNull);
      expect(await storage.read('auth.refresh_token'), isNull);
    });

    test('el toString de AuthTokens no filtra el token', () async {
      const tokens = AuthTokens(accessToken: 'super-secreto');

      expect(tokens.toString(), isNot(contains('secreto')));
    });
  });

  group('SessionController', () {
    test('arranca en unknown', () {
      expect(controller.status, SessionStatus.unknown);
    });

    test('restore sin tokens deja unauthenticated', () async {
      await controller.restore();

      expect(controller.status, SessionStatus.unauthenticated);
    });

    test('restore con tokens deja authenticated', () async {
      await tokenStore.save(
        const AuthTokens(accessToken: 'a'),
      );

      await controller.restore();

      expect(controller.status, SessionStatus.authenticated);
    });

    test('notifica a los listeners al cambiar de estado', () async {
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.restore();

      expect(notifications, 1);
    });

    test('no notifica si el estado no cambio', () async {
      await controller.restore();
      var notifications = 0;
      controller.addListener(() => notifications++);

      // Ya estaba unauthenticated: un logout redundante no debe re-disparar el
      // redirect del router.
      await controller.logout();

      expect(notifications, 0);
    });

    test('onAuthenticated persiste tokens y pasa a authenticated', () async {
      await controller.onAuthenticated(
        const AuthTokens(accessToken: 'a'),
      );

      expect(controller.status, SessionStatus.authenticated);
      expect(await tokenStore.readAccessToken(), 'a');
    });

    test('el login imprime solo el token enmascarado y su largo', () async {
      final messages = captureDebugPrints();

      await controller.onAuthenticated(const AuthTokens(accessToken: opaque));

      final output = messages.join('\n');
      expect(output, contains('accessToken=Qx7Lm2…BnMs'));
      expect(output, contains('length=${opaque.length}'));
      expect(output, isNot(contains(opaque)));
    });

    test('restore informa la sesion persistida sin revelar el token', () async {
      await tokenStore.save(const AuthTokens(accessToken: opaque));
      final messages = captureDebugPrints();

      await controller.restore();

      final output = messages.join('\n');
      expect(output, contains('sesión restaurada'));
      expect(output, contains('accessToken=Qx7Lm2…'));
      expect(output, isNot(contains(opaque)));
    });

    test('si el storage falla, restore no propaga', () async {
      // Regresion: en iOS, sin el entitlement de keychain-access-groups, el
      // storage lanza PlatformException(-34018). Como restore() corre antes del
      // primer frame, propagar dejaba la app en pantalla negra sin ninguna
      // pista. Ver ios/Runner/Runner.entitlements.
      final failing = SessionController(TokenStore(ThrowingSecureStorage()));

      final reported = <Object>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = previousOnError);

      await expectLater(failing.restore(), completes);

      expect(failing.status, SessionStatus.unauthenticated);
      expect(
        reported,
        hasLength(1),
        reason: 'el error se reporta, no se traga en silencio',
      );
    });

    test('forceLogout limpia la sesion igual que logout', () async {
      await controller.onAuthenticated(
        const AuthTokens(accessToken: 'a'),
      );

      await controller.forceLogout();

      expect(controller.status, SessionStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
    });
  });

  group('switchIdentity', () {
    test(
      'guarda el token, sube la epoca y nunca pasa por unauthenticated',
      () async {
        await controller.onAuthenticated(const AuthTokens(accessToken: 'a'));
        final epoch = controller.identityEpoch;
        final seen = <SessionStatus>[];
        controller.addListener(() => seen.add(controller.status));

        await controller.switchIdentity(const AuthTokens(accessToken: 'b'));

        expect(await tokenStore.readAccessToken(), 'b');
        expect(controller.identityEpoch, epoch + 1);
        expect(seen, [SessionStatus.authenticated]);
      },
    );

    test(
      'onPersisted corre despues de guardar y antes de notificar',
      () async {
        await controller.onAuthenticated(const AuthTokens(accessToken: 'a'));
        final order = <String>[];
        controller.addListener(() => order.add('notify'));

        await controller.switchIdentity(
          const AuthTokens(accessToken: 'b'),
          // Lectura sincronica del storage en memoria: un callback async
          // cederia el turno y el notify llegaria antes, falseando el orden.
          onPersisted: () =>
              order.add('persisted:${storage.values['auth.access_token']}'),
        );

        expect(order, ['persisted:b', 'notify']);
      },
    );

    test('login y logout tambien cambian la epoca', () async {
      final start = controller.identityEpoch;
      await controller.onAuthenticated(const AuthTokens(accessToken: 'a'));
      await controller.logout();
      expect(controller.identityEpoch, start + 2);
    });

    test('logout borra tambien el snapshot del origen', () async {
      final originStore = SessionOriginStore(storage);
      final withOrigin = SessionController(
        tokenStore,
        originStore: originStore,
      );
      await originStore.save(const SessionOrigin(username: 'u'));

      await withOrigin.logout();

      expect(await originStore.read(), isNull);
    });
  });

  group('requisito de onboarding', () {
    const tokens = AuthTokens(accessToken: 'a');

    test('arranca en unknown, que no retiene a nadie', () {
      expect(controller.onboarding, OnboardingRequirement.unknown);
      expect(controller.onboarding.isPending, isFalse);
    });

    test('onAuthenticated lo fija antes de notificar', () async {
      OnboardingRequirement? alNotificar;
      controller.addListener(() => alNotificar = controller.onboarding);

      await controller.onAuthenticated(
        tokens,
        onboarding: OnboardingRequirement.personal,
      );

      expect(alNotificar, OnboardingRequirement.personal);
      expect(controller.onboarding.isPending, isTrue);
    });

    test('un refresh del token no lo borra', () async {
      await controller.onAuthenticated(
        tokens,
        onboarding: OnboardingRequirement.company,
      );

      await controller.onAuthenticated(
        const AuthTokens(accessToken: 'b'),
      );

      expect(controller.onboarding, OnboardingRequirement.company);
    });

    test('updateOnboarding notifica solo si cambia', () async {
      await controller.onAuthenticated(
        tokens,
        onboarding: OnboardingRequirement.personal,
      );
      var notifications = 0;
      controller
        ..addListener(() => notifications++)
        ..updateOnboarding(OnboardingRequirement.none)
        ..updateOnboarding(OnboardingRequirement.none);

      expect(controller.onboarding, OnboardingRequirement.none);
      expect(notifications, 1);
    });

    test('updateOnboarding sin sesion no hace nada', () async {
      await controller.restore();

      controller.updateOnboarding(OnboardingRequirement.personal);

      expect(controller.onboarding, OnboardingRequirement.unknown);
    });

    test('switchIdentity lo reemplaza por el de la identidad nueva', () async {
      await controller.onAuthenticated(
        tokens,
        onboarding: OnboardingRequirement.none,
      );
      OnboardingRequirement? alNotificar;
      controller.addListener(() => alNotificar = controller.onboarding);

      await controller.switchIdentity(
        const AuthTokens(accessToken: 'empresa'),
        onboarding: OnboardingRequirement.company,
      );

      expect(alNotificar, OnboardingRequirement.company);
    });

    test('logout lo vuelve a unknown', () async {
      await controller.onAuthenticated(
        tokens,
        onboarding: OnboardingRequirement.personal,
      );

      await controller.logout();

      expect(controller.onboarding, OnboardingRequirement.unknown);
    });
  });

  group('cierre en el servidor', () {
    late List<String> revoked;
    late bool confirms;

    SessionController withRevoker({SessionRevoker? revoker}) =>
        SessionController(
          tokenStore,
          revoker:
              revoker ??
              (token) async {
                revoked.add(token);
                return confirms;
              },
        );

    setUp(() {
      revoked = [];
      confirms = true;
    });

    test('logout cierra la sesion guardada y despues borra lo local', () async {
      final session = withRevoker();
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));

      await session.logout();

      expect(revoked, ['jwt-a']);
      expect(await tokenStore.read(), isNull);
      expect(session.status, SessionStatus.unauthenticated);
    });

    test('si no llega al servidor, sale igual', () async {
      confirms = false;
      final session = withRevoker();
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));

      await session.logout();

      expect(session.status, SessionStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
    });

    test('un revocador que lanza no impide salir', () async {
      final session = withRevoker(
        revoker: (_) async => throw StateError('sin red'),
      );
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));

      await session.logout();

      expect(session.status, SessionStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
    });

    test('sin token guardado no llama al servidor', () async {
      final session = withRevoker();

      await session.logout();

      expect(revoked, isEmpty);
    });

    test('isClosing dura mientras responde el servidor y se apaga junto con '
        'la sesion, en un solo aviso', () async {
      final answer = Completer<bool>();
      final session = withRevoker(revoker: (_) => answer.future);
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));
      final seen = <(SessionStatus, bool)>[];
      session.addListener(() => seen.add((session.status, session.isClosing)));

      final closing = session.logout();
      await pumpEventQueue();

      expect(session.isClosing, isTrue);
      expect(session.status, SessionStatus.authenticated);

      answer.complete(true);
      await closing;

      expect(session.isClosing, isFalse);
      expect(seen, [
        (SessionStatus.authenticated, true),
        (SessionStatus.unauthenticated, false),
      ]);
    });

    test('sin sesion iniciada, logout no se anuncia como cierre', () async {
      final session = withRevoker();
      var closingSeen = false;
      session.addListener(() => closingSeen |= session.isClosing);

      await session.logout();

      expect(closingSeen, isFalse);
    });

    test('forceLogout tambien cierra en el servidor', () async {
      final session = withRevoker();
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));

      await session.forceLogout();

      expect(revoked, ['jwt-a']);
    });

    test('replace cierra la sesion anterior, no la nueva', () async {
      final session = withRevoker();
      await session.onAuthenticated(const AuthTokens(accessToken: 'empresa'));

      await session.replace(const AuthTokens(accessToken: 'persona'));
      await pumpEventQueue();

      expect(revoked, ['empresa']);
      expect(await tokenStore.readAccessToken(), 'persona');
    });

    test('replace sin sesion previa no cierra nada', () async {
      final session = withRevoker();

      await session.replace(const AuthTokens(accessToken: 'persona'));
      await pumpEventQueue();

      expect(revoked, isEmpty);
      expect(session.status, SessionStatus.authenticated);
    });

    test('un refresh no cierra la sesion', () async {
      // onAuthenticated es el camino del AuthInterceptor: el token nuevo es
      // de la misma sesion, y cerrarla con el viejo la tumbaria.
      final session = withRevoker();
      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-a'));

      await session.onAuthenticated(const AuthTokens(accessToken: 'jwt-b'));
      await pumpEventQueue();

      expect(revoked, isEmpty);
    });
  });

  group('motivo del cierre (fase 4, 2026-12-04)', () {
    Future<void> signIn() =>
        controller.onAuthenticated(const AuthTokens(accessToken: 'a'));

    test('expire cierra la sesion y deja el motivo', () async {
      await signIn();

      await controller.expire(SessionEnd.inactivity);

      expect(controller.status, SessionStatus.unauthenticated);
      expect(await tokenStore.read(), isNull);
      expect(controller.lastEnd, SessionEnd.inactivity);
    });

    test('takeLastEnd lo entrega una sola vez', () async {
      await signIn();
      await controller.expire(SessionEnd.timeLimit);

      expect(controller.takeLastEnd(), SessionEnd.timeLimit);
      expect(controller.takeLastEnd(), isNull);
    });

    test('un 401 deja «terminó»', () async {
      await signIn();

      await controller.forceLogout();

      expect(controller.lastEnd, SessionEnd.ended);
    });

    test(
      'un 401 durante el vencimiento conserva el motivo del reloj',
      () async {
        await signIn();

        await Future.wait([
          controller.expire(SessionEnd.inactivity),
          controller.forceLogout(),
        ]);

        expect(controller.lastEnd, SessionEnd.inactivity);
      },
    );

    test(
      'el cierre voluntario no lleva motivo, ni con un 401 en vuelo',
      () async {
        await signIn();

        await Future.wait([controller.logout(), controller.forceLogout()]);

        expect(controller.lastEnd, isNull);
      },
    );

    test('un 401 por situacion bloqueada deja accessRestricted', () async {
      await signIn();

      await controller.forceLogout(SessionEnd.accessRestricted);

      expect(controller.lastEnd, SessionEnd.accessRestricted);
    });

    test(
      'la situacion bloqueada gana sobre un 401 generico que cerro antes',
      () async {
        await signIn();

        // La pasarela solo marca la peticion que corta la sesion: las que
        // salieron a la vez pueden llegar antes con el 401 generico.
        final generic = controller.forceLogout();
        controller.markAccessRestricted();
        await generic;

        expect(controller.lastEnd, SessionEnd.accessRestricted);
      },
    );

    test(
      'la situacion bloqueada no pone aviso en un cierre voluntario',
      () async {
        await signIn();

        await Future.wait([
          controller.logout(),
          controller.forceLogout(SessionEnd.accessRestricted),
        ]);

        expect(controller.lastEnd, isNull);
      },
    );

    test('sin sesion, expire y forceLogout no dejan motivo', () async {
      await controller.restore();

      await controller.expire(SessionEnd.inactivity);
      await controller.forceLogout();

      expect(controller.lastEnd, isNull);
    });

    test('un ingreso nuevo borra el motivo que nadie mostro', () async {
      await signIn();
      await controller.forceLogout();

      await signIn();

      expect(controller.lastEnd, isNull);
    });
  });
}
