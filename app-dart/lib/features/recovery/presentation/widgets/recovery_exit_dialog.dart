import 'package:flutter/material.dart';

/// Pregunta antes de salir de "Olvidé mi contraseña" desde las preguntas o la
/// clave nueva.
///
/// En esas dos pantallas volver no puede retroceder: el servidor no admite
/// repetir un paso ya cumplido, y un paso atras terminaria en "venció". Salir
/// lleva al login y obliga a empezar de nuevo.
///
/// Devuelve `true` solo si la persona elige "Salir"; cerrar el dialogo de
/// cualquier otra forma es quedarse.
Future<bool> confirmRecoveryExit(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Salir de la recuperación?'),
      content: const Text(
        'Tendrás que empezar de nuevo, con un código nuevo.',
      ),
      actions: [
        TextButton(
          key: const Key('recovery_exit_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          key: const Key('recovery_exit_confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Salir'),
        ),
      ],
    ),
  );
  return leave ?? false;
}
