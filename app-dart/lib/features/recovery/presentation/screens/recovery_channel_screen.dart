import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/presentation/widgets/recovery_scaffold.dart';

/// Por donde llega el codigo.
///
/// En "Olvidé mi información" no hay destinos que mostrar: el servidor los
/// devuelve recien al enviar, y los muestra la pantalla del codigo. En
/// "Olvidé mi contraseña" el primer paso ya trae los dos enmascarados
/// ([destinations]): un canal sin destino no se puede elegir y, si queda uno
/// solo, viene elegido.
class RecoveryChannelScreen extends StatefulWidget {
  /// Crea la pantalla.
  const RecoveryChannelScreen({
    required this.onSubmit,
    super.key,
    this.onBack,
    this.destinations,
    this.process,
    this.title = '¿Dónde recibo el código?',
    this.subtitle = 'Selecciona tu correo o teléfono registrado.',
    this.footer,
  });

  /// Destinos enmascarados de cada canal; `null` dentro del registro si el
  /// padron no tiene ese medio. Sin registro, la pantalla no los muestra.
  final ({String? email, String? phone})? destinations;

  /// Pide el codigo por el canal elegido. Devuelve `null` si se envio (y el
  /// router ya navego) o el mensaje para mostrar.
  final Future<String?> Function(RecoveryChannel channel) onSubmit;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// Paso del proceso. Lo arma el router segun el flujo.
  final ProcessStep? process;

  /// Titulo de la tarea.
  final String title;

  /// Bajada del titulo.
  final String subtitle;

  /// Lo que va debajo del boton.
  final Widget? footer;

  @override
  State<RecoveryChannelScreen> createState() => _RecoveryChannelScreenState();
}

class _RecoveryChannelScreenState extends State<RecoveryChannelScreen> {
  RecoveryChannel? _channel;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final available = [
      for (final channel in RecoveryChannel.values)
        if (_available(channel)) channel,
    ];
    if (widget.destinations != null && available.length == 1) {
      _channel = available.single;
    }
  }

  String? _destination(RecoveryChannel channel) => switch (channel) {
    RecoveryChannel.email => widget.destinations?.email,
    RecoveryChannel.sms => widget.destinations?.phone,
  };

  bool _available(RecoveryChannel channel) =>
      widget.destinations == null || _destination(channel) != null;

  List<String> _lines(RecoveryChannel channel) {
    if (widget.destinations == null) {
      return [
        switch (channel) {
          RecoveryChannel.email => 'Recibir el código por correo.',
          RecoveryChannel.sms => 'Recibir el código en tu celular.',
        },
      ];
    }
    return [
      _destination(channel) ??
          switch (channel) {
            RecoveryChannel.email => 'No tienes un correo registrado.',
            RecoveryChannel.sms => 'No tienes un celular registrado.',
          },
    ];
  }

  Future<void> _submit() async {
    final channel = _channel;
    if (channel == null || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit(channel);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  void _choose(RecoveryChannel channel) => setState(() {
    _channel = channel;
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    return RecoveryScaffold(
      process:
          widget.process ??
          const ProcessStep(name: 'Olvidé mi contraseña', step: 2, total: 4),
      title: widget.title,
      subtitle: widget.subtitle,
      onBack: widget.onBack,
      footer: widget.footer,
      action: AppButton.primary(
        key: const Key('recovery_send_code'),
        label: 'Continuar',
        showArrow: true,
        isLoading: _submitting,
        onPressed: _channel != null && !_submitting ? _submit : null,
      ),
      children: [
        Semantics(
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              ChoiceRadioCard(
                key: const Key('recovery_channel_email'),
                title: 'Por correo',
                description: _lines(RecoveryChannel.email).first,
                selected: _channel == RecoveryChannel.email,
                enabled: _available(RecoveryChannel.email) && !_submitting,
                onTap: () => _choose(RecoveryChannel.email),
              ),
              ChoiceRadioCard(
                key: const Key('recovery_channel_sms'),
                title: 'Por SMS',
                description: _lines(RecoveryChannel.sms).first,
                selected: _channel == RecoveryChannel.sms,
                enabled: _available(RecoveryChannel.sms) && !_submitting,
                onTap: () => _choose(RecoveryChannel.sms),
              ),
            ],
          ),
        ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('recovery_channel_error'),
            message: error,
          ),
      ],
    );
  }
}
