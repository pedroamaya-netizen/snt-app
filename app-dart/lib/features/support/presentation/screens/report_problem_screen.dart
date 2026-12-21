import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/features/support/domain/entities/report_kind.dart';

/// Reportar: el `Reportar` del prototipo v3, simulado.
///
/// Una sola pantalla para todo lo que se reporta. El origen elige [kind], con
/// su titulo y sus motivos. El reporte no se guarda: da el numero de caso de
/// la demo y nada mas.
class ReportProblemScreen extends StatefulWidget {
  /// Crea la pantalla.
  const ReportProblemScreen({
    required this.kind,
    super.key,
    this.onBack,
    this.onDone,
    this.sendDelay = const Duration(milliseconds: 900),
  });

  /// Que se reporta.
  final ReportKind kind;

  /// Vuelve sin enviar.
  final VoidCallback? onBack;

  /// Sale despues de ver el numero de caso.
  final VoidCallback? onDone;

  /// Lo que tarda el envio simulado.
  final Duration sendDelay;

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  static const _maxLength = 300;
  static const _minLength = 10;

  final _text = TextEditingController();
  CatalogOption? _reason;
  Timer? _sending;
  var _sent = false;

  @override
  void dispose() {
    _sending?.cancel();
    _text.dispose();
    super.dispose();
  }

  bool get _canSend =>
      _reason != null && _text.text.trim().length >= _minLength;

  void _send() {
    setState(() {
      _sending = Timer(widget.sendDelay, () {
        setState(() {
          _sending = null;
          _sent = true;
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return InternalScaffold(
        title: widget.kind.title,
        footer: AppButton.primary(
          key: const Key('report_done'),
          label: 'Volver',
          onPressed: widget.onDone,
        ),
        children: [
          const OutcomeView(
            title: 'Recibimos tu caso',
            centered: true,
            message:
                'Tu número de caso es $demoReportCase. Te avisaremos por '
                'notificación y por correo cuando tengamos respuesta.',
          ),
          DataList(
            rows: [
              ('Asunto', widget.kind.title),
              ('Motivo', _reason?.label ?? ''),
              ('Tiempo estimado', '48 horas hábiles'),
            ],
          ),
        ],
      );
    }

    return InternalScaffold(
      title: widget.kind.title,
      subtitle: 'Cuéntanos qué pasó y lo revisamos.',
      onBack: widget.onBack,
      footer: AppButton.primary(
        key: const Key('report_send'),
        label: 'Enviar',
        isLoading: _sending != null,
        onPressed: _canSend ? _send : null,
      ),
      children: [
        CatalogSelectField(
          fieldKey: 'report_reason',
          label: 'Motivo',
          placeholder: 'Elige un motivo',
          options: [
            for (final reason in widget.kind.reasons)
              CatalogOption(code: reason, label: reason),
          ],
          value: _reason,
          onChanged: (option) => setState(() => _reason = option),
          onRetry: () {},
        ),
        AppTextField(
          key: const Key('report_text'),
          label: 'Descripción',
          hint: 'Describe lo que ocurre',
          controller: _text,
          maxLines: 5,
          maxLength: _maxLength,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
