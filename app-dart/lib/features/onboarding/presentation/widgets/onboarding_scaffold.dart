import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';

/// Esqueleto de una pantalla del flujo de activacion.
///
/// Encabezado azul arriba, contenido scrolleable en el medio y barra de
/// acciones fija abajo. Las veinte pantallas del flujo usan esta estructura, y
/// tenerla en un solo lugar resuelve de una vez dos requisitos que si no hay
/// que recordar pantalla por pantalla:
///
/// - **El contenido siempre scrollea.** Con tipografia al 160% o en un telefono
///   de 320px, cualquiera de estas pantallas desborda; el scroll evita el
///   overflow amarillo y negro.
/// - **El teclado no tapa el ultimo campo.** El padding inferior suma
///   `viewInsets`, asi que al abrirse el teclado el scroll gana exactamente ese
///   alto y el campo enfocado queda alcanzable.
class OnboardingScaffold extends StatelessWidget {
  /// Crea la pantalla.
  const OnboardingScaffold({
    required this.header,
    required this.children,
    super.key,
    this.bottomBar,
    this.contentPadding,
    this.backgroundColor = AppColors.surface,
  });

  /// Encabezado azul.
  final OnboardingHeader header;

  /// Contenido del cuerpo, apilado verticalmente.
  final List<Widget> children;

  /// Barra de acciones fija al pie. Normalmente una `BottomActionBar`.
  final Widget? bottomBar;

  /// Padding del cuerpo. Por defecto, el margen estandar de pantalla.
  final EdgeInsets? contentPadding;

  /// Color de fondo del cuerpo.
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final padding =
        contentPadding ??
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.lg,
        );
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: backgroundColor,
      // resizeToAvoidBottomInset en false + viewInsets a mano: dejandoselo al
      // Scaffold, el area util se recalcula y el contenido salta al abrir el
      // teclado. Asi el que lo absorbe es el scroll, con un padding extra.
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          header,
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(
                bottom: bottomBar == null ? keyboardHeight : 0,
              ),
              // Solo el cuerpo se desplaza. El encabezado queda fuera para
              // conservar el paso y el contexto visibles durante todo el
              // flujo, incluso cuando un telefono pequeno necesita scroll.
              child: Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
          if (bottomBar != null)
            Padding(
              padding: EdgeInsets.only(bottom: keyboardHeight),
              child: bottomBar,
            ),
        ],
      ),
    );
  }
}
