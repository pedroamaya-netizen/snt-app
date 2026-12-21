import 'package:freezed_annotation/freezed_annotation.dart';

part 'dashboard_shared.freezed.dart';

/// Que clase de estado comunica una linea del Inicio.
///
/// El tono decide icono y color, y **no es decoracion**: es la diferencia entre
/// "todo al dia" y "tienes un documento por actualizar". Como enum, la
/// UI no puede inventar un cuarto estado sin que el compilador la señale.
enum StatusTone {
  /// Resuelto. Tilde verde.
  ok,

  /// Requiere atencion. Signo de admiracion ambar.
  warning,

  /// En curso, esperando a alguien. Reloj gris.
  pending,
}

/// Una empresa vinculada al perfil personal.
///
/// **No reusa `CompanyProfile` de `onboarding`** y no es un olvido: son
/// features distintas y CLAUDE.md prohibe importarlas entre si. Ademas la forma
/// que necesita un panel de inicio —razon social, RIF, estado y el rol de quien
/// entra— no es la del expediente de registro mercantil, que tiene tomo, folio
/// y protocolo.
@freezed
abstract class LinkedCompany with _$LinkedCompany {
  /// Crea la empresa vinculada.
  const factory LinkedCompany({
    /// RIF de la empresa. Es su identificador en el selector de perfil.
    required String rif,

    /// Razon social completa.
    required String legalName,

    /// Estado de la cuenta empresarial ("Activa").
    required String status,

    /// Rol de la persona dentro de la empresa ("Accionista").
    required String personRole,

    /// Tareas empresariales pendientes, para el aviso del Inicio personal.
    @Default(0) int pendingTasks,
  }) = _LinkedCompany;
}
