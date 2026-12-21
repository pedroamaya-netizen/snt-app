import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';

part 'captcha_providers.g.dart';

/// Cliente REST del captcha sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
CaptchaApi captchaApi(Ref ref) => CaptchaApi(ref.watch(dioProvider));

/// Repositorio del captcha, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`. Es una sola instancia: el fake
/// numera los tokens que emite.
@Riverpod(keepAlive: true)
CaptchaRepository captchaRepository(Ref ref) => AppConfig.useFakeAuth
    ? FakeCaptchaRepository()
    : ApiCaptchaRepository(ref.watch(captchaApiProvider));
