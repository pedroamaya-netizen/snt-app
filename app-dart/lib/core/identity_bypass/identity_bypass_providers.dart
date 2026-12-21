import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/providers.dart';

part 'identity_bypass_providers.g.dart';

/// Atajo "Saltar verificación" del flavor dev.
///
/// Fuera de dev no se puede construir. La condicion es constante: en staging
/// y prod el resto del cuerpo es codigo muerto y el compilador elimina
/// [ApiIdentityBypass] con la ruta del endpoint. Los llamadores igual lo
/// ponen detras de `AppConfig.identityBypassIncluded`; esto es el segundo
/// cerrojo.
@Riverpod(keepAlive: true)
IdentityBypass identityBypass(Ref ref) {
  if (!AppConfig.identityBypassIncluded) {
    throw StateError('No disponible en este ambiente.');
  }
  return AppConfig.useFakeAuth
      ? const FakeIdentityBypass()
      : ApiIdentityBypass(ref.watch(dioProvider));
}
