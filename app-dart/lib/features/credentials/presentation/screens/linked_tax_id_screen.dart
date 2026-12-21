import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/brand_panel.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/credentials/data/tax_id_receipt_codec.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/tax_id_receipt_pdf.dart';

/// Comprobante del RIF guardado en el telefono, ya decodificado.
final class SavedTaxIdReceipt {
  /// Crea la copia decodificada.
  const SavedTaxIdReceipt({required this.receipt, required this.savedAt});

  /// El comprobante.
  final TaxIdReceipt receipt;

  /// Cuando se guardo («Guardado en este teléfono el ...»).
  final DateTime savedAt;
}

/// Comprobante guardado del duenio de la vinculacion, o `null` (sin
/// vinculacion, sin guardar o ilegible).
final FutureProvider<SavedTaxIdReceipt?> savedRifProvider =
    FutureProvider.autoDispose<SavedTaxIdReceipt?>((ref) async {
      final record = await ref.watch(biometricCredentialStoreProvider).read();
      if (record == null) return null;
      final snapshot = await ref
          .watch(phoneLinkStoreProvider)
          .savedReceipt(record.username);
      final receipt = TaxIdReceiptCodec.fromJson(snapshot?.data);
      if (snapshot == null || receipt == null) return null;
      return SavedTaxIdReceipt(receipt: receipt, savedAt: snapshot.savedAt);
    });

/// Mi RIF desde el ingreso vinculado, sin sesion y sin senal (Vercel
/// `rif-escanear`): el QR grande, listo para que lo escaneen.
class LinkedTaxIdScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const LinkedTaxIdScreen({
    required this.onOpenReceipt,
    super.key,
    this.onBack,
  });

  /// Abre el comprobante completo en modo offline («Ver comprobante y datos»).
  final void Function(SavedTaxIdReceipt saved) onOpenReceipt;

  /// Vuelve al login.
  final VoidCallback? onBack;

  /// Formatea [value] en fecha local `dd/MM/yyyy`.
  static String formatSavedDate(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedRifProvider);
    return InternalScaffold(
      title: 'Mi RIF',
      onBack: onBack,
      children: switch (saved) {
        AsyncData(value: final value?) => _buildSaved(value),
        AsyncData() => const [
          EmptyStateView(
            icon: LucideIcons.qrCode,
            iconColor: AppColors.brand700,
            title: 'Sin RIF guardado',
            message:
                'Aún no hay un RIF guardado en este teléfono. Inicia sesión '
                'y actívalo en Perfil, en Seguridad.',
          ),
        ],
        _ => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
            child: Center(child: SeniatLoader()),
          ),
        ],
      },
    );
  }

  List<Widget> _buildSaved(SavedTaxIdReceipt value) {
    final url = taxIdReceiptVerificationUrl(value.receipt);
    final date = formatSavedDate(value.savedAt);
    return [
      BrandPanel(
        key: const Key('linked_rif_panel'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Registro de Información Fiscal',
                style: AppTypography.credentialEyebrow,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                taxIdReceiptPrintedTaxId(value.receipt),
                style: AppTypography.credentialRif,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                value.receipt.holderName,
                style: AppTypography.credentialHolder,
                textAlign: TextAlign.center,
              ),
              if (url != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: VerificationQr(data: url, size: 240),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      InfoBanner.info(
        key: const Key('linked_rif_saved_date'),
        message: 'Guardado en este teléfono el $date',
      ),
      AppButton.primary(
        key: const Key('linked_rif_open_receipt'),
        label: 'Ver comprobante y datos',
        onPressed: () => onOpenReceipt(value),
      ),
    ];
  }
}
