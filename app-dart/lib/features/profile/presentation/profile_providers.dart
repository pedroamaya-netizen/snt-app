import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/features/profile/data/active_sessions_api.dart';
import 'package:seniat/features/profile/data/active_sessions_repository_impl.dart';
import 'package:seniat/features/profile/data/contact_change_api.dart';
import 'package:seniat/features/profile/data/contact_change_repository_impl.dart';
import 'package:seniat/features/profile/data/other_addresses_repository_impl.dart';
import 'package:seniat/features/profile/data/password_change_api.dart';
import 'package:seniat/features/profile/data/password_change_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/active_sessions_repository.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/other_addresses_repository.dart';
import 'package:seniat/features/profile/domain/password_change_repository.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';

part 'profile_providers.g.dart';

/// Repositorio de Perfil.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo. Sin datos de demostracion salvo con `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) => ProfileRepositoryImpl(
  source: ref.watch(taxpayerProfileSourceProvider),
  identity: ref.watch(sessionTaxpayerProvider),
  links: ref.watch(sessionLinksProvider),
  relationships: AppConfig.useFakeAuth
      ? null
      : ref.watch(relationshipsSourceProvider),
  // El analizador lee USE_FAKE_AUTH como false y ve `null`, el valor por
  // defecto. Va en linea y no en un helper para que el compilador saque la
  // demo del binario de release (pentest 2026-11, SENIAT-MOV-006).
  // ignore: avoid_redundant_argument_values
  demo: AppConfig.useFakeAuth ? const DemoProfileRepository() : null,
);

/// Lectura y escritura del domicilio fiscal desde Perfil.
///
/// Es el de la ficha (`addresses/me`), que con `USE_FAKE_AUTH` ya es la demo.
/// Nunca cae en la demo con un backend real: mostraria un domicilio ajeno
/// como si fuera el del contribuyente.
@Riverpod(keepAlive: true)
TaxpayerUpdateRepository profileAddressRepository(Ref ref) =>
    ref.watch(taxpayerUpdateRepositoryProvider);

/// Otras direcciones del contribuyente de la sesion (B-30): las que no son
/// el domicilio fiscal.
///
/// Con `USE_FAKE_AUTH` responde la demo en memoria: el token falso no existe
/// en dev. La constante va primero para que el binario de release no la
/// retenga.
@Riverpod(keepAlive: true)
OtherAddressesRepository otherAddressesRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? DemoOtherAddressesRepository()
    : ApiOtherAddressesRepository(
        ref.watch(taxpayerUpdateApiProvider),
        ref.watch(taxpayerProfileSourceProvider),
        ref.watch(addressCatalogRepositoryProvider),
      );

/// Cambio de clave con la clave actual (`PUT /api/user/password`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
@Riverpod(keepAlive: true)
PasswordChangeRepository passwordChangeRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoPasswordChangeRepository()
    : ApiPasswordChangeRepository(PasswordChangeApi(ref.watch(dioProvider)));

/// Cambio de correo y telefono principal con codigo al dato nuevo
/// (`/api/user/contact-change/*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
@Riverpod(keepAlive: true)
ContactChangeRepository contactChangeRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? DemoContactChangeRepository()
    : ApiContactChangeRepository(ContactChangeApi(ref.watch(dioProvider)));

/// Sesiones activas y avisos de dispositivo nuevo (`/api/auth/sessions*`).
///
/// Con `USE_FAKE_AUTH` responde la demo: el token falso no existe en dev.
@Riverpod(keepAlive: true)
ActiveSessionsRepository activeSessionsRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoActiveSessionsRepository()
    : ApiActiveSessionsRepository(ActiveSessionsApi(ref.watch(dioProvider)));
