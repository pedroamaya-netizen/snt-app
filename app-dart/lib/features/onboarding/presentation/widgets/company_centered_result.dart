import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';

/// Resultado fuera de un proceso: la `Pantalla` centrada del kit v3.
class CompanyCenteredResult extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyCenteredResult({required this.children, super.key});

  /// Contenido, separado de a 24.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.neutral50,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppSpacing.xl * 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}
