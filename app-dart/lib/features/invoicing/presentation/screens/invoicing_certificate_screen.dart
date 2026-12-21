import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/presentation/certificate_enrollment_provider.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/certificate_request_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revocation_flow.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker_provider.dart';
import 'package:seniat/features/invoicing/presentation/widgets/certificate_review_section.dart';
import 'package:seniat/features/invoicing/presentation/widgets/certificate_revocation_sheet.dart';

/// Certificado de facturacion: estado del certificado de la cuenta.
///
/// Sin certificado (o rechazado, vencido o revocado) deja pedirlo desde la
/// app; en tramite deja actualizar el estado con el ente certificador y
/// muestra lo que falta por registro (fe de vida, datos solicitados, ver
/// [CertificateReviewSection]); activo muestra la serie y la vigencia y deja
/// revocar los dos certificados con el ente certificador. Mientras la
/// revocacion esta en curso, el core no deja firmar.
///
/// El camino web -> app no pasa por aqui: el QR del portal se lee con el
/// lector de la cabecera del Inicio, que abre la solicitud.
///
/// No navega: [onRequest] abre la solicitud y el router decide el resto.
class InvoicingCertificateScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const InvoicingCertificateScreen({
    super.key,
    this.onBack,
    this.onRequest,
  });

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// «Solicitar el certificado»: abre la solicitud desde la app, sin QR.
  final VoidCallback? onRequest;

  @override
  ConsumerState<InvoicingCertificateScreen> createState() =>
      _InvoicingCertificateScreenState();
}

