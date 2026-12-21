import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/router/credentials_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/presentation/contact_change_flow.dart';
import 'package:seniat/features/profile/presentation/other_addresses_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/screens/active_sessions_screen.dart';
import 'package:seniat/features/profile/presentation/screens/biometric_access_screen.dart';
import 'package:seniat/features/profile/presentation/screens/change_password_screen.dart';
import 'package:seniat/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:seniat/features/profile/presentation/screens/fiscal_address_screen.dart';
import 'package:seniat/features/profile/presentation/screens/linked_companies_screen.dart';
import 'package:seniat/features/profile/presentation/screens/my_companies_screen.dart';
import 'package:seniat/features/profile/presentation/screens/other_address_form_screen.dart';
import 'package:seniat/features/profile/presentation/screens/rif_update_screen.dart';

/// Rutas internas de Perfil.
///
/// La pestaña vive en el shell (`Routes.homeProfile`); aca estan las pantallas
/// que se empujan sobre el navigator raiz. Ninguna lleva parametro, asi que no
/// hace falta un constructor de URL con `assert`.
///
/// Tambien vive aca el asistente "Actualizar RIF": escribe el expediente de
/// quien inicio sesion, igual que la edicion del domicilio.
abstract final class ProfileRoutes {
  /// Cambiar clave con la clave actual.
  static const changePassword = '/perfil/seguridad/clave';

  /// Dispositivos y sesiones: las sesiones abiertas y los avisos de
  /// dispositivo nuevo. Destino de `ACTIVE_SESSIONS`.
  static const sessions = '/perfil/seguridad/sesiones';

  /// Por que no se actualiza el domicilio con la sesion de una empresa: no
  /// se pudieron leer sus permisos (`/companies/me/session` fallo).
  static const rifUpdatePermissionsUnavailableMessage =
      'No pudimos revisar tus permisos en la empresa. Revisa tu conexión e '
      'intenta de nuevo.';

  /// Mientras se leen los permisos de la empresa en Domicilios: sus botones
  /// estan a la vista y no se ofrece lo que quizas no se pueda.
  static const companyPermissionsLoadingMessage =
      'Revisando tus permisos en la empresa…';

  /// Por que no se actualiza el domicilio con la sesion de una empresa: sin
  /// `MANAGE_COMPANY_DATA` (T1) el servidor responde 403.
  static const rifUpdateNoPermissionMessage =
      'Tu cargo en la empresa no permite cambiar sus datos ni registrar '
      'sucursales.';

  /// Por que no se cambia la clave con la sesion cambiada a una empresa: el
  /// servidor responde 403, la clave no es de quien esta operando.
  static const changePasswordSwitchedMessage =
      'Estás operando en nombre de una empresa. Para cambiar tu clave, vuelve '
      'a tu perfil personal.';

  /// Activar el acceso biometrico.
  static const biometric = '/perfil/biometria';

  /// Editar perfil.
  static const edit = '/perfil/editar';

  /// Correo nuevo.
  static const editEmail = '$edit/correo';

  /// Telefono principal nuevo.
  static const editPhone = '$edit/telefono';

  /// Codigo del correo nuevo.
  static const editEmailCode = '$editEmail/codigo';

  /// Codigo del telefono nuevo.
  static const editPhoneCode = '$editPhone/codigo';

  /// Telefono secundario nuevo.
  static const editSecondaryPhone = '$edit/telefono-secundario';

  /// Codigo del telefono secundario nuevo.
  static const editSecondaryPhoneCode = '$editSecondaryPhone/codigo';

  /// Pantalla del dato nuevo de [kind].
  static String editPathOf(ContactKind kind) => switch (kind) {
    ContactKind.email => editEmail,
    ContactKind.phone => editPhone,
    ContactKind.secondaryPhone => editSecondaryPhone,
  };

  /// Pantalla del codigo de [kind].
  static String codePathOf(ContactKind kind) => switch (kind) {
    ContactKind.email => editEmailCode,
    ContactKind.phone => editPhoneCode,
    ContactKind.secondaryPhone => editSecondaryPhoneCode,
  };

