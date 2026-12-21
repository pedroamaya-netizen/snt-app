import 'package:flutter/material.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';

/// Paso 1: muestra la cedula asociada a la cuenta y pide el captcha
/// (`ob-ex-identidad`).
///
/// Todos los datos son de **solo lectura**, y eso no es una limitacion de la
/// maqueta: provienen de SENIAT y SAIME, y dejarlos editar seria permitir que
/// alguien cambie su identidad escribiendo. El camino cuando no coinciden es
/// reportar la discrepancia.
///
/// El captcha va aca y no en una pantalla propia, igual que en la cedula de
/// "soy nuevo": abrir la sesion de inscripcion lo exige, y una pantalla que
/// solo tiene el captcha es un paso que no le dice nada a la persona. La
/// pantalla no sabe que pasa despues: el router decide si va al correo o a la
/// prueba de vida, segun lo que [onSubmit] haya resuelto.
///
/// Sin [requiresCaptcha] es el paso 1 de quien entra por una empresa
/// (`rd-identidad-pj`): la empresa ya se identifico y no hay sesion que
/// abrir, asi que el boton sigue directo con un codigo vacio.
class IdentityCardScreen extends StatefulWidget {
  /// Crea la pantalla.
  const IdentityCardScreen({
    required this.process,
    required this.identity,
    required this.onSubmit,
    super.key,
    this.onBack,
    this.onReportDiscrepancy,
    this.requiresCaptcha = true,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Datos a mostrar.
  final IdentitySummary identity;

  /// Abre la sesion de inscripcion con el codigo del captcha.
  ///
  /// Devuelve `null` si salio bien (y el router ya navego) o el aviso a
  /// mostrar.
  final Future<IdentityCheckFeedback?> Function(String captchaCode) onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Enlace "Reportar discrepancia".
  final VoidCallback? onReportDiscrepancy;

  /// `false` para no pedir el captcha.
  final bool requiresCaptcha;

  @override
  State<IdentityCardScreen> createState() => _IdentityCardScreenState();
}

class _IdentityCardScreenState extends State<IdentityCardScreen> {
  final _captcha = TextEditingController();

  bool _isSubmitting = false;
  IdentityCheckFeedback? _feedback;

  @override
  void dispose() {
    _captcha.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      (!widget.requiresCaptcha || _captcha.text.trim().isNotEmpty);

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _feedback = null;
    });
    final feedback = await widget.onSubmit(_captcha.text.trim());
    if (!mounted) return;
    // El captcha se consume o se renueva en cada intento: el texto viejo ya
    // no corresponde a la imagen.
    _captcha.clear();
    setState(() {
      _isSubmitting = false;
      _feedback = feedback;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final identity = widget.identity;
    final onReportDiscrepancy = widget.onReportDiscrepancy;
    final feedback = _feedback;

    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Tu cédula asociada a la cuenta',
      subtitle: 'Datos del SENIAT. No se editan aquí.',
      children: [
        AppCard(
          child: Row(
            children: [
              AppInitialsAvatar(fullName: identity.fullName),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(identity.fullName, style: theme.textTheme.titleLarge),
                    Text(
                      'Usuario ${identity.username}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KeyValueRow(
                label: 'Nacionalidad',
                value: identity.nationality,
              ),
              // La cedula va enmascarada: la pantalla solo tiene que confirmar
              // que es la cuenta correcta, y mostrarla completa la expone a
              // quien mire el telefono por encima del hombro.
              KeyValueRow(
                label: 'Cédula',
                value: identity.maskedIdNumber,
              ),
              KeyValueRow(
                label: 'Fuente',
                value: identity.source,
                trailing: const AppIcon(
                  LucideIcons.shieldCheck,
                  size: 14,
                  color: AppColors.success,
                ),
              ),
              KeyValueRow(
                label: 'Estado de la cuenta',
                value: '',
                trailing: StatusTag(
                  label: identity.accountStatus,
                  tone: StatusTone.success,
                ),
              ),
            ],
          ),
        ),
        const InfoBanner.success(
          message:
              'Validaremos con el SAIME, en vivo, que eres el titular. La '
              'imagen de la prueba no se guarda.',
        ),
        if (widget.requiresCaptcha)
          CaptchaField(
            controller: _captcha,
            enabled: !_isSubmitting,
            errorText: feedback is CaptchaFeedback ? feedback.message : null,
            onChanged: (_) => setState(() => _feedback = null),
            onSubmitted: (_) => _submit(),
          ),
        if (feedback is BannerFeedback)
          InfoBanner.error(
            key: const Key('identity_card_error'),
            message: feedback.message,
          ),
        AppButton.primary(
          key: const Key('identity_validate_button'),
          label: 'Validar mi identidad con el SAIME',
          icon: LucideIcons.shieldCheck,
          showArrow: true,
          isLoading: _isSubmitting,
          onPressed: _canSubmit ? _submit : null,
        ),
        if (onReportDiscrepancy != null)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xxs,
            children: [
              Text(
                '¿Los datos no te corresponden?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.neutral500,
                ),
              ),
              AppTextLink(
                label: 'Reportar discrepancia',
                onPressed: onReportDiscrepancy,
              ),
            ],
          ),
      ],
    );
  }
}
