import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_card.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_centered_result.dart';

/// La empresa elegida en «Cambiar de perfil» no hizo su onboarding: nadie
/// entra hasta que alguien la active (decision de Ezequiel, 2026-11-25).
///
/// La activa quien tenga el usuario y la clave de la empresa, sin mirar el
/// cargo.
class CompanyNotActivatedScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyNotActivatedScreen({
    required this.rif,
    required this.onActivate,
    required this.onRecoverPassword,
    required this.onBackToProfile,
    super.key,
    this.legalName,
  });

  /// RIF formateado.
  final String rif;

  /// Razon social, si la sesion la conoce.
  final String? legalName;

  /// Pide el usuario y la clave de la empresa.
  final VoidCallback onActivate;

  /// Recupera la clave de la empresa.
  final VoidCallback onRecoverPassword;

  /// Vuelve al perfil personal.
  final VoidCallback onBackToProfile;

  Future<void> _showNoPassword(BuildContext context) async {
    final recover = await showAppBottomSheet<bool>(
      context,
      title: 'No tengo la clave',
      child: const _NoPasswordSheet(),
    );
    if (recover ?? false) onRecoverPassword();
  }

  @override
  Widget build(BuildContext context) => CompanyCenteredResult(
    children: [
      const OutcomeView(
        tone: OutcomeTone.info,
        icon: LucideIcons.building2,
        title: 'Esta empresa no está activada',
        message:
            'Para entrar, actívala con el usuario y la clave de la empresa '
            'en el SENIAT.',
      ),
      CompanyCard(rif: rif, legalName: legalName),
      AppButton.primary(
        key: const Key('company_not_activated_activate'),
        label: 'Activar ahora',
        showArrow: true,
        onPressed: onActivate,
      ),
      AppButton.secondary(
        key: const Key('company_not_activated_no_password'),
        label: 'No tengo la clave',
        onPressed: () => unawaited(_showNoPassword(context)),
      ),
      AppButton.ghost(
        key: const Key('company_not_activated_back'),
        label: 'Volver a mi perfil',
        onPressed: onBackToProfile,
      ),
    ],
  );
}

class _NoPasswordSheet extends StatelessWidget {
  const _NoPasswordSheet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.md,
    children: [
      Text(
        'Pídele a quien tenga el usuario y la clave de la empresa que la '
        'active desde SeniatApp. Cuando lo haga, podrás entrar sin repetir '
        'el proceso.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      Text(
        'Si manejas la cuenta de la empresa y olvidaste la clave, puedes '
        'recuperarla.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      AppButton.primary(
        key: const Key('company_not_activated_recover'),
        label: 'Recuperar la clave de la empresa',
        onPressed: () => Navigator.of(context).pop(true),
      ),
      AppButton.ghost(
        key: const Key('company_not_activated_close'),
        label: 'Entendido',
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
}