  /// Como se nombra [kind] en los textos: "tu correo", "tu teléfono".
  static String _fieldOf(ContactKind kind) => switch (kind) {
    ContactKind.email => 'correo',
    ContactKind.phone => 'teléfono',
    ContactKind.secondaryPhone => 'teléfono secundario',
  };

  /// Aviso antes de pedir el codigo de [kind].
  ///
  /// Desde 2026-11-15 cada dato de contacto tiene su ventana de 48 h
  /// (auth-service, `ContactChangeCooldownGuard`): cambiar el correo no
  /// bloquea el telefono. El domicilio si queda bloqueado, porque tax-payer
  /// mira cualquier actualizacion reciente (`UpdateCooldownGuard`).
  static String contactChangeNote(ContactKind kind) =>
      'Después de este cambio no podrás volver a cambiar tu ${_fieldOf(kind)} '
      'ni tu domicilio durante 48 horas.';

  /// Aviso de exito al volver a Editar perfil.
  static String savedMessage(ContactKind kind) => switch (kind) {
    ContactKind.email => 'Correo actualizado',
    ContactKind.phone => 'Teléfono actualizado',
    ContactKind.secondaryPhone => 'Teléfono secundario actualizado',
  };

  static const _contactProcess = ProcessStep(
    name: 'Editar perfil',
    step: 1,
    total: 1,
  );

  /// Empresas vinculadas, con Solicitudes e invitaciones.
  static const companies = '/perfil/empresas';

  /// Mis empresas: administrar, con buscador y la ficha de cada una
  /// («Ver todas (N)» de Perfil).
  static const myCompanies = '/perfil/mis-empresas';

  /// Parametro con la vista de [companies].
  static const companiesViewParam = 'vista';

  /// Empresas, en Solicitudes.
  static const companyRequests = '$companies?$companiesViewParam=requests';

  /// Domicilio fiscal de la cuenta.
  static const address = '/perfil/domicilio';

  /// Agregar o editar otra direccion, desde Domicilios.
  static const otherAddress = '$address/direccion';

  /// Parametro con el `id` de la direccion que se edita. Sin el, agrega.
  static const otherAddressIdParam = 'id';

  /// Editar la otra direccion [id].
  static String editOtherAddressPath(int id) =>
      '$otherAddress?$otherAddressIdParam=$id';

  /// Por que no se edita una otra direccion que ya no esta en la lista.
  static const otherAddressMissingMessage =
      'Esa dirección ya no está registrada. Vuelve a Domicilios para ver la '
      'lista.';

  /// Asistente "Actualizar RIF", que se abre desde el comprobante.
  static const rifUpdate = '/perfil/rif/actualizar';

  /// Parametro con lo que se viene a cambiar.
  static const rifUpdateIntentParam = 'intento';

  /// Valor de [rifUpdateIntentParam] al venir de Domicilios.
  static const rifUpdateAddressIntent = 'domicilio';

  /// El asistente, en el paso 2 con el domicilio marcado.
  static const rifUpdateAddress =
      '$rifUpdate?$rifUpdateIntentParam=$rifUpdateAddressIntent';

