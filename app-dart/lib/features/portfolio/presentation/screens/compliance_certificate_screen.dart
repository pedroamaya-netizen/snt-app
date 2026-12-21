import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/documents/document_pdf.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_actions.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';

const _number = 'CC-2026-007731';
const _verifyUrl =
    'https://declaraciones.seniat.gob.ve/verificar?cert=$_number';

String _date(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

/// Certificado de cumplimiento: el `CertificadoQr` del prototipo v3, simulado.
///
/// La cartelera es de demostracion y ningun perfil llega al 100 %, asi que hoy
/// no se abre desde la app, igual que en el prototipo. Un enlace directo sin
/// el 100 % no muestra el certificado: un QR que acredita lo que no es cierto
/// es peor que una pantalla vacia.
class ComplianceCertificateScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const ComplianceCertificateScreen({super.key, this.onBack, this.today});

  /// Vuelve a Mi cartelera.
  final VoidCallback? onBack;

  /// Fecha de emision. Los tests la fijan.
  final DateTime? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(taxPortfolioProvider)) {
      AsyncData(:final value) when value.isFullyCompliant => _certificate(
        value,
      ),
      AsyncData() => _message(
        title: 'Tu cartelera aún no está completa',
        text: 'El certificado se genera con el 100 % de cumplimiento.',
        icon: LucideIcons.triangleAlert,
      ),
      AsyncError(:final error) => _message(
        title: 'No pudimos cargar tu certificado',
        text: failureOf(error).message,
        icon: LucideIcons.cloudOff,
      ),
      _ => InternalScaffold(
        title: 'Certificado de cumplimiento',
        onBack: onBack,
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
      ),
    };
  }

  Widget _message({
    required String title,
    required String text,
    required AppIconData icon,
  }) {
    return InternalScaffold(
      title: 'Certificado de cumplimiento',
      onBack: onBack,
      children: [
        EmptyStateView(
          icon: icon,
          iconColor: AppColors.textSecondary,
          title: title,
          message: text,
        ),
      ],
    );
  }

  Widget _certificate(TaxPortfolio portfolio) {
    final issued = today ?? DateTime.now();
    final validUntil = _date(
      DateTime(issued.year, issued.month + 3, issued.day),
    );
    final rows = <(String, String)>[
      ('Contribuyente', portfolio.ownerName),
      ('RIF', portfolio.ownerTaxId),
      ('Número', _number),
      ('Emitido', _date(issued)),
      ('Vigente hasta', validUntil),
    ];

    return InternalScaffold(
      title: 'Certificado de cumplimiento',
      subtitle: 'Cartelera fiscal completa y al día.',
      onBack: onBack,
      footer: Row(
        children: [
          Expanded(
            child: DownloadButton(
              doc: DocumentPdf(
                title: 'Certificado de cumplimiento',
                rif: portfolio.ownerTaxId,
                fileName: 'certificado-$_number',
                rows: rows,
                qrData: _verifyUrl,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: ShareButton(
              title: 'Certificado de cumplimiento',
              text: 'Certificado $_number de ${portfolio.ownerName}.',
            ),
          ),
        ],
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const VerificationQr(data: _verifyUrl, size: 200),
              const SizedBox(height: AppSpacing.sm),
              StatusTag(
                label: 'Vigente hasta el $validUntil',
                tone: StatusTone.success,
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Cualquier persona puede escanearlo para comprobar su '
                'vigencia.',
                textAlign: TextAlign.center,
                style: AppTypography.cardDescription,
              ),
            ],
          ),
        ),
        DataList(rows: rows),
      ],
    );
  }
}
