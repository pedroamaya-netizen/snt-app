import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/camera_capture_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/certificate_enrollment_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness_provider.dart';
import 'package:seniat/features/invoicing/presentation/liveness/registry_liveness_flow.dart';

/// Lo que le falta a una solicitud en tramite, registro por registro.
///
/// - **Fe de vida**: solo la del registro del telefono (su `customerId`); el
///   de facturacion electronica es de firma electronica y no la lleva. Si la
///   captura se corta, el core la sigue marcando pendiente y el boton la
///   retoma.
/// - **Datos solicitados**: el ente pidio corregir algo. Los documentos se
///   reenvian aqui con otra foto de la cedula (nuestro flujo, no el SDK); un
///   dato del padron se corrige en el SENIAT.
///
/// [onChanged] se llama despues de cada accion para que la pantalla
/// sincronice el estado con el ente certificador.
class CertificateReviewSection extends ConsumerStatefulWidget {
  /// Crea la seccion.
  const CertificateReviewSection({required this.onChanged, super.key});

  /// Despues de una fe de vida o una correccion.
  final VoidCallback onChanged;

  @override
  ConsumerState<CertificateReviewSection> createState() =>
      _CertificateReviewSectionState();
}

class _CertificateReviewSectionState
    extends ConsumerState<CertificateReviewSection> {
  bool _busy = false;
  String? _progress;
  String? _error;
  String? _notice;

  Future<void> _completeLiveness() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    final flow = RegistryLivenessFlow(
      launcher: ref.read(faceLivenessLauncherProvider),
      repository: ref.read(fiscalDocumentsRepositoryProvider),
    );
    final result = await flow.run(
      context,
      onProgress: (done, total) {
        if (mounted) {
          setState(() => _progress = 'Verificación ${done + 1} de $total');
        }
      },
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _progress = null;
      switch (result.outcome) {
        case LivenessOutcome.verified:
          _notice =
              'Listo: enviamos la verificación de tu identidad al ente '
              'certificador.';
        case LivenessOutcome.canceled:
          _notice =
              'Quedó pendiente. Puedes retomarla cuando quieras desde aquí.';
        case LivenessOutcome.expired ||
            LivenessOutcome.rejected ||
            LivenessOutcome.unavailable ||
            LivenessOutcome.failed:
          _error =
              result.message ??
              'No pudimos verificar tu identidad. Inténtalo otra vez.';
      }
    });
    ref.invalidate(certificateEnrollmentProvider);
    widget.onChanged();
  }

  Future<void> _sendIdAgain() async {
    if (_busy) return;
    final bytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            _IdCameraPage(facade: ref.read(cameraFacadeFactoryProvider)()),
      ),
    );
    if (bytes == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
      _progress = 'Enviando la corrección';
    });
    final result = await ref
        .read(fiscalDocumentsRepositoryProvider)
        .correctCertificate(bytes);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _progress = null;
      switch (result) {
        case Success():
          _notice =
              'Enviamos la corrección. El ente certificador la revisará de '
              'nuevo.';
        case Error(:final failure):
          _error = failure.message;
      }
    });
    ref.invalidate(certificateEnrollmentProvider);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final enrollment = ref.watch(certificateEnrollmentProvider);
    return switch (enrollment) {
      AsyncData(:final value) => _content(value),
      AsyncError(:final error) => InfoBanner.error(
        key: const Key('certificate_review_error'),
        message:
            'No pudimos leer qué le falta a tu solicitud. '
            '${failureOf(error).message}',
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _content(CertificateEnrollment enrollment) {
    final pending = enrollment.pendingLiveness;
    final launcher = ref.watch(faceLivenessLauncherProvider);
    final canTakeLiveness =
        launcher.isAvailable && !launcher.capturesBeforeSubmit;
    final notes = enrollment.notes;
    final needsDocument =
        enrollment.dataRequested &&
        (notes.isEmpty || notes.any((n) => n.isDocument));
    final hasDataNotes = notes.any((n) => !n.isDocument);
    if (pending.isEmpty && !enrollment.dataRequested) {
      return _messages();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        if (pending.isNotEmpty) ...[
          const InfoBanner.warning(
            key: Key('certificate_review_liveness'),
            title: 'Te falta verificar tu identidad',
            message: 'Si se corta, la retomas desde aquí.',
          ),
          if (canTakeLiveness)
            AppButton.primary(
              key: const Key('certificate_review_liveness_button'),
              label: 'Verificar identidad',
              icon: LucideIcons.scanFace,
              isLoading: _busy,
              onPressed: _busy ? null : () => unawaited(_completeLiveness()),
            )
          else
            const Text(
              'Esta versión de la app no puede verificar tu identidad.',
              style: AppTypography.cardDescription,
            ),
        ],
        if (enrollment.dataRequested) ...[
          InfoBanner.warning(
            key: const Key('certificate_review_data'),
            title: 'El ente certificador pidió corregir datos',
            message: notes.isEmpty
                ? 'No indicó cuáles. Envía de nuevo la foto de tu cédula.'
                : 'Revisa lo que observó:',
          ),
          for (final note in notes) _NoteRow(note: note),
          if (hasDataNotes)
            const Text(
              'Los datos personales salen de tu registro en el SENIAT: '
              'actualízalos ahí y luego envía de nuevo la foto de tu cédula.',
              key: Key('certificate_review_data_hint'),
              style: AppTypography.cardDescription,
            ),
          if (needsDocument || hasDataNotes)
            AppButton.secondary(
              key: const Key('certificate_review_correct_button'),
              label: 'Enviar otra foto de la cédula',
              icon: LucideIcons.camera,
              isLoading: _busy && _progress == 'Enviando la corrección',
              onPressed: _busy ? null : () => unawaited(_sendIdAgain()),
            ),
        ],
        _messages(),
      ],
    );
  }

  Widget _messages() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      if (_progress case final progress?)
        Text(
          progress,
          key: const Key('certificate_review_progress'),
          textAlign: TextAlign.center,
          style: AppTypography.cardDescription,
        ),
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('certificate_review_action_error'),
          message: error,
        ),
      if (_notice case final notice?)
        InfoBanner.info(
          key: const Key('certificate_review_notice'),
          message: notice,
        ),
    ],
  );
}

