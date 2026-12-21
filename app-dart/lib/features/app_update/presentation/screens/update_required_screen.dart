import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';

/// «Actualiza la app»: esta version ya no puede usarse.
///
/// A esta pantalla la lleva el router mientras `UpdateGate.updateRequired`
/// sea `true`, desde cualquier ruta, con sesion o sin ella. No tiene «Volver»
/// ni deja volver con el gesto del sistema: no hay a donde ir. Cuando la
/// consola baja el minimo, el router la saca de aca.
///
/// No navega ni abre enlaces por su cuenta: [onUpdate] lo resuelve el router.
class UpdateRequiredScreen extends StatelessWidget {
  /// Crea la pantalla.
  const UpdateRequiredScreen({this.onUpdate, super.key});

  /// Titular del mensaje.
  static const title = 'Hay una versión nueva de SeniatApp';

  /// Mensaje con el boton «Actualizar».
  static const messageWithLink =
      'Esta versión ya no funciona. Actualízala para seguir usando la app.';

  /// Mensaje cuando la consola no tiene una pagina para actualizar.
  static const messageWithoutLink =
      'Esta versión ya no funciona. Actualízala desde la tienda de tu '
      'teléfono para seguir usando la app.';

  /// Abre la pagina para actualizar. `null` si la consola no tiene una: no
  /// se muestra el boton.
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final onUpdate = this.onUpdate;
    return PopScope(
      canPop: false,
      child: InternalScaffold(
        title: 'Actualiza la app',
        footer: onUpdate == null
            ? null
            : AppButton.primary(
                key: const Key('update_required_open'),
                label: 'Actualizar',
                onPressed: onUpdate,
              ),
        children: [
          EmptyStateView(
            key: const Key('update_required_message'),
            icon: LucideIcons.download,
            iconColor: AppColors.info,
            title: title,
            message: onUpdate == null ? messageWithoutLink : messageWithLink,
          ),
        ],
      ),
    );
  }
}
