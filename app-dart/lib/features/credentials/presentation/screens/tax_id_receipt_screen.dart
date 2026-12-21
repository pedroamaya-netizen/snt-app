import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/brand_panel.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/credentials_notifier.dart';
import 'package:seniat/features/credentials/presentation/tax_id_receipt_pdf.dart';

/// Datos personales y RIF: el Comprobante de RIF del perfil activo.
///
/// El `MiRif` del prototipo v3: Actualizar RIF y Descargar arriba, la
/// credencial en el panel de marca, los datos fiscales, el domicilio, la
/// actividad y la nota de autenticidad. El titulo dice de quien es: "Datos de
/// la empresa y RIF" operando como empresa.
///
/// "Actualizar RIF" se deshabilita, con una nota, cuando el comprobante no es
/// del expediente propio: los endpoints de actualizacion solo escriben el de
/// quien inicio sesion.
///
/// "Descargar" arma el PDF en el telefono, con el formato del comprobante de
/// la web, y abre la hoja de compartir: el backend no genera el comprobante.
/// Ese PDF no cambia con el rediseño (lo cuida
/// `tax_id_receipt_frozen_test.dart`).
class TaxIdReceiptScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  ///
  /// Con [offlineReceipt], pinta el comprobante guardado en el telefono sin
  /// consultar la API ni mostrar «Actualizar RIF» (Vercel `rif-comprobante`).
  const TaxIdReceiptScreen({
    super.key,
    this.onBack,
    this.onUpdate,
    this.offlineReceipt,
    this.savedAt,
  });

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Abre el asistente. Devuelve `true` si se guardo algo, y entonces el
  /// comprobante se recarga.
  final Future<bool?> Function()? onUpdate;

  /// Comprobante guardado en el telefono (modo sin sesion ni senal).
  final TaxIdReceipt? offlineReceipt;

  /// Fecha en la que se guardo [offlineReceipt].
  final DateTime? savedAt;

  @override
  ConsumerState<TaxIdReceiptScreen> createState() => _TaxIdReceiptScreenState();
}

class _TaxIdReceiptScreenState extends ConsumerState<TaxIdReceiptScreen> {
  /// Hay un PDF en preparacion: el boton espera y un segundo toque no arma
  /// otro. Con la hoja de compartir ya abierta deja de esperar: la hoja es
  /// modal y no deja tocarlo, y en iPad un spinner al lado del popover parece
  /// trabajo pendiente.
  bool _preparing = false;

  Future<void> _update() async {
    final updated = await widget.onUpdate?.call();
    if (updated == true && mounted) {
      ref.invalidate(taxIdReceiptProvider);
    }
  }