  /// Construye las rutas.
  ///
  /// [onSwitchProfile] lo inyecta el router: cambiar de perfil es una accion
  /// global —mueve al usuario de espacio— y la pantalla no debe conocerla.
  static List<RouteBase> build({
    required void Function(String rif) onSwitchProfile,
  }) => [
    GoRoute(
      path: sessions,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) => ActiveSessionsScreen(
          onBack: context.canPop() ? context.pop : null,
          onChangePassword: () => unawaited(context.push(changePassword)),
          // El servidor ya cerro la sesion de este telefono: se cierra la
          // local y el guard lleva al login.
          onSignedOut: () =>
              unawaited(ref.read(authProvider.notifier).logout()),
        ),
      ),
    ),
    GoRoute(
      path: changePassword,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) => ChangePasswordScreen(
          onBack: context.canPop() ? context.pop : null,
          onDone: context.canPop() ? context.pop : null,
          blockedMessage: ref.watch(sessionLinksProvider).isSwitched
              ? changePasswordSwitchedMessage
              : null,
          username: ref.watch(sessionUsernameProvider),
          lockedUntil: ref.watch(
            currentPasswordLockProvider(ref.watch(sessionUsernameProvider)),
          ),
          onSubmit: (current, next) async {
            final result = await ref
                .read(passwordChangeRepositoryProvider)
                .change(currentPassword: current, newPassword: next);
            if (result is Success<void>) {
              // El backend desactiva el equipo biometrico al cambiar la
              // clave: el boton del login ya no abriria nada. Se reactiva
              // desde Perfil.
              await ref
                  .read(phoneLinkServiceProvider)
                  .forgetFor(ref.read(sessionUsernameProvider));
              ref
                ..invalidate(biometricAccessProvider)
                ..invalidate(biometricInviteProvider)
                // «Última vez» en Perfil pasa a hoy.
                ..invalidate(passwordChangedAtProvider);
            }
            if (result case Error(:final failure)) {
              // Comparte el freno de la clave actual con la biometria.
              await ref
                  .read(currentPasswordLockoutProvider.notifier)
                  .record(ref.read(sessionUsernameProvider), failure);
            }
            return switch (result) {
              Success() => null,
              Error(:final failure)
                  when failure.code == CurrentPasswordLockCodes.wrongPassword =>
                CurrentPasswordLockCodes.wrongPasswordMessage,
              Error(:final failure) => failure.message,
            };
          },
        ),
      ),
    ),
    GoRoute(
      path: edit,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) {
          final flow = ref.read(contactChangeFlowProvider.notifier);
          void open(ContactKind kind) {
            flow.start(kind);
            unawaited(context.push(editPathOf(kind)));
          }

          // Salir de Editar perfil por cualquier camino (su flecha, el gesto
          // o el boton del sistema) olvida el error del ultimo intento.
          return PopScope(
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) flow.reset();
            },
            child: EditProfileScreen(
              onBack: context.canPop() ? context.pop : null,
              onEditEmail: () => open(ContactKind.email),
              onEditPhone: () => open(ContactKind.phone),
              onEditSecondaryPhone: () => open(ContactKind.secondaryPhone),
              errorMessage: ref.watch(
                contactChangeFlowProvider.select((s) => s.stopMessage),
              ),
            ),
          );
        },
      ),
    ),
    for (final kind in ContactKind.values) ...[
      GoRoute(
        path: editPathOf(kind),
        builder: (context, state) => _contactInput(context, kind),
      ),
      GoRoute(
        path: codePathOf(kind),
        builder: (context, state) => _contactCode(context, kind),
      ),
    ],
    GoRoute(
      path: biometric,
      builder: (context, state) => BiometricAccessScreen(
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: companies,
      builder: (context, state) => LinkedCompaniesScreen(
        onBack: context.canPop() ? context.pop : null,
        onSwitchProfile: onSwitchProfile,
        initialView:
            state.uri.queryParameters[companiesViewParam] ==
                CompaniesView.requests.name
            ? CompaniesView.requests
            : CompaniesView.companies,
      ),
    ),
    GoRoute(
      path: myCompanies,
      builder: (context, state) => MyCompaniesScreen(
        onBack: context.canPop() ? context.pop : null,
        onSwitchCompany: onSwitchProfile,
      ),
    ),
    GoRoute(
      path: address,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) {
          final block = _companyDataBlock(ref, waitForPermissions: true);
          return FiscalAddressScreen(
            onBack: context.canPop() ? context.pop : null,
            onUpdateFiscal: () => unawaited(context.push(rifUpdateAddress)),
            onAddOther: () => unawaited(context.push(otherAddress)),
            onEditOther: (id) =>
                unawaited(context.push(editOtherAddressPath(id))),
            otherBlockedMessage: block.message,
            onOtherBlockedRetry: block.retry,
          );
        },
      ),
    ),
    GoRoute(path: otherAddress, builder: _otherAddressScreen),
    GoRoute(path: rifUpdate, builder: _rifUpdateScreen),
  ];
}

ContactChannel _channelOf(ContactKind kind) =>
    kind == ContactKind.email ? ContactChannel.email : ContactChannel.phone;