/// Una observacion del ente certificador.
/// El nombre de una observacion como se muestra: el core manda el de
/// Apacuana tal cual, y la fe de vida se presenta como «Biometría» (pedido
/// del 26/11/2026). Los demas nombres pasan sin cambios.
String reviewNoteLabel(String name) => name.trim().toLowerCase() == 'fe de vida'
    ? 'Verificación de identidad'
    : name;

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note});

  final ReviewNote note;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      AppIcon(
        note.isDocument ? LucideIcons.fileText : LucideIcons.user,
        size: 20,
        color: AppColors.warning,
      ),
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: reviewNoteLabel(note.name),
                style: AppTypography.paragraph.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (note.comment case final comment? when comment.isNotEmpty)
                TextSpan(text: ': $comment'),
            ],
          ),
          style: AppTypography.paragraph,
        ),
      ),
    ],
  );
}

/// La camara trasera para la foto nueva de la cedula; devuelve los bytes.
class _IdCameraPage extends StatelessWidget {
  const _IdCameraPage({required this.facade});

  final CameraFacade facade;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.overlayDark,
    body: CameraCaptureView(
      key: const Key('certificate_review_id_camera'),
      facade: facade,
      lens: CameraLens.back,
      shape: CameraFrameShape.card,
      caption: 'Encuadra el frente de tu cédula',
      hint: 'Sin reflejos, sobre un fondo liso y con buena luz.',
      captureLabel: 'Tomar la foto',
      onBack: () => Navigator.of(context).pop(),
      onCaptured: (bytes) => Navigator.of(context).pop(bytes),
    ),
  );
}
