import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_centered_result.dart';

/// Al reabrir la app dentro de una empresa, comprueba que este activada antes
/// de mostrar nada de ella (2026-11-25).
///
/// Arranca sola al montarse. Si sale bien o la empresa no esta activada, el
/// router navega; un fallo se queda con «Reintentar» y dos salidas: volver
/// al perfil personal y cerrar la sesion, por si tampoco se puede volver.
class CompanySessionCheckScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanySessionCheckScreen({
    required this.run,
    required this.onBackToProfile,
    required this.onLogout,
    super.key,
  });

  /// Comprueba. Devuelve por que fallo, o `null` si el router ya navego.
  final Future<String?> Function() run;

  /// Vuelve al perfil personal.
  final VoidCallback onBackToProfile;

  /// Cierra la sesion.
  final VoidCallback onLogout;

  @override
  State<CompanySessionCheckScreen> createState() =>
      _CompanySessionCheckScreenState();
}

class _CompanySessionCheckScreenState extends State<CompanySessionCheckScreen> {
  String? _failure;

  @override
  void initState() {
    super.initState();
    // Despues del primer frame: la comprobacion escribe en providers, y
    // Riverpod no deja hacerlo mientras el arbol se construye.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    setState(() => _failure = null);
    final failure = await widget.run();
    if (mounted && failure != null) setState(() => _failure = failure);
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    if (failure == null) {
      return const SeniatLoadingView(
        title: 'Preparando el inicio de la empresa',
        fullScreen: true,
      );
    }
    return CompanyCenteredResult(
      children: [
        OutcomeView(
          tone: OutcomeTone.info,
          icon: LucideIcons.building2,
          title: 'No pudimos comprobar la empresa',
          message: failure,
        ),
        AppButton.primary(
          key: const Key('company_session_check_retry'),
          label: 'Reintentar',
          icon: LucideIcons.refreshCw,
          onPressed: () => unawaited(_start()),
        ),
        AppButton.secondary(
          key: const Key('company_session_check_back'),
          label: 'Volver a mi perfil',
          onPressed: widget.onBackToProfile,
        ),
        AppButton.ghost(
          key: const Key('company_session_check_logout'),
          label: 'Cerrar sesión',
          onPressed: widget.onLogout,
        ),
      ],
    );
  }
}
