import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';

/// Boton "Descargar" de un documento: el `BotonDescargar` del prototipo v3.
///
/// Mientras prepara el PDF dice "Preparando N %" y no se puede tocar; al
/// terminar lo entrega a la hoja de compartir del sistema y dice
/// "Descargado" por 2,5 s.
class DownloadButton extends StatelessWidget {
  /// Crea el boton.
  const DownloadButton({
    required this.doc,
    super.key,
    this.label = 'Descargar',
    this.enabled = true,
  });

  /// Lo que se descarga.
  final DocumentPdf doc;

  /// Rotulo en reposo.
  final String label;

  /// Con `false` se ve apagado y no descarga.
  final bool enabled;

  @override
  Widget build(BuildContext context) =>
      _Download(doc: doc, label: label, enabled: enabled, asLink: false);
}

/// Enlace "Descargar" de una barra de herramientas: el `EnlaceDescargar`.
///
/// Mismo comportamiento que [DownloadButton], con el avance como "N %".
class DownloadLink extends StatelessWidget {
  /// Crea el enlace.
  const DownloadLink({required this.doc, super.key, this.label = 'Descargar'});

  /// Lo que se descarga.
  final DocumentPdf doc;

  /// Rotulo en reposo ("Exportar").
  final String label;

  @override
  Widget build(BuildContext context) =>
      _Download(doc: doc, label: label, enabled: true, asLink: true);
}

class _Download extends ConsumerStatefulWidget {
  const _Download({
    required this.doc,
    required this.label,
    required this.enabled,
    required this.asLink,
  });

  final DocumentPdf doc;
  final String label;
  final bool enabled;
  final bool asLink;

  @override
  ConsumerState<_Download> createState() => _DownloadState();
}

class _DownloadState extends ConsumerState<_Download> {
  static const _step = Duration(milliseconds: 160);
  static const _doneFor = Duration(milliseconds: 2500);

  int? _progress;
  bool _done = false;
  Timer? _doneTimer;

  @override
  void dispose() {
    _doneTimer?.cancel();
    super.dispose();
  }

  Future<void> _download() async {
    // El segundo toque puede llegar antes de que se redibuje apagado.
    if (_progress != null) return;
    final origin = _origin();
    final builder = ref.read(documentPdfBuilderProvider);
    final share = ref.read(fileShareServiceProvider);
    _doneTimer?.cancel();
    setState(() => _done = false);
    // El avance del prototipo: de 20 en 20 cada 160 ms.
    for (var value = 0; value <= 100; value += 20) {
      setState(() => _progress = value);
      await Future<void>.delayed(_step);
      if (!mounted) return;
    }
    try {
      final bytes = await builder(widget.doc);
      if (!mounted) return;
      setState(() {
        _progress = null;
        _done = true;
      });
      _doneTimer = Timer(_doneFor, () {
        if (mounted) setState(() => _done = false);
      });
      // Con la hoja abierta el boton ya no espera: en iPad es un popover al
      // lado del boton y un avance ahi parece trabajo pendiente.
      await share.share(
        bytes: bytes,
        fileName: '${widget.doc.fileName}.pdf',
        mimeType: 'application/pdf',
        origin: origin,
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'core/widgets',
          context: ErrorDescription('preparando o compartiendo un documento'),
        ),
      );
      if (!mounted) return;
      setState(() {
        _progress = null;
        _done = false;
      });
      showAppToast(
        context,
        'No fue posible preparar el documento',
        text: 'Intenta de nuevo.',
      );
    }
  }

  Rect _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final action = widget.enabled && progress == null ? _download : null;
    final icon = _done ? LucideIcons.check : LucideIcons.download;
    if (widget.asLink) {
      return AppTextLink(
        label: progress != null
            ? '$progress %'
            : _done
            ? 'Descargado'
            : widget.label,
        icon: icon,
        onPressed: action,
      );
    }
    return AppButton.secondary(
      label: progress != null
          ? 'Preparando $progress %'
          : _done
          ? 'Descargado'
          : widget.label,
      icon: icon,
      onPressed: action,
    );
  }
}

/// Boton "Compartir": el `BotonCompartir` del prototipo. Abre la hoja del
/// sistema con [text].
class ShareButton extends ConsumerWidget {
  /// Crea el boton.
  const ShareButton({
    required this.title,
    required this.text,
    super.key,
    this.label = 'Compartir',
  });

  /// Asunto, si se manda por correo.
  final String title;

  /// Lo que se comparte.
  final String text;

  /// Rotulo.
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton.secondary(
    label: label,
    icon: LucideIcons.share,
    onPressed: () => _shareText(context, ref, title, text),
  );
}

/// Enlace "Compartir" de una barra de herramientas: el `EnlaceCompartir`.
class ShareLink extends ConsumerWidget {
  /// Crea el enlace.
  const ShareLink({
    required this.title,
    required this.text,
    super.key,
    this.label = 'Compartir',
  });

  /// Asunto, si se manda por correo.
  final String title;

  /// Lo que se comparte.
  final String text;

  /// Rotulo.
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppTextLink(
    label: label,
    icon: LucideIcons.share,
    onPressed: () => _shareText(context, ref, title, text),
  );
}

Future<void> _shareText(
  BuildContext context,
  WidgetRef ref,
  String title,
  String text,
) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box != null && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    await ref
        .read(fileShareServiceProvider)
        .shareText(title: title, text: text, origin: origin);
  } on Object catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'core/widgets',
        context: ErrorDescription('compartiendo un texto'),
      ),
    );
  }
}