class _InvoicingCertificateScreenState
    extends ConsumerState<InvoicingCertificateScreen> {
  bool _syncing = false;
  bool _activating = false;
  Failure? _syncFailure;
  String? _revocationWarning;

  /// Si la sesion es la de una empresa a la que entro una persona (cambio de
  /// cuenta): su certificado se activa con la firma de esa persona, sin
  /// solicitud propia.
  bool get _isCompany {
    final taxId = ref.watch(invoicingAccountProvider)?.taxId;
    return taxId != null &&
        isCompanyRif(taxId) &&
        ref.watch(sessionLinksProvider).origin?.rif != null;
  }

  Future<void> _activateCompany() async {
    if (_activating) return;
    setState(() {
      _activating = true;
      _syncFailure = null;
    });
    final result = await ref
        .read(certificateRequestRepositoryProvider)
        .activateCompany();
    if (!mounted) return;
    setState(() => _activating = false);
    switch (result) {
      case Error(:final failure):
        setState(() => _syncFailure = failure);
      case Success():
        await _sync();
    }
  }

  Future<void> _revoke() async {
    setState(() {
      _syncFailure = null;
      _revocationWarning = null;
    });
    final CertificateEnrollment enrollment;
    try {
      enrollment = await ref.read(certificateEnrollmentProvider.future);
    } on Object catch (error) {
      if (mounted) setState(() => _syncFailure = failureOf(error));
      return;
    }
    if (!mounted) return;
    final result = await showCertificateRevocationSheet(
      context,
      flow: CertificateRevocationFlow(
        revoker: ref.read(certificateRevokerProvider),
        repository: ref.read(fiscalDocumentsRepositoryProvider),
      ),
      enrollment: enrollment,
    );
    if (!mounted || result == null) return;
    switch (result) {
      case Error(:final failure):
        setState(() => _syncFailure = failure);
      case Success(value: final attempt):
        if (attempt.failure case final failure?) {
          setState(
            () => _revocationWarning =
                'La revocación no llegó completa al ente certificador: '
                '${failure.message}',
          );
        }
        ref.invalidate(certificateEnrollmentProvider);
        await _sync();
    }
  }

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _syncFailure = null;
    });
    final failure = await ref.read(certificateModuleProvider.notifier).sync();
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _syncFailure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final module = ref.watch(certificateModuleProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: 'Certificado de facturación',
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: switch (module) {
                AsyncData(:final value) => _content(value),
                AsyncError(:final error) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    EmptyStateView(
                      icon: LucideIcons.cloudOff,
                      iconColor: AppColors.error,
                      title: 'No pudimos cargar tu certificado',
                      message: failureOf(error).message,
                    ),
                    AppButton.primary(
                      key: const Key('certificate_retry_button'),
                      label: 'Reintentar',
                      onPressed: () =>
                          ref.invalidate(certificateModuleProvider),
                    ),
                  ],
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(InvoicingModule module) {
    final status = module.certificateStatus;
    final checksLocalKey =
        status == CertificateStatus.active &&
        module.deviceCertificateStatus == CertificateStatus.active;
    final missingDeviceKey =
        checksLocalKey &&
        switch (ref.watch(deviceSigningKeyProvider)) {
          AsyncData(:final value) => value == null,
          _ => false,
        };
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        AppCard(
          showBorder: true,
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              StatusTag(
                key: const Key('certificate_status_tag'),
                label: _tagLabel(status),
                tone: _tone(status),
              ),
              Text(
                _title(status),
                key: const Key('certificate_status_title'),
                style: AppTypography.sectionTitle,
              ),
              ..._body(module, missingDeviceKey: missingDeviceKey),
            ],
          ),
        ),
        if (missingDeviceKey) ...[
          const SizedBox(height: AppSpacing.md),
          const InfoBanner.warning(
            key: Key('certificate_missing_device_key'),
            title: 'Falta la llave en este teléfono',
            message:
                'Si reinstalaste la app o cambiaste de teléfono, la llave '
                'privada se borra por seguridad. Para volver a firmar desde '
                'aquí, revoca el certificado y solicítalo de nuevo.',
          ),
        ],
        if (module.deviceCertificateStatus != null) ...[
          const SizedBox(height: AppSpacing.md),
          _ValidationCard(status: certificateValidationOf(module)),
        ],
        if (status == CertificateStatus.inProcess) ...[
          const SizedBox(height: AppSpacing.md),
          CertificateReviewSection(onChanged: () => unawaited(_sync())),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (_revocationWarning case final warning?) ...[
          InfoBanner.warning(
            key: const Key('certificate_revocation_partial'),
            message: warning,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_syncFailure case final failure?) ...[
          InfoBanner.error(
            key: const Key('certificate_sync_error'),
            message: failure.message,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        ..._actions(status),
        // Revocar solo tiene sentido con un certificado activo.
        if (status == CertificateStatus.active) ...[
          const SizedBox(height: AppSpacing.xl),
          if (ref.watch(certificateRevokerProvider).isAvailable)
            AppButton.secondary(
              key: const Key('certificate_revoke_button'),
              label: 'Revocar certificado',
              icon: LucideIcons.ban,
              onPressed: _syncing ? null : () => unawaited(_revoke()),
            )
          else ...[
            const AppButton.secondary(
              key: Key('certificate_revoke_button'),
              label: 'Revocar certificado',
              icon: LucideIcons.ban,
              onPressed: null,
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Disponible próximamente',
              key: Key('certificate_revoke_hint'),
              textAlign: TextAlign.center,
              style: AppTypography.cardDescription,
            ),
          ],
        ],
      ],
    );
  }

  List<Widget> _body(
    InvoicingModule module, {
    required bool missingDeviceKey,
  }) {
    switch (module.certificateStatus) {
      case CertificateStatus.inProcess:
        return const [
          Text(
            'El ente certificador está revisando tu solicitud. Cuando '
            'termine, toca «Actualizar estado» para ver el resultado.',
            style: AppTypography.paragraph,
          ),
        ];
      case CertificateStatus.active:
        final until = module.certificateValidUntil;
        return [
          Text(
            switch ((missingDeviceKey, module.deviceCertificateStatus)) {
              (true, _) =>
                'Tu certificado está activo en tu cuenta, pero este teléfono '
                    'no tiene la llave para firmar.',
              // Con el certificado del telefono no se escribe ninguna clave:
              // cada firma se confirma aqui (11/12, como la web).
              (false, CertificateStatus.active) =>
                'Ya puedes firmar facturas, notas y comprobantes. Cada firma '
                    'la confirmas en este teléfono; los documentos del '
                    'portal, escaneando su código QR.',
              _ => 'Ya puedes firmar facturas, notas y comprobantes.',
            },
            style: AppTypography.paragraph,
          ),
          if (module.certificateSerial case final serial?)
            Text(
              'Serie: $serial',
              key: const Key('certificate_serial'),
              style: AppTypography.paragraph,
            ),
          if (until != null)
            Text(
              'Válido hasta: ${formatShortDate(until)}',
              key: const Key('certificate_valid_until'),
              style: AppTypography.paragraph,
            ),
        ];
      case CertificateStatus.revocationRequested:
        return const [
          Text(
            'Pediste revocar tu certificado. El ente certificador está '
            'procesando la revocación: mientras tanto no puedes firmar.',
            key: Key('certificate_revocation_note'),
            style: AppTypography.paragraph,
          ),
        ];
      case CertificateStatus.rejected:
        return const [
          Text(
            'El ente certificador rechazó la solicitud. Puedes pedirla de '
            'nuevo.',
            key: Key('certificate_rejected_note'),
            style: AppTypography.paragraph,
          ),
          _AskFromWeb(),
        ];
      case CertificateStatus.none ||
          CertificateStatus.expired ||
          CertificateStatus.revoked ||
          CertificateStatus.unknown:
        if (_isCompany) {
          return const [
            Text(
              'La empresa usa un solo certificado de facturación '
              'electrónica. Lo activas con tu firma personal y, desde ese '
              'momento, cada persona autorizada firma con su propio '
              'certificado.',
              key: Key('certificate_company_note'),
              style: AppTypography.paragraph,
            ),
          ];
        }
        return const [_AskFromWeb()];
    }
  }

  List<Widget> _actions(CertificateStatus status) => switch (status) {
    CertificateStatus.inProcess || CertificateStatus.revocationRequested => [
      AppButton.primary(
        key: const Key('certificate_sync_button'),
        label: 'Actualizar estado',
        icon: LucideIcons.refreshCw,
        isLoading: _syncing,
        onPressed: _syncing ? null : _sync,
      ),
    ],
    CertificateStatus.active => const [],
    _ when _isCompany => [
      AppButton.primary(
        key: const Key('certificate_company_activate_button'),
        label: 'Activar certificado de facturación electrónica',
        icon: LucideIcons.shieldCheck,
        isLoading: _activating,
        onPressed: _activating ? null : _activateCompany,
      ),
    ],
    _ => [
      AppButton.primary(
        key: const Key('certificate_request_button'),
        label: 'Solicitar el certificado',
        icon: LucideIcons.shieldCheck,
        onPressed: widget.onRequest,
      ),
    ],
  };

  static String _title(CertificateStatus status) => switch (status) {
    CertificateStatus.none => 'Aún no tienes certificado',
    CertificateStatus.inProcess => 'Tu solicitud está en revisión',
    CertificateStatus.active => 'Tu certificado está activo',
    CertificateStatus.rejected => 'Tu solicitud fue rechazada',
    CertificateStatus.expired => 'Tu certificado venció',
    CertificateStatus.revoked => 'Tu certificado fue revocado',
    CertificateStatus.revocationRequested => 'La revocación está en curso',
    CertificateStatus.unknown => 'No reconocemos el estado de tu certificado',
  };

  static String _tagLabel(CertificateStatus status) =>
      certificateStatusLabel(status);

  static StatusTone _tone(CertificateStatus status) => switch (status) {
    CertificateStatus.active => StatusTone.success,
    CertificateStatus.inProcess ||
    CertificateStatus.revocationRequested => StatusTone.warning,
    CertificateStatus.rejected ||
    CertificateStatus.expired ||
    CertificateStatus.revoked => StatusTone.error,
    CertificateStatus.none || CertificateStatus.unknown => StatusTone.neutral,
  };
}