/// Vuelve a Editar perfil sacando [pages] paginas de la pila: un `go`
/// reconstruiria la pila y perderia lo que hay debajo de Editar perfil.
///
/// El aviso de exito se pide antes de salir: vive en el `Overlay` raiz y
/// sobrevive a la navegacion, y despues de sacar la pagina el `context` ya no
/// sirve.
void _backToEditProfile(
  BuildContext context,
  int pages, {
  ContactKind? saved,
}) {
  if (saved != null) {
    showAppToast(context, ProfileRoutes.savedMessage(saved));
  }
  final router = GoRouter.of(context);
  for (var i = 0; i < pages && router.canPop(); i++) {
    router.pop();
  }
}

/// El dato nuevo. El telefono que ya recibe los SMS se guarda aca mismo,
/// sin codigo: de ahi vuelve directo a Editar perfil.
Widget _contactInput(BuildContext context, ContactKind kind) => Consumer(
  builder: (context, ref, _) => ContactInputScreen(
    process: ProfileRoutes._contactProcess,
    channel: _channelOf(kind),
    note: ProfileRoutes.contactChangeNote(kind),
    mobileOnly: kind != ContactKind.email,
    onBack: context.pop,
    onSubmit: (value) async {
      final outcome = await ref
          .read(contactChangeFlowProvider.notifier)
          .submitValue(value);
      if (!context.mounted) return null;
      switch (outcome) {
        case ContactChangeAskCode():
          unawaited(context.push(ProfileRoutes.codePathOf(kind)));
          return null;
        case ContactChangeSaved():
          _backToEditProfile(context, 1, saved: kind);
          return null;
        case ContactChangeStop():
          _backToEditProfile(context, 1);
          return null;
        case ContactChangeStay(:final message):
        case ContactChangeRetry(:final message):
          return message;
      }
    },
  ),
);

/// El codigo que llego al dato nuevo.
Widget _contactCode(BuildContext context, ContactKind kind) => Consumer(
  builder: (context, ref, _) {
    final state = ref.watch(contactChangeFlowProvider);
    // Solo pasa si el flujo se reinicio con esta pagina en la pila.
    final destination = state.maskedDestination;
    if (destination == null) return const SizedBox.shrink();
    final flow = ref.read(contactChangeFlowProvider.notifier);

    return OtpVerificationScreen(
      channel: _channelOf(kind),
      destination: destination,
      process: ProfileRoutes._contactProcess,
      showsStep: false,
      expiresAt: state.expiresAt,
      resendCooldown: const Duration(seconds: 60),
      onBack: context.pop,
      onChangeDestination: context.pop,
      onSubmitCode: (code) async {
        final outcome = await flow.submitCode(code);
        if (!context.mounted) return const OtpAccepted();
        return switch (outcome) {
          ContactChangeSaved() => _leave(context, saved: kind),
          ContactChangeStop() => _leave(context),
          ContactChangeStay(:final message, :final needsNewCode) => OtpRejected(
            message,
            needsNewCode: needsNewCode,
          ),
          ContactChangeRetry(:final message) => OtpSaveFailed(message),
          // `submitCode` no pide otro codigo.
          ContactChangeAskCode() => const OtpSaveFailed(
            'No se pudo guardar. Intenta de nuevo.',
          ),
        };
      },
      onResend: () async {
        final outcome = await flow.resend();
        if (!context.mounted) return const OtpResendFailed('');
        final sent = ref.read(contactChangeFlowProvider);
        return switch (outcome) {
          ContactChangeAskCode() => OtpResent(
            destination: sent.maskedDestination,
            expiresAt: sent.expiresAt,
          ),
          ContactChangeStay(:final message) ||
          ContactChangeRetry(:final message) => OtpResendFailed(message),
          ContactChangeStop(:final message) => OtpResendFailed(
            message,
            exhausted: true,
          ),
          ContactChangeSaved() => const OtpResendFailed(''),
        };
      },
    );
  },
);

/// Sale del paso del codigo hacia Editar perfil (dos paginas).
OtpCheck _leave(BuildContext context, {ContactKind? saved}) {
  _backToEditProfile(context, 2, saved: saved);
  return const OtpAccepted();
}

