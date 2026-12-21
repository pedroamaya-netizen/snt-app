import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/outcome_view.dart';

/// «Tu cuenta ya está activa» (`act-ya-activa` del diseno del 26/11): la
/// cedula de «Activa tu cuenta» ya hizo su activacion en la app.
///
/// No muestra nombre ni datos: la identidad todavia no se confirmo, y con
/// una cedula sola nadie tiene que ver datos ajenos.
class AccountAlreadyActiveScreen extends StatelessWidget {
  /// Crea la pantalla.
  const AccountAlreadyActiveScreen({
    required this.onSignIn,
    required this.onRecoverAccess,
    super.key,
  });

  /// «Iniciar sesión».
  final VoidCallback onSignIn;

  /// «Recuperar mis datos de acceso».
  final VoidCallback onRecoverAccess;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(
                    child: OutcomeView(
                      key: Key('account_already_active'),
                      tone: OutcomeTone.info,
                      centered: true,
                      title: 'Tu cuenta ya está activa',
                      message:
                          'Entra con tu usuario y tu clave. Son los mismos '
                          'de la app y del portal web.',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          children: [
            AppButton.primary(
              key: const Key('account_already_active_sign_in'),
              label: 'Iniciar sesión',
              showArrow: true,
              onPressed: onSignIn,
            ),
            AppButton.secondary(
              key: const Key('account_already_active_recover'),
              label: 'Recuperar mis datos de acceso',
              onPressed: onRecoverAccess,
            ),
          ],
        ),
      ),
    );
  }
}