  Future<void> _download(TaxIdReceipt receipt, Rect origin) async {
    // El segundo toque puede llegar antes de que el boton se redibuje
    // deshabilitado.
    if (_preparing) return;
    final shareService = ref.read(fileShareServiceProvider);
    setState(() => _preparing = true);
    try {
      final bytes = await buildTaxIdReceiptPdf(receipt);
      if (!mounted) return;
      setState(() => _preparing = false);
      await shareService.share(
        bytes: bytes,
        fileName: taxIdReceiptPdfFileName(receipt),
        mimeType: 'application/pdf',
        origin: origin,
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'features/credentials',
          context: ErrorDescription(
            'generando o compartiendo el PDF del comprobante de RIF',
          ),
        ),
      );
      if (mounted) {
        showAppToast(
          context,
          'No fue posible generar el PDF',
          text: 'Intenta de nuevo.',
          tone: AppToastTone.error,
        );
      }
    } finally {
      if (mounted && _preparing) setState(() => _preparing = false);
    }
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final offline = widget.offlineReceipt;
    final isPersonal = offline != null
        ? offline.kind == TaxIdReceiptKind.natural
        : ref.watch(activeProfileProvider) is PersonalProfile;
    final receipt = offline != null
        ? AsyncData(offline)
        : ref.watch(taxIdReceiptProvider);
    // Solo con datos: tras un error Riverpod 3 conserva el valor anterior, y
    // descargar ese comprobante viejo seria descargar algo que fallo.
    final loaded = switch (receipt) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return InternalScaffold(
      title: isPersonal
          ? 'Datos personales y RIF'
          : 'Datos de la empresa y RIF',
      onBack: widget.onBack,
      children: [
        if (offline != null && widget.savedAt != null)
          InfoBanner.info(
            key: const Key('tax_id_saved_banner'),
            message:
                'Guardado en este teléfono el ${_formatDate(widget.savedAt!)}',
          ),
        _ActionBar(
          showUpdate: offline == null,
          onUpdate:
              offline == null &&
                  loaded != null &&
                  loaded.canUpdate &&
                  widget.onUpdate != null
              ? () => unawaited(_update())
              : null,
          onDownload: loaded == null
              ? null
              : (origin) => unawaited(_download(loaded, origin)),
          preparing: _preparing,
        ),
        if (offline == null && loaded != null && !loaded.canUpdate)
          const InfoBanner.info(
            key: Key('tax_id_update_notice'),
            message:
                'La actualización de los datos de la empresa se realiza '
                'desde su propia cuenta.',
          ),
        ...switch (receipt) {
          AsyncLoading() => const [_LoadingView()],
          AsyncError(:final error) => [
            InfoBanner.error(
              title: 'No fue posible cargar la información del RIF',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    // El texto del diseno para lo comun, sin red; lo
                    // demas (un 403, un 5xx) dice lo que paso.
                    switch (failureOf(error)) {
                      NetworkFailure() =>
                        'Verifica tu conexión e intenta nuevamente.',
                      final failure => failure.message,
                    },
                    style: AppTypography.alertText.copyWith(
                      color: AppColors.errorText,
                    ),
                  ),
                  AppTextLink(
                    key: const Key('tax_id_retry_button'),
                    label: 'Reintentar',
                    icon: LucideIcons.refreshCw,
                    contentAlignment: Alignment.centerLeft,
                    onPressed: () => ref.invalidate(taxIdReceiptProvider),
                  ),
                ],
              ),
            ),
          ],
          AsyncData(:final value) => _content(value),
        },
      ],
    );
  }

  List<Widget> _content(TaxIdReceipt receipt) {
    final fields = _fields(receipt);
    return [
      _Credential(receipt: receipt),
      if (fields.isNotEmpty) DataList(rows: fields),
      if (receipt.printedAddress case final address?)
        TabSection(
          title: 'Domicilio fiscal',
          child: AppCard(
            child: Text(address, style: AppTypography.paragraph),
          ),
        ),
      if (receipt.economicActivity case final activity?)
        TabSection(
          title: 'Actividad económica principal (CIIU)',
          child: AppCard(
            child: Text(activity, style: AppTypography.paragraph),
          ),
        ),
      // No es la frase del PDF (`taxIdReceiptValidity`): en la pantalla
      // va la del diseno (INI-23); el PDF sigue igual al de la web.
      const InfoBanner.info(
        key: Key('tax_id_authenticity_note'),
        title: 'Nota de autenticidad',
        message:
            'Este comprobante es informativo. Su validez se verifica con el '
            'código QR o consultando el RIF en los servicios oficiales del '
            'SENIAT.',
      ),
    ];
  }

  /// Los datos fiscales del prototipo (`campos`), en su orden. Lo que el
  /// padron no tiene no aparece, ni su etiqueta.
  static List<(String, String)> _fields(TaxIdReceipt receipt) => [
    for (final (label, value) in [
      if (receipt.kind == TaxIdReceiptKind.natural) ...[
        ('Cédula de identidad', receipt.nationalId),
        ('Tipo de contribuyente', receipt.contributorType),
        ('Clase IVA', receipt.vatClass),
        ('Estado civil', receipt.maritalStatus),
        ('Fecha de nacimiento', receipt.birthDate),
        ('Nacionalidad', receipt.nationality),
      ] else ...[
        ('Tipo de sociedad', receipt.companyType),
        ('Registro mercantil', receipt.commercialRegistry),
        ('Fecha de registro', receipt.registryDate),
        ('Tipo de contribuyente', receipt.contributorType),
        ('Clase IVA', receipt.vatClass),
      ],
      ('Cierre fiscal', receipt.fiscalYearEnd),
      // Como «Unidad de adscripción» en el PDF: unidad / sede.
      ('Gerencia regional', taxIdReceiptAdscription(receipt)),
    ])
      if (value != null) (label, value),
  ];
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.onUpdate,
    required this.onDownload,
    required this.preparing,
    this.showUpdate = true,
  });

  final bool showUpdate;
  final VoidCallback? onUpdate;

  /// Recibe el rectangulo del boton, en coordenadas globales: en iPad la
  /// hoja de compartir sale de ahi.
  final ValueChanged<Rect>? onDownload;
  final bool preparing;

  @override
  Widget build(BuildContext context) {
    final onDownload = this.onDownload;
    final download = Builder(
      builder: (context) => AppButton.secondary(
        key: const Key('tax_id_download_button'),
        label: 'Descargar',
        icon: LucideIcons.download,
        isLoading: preparing,
        onPressed: onDownload == null
            ? null
            : () => onDownload(_globalRect(context)),
      ),
    );
    if (!showUpdate) return download;

    // Con tipografia grande los dos botones no entran lado a lado.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final update = AppButton.primary(
      key: const Key('tax_id_update_button'),
      label: 'Actualizar RIF',
      icon: LucideIcons.pencil,
      onPressed: onUpdate,
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          update,
          const SizedBox(height: AppSpacing.xs),
          download,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: update),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: download),
      ],
    );
  }
}

Rect _globalRect(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// La credencial del RIF en el panel de marca: RIF, titular, QR de
/// verificacion y los datos del comprobante.
class _Credential extends StatelessWidget {
  const _Credential({required this.receipt});

  final TaxIdReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final url = taxIdReceiptVerificationUrl(receipt);
    return BrandPanel(
      key: const Key('tax_id_credential'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Registro de Información Fiscal',
                        style: AppTypography.credentialEyebrow,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      // Un RIF no se parte: junto al QR, en un telefono
                      // normal, se achica para entrar en una linea.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          taxIdReceiptPrintedTaxId(receipt),
                          maxLines: 1,
                          softWrap: false,
                          style: AppTypography.credentialRif,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        receipt.holderName,
                        style: AppTypography.credentialHolder,
                      ),
                    ],
                  ),
                ),
                if (url != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: VerificationQr(
                        data: url,
                        semanticLabel:
                            'Código QR de verificación del comprobante',
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (receipt.issuedAt != null || receipt.receiptNumber != null) ...[
              const SizedBox(height: 20),
              const Divider(height: 1, color: AppColors.onDarkSurface),
              const SizedBox(height: 12),
              if (receipt.issuedAt case final issued?)
                Text(
                  'Comprobante de RIF, emitido el $issued',
                  style: AppTypography.credentialMeta,
                ),
              if (receipt.receiptNumber case final number?)
                Text('N.º $number', style: AppTypography.credentialMeta),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          SeniatLoader(width: 72),
          SizedBox(height: AppSpacing.sm),
          Text(
            'Cargando información del RIF',
            style: AppTypography.loadingTitle,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