Widget _rifUpdateScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final fromDomiciles =
          state.uri.queryParameters[ProfileRoutes.rifUpdateIntentParam] ==
          ProfileRoutes.rifUpdateAddressIntent;
      // Mientras cargan los permisos no bloquea: el paso 1 solo muestra
      // datos y tambien esta cargando.
      final block = _companyDataBlock(ref);
      return RifUpdateScreen(
        blockedMessage: block.message,
        onBlockedRetry: block.retry,
        catalogs: ref.read(addressCatalogRepositoryProvider),
        startWithAddress: fromDomiciles,
        onBack: context.canPop() ? context.pop : null,
        // Desde el comprobante, `true` lo recarga. Desde Domicilios, el
        // comprobante no esta debajo.
        onViewReceipt: fromDomiciles
            ? () => context.pushReplacement(CredentialsRoutes.taxId)
            : () => context.pop(true),
        onHome: () => context.go(Routes.home),
      );
    },
  );
}

/// Por que la sesion no puede cambiar los datos del contribuyente, y como
/// reintentar si no se pudieron leer los permisos.
///
/// Con la sesion de una empresa, el domicilio fiscal y las otras direcciones
/// piden `MANAGE_COMPANY_DATA` (T1): sin el permiso el servidor responde 403.
/// Bloquea si los permisos dicen que no o no se pudieron leer. Mientras
/// cargan, bloquea solo con [waitForPermissions]: en Domicilios los botones
/// estan a la vista y no se ofrece lo que quizas no se pueda.
({String? message, VoidCallback? retry}) _companyDataBlock(
  WidgetRef ref, {
  bool waitForPermissions = false,
}) {
  final company = ref.watch(activeProfileProvider) is CompanyProfileSelection;
  if (!company) return (message: null, retry: null);
  final session = ref.watch(companySessionProvider);
  if (session.hasError) {
    return (
      message: ProfileRoutes.rifUpdatePermissionsUnavailableMessage,
      retry: () => ref.invalidate(companySessionProvider),
    );
  }
  if (!session.hasValue || session.isLoading) {
    return (
      message: waitForPermissions
          ? ProfileRoutes.companyPermissionsLoadingMessage
          : null,
      retry: null,
    );
  }
  final allowed = ref.watch(
    companyCanProvider(CompanyAction.manageCompanyData),
  );
  return (
    message: allowed ? null : ProfileRoutes.rifUpdateNoPermissionMessage,
    retry: null,
  );
}

/// Agregar o editar otra direccion. El `id` del query param elige cual se
/// edita; la direccion sale de la lista que Domicilios ya cargo, debajo.
Widget _otherAddressScreen(BuildContext context, GoRouterState state) {
  final id = int.tryParse(
    state.uri.queryParameters[ProfileRoutes.otherAddressIdParam] ?? '',
  );
  return Consumer(
    builder: (context, ref, _) {
      final editing = state.uri.queryParameters.containsKey(
        ProfileRoutes.otherAddressIdParam,
      );
      // `read`: el formulario toma la direccion una sola vez, al montarse.
      final initial = id == null
          ? null
          : ref
                .read(otherAddressesProvider)
                .value
                ?.where((address) => address.id == id)
                .firstOrNull;
      final block = _companyDataBlock(ref, waitForPermissions: true);
      final missing = editing && initial == null;
      final notifier = ref.read(otherAddressesProvider.notifier);

      return OtherAddressFormScreen(
        editing: editing,
        initial: initial,
        catalogs: ref.read(addressCatalogRepositoryProvider),
        onBack: context.canPop() ? context.pop : null,
        blockedMessage: missing
            ? ProfileRoutes.otherAddressMissingMessage
            : block.message,
        onBlockedRetry: missing ? null : block.retry,
        onSubmit: (type, address) async {
          final reply = initial == null
              ? await notifier.add(type, address)
              : await notifier.replace(initial.id, type, address);
          if (!context.mounted) return null;
          switch (reply) {
            case OtherAddressDone():
              showAppToast(
                context,
                initial == null
                    ? 'Dirección agregada'
                    : 'Dirección actualizada',
              );
              context.pop();
              return null;
            // La borro otro canal: no hay nada que editar. Domicilios ya
            // recarga la lista.
            case OtherAddressRejected(
              reason: OtherAddressRejection.notFound,
              :final message,
            ):
              showAppToast(context, message, tone: AppToastTone.info);
              context.pop();
              return null;
            case OtherAddressRejected(:final message):
              return message;
            case OtherAddressFailed(:final failure):
              return failure.message;
          }
        },
      );
    },
  );
}
