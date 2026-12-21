import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_company_role.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/company/data/api_company_people_repository.dart';
import 'package:seniat/features/company/data/company_activity_api.dart';
import 'package:seniat/features/company/data/company_activity_repository_impl.dart';
import 'package:seniat/features/company/data/company_branches_api.dart';
import 'package:seniat/features/company/data/company_link_repository_impl.dart';
import 'package:seniat/features/company/data/company_relations_repository_impl.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/data/company_shareholders_api.dart';
import 'package:seniat/features/company/data/company_shareholders_repository_impl.dart';
import 'package:seniat/features/company/data/company_tasks_api.dart';
import 'package:seniat/features/company/data/company_tasks_repository_impl.dart';
import 'package:seniat/features/company/data/corporate_record_api.dart';
import 'package:seniat/features/company/data/corporate_record_repository_impl.dart';
import 'package:seniat/features/company/data/demo_company_people_repository.dart';
import 'package:seniat/features/company/data/establishments_repository_impl.dart';
import 'package:seniat/features/company/domain/company_activity_repository.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/domain/company_people_repository.dart';
import 'package:seniat/features/company/domain/company_relations_repository.dart';
import 'package:seniat/features/company/domain/company_repository.dart';
import 'package:seniat/features/company/domain/company_shareholders_repository.dart';
import 'package:seniat/features/company/domain/company_tasks_repository.dart';
import 'package:seniat/features/company/domain/corporate_record_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/domain/establishments_repository.dart';

part 'company_notifier.g.dart';

/// Empresa a la que pertenecen los accesos simulados.
///
/// Esos almacenes van por empresa y no por sesion: un cambio de empresa no
/// pasa por `unauthenticated`, y todas reciben la misma plantilla con los
/// mismos ids.
@riverpod
String companyScope(Ref ref) => switch (ref.watch(activeProfileProvider)) {
  CompanyProfileSelection(:final rif) => rif,
  PersonalProfile() => '',
};

