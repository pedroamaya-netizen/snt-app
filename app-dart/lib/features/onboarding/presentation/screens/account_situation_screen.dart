import 'package:flutter/material.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/quick_access_card.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/presentation/widgets/choice_screen.dart';

/// «¿Cuál es tu situación?» de persona natural: reactivar o crear la cuenta.
///
/// Ya no es la entrada de la activacion (la reemplazo «¿Cómo has usado el
/// SENIAT hasta hoy?», `AccountPathScreen`). Queda para quien activa su
/// cuenta personal desde el recorrido de una empresa: el login de quien
/// opera y «¿Olvidó todos los datos de la empresa?». Ahi no tiene sentido
/// ofrecer los caminos de empresa.
class AccountSituationScreen extends StatelessWidget {
  /// Crea la pantalla.
  const AccountSituationScreen({
    required this.onSelectSituation,
    super.key,
    this.onBack,
  });

  /// Se llama con la situacion elegida.
  final ValueChanged<AccountSituation> onSelectSituation;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ChoiceScreen(
      onBack: onBack,
      title: '¿Cuál es tu situación?',
      subtitle: 'Persona natural.',
      options: [
        QuickAccessCard(
          key: const Key('situation_existing_card'),
          icon: LucideIcons.lock,
          title: 'Ya tenía usuario',
          description: 'Reactivar la cuenta con mi cédula y mi rostro.',
          onTap: () => onSelectSituation(AccountSituation.existingUser),
        ),
        QuickAccessCard(
          key: const Key('situation_new_card'),
          icon: LucideIcons.plus,
          title: 'Soy nuevo, no tengo cuenta',
          description:
              'Crear la cuenta con mi cédula. Necesitas correo y teléfono.',
          onTap: () => onSelectSituation(AccountSituation.newUser),
        ),
      ],
    );
  }
}
