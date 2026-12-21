import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

/// "Es usted, ..." (`rd-datos`): quien es, su usuario y sus contactos.
class RecoveredDataScreen extends StatefulWidget {
  /// Crea la pantalla.
  const RecoveredDataScreen({
    required this.process,
    required this.person,
    required this.verified,
    required this.changed,
    required this.onChange,
    required this.onContinue,
    super.key,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// La persona.
  final RecoveredPerson person;

  /// Contactos confirmados.
  final Set<RecoveryChannel> verified;

  /// Contactos cambiados.
  final Set<RecoveryChannel> changed;

  /// Abre el cambio de [RecoveryChannel].
  final ValueChanged<RecoveryChannel> onChange;

  /// Sigue con el primer contacto sin confirmar, o con la clave. Devuelve
  /// `null` si ya navego o el mensaje para mostrar.
  final Future<String?> Function() onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<RecoveredDataScreen> createState() => _RecoveredDataScreenState();
}

class _RecoveredDataScreenState extends State<RecoveredDataScreen> {
  bool _submitting = false;
  String? _error;

  Future<void> _continue() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onContinue();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  Widget _status(RecoveryChannel channel) => widget.verified.contains(channel)
      ? StatusTag(
          label: widget.changed.contains(channel)
              ? 'Actualizado'
              : 'Verificado',
          tone: StatusTone.success,
        )
      : AppTextLink(
          key: Key('recovered_change_${channel.name}'),
          label: 'Cambiar',
          onPressed: _submitting ? null : () => widget.onChange(channel),
        );

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      // El proveedor puede no mandar el nombre.
      title: person.fullName.isEmpty
          ? 'Confirma tus datos'
          : 'Hola ${person.firstName}',
      subtitle: 'Estos son los datos de tu cuenta, puedes modificarlos aquí.',
      footer: AppButton.primary(
        key: const Key('recovered_continue'),
        label: widget.verified.length == RecoveryChannel.values.length
            ? 'Continuar'
            : 'Confirmar mis datos',
        showArrow: true,
        isLoading: _submitting,
        onPressed: _continue,
      ),
      children: [
        AppCard(
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.successSurface,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  LucideIcons.shieldCheck,
                  size: 24,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (person.fullName.isNotEmpty)
                      Text(person.fullName, style: AppTypography.cardTitle),
                    const Text(
                      'Identidad verificada con el SAIME',
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Su usuario de siempre (contrato propuesto): sin el, no se muestra
        // nada; el RIF ya no es el usuario.
        if (person.username case final username?)
          AppCard(
            key: const Key('recovered_username'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tu usuario', style: AppTypography.cardDescription),
                const SizedBox(height: AppSpacing.xxs),
                Text(username, style: AppTypography.userHighlight),
              ],
            ),
          ),
        GroupedList(
          rows: [
            ListRow(
              icon: LucideIcons.mail,
              title: 'Correo',
              description: _orMissing(person.email),
              trailing: _status(RecoveryChannel.email),
            ),
            ListRow(
              icon: LucideIcons.phone,
              title: 'Teléfono',
              description: _orMissing(person.phone),
              trailing: _status(RecoveryChannel.sms),
            ),
          ],
        ),
        const Text(
          'Te enviaremos un código para confirmar tus datos.',
          style: AppTypography.cardDescription,
        ),
        if (_error case final error?) InfoBanner.error(message: error),
      ],
    );
  }
}

/// Un contacto que el padron no tiene: la persona escribe uno al continuar.
String _orMissing(String value) => value.isEmpty ? 'Sin registrar' : value;
