import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/support/presentation/widgets/chat_parts.dart';

const _greeting =
    'Hola, te habla Andreína, asesora del SENIAT. ¿En qué te puedo ayudar?';

const _replyAccount =
    'Gracias. Ya revisé tu cuenta y está activa. Puedes hacer el trámite desde '
    'Servicios en la app.';

const _replies = <String>[
  'Con gusto te ayudo. ¿Me indicas tu RIF y el trámite que quieres hacer?',
  _replyAccount,
  '¿Hay algo más en lo que te pueda ayudar?',
];

/// Chat con un asesor: el `SoporteChat` del prototipo v3, simulado.
///
/// Como el asesor tributario, la conversacion es estado de pantalla: se pierde
/// al salir, porque nada queda guardado en ningun lado.
class SupportChatScreen extends StatefulWidget {
  /// Crea la pantalla.
  const SupportChatScreen({
    super.key,
    this.onBack,
    this.replyDelay = defaultReplyDelay,
  });

  /// Lo que tarda la respuesta simulada.
  static const defaultReplyDelay = Duration(milliseconds: 1400);

  /// Vuelve a Ayuda y soporte.
  final VoidCallback? onBack;

  /// Espera antes de cada respuesta.
  final Duration replyDelay;

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _controller = TextEditingController();
  final GlobalKey _end = GlobalKey();
  final _messages = <(String, bool)>[(_greeting, false)];
  int _answered = 0;
  Timer? _reply;

  bool get _waiting => _reply != null;

  @override
  void dispose() {
    _reply?.cancel();
    _controller.dispose();
    super.dispose();
  }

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

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || _waiting) return;

    _controller.clear();
    setState(() {
      _messages.add((text, true));
      _reply = Timer(widget.replyDelay, () {
        setState(() {
          _reply = null;
          final index = _answered.clamp(0, _replies.length - 1);
          _messages.add((_replies[index], false));
          _answered++;
        });
        _scrollToEnd();
      });
    });
    _scrollToEnd();
  }

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Chat con un asesor',
      subtitle: 'En línea',
      onBack: widget.onBack,
      footer: ChatComposer(
        inputKey: const Key('chat_input'),
        sendKey: const Key('chat_send'),
        label: 'Mensaje',
        hint: 'Escribe tu mensaje',
        controller: _controller,
        enabled: !_waiting,
        onChanged: () => setState(() {}),
        onSend: _send,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (text, isUser)) in _messages.indexed) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm),
              ChatBubble(text: text, isUser: isUser),
            ],
            if (_waiting) ...[
              const SizedBox(height: AppSpacing.sm),
              const ChatTyping(),
            ],
            SizedBox(key: _end),
          ],
        ),
      ],
    );
  }
}
