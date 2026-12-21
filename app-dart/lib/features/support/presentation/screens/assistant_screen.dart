import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/support/data/support_demo_source.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/support/presentation/support_notifier.dart';
import 'package:seniat/features/support/presentation/widgets/chat_parts.dart';

/// El asesor tributario: el `Asesor` del prototipo v3, simulado.
///
/// **La conversacion es estado de pantalla y no de un notifier.** Se pierde al
/// salir, y eso es lo correcto para una demo sin backend: un historial que
/// sobrevive daria a entender que quedo guardado en algun lado.
///
/// Las sugerencias **si** vienen del perfil activo: la v10 exige que el
/// asesor responda sobre el contribuyente con el que se esta operando.
class AssistantScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const AssistantScreen({
    super.key,
    this.onBack,
    this.onAction,
    this.replyDelay = const Duration(milliseconds: 800),
  });

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Abre el destino que sugiere una respuesta.
  final ValueChanged<AssistantAction>? onAction;

  /// Cuanto tarda en contestar.
  final Duration replyDelay;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _controller = TextEditingController();
  final _messages = <AssistantMessage>[];

  /// Ultima pieza de la conversacion, para bajar hasta ella.
  final GlobalKey _end = GlobalKey();

  Timer? _reply;
  bool get _waiting => _reply != null;

  @override
  void dispose() {
    _reply?.cancel();
    _controller.dispose();
    super.dispose();
  }

  List<AssistantPreset> get _presets =>
      switch (ref.read(assistantPresetsProvider)) {
        AsyncData(:final value) => value,
        _ => const <AssistantPreset>[],
      };

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final end = _end.currentContext;
      if (end == null || !end.mounted) return;
      Scrollable.ensureVisible(
        end,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  void _ask(String text) {
    final question = text.trim();
    if (question.isEmpty || _waiting) return;

    // Coincidencia exacta con la sugerencia, no por substrings: la demo busca
    // la segunda palabra de cada pregunta dentro del texto, y con eso "no
    // quiero declarar todavia" dispara la respuesta de "¿Cuando debo
    // declarar?", que dice lo contrario.
    final match = _presets
        .where((p) => p.question.toLowerCase() == question.toLowerCase())
        .firstOrNull;

    _controller.clear();
    setState(() {
      _messages.add(
        AssistantMessage(author: MessageAuthor.user, text: question),
      );
      _reply = Timer(widget.replyDelay, () {
        setState(() {
          _reply = null;
          _messages.add(
            AssistantMessage(
              author: MessageAuthor.assistant,
              text: match?.answer ?? SupportDemoSource.fallbackAnswer,
              action: match?.action,
            ),
          );
        });
        _scrollToEnd();
      });
    });
    _scrollToEnd();
  }

  String _greeting(ActiveProfile profile) => switch (profile) {
    PersonalProfile() =>
      'Hola, soy tu asesor tributario digital. Puedo ayudarte con tus '
          'obligaciones aduaneras y tributarias. Coméntame, ¿en qué te puedo '
          'ayudar?',
    CompanyProfileSelection() =>
      'Hola, soy tu asesor tributario digital. Estás operando en nombre de '
          'una empresa, así que respondo sobre sus obligaciones, su cartelera '
          'y sus documentos. Coméntame, ¿en qué te puedo ayudar?',
  };

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(activeProfileProvider);
    final presets = switch (ref.watch(assistantPresetsProvider)) {
      AsyncData(:final value) => value,
      _ => const <AssistantPreset>[],
    };

    return InternalScaffold(
      title: 'Asesor tributario',
      subtitle: 'En línea, solo orientación informativa',
      onBack: widget.onBack,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_messages.length < 2 && presets.isNotEmpty) ...[
            _Presets(presets: presets, enabled: !_waiting, onTap: _ask),
            const SizedBox(height: AppSpacing.sm),
          ],
          ChatComposer(
            inputKey: const Key('assistant_input'),
            sendKey: const Key('assistant_send'),
            label: 'Tu pregunta',
            hint: 'Escribe tu pregunta…',
            controller: _controller,
            enabled: !_waiting,
            onChanged: () => setState(() {}),
            onSend: () => _ask(_controller.text),
          ),
        ],
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Bubble(
              message: AssistantMessage(
                author: MessageAuthor.assistant,
                text: _greeting(profile),
              ),
            ),
            for (final message in _messages) ...[
              const SizedBox(height: AppSpacing.sm),
              _Bubble(message: message, onAction: widget.onAction),
            ],
            if (_waiting) ...[
              const SizedBox(height: AppSpacing.sm),
              const ChatTyping(key: Key('assistant_typing')),
            ],
            SizedBox(key: _end),
          ],
        ),
      ],
    );
  }
}

/// Mensaje del asesor o de quien pregunta, con su enlace si propone un destino.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onAction});

  final AssistantMessage message;
  final ValueChanged<AssistantAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final action = message.action;
    return ChatBubble(
      text: message.text,
      isUser: message.author == MessageAuthor.user,
      action: action == null
          ? null
          : AppTextLink(
              key: Key('assistant_action_${action.name}'),
              label: 'Ir a la pantalla',
              onPressed: () => onAction?.call(action),
            ),
    );
  }
}

/// Preguntas sugeridas, en una fila que se desliza.
class _Presets extends StatelessWidget {
  const _Presets({
    required this.presets,
    required this.enabled,
    required this.onTap,
  });

  final List<AssistantPreset> presets;
  final bool enabled;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (index, preset) in presets.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            Material(
              color: AppColors.brand50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                side: const BorderSide(color: AppColors.brand100),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('assistant_preset_$index'),
                onTap: enabled ? () => onTap(preset.question) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    preset.question,
                    style: AppTypography.fieldLabel.copyWith(
                      color: AppColors.brand700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