/// El estado de la validacion del certificado, como lo ve la persona: uno
/// solo para los dos registros (el del servidor y el del telefono). El del
/// servidor no se muestra aparte: esa solicitud corre por detras (pedido del
/// 26/11/2026).
///
/// - Si alguno quedo rechazado, vencido, revocado o con revocacion en curso,
///   manda ese (primero el del servidor).
/// - Activo solo si los dos estan activos.
/// - Sin certificado si ninguno existe; en cualquier otro caso, en revision.
CertificateStatus certificateValidationStatus({
  required CertificateStatus server,
  required CertificateStatus device,
}) {
  const stops = {
    CertificateStatus.rejected,
    CertificateStatus.expired,
    CertificateStatus.revoked,
    CertificateStatus.revocationRequested,
  };
  for (final status in [server, device]) {
    if (stops.contains(status)) return status;
  }
  if (server == CertificateStatus.active &&
      device == CertificateStatus.active) {
    return CertificateStatus.active;
  }
  if (server == CertificateStatus.none && device == CertificateStatus.none) {
    return CertificateStatus.none;
  }
  return CertificateStatus.inProcess;
}

/// El estado de la validacion del certificado de [module]: el conjunto de
/// los dos registros si el alta tiene certificado del telefono; si no, el
/// del modulo.
CertificateStatus certificateValidationOf(InvoicingModule module) {
  final device = module.deviceCertificateStatus;
  if (device == null) return module.certificateStatus;
  return certificateValidationStatus(
    server: module.serverCertificateStatus ?? module.certificateStatus,
    device: device,
  );
}

/// La etiqueta corta de un estado del certificado, la misma en esta pantalla
/// y en el acceso «Certificado» del inicio de facturacion.
String certificateStatusLabel(CertificateStatus status) => switch (status) {
  CertificateStatus.none => 'Sin certificado',
  CertificateStatus.inProcess => 'En revisión',
  CertificateStatus.active => 'Activo',
  CertificateStatus.rejected => 'Rechazado',
  CertificateStatus.expired => 'Vencido',
  CertificateStatus.revoked => 'Revocado',
  CertificateStatus.revocationRequested => 'Revocación en curso',
  CertificateStatus.unknown => 'Sin definir',
};

/// Una sola fila con [certificateValidationStatus].
class _ValidationCard extends StatelessWidget {
  const _ValidationCard({required this.status});

  final CertificateStatus status;

  @override
  Widget build(BuildContext context) => AppCard(
    showBorder: true,
    showShadow: false,
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Estado de la validación del certificado',
          style: AppTypography.paragraph,
        ),
        StatusTag(
          key: const Key('certificate_validation_tag'),
          label: _InvoicingCertificateScreenState._tagLabel(status),
          tone: _InvoicingCertificateScreenState._tone(status),
        ),
      ],
    ),
  );
}

/// Como pedir el certificado: aqui mismo, con la cedula y una clave.
class _AskFromWeb extends StatelessWidget {
  const _AskFromWeb();

  @override
  Widget build(BuildContext context) => const Text(
    'Pídelo aquí con la foto de tu cédula y una clave para tu '
    'certificado.',
    key: Key('certificate_ask_from_web'),
    style: AppTypography.paragraph,
  );
}
