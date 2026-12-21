import 'package:flutter/foundation.dart';
import 'package:seniat/core/device/permission_service.dart';

/// Estado de la pantalla de alta de notificaciones.
///
/// Escrita a mano: hasta el 2026-11-23 llevaba el set de categorias marcadas
/// (freezed 3.2.5 no compila con colecciones, ver CLAUDE.md). Desde el diseno
/// del 21/11 «Activar» enciende todas y no hay nada que marcar.
@immutable
class NotificationSetupState {
  /// Crea el estado.
  const NotificationSetupState({this.outcome, this.isSubmitting = false});

  /// Como termino el ultimo pedido de permiso, o `null` si no se pidio.
  ///
  /// Se conserva porque la pantalla necesita distinguir "denegado esta vez"
  /// —donde reintentar tiene sentido— de "denegado para siempre", donde el
  /// sistema ya no muestra el dialogo y la unica salida son los Ajustes.
  final PermissionOutcome? outcome;

  /// `true` mientras el dialogo del sistema esta abierto.
  final bool isSubmitting;

  /// Copia con los campos indicados reemplazados.
  ///
  /// [outcome] usa un centinela y no `null` como "no cambiar" porque `null` es
  /// un valor valido: es lo que hay que escribir para limpiar el desenlace
  /// anterior antes de volver a pedir el permiso.
  NotificationSetupState copyWith({
    Object? outcome = _unchanged,
    bool? isSubmitting,
  }) {
    return NotificationSetupState(
      outcome: outcome == _unchanged
          ? this.outcome
          : outcome as PermissionOutcome?,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  static const _unchanged = Object();

  @override
  bool operator ==(Object other) =>
      other is NotificationSetupState &&
      outcome == other.outcome &&
      isSubmitting == other.isSubmitting;

  @override
  int get hashCode => Object.hash(outcome, isSubmitting);

  @override
  String toString() =>
      'NotificationSetupState(outcome: $outcome, isSubmitting: $isSubmitting)';
}
