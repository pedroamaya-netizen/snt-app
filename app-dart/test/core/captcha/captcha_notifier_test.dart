import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/result.dart';

/// Repositorio que responde cuando el test lo libera.
class _GatedCaptchas implements CaptchaRepository {
  final pending = <Completer<Result<CaptchaChallenge>>>[];

  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() {
    final completer = Completer<Result<CaptchaChallenge>>();
    pending.add(completer);
    return completer.future;
  }

  void releaseAll() {
    for (final completer in pending) {
      if (!completer.isCompleted) {
        completer.complete(
          Success(CaptchaChallenge(token: 't', image: Uint8List(0))),
        );
      }
    }
  }

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) async => const Success(true);
}

void main() {
  test(
    'renovar sin nadie mirando el captcha no rompe aunque se descarte',
    () async {
      // Pasa al volver de la prueba de vida: la sesion se abre sola, sin el
      // campo del captcha en pantalla, y despues se pide renovarlo. El
      // provider es autoDispose y se descarta mientras espera la respuesta.
      final captchas = _GatedCaptchas();
      final container = ProviderContainer(
        overrides: [captchaRepositoryProvider.overrideWithValue(captchas)],
      );
      addTearDown(container.dispose);

      final refresh = container.read(captchaProvider.notifier).refresh();
      await container.pump();
      captchas.releaseAll();

      await expectLater(refresh, completes);
    },
  );
}
