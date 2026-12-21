import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/camera_capture_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/contingency_registration_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_duplicate_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_photo_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_reading_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_review_form.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_sign_sheet.dart';

/// Registrar una factura de contingencia: la que se emitio a mano en el
/// talonario cuando no habia luz ni sistema.
///
/// Es el `ContingenciaNueva.tsx` del prototipo web (capturas 068 a 071 y
/// 092), en tres pasos: la foto (con la lectura «Leyendo tu factura…»), la
/// revision de los datos y la confirmacion con la firma. Al terminar queda
/// «Factura registrada».
///
/// **La foto no sale del telefono**: solo se envian su nombre, su tamano y su
/// sha256. Las fotos de ejemplo («Demo:») solo existen en una build con el
/// codigo de demostracion.
///
/// No navega: [onBack] vuelve, [onDocument] abre una factura ya registrada
/// (el aviso de duplicado) y [onRegistered] abre la recien registrada.
class ContingencyNewScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ContingencyNewScreen({
    super.key,
    this.onBack,
    this.onDocument,
    this.onRegistered,
    this.now = DateTime.now,
  });

  /// Volver: desde el primer paso y desde el resultado («Volver»).
  final VoidCallback? onBack;

  /// Abre la factura ya registrada que choca con esta, con su id.
  final ValueChanged<String>? onDocument;

  /// «Ver la factura» del resultado, con el id de la factura creada.
  final ValueChanged<String>? onRegistered;

  /// El reloj: decide cual es «hoy». Los tests lo fijan.
  final DateTime Function() now;

  @override
  ConsumerState<ContingencyNewScreen> createState() =>
      _ContingencyNewScreenState();
}

class _ContingencyNewScreenState extends ConsumerState<ContingencyNewScreen> {
  static const _processName = 'Factura de contingencia';
  static const _totalSteps = 3;

  CameraFacade? _camera;
  ContingencyDraft? _draft;
  bool _confirmed = false;

  ContingencyRegistration get _flow =>
      ref.read(contingencyRegistrationProvider.notifier);

  void _openCamera() =>
      setState(() => _camera = ref.read(cameraFacadeFactoryProvider)());

  /// La camara se cierra cuando la foto ya esta elegida (con su huella):
  /// asi no se ve, por un instante, el paso sin foto.
  Future<void> _captured(Uint8List bytes) async {
    await _flow.usePhoto(bytes: bytes, name: 'factura-en-papel.jpg');
    if (mounted) setState(() => _camera = null);
  }

  ContingencyRequest _request(ContingencyFlowState flow) {
    final draft = _draft!;
    return ContingencyRequest(
      issuerTaxId: ref.read(invoicingAccountProvider)!.taxId,
      number: draft.number,
      control: draft.control,
      date: draft.date,
      receiverTaxId: draft.receiverTaxId,
      receiverName: draft.receiverName,
      items: draft.items,
      photo: flow.photo!,
      paperTotalCents: draft.paperTotalCents,
      corrected: countCorrected(
        flow.reading!,
        FinalPaperData(
          number: draft.number,
          control: draft.control,
          date: draft.date,
          receiverTaxId: draft.receiverTaxId,
          items: draft.items,
          totalCents: draft.paperTotalCents,
        ),
      ),
      reason: draft.reason,
    );
  }

