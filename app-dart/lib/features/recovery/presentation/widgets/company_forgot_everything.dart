import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// «¿Olvidó todos los datos de la empresa?» (`OlvidoTodo` de
/// `procesos.tsx`): sin el correo ni el telefono de la empresa, un socio o
/// directivo activa su cuenta de persona natural y la empresa le aparece en
/// su perfil.
class CompanyForgotEverything extends StatelessWidget {
  /// Crea el aviso.
  const CompanyForgotEverything({required this.onActivatePerson, super.key});

  /// Abre la activacion de la cuenta de persona natural.
  final VoidCallback onActivatePerson;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      const InfoBanner.info(
        title: '¿Olvidaste todos los datos de la empresa?',
        message:
            'Un socio o directivo debe activar su cuenta como persona '
            'natural; la empresa le aparecerá en su perfil.',
      ),
      AppButton.secondary(
        key: const Key('company_activate_person'),
        label: 'Activar mi cuenta como persona natural',
        icon: LucideIcons.userPlus,
        onPressed: onActivatePerson,
      ),
    ],
  );
}

/// «Ya no tengo acceso a ninguno de los dos»: un enlace que, al tocarlo, se
/// reemplaza por [CompanyForgotEverything].
class CompanyNoAccessToggle extends StatefulWidget {
  /// Crea el enlace.
  const CompanyNoAccessToggle({required this.onActivatePerson, super.key});

  /// Abre la activacion de la cuenta de persona natural.
  final VoidCallback onActivatePerson;

  @override
  State<CompanyNoAccessToggle> createState() => _CompanyNoAccessToggleState();
}

class _CompanyNoAccessToggleState extends State<CompanyNoAccessToggle> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => _open
      ? CompanyForgotEverything(onActivatePerson: widget.onActivatePerson)
      : Center(
          child: AppTextLink(
            key: const Key('company_no_access'),
            label: 'Ya no tengo acceso a ninguno de los dos',
            onPressed: () => setState(() => _open = true),
          ),
        );
}
