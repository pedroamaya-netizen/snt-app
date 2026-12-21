import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/document_tracking_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/document_tracking_notifier.dart';

/// El estado del aviso por correo al receptor en el resultado de la emision
/// de una factura o nota: enviado, en cola, sin correo o fallido.
///
/// Lo lee del seguimiento del core, que lo sigue pidiendo mientras el aviso
/// este en cola, asi que «Enviando aviso…» cambia solo. Sin seguimiento
/// (cargando, error, documento a «Cliente») no dibuja nada.
class ReceiverNoticeBanner extends ConsumerWidget {
  /// Crea el aviso del [document] recien emitido.
  const ReceiverNoticeBanner({required this.document, super.key});

  /// El documento emitido.
  final FiscalDocument document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracking = ref
        .watch(documentTrackingProvider(document.id))
        .asData
        ?.value;
    final notice = receiverNoticeOf(
      tracking,
      noun: documentNounOf(document.type),
    );
    if (notice == null) return const SizedBox.shrink();
    const key = Key('receiver_notice');
    return switch (notice.tone) {
      ReceiverNoticeTone.success => InfoBanner.success(
        key: key,
        message: notice.text,
      ),
      ReceiverNoticeTone.info => InfoBanner.info(
        key: key,
        message: notice.text,
      ),
      ReceiverNoticeTone.warning => InfoBanner.warning(
        key: key,
        message: notice.text,
      ),
    };
  }
}
