import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_back_button.dart';

/// Lo que sabe el shell de pestañas para volver a donde estaba el usuario.
///
/// La pone el shell encima de las ramas. [onReturn] es `null` si el usuario
/// no llego desde otra pestaña: entonces no hay flecha.
class TabReturnScope extends InheritedWidget {
  /// Crea el ambito.
  const TabReturnScope({
    required this.onReturn,
    required super.child,
    super.key,
  });

  /// Vuelve a la pestaña anterior, o `null` si no hay a cual.
  final VoidCallback? onReturn;

  /// El [onReturn] mas cercano, o `null` fuera de un shell.
  static VoidCallback? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabReturnScope>()?.onReturn;

  @override
  bool updateShouldNotify(TabReturnScope oldWidget) =>
      oldWidget.onReturn != onReturn;
}

/// Titulo de la raiz de una pestaña con la flecha «Volver a donde estaba» a
/// su izquierda: el `ConVolver` del kit (reunion del 05/11, INI-11).
///
/// Si el usuario cambio de pestaña, la flecha lo lleva a la anterior; si no,
/// no se muestra y el titulo queda como siempre.
class TabTitle extends StatelessWidget {
  /// Envuelve [child], el titulo.
  const TabTitle({required this.child, super.key});

  /// El titulo (y lo que vaya pegado a el).
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onReturn = TabReturnScope.of(context);
    if (onReturn == null) return child;
    return Row(
      children: [
        AppBackButton(
          key: const Key('tab_return_button'),
          onPressed: onReturn,
          icon: LucideIcons.chevronLeft,
          label: 'Volver a donde estaba',
        ),
        const SizedBox(width: 12),
        Expanded(child: child),
      ],
    );
  }
}
