import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Esqueleto de las pantallas de las dos recuperaciones: el proceso por pasos
/// del rediseno v3 (`forgot` del prototipo).
///
/// El boton de la pantalla ([action]) va justo despues de los campos, como en
/// el kit, y no en un pie fijo.
class RecoveryScaffold extends StatelessWidget {
  /// Crea la pantalla.
  const RecoveryScaffold({
    required this.process,
    required this.title,
    required this.children,
    super.key,
    this.subtitle,
    this.onBack,
    this.action,
    this.footer,
  });

  /// Proceso y paso que muestra el encabezado.
  final ProcessStep process;

  /// Titulo de la tarea.
  final String title;

  /// Bajada del titulo.
  final String? subtitle;

  /// Accion de volver; tambien el atras del sistema. Sin ella no hay flecha.
  final VoidCallback? onBack;

  /// Contenido, separado de a 20.
  final List<Widget> children;

  /// Boton principal, despues del contenido.
  final Widget? action;

  /// Lo que va debajo del boton.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return ProcessScaffold.at(
      process,
      onBack: onBack,
      title: title,
      subtitle: subtitle,
      children: [...children, ?action, ?footer],
    );
  }
}
