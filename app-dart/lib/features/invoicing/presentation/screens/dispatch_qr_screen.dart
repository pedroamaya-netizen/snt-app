import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/dispatch_qr.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_wizard_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/dispatch_widgets.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Revisar y firmar la orden de entrega o la guia de despacho que armo la
/// web.
///
/// La abre el QR `seniat://app/despacho?d=...` ([payload] es el `d`). El
/// despacho no se edita: se muestra tal cual y se firma con la llave del
/// telefono, con la `Idempotency-Key` del QR. Reusa
/// [dispatchWizardProvider] (el certificado y, en la orden de una factura,
/// lo pendiente) y la hoja [SignSheet].
///
/// Una cuenta sin llave del telefono no firma aqui: se le ofrece el
/// asistente de la app ([onNewInApp]), nunca otro modo de firma.
///
/// No navega: [onBack] vuelve, [onDispatch] abre el despacho emitido,
/// [onCertificate] lleva al certificado y [onNewInApp] al asistente.
class DispatchQrScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const DispatchQrScreen({
    required this.payload,
    super.key,
    this.onBack,
    this.onDispatch,
    this.onCertificate,
    this.onNewInApp,
  });

  /// El parametro `d` del enlace, sin interpretar.
  final String? payload;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un despacho, con su id (el recien emitido).
  final ValueChanged<String>? onDispatch;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Abre el asistente de la app con el tipo y la factura del QR.
  final void Function(DispatchType type, String? invoiceId)? onNewInApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parsed = parseDispatchQr(payload);
    if (parsed case DispatchQrBad(:final message)) {
      return _problem(
        'No pudimos leer el código',
        message,
        key: const Key('dispatch_qr_invalid'),
      );
    }
    final data = (parsed as DispatchQrOk).data;
    final request = data.request;
    final provider = dispatchWizardProvider(request.invoiceId);
    return switch (ref.watch(provider)) {
      AsyncData(:final value) => _body(data, value),
      AsyncError(:final error) => _loadError(ref, request, error),
      _ => _frame(
        request,
        children: const [
          Center(
            key: Key('dispatch_qr_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }

  Widget _frame(
    DispatchRequest? request, {
    required List<Widget> children,
  }) {
    final title = request == null ? 'Despacho' : dispatchRequestTitle(request);
    return ProcessScaffold(
      processName: title,
      step: 1,
      totalSteps: 2,
      title: title,
      onBack: onBack,
      children: children,
    );
  }

  Widget _problem(
    String title,
    String message, {
    required Key key,
    DispatchRequest? request,
  }) => _frame(
    request,
    children: [
      EmptyStateView(
        key: key,
        icon: LucideIcons.fileText,
        iconColor: AppColors.error,
        title: title,
        message: message,
      ),
      if (onBack != null)
        AppButton.secondary(
          key: const Key('dispatch_qr_back'),
          label: 'Volver',
          onPressed: onBack,
        ),
    ],
  );

  Widget _loadError(WidgetRef ref, DispatchRequest request, Object error) {
    final failure = failureOf(error);
    if (failure is NotFoundFailure) {
      return _problem(
        'No se puede firmar este despacho',
        'Esta factura no es de tu cuenta.',
        key: const Key('dispatch_qr_not_own'),
        request: request,
      );
    }
    return _frame(
      request,
      children: [
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: 'No pudimos cargar los datos',
          message: failure.message,
        ),
        AppButton.primary(
          key: const Key('dispatch_qr_retry'),
          label: 'Reintentar',
          onPressed: () =>
              ref.invalidate(dispatchWizardProvider(request.invoiceId)),
        ),
      ],
    );
  }

  Widget _body(DispatchQrData data, DispatchWizardData wizard) {
    final request = data.request;
    if (wizard.deviceCertificateStatus == null) {
      return _frame(
        request,
        children: [
          const InfoBanner.warning(
            key: Key('dispatch_qr_no_phone_key'),
            title: 'Tu cuenta no firma con el teléfono',
            message:
                'Este código es para cuentas con la llave del teléfono. '
                'Emite el despacho desde la app, con tu clave.',
          ),
          AppButton.primary(
            key: const Key('dispatch_qr_open_new'),
            label: 'Ir al despacho de la app',
            onPressed: () => onNewInApp?.call(request.type, request.invoiceId),
          ),
        ],
      );
    }
    if (wizard.deviceCertificateStatus != CertificateStatus.active ||
        !wizard.certificateActive) {
      return _frame(
        request,
        children: [
          const InfoBanner.warning(
            key: Key('dispatch_qr_no_certificate'),
            title: 'Tu certificado no está activo',
            message:
                'El despacho se firma con la llave del teléfono y el '
                'certificado de facturación. Cuando estén activos, vuelve '
                'aquí.',
          ),
          AppButton.primary(
            key: const Key('dispatch_qr_certificate'),
            label: 'Ver el certificado',
            icon: LucideIcons.shieldCheck,
            onPressed: onCertificate,
          ),
        ],
      );
    }
    return _Review(
      key: ValueKey(data.key),
      data: data,
      wizard: wizard,
      onBack: onBack,
      onDispatch: onDispatch,
    );
  }
}

class _Review extends ConsumerStatefulWidget {
  const _Review({
    required this.data,
    required this.wizard,
    required this.onBack,
    required this.onDispatch,
    super.key,
  });

  final DispatchQrData data;
  final DispatchWizardData wizard;
  final VoidCallback? onBack;
  final ValueChanged<String>? onDispatch;

  @override
  ConsumerState<_Review> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<_Review> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  DispatchRequest get _request => widget.data.request;
  String get _title => dispatchRequestTitle(_request);

  String? _invoiceDescription(int? line) {
    if (line == null) return null;
    for (final l
        in widget.wizard.deliveries?.lines ?? <InvoiceDeliveryLine>[]) {
      if (l.line == line) return l.description;
    }
    return null;
  }

  Future<void> _sign() async {
    final notifier = ref.read(
      dispatchWizardProvider(_request.invoiceId).notifier,
    );
    await SignSheet.show(
      context,
      requiresKey: false,
      title: 'Firmar la ${_request.type.label.toLowerCase()}',
      rows: [
        ('Documento', _title),
        if (widget.wizard.deliveries case final d?)
          ('Factura', 'Nº ${d.number}'),
        if (_request.recipient case final r?) ('Destinatario', r.name),
        ('Destino', _request.destination),
        ('Mercancía', linesCountText(_request.lines.length)),
      ],
      onBiometrics: () => notifier.confirmBiometrics(_request.type),
      onSign: (_) => notifier.issue(
        _request,
        key: '',
        idempotencyKey: widget.data.key,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.wizard.issued case final issued?) return _done(issued);
    final request = _request;
    return ProcessScaffold(
      processName: _title,
      step: 1,
      totalSteps: 2,
      title: _title,
      onBack: widget.onBack,
      children: [
        const InfoBanner.warning(
          key: Key('dispatch_qr_notice'),
          title: 'Revisa antes de firmar',
          message:
              'El despacho viene de la web y no se puede cambiar aquí. '
              'Firmado, ampara el traslado de la mercancía.',
        ),
        NoteFacts(
          key: const Key('dispatch_qr_facts'),
          dispatchRequestFacts(
            request,
            invoiceNumber: widget.wizard.deliveries?.number,
          ),
        ),
        const Text('Transporte', style: AppTypography.sectionTitle),
        NoteFacts(dispatchTransportFacts(request.transport)),
        const Text('Mercancía', style: AppTypography.sectionTitle),
        NoteFacts(key: const Key('dispatch_qr_lines'), [
          for (final (i, line) in request.lines.indexed)
            (
              '${i + 1}',
              dispatchRequestLineText(
                line,
                invoiceDescription: _invoiceDescription(line.invoiceLine),
              ),
            ),
        ]),
        AppButton.primary(
          key: const Key('dispatch_qr_sign'),
          label: 'Firmar y emitir',
          icon: LucideIcons.shieldCheck,
          onPressed: () => unawaited(_signing.run(_sign)),
        ),
      ],
    );
  }

  Widget _done(Dispatch issued) => InvoicingResultView(
    processName: _title,
    totalSteps: 2,
    onClose: widget.onBack,
    title: '${issued.type.label} emitida',
    message:
        'La firmamos con tu certificado. Llévala con la mercancía durante el '
        'traslado.',
    actions: [
      AppButton.primary(
        key: const Key('dispatch_qr_view'),
        label: 'Ver el despacho',
        onPressed: () => widget.onDispatch?.call(issued.id),
      ),
      if (widget.onBack != null)
        AppButton.secondary(
          key: const Key('dispatch_qr_done_back'),
          label: 'Cerrar',
          onPressed: widget.onBack,
        ),
    ],
    children: [
      NoteFacts([
        ('${issued.type.label} Nº', issued.number),
        ('Nº de control', issued.controlNumber ?? ''),
        ('Estado', dispatchStateLabel(issued)),
        ('Mercancía', linesCountText(issued.lines.length)),
      ]),
    ],
  );
}
