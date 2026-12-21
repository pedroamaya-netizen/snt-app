import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';

/// Como termino pedir acceso a una empresa desde «Vincular otra empresa».
sealed class LinkRequestResult {
  const LinkRequestResult();
}

/// La solicitud quedo enviada, a la espera de la empresa.
final class LinkRequestSent extends LinkRequestResult {
  /// Crea el resultado.
  const LinkRequestSent({required this.requestId, required this.role});

  /// Id de la solicitud: con el se puede cancelar.
  final int requestId;

  /// Cargo pedido, como se le muestra a la persona.
  final String role;
}

/// Ya tenia una solicitud pendiente para ese cargo en esa empresa.
final class LinkRequestAlreadyPending extends LinkRequestResult {
  /// Crea el resultado.
  const LinkRequestAlreadyPending();
}

/// Ya tiene ese cargo autorizado en la empresa.
final class LinkRequestAlreadyAuthorized extends LinkRequestResult {
  /// Crea el resultado.
  const LinkRequestAlreadyAuthorized();
}

/// La empresa no esta activada en la base nueva: no recibe solicitudes.
final class LinkCompanyNotActivated extends LinkRequestResult {
  /// Crea el resultado.
  const LinkCompanyNotActivated();
}

/// Como esta la persona frente a la empresa que busco.
enum LinkRelation {
  /// Nada: puede pedir cualquier cargo.
  none,

  /// Tiene un cargo autorizado.
  member,

  /// La empresa la invito y la invitacion espera su respuesta.
  invited,

  /// Pidio un cargo y la solicitud espera a la empresa.
  requested,
}

/// Lo que se sabe de una empresa antes de pedirle un cargo.
sealed class CompanyLookup {
  const CompanyLookup();
}

/// La empresa recibe solicitudes.
final class CompanyLookupFound extends CompanyLookup {
  /// Crea el resultado.
  const CompanyLookupFound({required this.name, required this.relation});

  /// Razon social.
  final String name;

  /// Lo que la persona ya tiene con ella.
  final LinkRelation relation;
}

/// La empresa no esta activada en la base nueva: no recibe solicitudes.
final class CompanyLookupNotActivated extends CompanyLookup {
  /// Crea el resultado.
  const CompanyLookupNotActivated();
}

/// El RIF no es de una empresa.
final class CompanyLookupNotFound extends CompanyLookup {
  /// Crea el resultado.
  const CompanyLookupNotFound();
}

/// «Vincular otra empresa»: la persona natural pide un cargo en una empresa
/// por su RIF (`relationship-requests/me`).
///
/// Es Dart puro y nunca lanza. Antes de pedir consulta la empresa
/// (`relationship-requests/me/company`, punto 5.6): su razon social, que se
/// muestra en «¿Es esta empresa?» (decision de Ezequiel del 2026-11-19, que
/// reemplaza la de no mostrarla), y lo que la persona ya tiene con ella.
abstract interface class CompanyLinkRepository {
  /// Cargos que la persona puede pedir: `relationships/roles?purpose=REQUEST`
  /// (desde el 2026-11-26 solo el 06), con el nombre del diseño
  /// («Autorizado») y su resumen.
  Future<Result<List<RoleOption>>> roles();

  /// La empresa del [rif] (`J313371661`) y lo que la persona ya tiene con
  /// ella.
  Future<Result<CompanyLookup>> lookup(String rif);

  /// Pide el cargo [role] en la empresa del [rif].
  Future<Result<LinkRequestResult>> request({
    required String rif,
    required RoleOption role,
  });
}
