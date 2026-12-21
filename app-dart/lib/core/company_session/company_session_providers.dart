import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_api.dart';
import 'package:seniat/core/company_session/company_session_source.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_company_role.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';

part 'company_session_providers.g.dart';

/// Desactiva el reintento automatico de Riverpod 3 (CLAUDE.md §7).
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Fuente de la sesion de la empresa, sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
CompanySessionSource companySessionSource(Ref ref) =>
    ApiCompanySessionSource(CompanySessionApi(ref.watch(dioProvider)));

/// La sesion de la persona en la empresa activa, o `null` en el perfil
/// personal (sin llamar a la red).
///
/// `keepAlive`: se pide una vez por empresa y no al entrar a cada pantalla,
/// que si no arrancaria siempre sin permisos y saltaria a la vista completa.
/// Un fallo se reintenta con `ref.invalidate` (ver
/// `CompanySessionUnavailable`).
///
/// Observa la identidad de la sesion y el perfil activo: un `signin-switch`
/// no pasa por `unauthenticated` (CLAUDE.md §7), y sin esto quedarian los
/// permisos de la empresa anterior. Con `USE_FAKE_AUTH`, la del rol simulado.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
Future<CompanySession?> companySession(Ref ref) async {
  ref.watch(sessionTaxpayerProvider);
  if (ref.watch(activeProfileProvider) is! CompanyProfileSelection) {
    return null;
  }
  if (AppConfig.useFakeAuth) {
    return CompanySession.fromDemoRole(ref.watch(activeCompanyRoleProvider));
  }
  return switch (await ref.watch(companySessionSourceProvider).session()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// `true` si la persona puede hacer [action] en la empresa activa.
///
/// Falla cerrado: cargando, con error o fuera de una empresa, `false`. La
/// autoridad es el backend; un boton que termina en 403 es peor que no
/// mostrarlo.
@riverpod
bool companyCan(Ref ref, CompanyAction action) => switch (ref.watch(
  companySessionProvider,
)) {
  AsyncData(value: final session?) => session.can(action),
  _ => false,
};