  Future<void> _sign(ContingencyFlowState flow) {
    final draft = _draft!;
    final request = _request(flow);
    return ContingencySignSheet.show(
      context,
      issuerName: ref.read(invoicingAccountProvider)!.name,
      receiverName: draft.receiverName,
      number: draft.number,
      control: draft.control,
      totalCents: computeTotals(draft.items).totalCents,
      onStart: () => _flow.startSigning(request),
      onConfirm: _flow.confirmPin,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se observa antes de la camara: sin oyentes el provider se descartaria
    // mientras se toma la foto y el estado volveria a empezar.
    final flow = ref.watch(contingencyRegistrationProvider);
    final camera = _camera;
    if (camera != null) return _cameraView(camera);
    // Un duplicado al firmar devuelve a la revision, con el aviso.
    if (flow.duplicate != null &&
        flow.phase == ContingencyPhase.review &&
        _draft != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _draft != null) setState(() => _draft = null);
      });
    }
    return switch (flow.phase) {
      ContingencyPhase.photo || ContingencyPhase.reading => _photoStep(flow),
      ContingencyPhase.review when _draft == null => _reviewStep(flow),
      ContingencyPhase.review => _confirmStep(flow),
      ContingencyPhase.done => _doneStep(flow),
    };
  }

  ContingencyPhotoView _photo(ContingencyFlowState flow, {double? height}) =>
      ContingencyPhotoView(
        name: flow.photo?.name ?? 'Foto de la factura',
        bytes: flow.photoBytes,
        svg: flow.sampleSvg,
        maxHeight: height ?? 240,
      );

  Widget _cameraView(CameraFacade camera) => Scaffold(
    backgroundColor: AppColors.overlayDark,
    body: CameraCaptureView(
      key: const Key('contingency_camera'),
      facade: camera,
      lens: CameraLens.back,
      shape: CameraFrameShape.card,
      caption: 'Encuadra la hoja completa',
      hint: 'Toda la hoja, con buena luz y sin sombras.',
      captureLabel: 'Tomar la foto',
      onBack: () => setState(() => _camera = null),
      onCaptured: (bytes) => unawaited(_captured(bytes)),
    ),
  );

  Widget _scaffold({
    required int step,
    required List<Widget> children,
    String? title,
    String? subtitle,
    VoidCallback? onBack,
  }) => ProcessScaffold(
    processName: _processName,
    step: step,
    totalSteps: _totalSteps,
    title: title,
    subtitle: subtitle,
    onBack: onBack,
    children: children,
  );

  // ─── 1, foto ─────────────────────────────────────────────────────────────

  Widget _photoStep(ContingencyFlowState flow) {
    if (flow.phase == ContingencyPhase.reading) {
      return _scaffold(
        step: 1,
        title: 'Leyendo tu factura',
        children: [
          ContingencyReadingView(photo: _photo(flow), stage: flow.stage),
        ],
      );
    }
    final hasPhoto = flow.photo != null;
    final demo =
        AppConfig.demoCodeIncluded && ref.watch(demoHelpersEnabledProvider);
    return _scaffold(
      step: 1,
      title: 'Toma la foto de la factura',
      subtitle: 'Leemos los datos de la hoja y luego tú los revisas.',
      onBack: widget.onBack,
      children: [
        if (!hasPhoto) ...[
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusTag(
                label: 'Toda la hoja',
                tone: StatusTone.neutral,
                dot: false,
              ),
              StatusTag(
                label: 'Buena luz',
                tone: StatusTone.neutral,
                dot: false,
              ),
              StatusTag(
                label: 'Sin sombras',
                tone: StatusTone.neutral,
                dot: false,
              ),
            ],
          ),
          AppButton.primary(
            key: const Key('contingency_take_photo'),
            label: 'Tomar la foto',
            icon: LucideIcons.camera,
            onPressed: _openCamera,
          ),
        ] else ...[
          _photo(flow, height: 300),
          if (flow.duplicate == null)
            AppButton.primary(
              key: const Key('contingency_read'),
              label: 'Leer la factura',
              showArrow: true,
              onPressed: () => unawaited(_flow.read()),
            ),
          AppButton.secondary(
            key: const Key('contingency_change_photo'),
            label: 'Cambiar la foto',
            icon: LucideIcons.camera,
            onPressed: () {
              _flow.clearPhoto();
              _openCamera();
            },
          ),
        ],
        if (flow.duplicate case final duplicate?)
          ContingencyDuplicateBanner(
            duplicate: duplicate,
            onView: (id) => widget.onDocument?.call(id),
          ),
        if (flow.error case final error?)
          InfoBanner.error(key: const Key('contingency_error'), message: error),
        const Text(
          'La lectura es simulada. Con una foto real, escribes los datos '
          'mirándola.',
          style: AppTypography.cardDescription,
        ),
        if (demo) _demoSamples(),
      ],
    );
  }

  Widget _demoSamples() => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.xs,
    children: [
      const Text('Demo:', style: AppTypography.cardDescription),
      AppButton.ghost(
        key: const Key('contingency_sample_clear'),
        label: 'Foto clara',
        onPressed: () => unawaited(_flow.useSample('clara')),
      ),
      AppButton.ghost(
        key: const Key('contingency_sample_hard'),
        label: 'Con letra difícil',
        onPressed: () => unawaited(_flow.useSample('dificil')),
      ),
      AppButton.ghost(
        key: const Key('contingency_sample_registered'),
        label: 'Una que ya registré',
        onPressed: () => unawaited(_flow.useRegisteredSample()),
      ),
    ],
  );

  // ─── 2, revision ─────────────────────────────────────────────────────────

  Widget _reviewStep(ContingencyFlowState flow) => _scaffold(
    step: 2,
    title: 'Revisa los datos del papel',
    subtitle: 'Compáralos con la foto.',
    onBack: _flow.backToPhoto,
    children: [
      _photo(flow, height: 180),
      if (flow.duplicate case final duplicate?)
        ContingencyDuplicateBanner(
          duplicate: duplicate,
          onView: (id) => widget.onDocument?.call(id),
        ),
      ContingencyReviewForm(
        key: ValueKey(flow.photo?.sha256),
        reading: flow.reading!,
        now: widget.now,
        onSubmit: (draft) => setState(() {
          _draft = draft;
          _confirmed = false;
        }),
      ),
    ],
  );

  // ─── 3, confirmacion ─────────────────────────────────────────────────────

  Widget _confirmStep(ContingencyFlowState flow) {
    final draft = _draft!;
    final totals = computeTotals(draft.items);
    final account = ref.watch(invoicingAccountProvider);
    return _scaffold(
      step: 3,
      title: 'Confirma el registro',
      onBack: () => setState(() => _draft = null),
      children: [
        const InfoBanner.warning(
          title: 'Revisa antes de registrar',
          message:
              'Después no se puede modificar. Si hay un error, se corrige '
              'con una nota de crédito o de débito.',
        ),
        const Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Text('Factura en papel', style: AppTypography.sectionTitle),
            StatusTag(label: 'Contingencia', tone: StatusTone.warning),
          ],
        ),
        _Facts([
          ('Emisor', account?.name ?? ''),
          ('Factura Nº', draft.number),
          ('Nº de control', draft.control),
          ('Fecha de emisión', draft.date.split('-').reversed.join('/')),
          ('Receptor', draft.receiverName),
          ('RIF del receptor', draft.receiverTaxId),
          ('Motivo', draft.reason.label),
          ('Ítems', '${draft.items.length}'),
          ('Base imponible', formatCents(totals.baseCents)),
          ('IVA', formatCents(totals.vatCents)),
          ('Total a pagar', formatCents(totals.totalCents)),
        ]),
        const Text('Foto del original', style: AppTypography.sectionTitle),
        _photo(flow, height: 200),
        AppCheckbox(
          key: const Key('contingency_confirm'),
          value: _confirmed,
          onChanged: (value) => setState(() => _confirmed = value),
          label:
              'Confirmo que el número, el control, la fecha, el receptor y '
              'los montos son los del papel.',
        ),
        AppButton.primary(
          key: const Key('contingency_sign'),
          label: 'Firmar y registrar',
          icon: LucideIcons.fingerprint,
          onPressed: _confirmed ? () => unawaited(_sign(flow)) : null,
        ),
      ],
    );
  }

  // ─── resultado ───────────────────────────────────────────────────────────

  Widget _doneStep(ContingencyFlowState flow) {
    final registered = flow.registered!;
    return _scaffold(
      step: _totalSteps + 1,
      children: [
        const OutcomeView(
          title: 'Factura registrada',
          message:
              'Quedó con el número de control del papel. Ya está en tus '
              'emitidas y en el portal del receptor.',
        ),
        _Facts([
          ('Factura Nº', registered.number),
          ('Nº de control', registered.control),
        ]),
        const InfoBanner.info(
          message:
              'No se registra otra vez. Si hay un error, se corrige con una '
              'nota de crédito o de débito.',
        ),
        AppButton.primary(
          key: const Key('contingency_done_view'),
          label: 'Ver la factura',
          onPressed: () => widget.onRegistered?.call(registered.documentId),
        ),
        AppButton.secondary(
          key: const Key('contingency_done_back'),
          label: 'Volver',
          onPressed: widget.onBack,
        ),
      ],
    );
  }
}

/// Pares «dato, valor» en filas que envuelven.
class _Facts extends StatelessWidget {
  const _Facts(this.rows);

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          for (final (label, value) in rows)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(label, style: AppTypography.dataLabel),
                Text(value, style: AppTypography.dataValue),
              ],
            ),
        ],
      ),
    ),
  );
}
