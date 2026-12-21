import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/company/data/company_activity_api.dart';
import 'package:seniat/features/company/data/company_activity_dtos.dart';
import 'package:seniat/features/company/domain/company_activity_repository.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';

/// Mapeo de una pagina del historial.
extension CompanyActivityPageMapping on CompanyActivityPageDto {
  /// La pagina de dominio, en el orden del servidor.
  ActivityPage toPage() => ActivityPage(
    entries: [for (final item in items) item.toEntry()],
    nextCursor: switch (nextCursor?.trim()) {
      final cursor? when cursor.isNotEmpty => cursor,
      _ => null,
    },
  );
}

/// Mapeo de una accion del historial.
///
/// El diseño (`ActividadLog`) pide persona, rol, accion, modulo, fecha y
/// resultado. Desde T4 (2026-12-07) el servicio manda `module` y `outcome`;
/// el rol de quien actuo todavia no. El modulo del servicio gana, y si falta
/// se deduce de la accion como antes.
extension CompanyActivityItemMapping on CompanyActivityItemDto {
  /// La accion de dominio.
  ActivityEntry toEntry() => ActivityEntry(
    actor: switch (actorKind) {
      'PERSON' => ActivityActor.person,
      'OFFICIAL' => ActivityActor.official,
      'SYSTEM' => ActivityActor.system,
      // El servidor manda cualquier tipo que no conoce como la cuenta de la
      // empresa; la app hace lo mismo.
      _ => ActivityActor.companyAccount,
    },
    actorName: _text(actorName) ?? 'Cuenta de la empresa',
    action: _action(),
    time: activityTime(occurredAt) ?? '',
    module: _text(moduleLabel) ?? activityModule(actionCode),
    outcome: _text(outcomeLabel),
  );

  /// `action.label`, y en una solicitud de relacion, a quien y con que
  /// cargo: «Aprobó una solicitud de relación: GOMEZ LUIS, representante
  /// legal».
  String _action() {
    final label = _text(actionLabel) ?? 'Acción no registrada en el catálogo';
    final person = _text(personName);
    if (person == null) return label;
    final relation = _text(relationLabel)?.toLowerCase();
    return relation == null ? '$label: $person' : '$label: $person, $relation';
  }
}

/// El modulo de la app al que pertenece [code], o `null` si la app no lo
/// conoce (el texto de la accion se muestra igual).
///
/// Respaldo de `module.label`, que manda el servicio desde T4: la misma
/// tabla de `ActivityModules` de `tax-payer`.
String? activityModule(String? code) => switch (code) {
  'COMPANY_ENTERED' => 'Acceso a la empresa',
  'BRANCH_REGISTERED' => 'Establecimientos',
  'RELATIONSHIP_REQUEST_CREATED' ||
  'RELATIONSHIP_REQUEST_CANCELLED' ||
  'RELATIONSHIP_REQUEST_APPROVED' ||
  'RELATIONSHIP_REQUEST_REJECTED' ||
  'RELATIONSHIP_REVOKED' ||
  'RELATIONSHIP_INVITATION_SENT' ||
  'RELATIONSHIP_INVITATION_CANCELLED' ||
  'RELATIONSHIP_INVITATION_ACCEPTED' ||
  'RELATIONSHIP_INVITATION_REJECTED' ||
  'RELATIONSHIP_ROLE_CHANGED' ||
  'RELATIONSHIP_LEFT' => 'Personas y accesos',
  'ADDRESS_UPDATED' => 'Datos de la empresa',
  'EMAIL_CHANGED' ||
  'PRIMARY_PHONE_CHANGED' ||
  'SECONDARY_PHONE_CHANGED' ||
  'PASSWORD_CHANGED' => 'Cuenta de la empresa',
  _ => null,
};

/// `2026-11-15T10:12:04` → `15/11/2026, 10:12`, tal cual: es hora local de
/// Caracas sin zona y no se convierte. `null` si no se lee.
String? activityTime(String? occurredAt) {
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})',
  ).firstMatch(occurredAt?.trim() ?? '');
  if (match == null) return null;
  final [_, year, month, day, hour, minute] = match.groups([0, 1, 2, 3, 4, 5]);
  return '$day/$month/$year, $hour:$minute';
}

String? _text(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// [CompanyActivityRepository] sobre `tax-payer`.
class ApiCompanyActivityRepository implements CompanyActivityRepository {
  /// Crea el repositorio.
  const ApiCompanyActivityRepository(this._api);

  final CompanyActivityApi _api;

  /// Cuantas acciones por pagina: el default del servicio.
  static const pageSize = 20;

  @override
  Future<Result<ActivityPage>> page({String? cursor}) async {
    try {
      final json = await _api.page(
        size: pageSize,
        cursor: cursor,
      ) as Map<String, dynamic>;
      return Success(CompanyActivityPageDto.fromJson(json).toPage());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// [CompanyActivityRepository] del modo `USE_FAKE_AUTH`.
///
/// **No inventa datos**: devuelve el ejemplo de la guia de backend, en una
/// sola pagina.
class DemoCompanyActivityRepository implements CompanyActivityRepository {
  /// Crea el repositorio. [latency] simula la red; cero en los tests.
  const DemoCompanyActivityRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada.
  final Duration latency;

  /// El ejemplo de respuesta de la guia (2026-11-15, con `module` y
  /// `outcome` de T4), sin `nextCursor`.
  static const example = <String, dynamic>{
    'items': [
      {
        'occurredAt': '2026-11-15T10:12:04',
        'action': {
          'code': 'RELATIONSHIP_REQUEST_APPROVED',
          'label': 'Aprobó una solicitud de relación',
        },
        'module': {'code': 'PEOPLE', 'label': 'Personas y accesos'},
        'outcome': {'code': 'SUCCESS', 'label': 'Completada'},
        'actor': {'kind': 'PERSON', 'displayName': 'PEREZ ANA'},
        'target': {
          'type': 'RELATIONSHIP_REQUEST',
          'id': 45,
          'relation': {'code': '01', 'label': 'REPRESENTANTE LEGAL'},
          'personName': 'GOMEZ LUIS',
        },
      },
      {
        'occurredAt': '2026-11-15T09:40:31',
        'action': {
          'code': 'BRANCH_REGISTERED',
          'label': 'Registró una sucursal',
        },
        'module': {'code': 'ESTABLISHMENTS', 'label': 'Establecimientos'},
        'outcome': {'code': 'SUCCESS', 'label': 'Completada'},
        'actor': {
          'kind': 'COMPANY_ACCOUNT',
          'displayName': 'Cuenta de la empresa',
        },
        'target': {'type': 'BRANCH', 'id': 9001},
      },
    ],
  };

  @override
  Future<Result<ActivityPage>> page({String? cursor}) async {
    await Future<void>.delayed(latency);
    return Success(CompanyActivityPageDto.fromJson(example).toPage());
  }
}