/// Los accesos de la empresa [rif], leidos del repositorio de personas.
///
/// Cada operacion pasa por el repositorio (aprobar, rechazar, revocar,
/// invitar y, desde el MR 2 de T1, cambiar el cargo o la marca de
/// administrador) y recarga al terminar. Lo simulado del repositorio de
/// demo se borra al cerrar la sesion.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class CompanyAccessNotifier extends _$CompanyAccessNotifier {
  /// Cuenta cada lectura: una vieja no pisa a una mas nueva.
  int _generation = 0;

  @override
  Future<CompanyAccess> build(String rif) {
    _generation++;
    final session = ref.watch(sessionControllerProvider);
    void onSession() {
      if (session.status == SessionStatus.authenticated) return;
      ref.invalidate(companyPeopleRepositoryProvider);
    }

    session.addListener(onSession);
    ref.onDispose(() => session.removeListener(onSession));
    return _load(ref.watch(companyPeopleRepositoryProvider));
  }

  Future<CompanyAccess> _load(CompanyPeopleRepository repository) async {
    return switch (await repository.load(rif)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Vuelve a leer. Si falla, la pantalla muestra el error y el boton de
  /// reintentar: la lista que habia ya no es de fiar tras la operacion.
  Future<void> _reload() async {
    final generation = ++_generation;
    try {
      final loaded = await _load(ref.read(companyPeopleRepositoryProvider));
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(loaded);
    } on FailureException catch (error, stack) {
      if (!ref.mounted || generation != _generation) return;
      state = AsyncError<CompanyAccess>(error, stack);
    }
  }

  /// Vuelve a leer las personas y las solicitudes, sin pasar por la carga:
  /// mientras tanto se ve la lista que habia. Lo llama la pantalla al
  /// entrar, porque este notifier vive toda la sesion y una solicitud que
  /// llega despues de la primera lectura no apareceria nunca.
  Future<void> refresh() => _reload();

  /// Ejecuta [operation] y recarga al terminar, haya salido bien o no.
  Future<Result<void>> _act(
    Future<Result<void>> Function(CompanyPeopleRepository) operation,
  ) async {
    final repository = ref.read(companyPeopleRepositoryProvider);
    final result = await operation(repository);
    // Aprobar, rechazar o revocar cambia lo que le falta a la empresa: la
    // guia pide volver a pedir las tareas despues de resolver una solicitud.
    if (result is Success<void>) ref.invalidate(companyChecklistProvider);
    await _reload();
    return result;
  }

  /// Aprueba la solicitud [request].
  Future<Result<void>> approve(AccessEntry request) =>
      _act((repository) => repository.approve(request));

  /// Rechaza la solicitud [request], con [reason] si se escribio uno.
  Future<Result<void>> reject(AccessEntry request, {String? reason}) =>
      _act((repository) => repository.reject(request, reason: reason));

  /// Revoca el acceso de [member].
  Future<Result<void>> revoke(CompanyMember member) =>
      _act((repository) => repository.revoke(member));

  /// Invita a la persona de [document] al cargo [role]. Enviada, recarga
  /// para que aparezca en Invitaciones por aceptar; rechazada (sin cuenta,
  /// ya invitada o con el cargo) no cambia nada y no recarga.
  Future<Result<InviteResult>> invite({
    required String document,
    required RoleOption role,
  }) async {
    final result = await ref
        .read(companyPeopleRepositoryProvider)
        .invite(document: document, role: role);
    if (result case Success(value: InviteSent())) await _reload();
    return result;
  }

  /// Retira la invitacion [invitation] y recarga, haya salido bien o no:
  /// si ya no estaba pendiente, la lista muestra como quedo.
  Future<Result<CancelInvitationResult>> cancelInvitation(
    AccessEntry invitation,
  ) async {
    final result = await ref
        .read(companyPeopleRepositoryProvider)
        .cancelInvitation(invitation);
    await _reload();
    return result;
  }

  /// Cambia el cargo de [member] a [role] o su marca de administrador de
  /// accesos ([accessAdmin]) con el `PATCH` (T1 MR 2), y recarga.
  Future<Result<void>> changeMember(
    CompanyMember member, {
    RoleOption? role,
    bool? accessAdmin,
  }) => _act(
    (repository) =>
        repository.changeMember(member, role: role, accessAdmin: accessAdmin),
  );

  /// Vuelve a los datos de prueba.
  void reset() => ref.invalidate(companyPeopleRepositoryProvider);
}

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Personas y solicitudes de la empresa. Simulado con `USE_FAKE_AUTH`; en
/// cualquier otro caso lee la API de relaciones.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
CompanyPeopleRepository companyPeopleRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? DemoCompanyPeopleRepository()
    : ApiCompanyPeopleRepository(
        ref.watch(relationshipsSourceProvider),
        links: ref.watch(sessionLinksProvider),
      );

/// «Vincular otra empresa»: real fuera de `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CompanyLinkRepository companyLinkRepository(Ref ref) => AppConfig.useFakeAuth
    ? const DemoCompanyLinkRepository()
    : ApiCompanyLinkRepository(ref.watch(relationshipsSourceProvider));

/// Cargos que se pueden pedir en «Vincular otra empresa». Un fallo muestra
/// Reintentar.
@Riverpod(retry: _noAutoRetry)
Future<List<RoleOption>> companyLinkRoles(Ref ref) async {
  final result = await ref.watch(companyLinkRepositoryProvider).roles();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Cargos que la empresa puede ofrecer al invitar:
/// `relationships/roles?purpose=INVITE` (02 a 09 desde el 2026-11-26, con el
/// 06 propuesto y el resumen de cada uno). Se pide al abrir Invitar usuario;
/// un fallo muestra Reintentar.
@Riverpod(retry: _noAutoRetry)
Future<List<RoleOption>> companyInvitableRoles(Ref ref) async {
  final result = await ref
      .watch(companyPeopleRepositoryProvider)
      .invitableRoles();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Representante legal, socios, directivos y autorizados. Simulado con
/// `USE_FAKE_AUTH`; si no, sale de `profile/me` de la empresa.
@Riverpod(keepAlive: true)
CompanyRelationsRepository companyRelationsRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCompanyRelationsRepository()
    : ApiCompanyRelationsRepository(ref.watch(taxpayerProfileSourceProvider));

/// El representante legal de la empresa activa, para la pestaña
/// Representantes de «Accionistas y beneficiarios».
///
/// Observa la identidad de la sesion y la empresa activa: tras un
/// `signin-switch` vuelve a leer, y la cache del perfil ya se limpio sola.
@Riverpod(retry: _noAutoRetry)
Future<CompanyRelations> companyRelations(Ref ref) async {
  ref
    ..watch(sessionTaxpayerProvider)
    ..watch(companyScopeProvider);
  final repository = ref.watch(companyRelationsRepositoryProvider);
  return switch (await repository.load()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Accionistas del SAREN: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CompanyShareholdersRepository companyShareholdersRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCompanyShareholdersRepository()
    : ApiCompanyShareholdersRepository(
        CompanyShareholdersApi(ref.watch(dioProvider)),
      );

/// Las personas vinculadas a la empresa activa en el SAREN, para la pestaña
/// Accionistas (T4, 2026-12-07).
///
/// Observa la identidad y la empresa activa: tras un `signin-switch` vuelve
/// a pedir. Sin `keepAlive` ni reintento automatico; la pantalla ofrece
/// «Reintentar».
@Riverpod(retry: _noAutoRetry)
Future<CompanyShareholders> companyShareholders(Ref ref) async {
  ref
    ..watch(sessionTaxpayerProvider)
    ..watch(companyScopeProvider);
  final repository = ref.watch(companyShareholdersRepositoryProvider);
  return switch (await repository.load()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// Repositorio de la empresa: la de la sesion, sin datos de demostracion; la
/// plantilla del prototipo solo con `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CompanyRepository companyRepository(Ref ref) => AppConfig.useFakeAuth
    ? const DemoCompanyRepository()
    : CompanyRepositoryImpl(identity: ref.watch(sessionTaxpayerProvider));

/// El espacio de trabajo de la empresa activa.
///
/// **Observa `activeProfileProvider`.** Si el perfil activo es personal, lanza:
/// llegar aca sin una empresa seleccionada es un error de navegacion, no un
/// estado que la pantalla deba saber pintar. El router solo lleva a estas
/// pantallas desde el espacio de empresa.
@Riverpod(retry: _noAutoRetry)
class CompanyWorkspaceNotifier extends _$CompanyWorkspaceNotifier {
  /// Carga el espacio de trabajo de la empresa activa.
  @override
  Future<CompanyWorkspace> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(companyRepositoryProvider);
    final role = ref.watch(activeCompanyRoleProvider);

    final rif = switch (profile) {
      CompanyProfileSelection(:final rif) => rif,
      PersonalProfile() => throw const FailureException(
        UnknownFailure(
          message: 'Cambia a una empresa para ver este contenido.',
        ),
      ),
    };

    return switch (await repository.workspace(rif)) {
      Success(:final value) => value.withRole(role),
      Error(:final failure) => throw FailureException(failure),
    };
  }
}

/// Establecimientos de la empresa: los reales de `addresses/me`, o los del
/// prototipo con `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
EstablishmentsRepository establishmentsRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? DemoEstablishmentsRepository()
    : ApiEstablishmentsRepository(
        ref.watch(taxpayerUpdateApiProvider),
        ref.watch(addressCatalogRepositoryProvider),
        CompanyBranchesApi(ref.watch(dioProvider)),
      );

/// La sede y las sucursales de la empresa de la sesion.
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelven a pedir. Sin `keepAlive`: se piden al abrir la pantalla, porque
/// una sucursal recien agregada tiene que aparecer. Sin reintento
/// automatico; la pantalla ofrece «Reintentar».
@Riverpod(retry: _noAutoRetry)
class EstablishmentsNotifier extends _$EstablishmentsNotifier {
  /// Carga los establecimientos.
  @override
  Future<List<Establishment>> build() async {
    ref.watch(sessionTaxpayerProvider);
    return switch (await ref
        .watch(establishmentsRepositoryProvider)
        .establishments()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}

/// Lo que le falta hacer a la empresa: la API de tareas, o el ejemplo de la
/// guia con `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CompanyTasksRepository companyTasksRepository(Ref ref) => AppConfig.useFakeAuth
    ? const DemoCompanyTasksRepository()
    : ApiCompanyTasksRepository(CompanyTasksApi(ref.watch(dioProvider)));

/// Lo que le falta hacer a la empresa de la sesion, para arriba de «Mis
/// tareas en esta empresa».
///
/// **Observa la identidad**: al cambiar de empresa (`signin-switch`) se
/// vuelve a pedir. Sin `keepAlive`, porque la respuesta es `no-store`: se
/// pide al abrir la pantalla. Sin reintento automatico: si falla (por
/// ejemplo, el 403 de quien no es la empresa ni su representante legal), la
/// pantalla simplemente no muestra la seccion.
@Riverpod(retry: _noAutoRetry)
Future<CompanyChecklist> companyChecklist(Ref ref) async {
  ref.watch(sessionTaxpayerProvider);
  return switch (await ref.watch(companyTasksRepositoryProvider).checklist()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// El historial de actividad: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CompanyActivityRepository companyActivityRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCompanyActivityRepository()
    : ApiCompanyActivityRepository(
        CompanyActivityApi(ref.watch(dioProvider)),
      );

/// El expediente societario: la API, o el ejemplo de la guia con
/// `USE_FAKE_AUTH`.
@Riverpod(keepAlive: true)
CorporateRecordRepository corporateRecordRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCorporateRecordRepository()
    : ApiCorporateRecordRepository(
        CorporateRecordApi(ref.watch(dioProvider)),
      );

/// «Expediente societario»: el de la empresa de la sesion.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir, porque
/// la empresa sale del token. Sin `keepAlive`: se pide al abrir la pantalla.
/// Sin reintento automatico; la pantalla ofrece «Reintentar».
@Riverpod(retry: _noAutoRetry)
Future<CorporateRecord> corporateRecord(Ref ref) async {
  ref.watch(sessionTaxpayerProvider);
  return switch (await ref.watch(corporateRecordRepositoryProvider).record()) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}

/// «Actividad y auditoría»: el historial de la empresa de la sesion, por
/// paginas.
///
/// **Observa la identidad**: tras `signin-switch` se vuelve a pedir desde la
/// primera pagina. Sin `keepAlive`: se pide al abrir la pantalla. Sin
/// reintento automatico; la pantalla ofrece «Reintentar».
@Riverpod(retry: _noAutoRetry)
class CompanyActivityNotifier extends _$CompanyActivityNotifier {
  @override
  Future<CompanyActivityState> build() async {
    ref.watch(sessionTaxpayerProvider);
    return switch (await ref.watch(companyActivityRepositoryProvider).page()) {
      Success(:final value) => CompanyActivityState(
        entries: value.entries,
        nextCursor: value.nextCursor,
      ),
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la pagina siguiente y la suma al final. Devuelve el texto del
  /// error si fallo, para un aviso: lo ya cargado se conserva.
  Future<String?> loadMore() async {
    final current = state.value;
    final cursor = current?.nextCursor;
    if (current == null || cursor == null || current.loadingMore) return null;
    state = AsyncData(
      CompanyActivityState(
        entries: current.entries,
        nextCursor: cursor,
        loadingMore: true,
      ),
    );
    final result = await ref
        .read(companyActivityRepositoryProvider)
        .page(cursor: cursor);
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        state = AsyncData(
          CompanyActivityState(
            entries: [...current.entries, ...value.entries],
            nextCursor: value.nextCursor,
          ),
        );
        return null;
      case Error(:final failure):
        state = AsyncData(
          CompanyActivityState(entries: current.entries, nextCursor: cursor),
        );
        return failure.message;
    }
  }
}
