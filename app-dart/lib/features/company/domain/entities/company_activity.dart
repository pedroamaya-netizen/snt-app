import 'package:flutter/foundation.dart';

/// Quien hizo algo en la empresa.
enum ActivityActor {
  /// Una persona.
  person,

  /// La cuenta de la empresa. Tambien un tipo que el servidor no conoce.
  companyAccount,

  /// Un funcionario del SENIAT.
  official,

  /// El sistema.
  system,
}

/// Una accion del historial de la empresa.
@immutable
class ActivityEntry {
  /// Crea la accion.
  const ActivityEntry({
    required this.actor,
    required this.actorName,
    required this.action,
    required this.time,
    this.module,
    this.outcome,
  });

  /// Que clase de actor fue.
  final ActivityActor actor;

  /// Quien, como lo manda el servidor ("PEREZ ANA", "Cuenta de la empresa").
  final String actorName;

  /// Que hizo, con su objetivo si lo tiene ("Aprobó una solicitud de
  /// relación: GOMEZ LUIS, representante legal").
  final String action;

  /// Cuando, ya formateado ("15/11/2026, 10:12"), en hora de Caracas.
  final String time;

  /// Modulo de la app al que pertenece ("Personas y accesos"): el del
  /// servicio, o deducido de la accion. `null` si ninguno lo sabe.
  final String? module;

  /// Resultado ("Completada"), como lo manda el servicio. `null` si no llega.
  final String? outcome;

  @override
  bool operator ==(Object other) =>
      other is ActivityEntry &&
      other.actor == actor &&
      other.actorName == actorName &&
      other.action == action &&
      other.time == time &&
      other.module == module &&
      other.outcome == outcome;

  @override
  int get hashCode =>
      Object.hash(actor, actorName, action, time, module, outcome);
}

/// Una pagina del historial.
@immutable
class ActivityPage {
  /// Crea la pagina.
  const ActivityPage({required this.entries, this.nextCursor});

  /// De lo mas reciente a lo mas antiguo.
  final List<ActivityEntry> entries;

  /// Cursor opaco de la siguiente; `null` en la ultima.
  final String? nextCursor;
}

/// Lo que muestra el historial: lo cargado hasta ahora y si hay mas.
@immutable
class CompanyActivityState {
  /// Crea el estado.
  const CompanyActivityState({
    required this.entries,
    this.nextCursor,
    this.loadingMore = false,
  });

  /// Las acciones de todas las paginas cargadas, en orden.
  final List<ActivityEntry> entries;

  /// Cursor de la siguiente pagina; `null` si ya no hay mas.
  final String? nextCursor;

  /// `true` mientras se pide la siguiente pagina.
  final bool loadingMore;

  /// `true` si se puede ofrecer «Cargar más».
  bool get hasMore => nextCursor != null;
}
