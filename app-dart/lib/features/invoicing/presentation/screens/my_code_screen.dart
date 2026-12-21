import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/invoicing/domain/invoice_qr.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

/// Mi codigo para facturas: el QR propio para que me facturen.
///
/// Muestra el RIF de la cuenta de facturacion como QR (`SENIAT:RIF:<RIF>`),
/// con el nombre y el RIF debajo. No consulta nada: el codigo solo lleva el
/// RIF y se arma en el telefono. Quien tiene empresas vinculadas puede
/// elegir de cual mostrar el codigo con «Cambiar»; la lista sale de lo que la
/// sesion ya sabe (`sessionLinksProvider`) y elegir aqui **no** cambia el
/// perfil activo.
///
/// No navega: [onBack] vuelve y el router decide el resto.
class MyCodeScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const MyCodeScreen({super.key, this.onBack});

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  @override
  ConsumerState<MyCodeScreen> createState() => _MyCodeScreenState();
}

/// Un codigo que se puede mostrar: RIF sin guiones y nombre.
typedef _CodeOption = ({String rif, String name, bool personal});

class _MyCodeScreenState extends ConsumerState<MyCodeScreen> {
  /// RIF elegido con «Cambiar»; `null` mientras vale la cuenta activa.
  String? _pickedRif;

  /// Los codigos disponibles, con la cuenta activa siempre incluida.
  List<_CodeOption> _options(InvoicingAccount account) {
    final links = ref.watch(sessionLinksProvider);
    final identity = ref.watch(sessionTaxpayerProvider);
    final origin = links.origin;
    final options = <_CodeOption>[];

    void add(String? rif, String? name, {required bool personal}) {
      if (rif == null || rif.isEmpty) return;
      final raw = rawRif(rif);
      if (options.any((option) => option.rif == raw)) return;
      final label = name == null || name.isEmpty ? formatRif(raw) : name;
      options.add((rif: raw, name: label, personal: personal));
    }

    // La persona: el origen de un cambio de perfil, o la propia sesion si
    // entro como persona natural.
    if (origin != null) {
      add(origin.rif, origin.displayName, personal: !origin.isLegalEntity);
    } else if (identity != null && !identity.isLegalEntity) {
      add(identity.rif, identity.displayName, personal: true);
    }
    for (final company in links.companies) {
      add(company.rif, company.legalName, personal: false);
    }
    // La cuenta activa siempre esta en la lista.
    add(
      account.taxId,
      links.nameOf(account.taxId) ?? account.name,
      personal: identity != null && !identity.isLegalEntity,
    );
    return options;
  }

  Future<void> _choose(List<_CodeOption> options, String current) async {
    final picked = await showAppBottomSheet<String>(
      context,
      title: '¿Qué código quieres mostrar?',
      child: _ChooserBody(options: options, current: current),
    );
    if (picked != null && mounted) setState(() => _pickedRif = picked);
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(invoicingAccountProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: 'Mi código para facturas',
            subtitle: 'Muéstralo cuando te vayan a facturar.',
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: account == null
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: const [
                        EmptyStateView(
                          icon: LucideIcons.cloudOff,
                          iconColor: AppColors.error,
                          title: 'No pudimos mostrar tu código',
                          message: unknownTaxIdMessage,
                        ),
                      ],
                    )
                  : _content(account),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(InvoicingAccount account) {
    final options = _options(account);
    final rif = _pickedRif ?? account.taxId;
    final chosen = options.firstWhere(
      (option) => option.rif == rif,
      orElse: () => options.firstWhere((o) => o.rif == account.taxId),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        if (options.length > 1) ...[
          _ChangeCard(
            option: chosen,
            onTap: () => _choose(options, chosen.rif),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _CodeCard(option: chosen),
        const SizedBox(height: AppSpacing.lg),
        const GroupedList(
          rows: [
            ListRow(
              icon: LucideIcons.sun,
              tone: IconTone.neutral,
              title: 'Sube el brillo si cuesta leerlo',
              description: 'Así el lector lo toma al instante.',
            ),
            ListRow(
              icon: LucideIcons.lock,
              tone: IconTone.neutral,
              title: 'Solo lleva el RIF',
              description: 'No da acceso a tu cuenta.',
            ),
          ],
        ),
      ],
    );
  }
}

/// La tarjeta blanca con el QR, el nombre y el RIF.
class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.option});

  final _CodeOption option;

  /// Lado maximo del QR.
  static const _maxQr = 232.0;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showBorder: true,
      showShadow: false,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => VerificationQr(
              key: const Key('my_code_qr'),
              data: invoiceQrCode(option.rif),
              semanticLabel: 'Código QR para facturas',
              size: math.min(_maxQr, constraints.maxWidth),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            option.name,
            key: const Key('my_code_name'),
            textAlign: TextAlign.center,
            style: AppTypography.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'RIF ${option.rif}',
            key: const Key('my_code_rif'),
            textAlign: TextAlign.center,
            style: AppTypography.optionTitle.copyWith(
              color: AppColors.brand700,
            ),
          ),
        ],
      ),
    );
  }
}

/// «Cambiar»: de quien es el codigo que se muestra.
class _ChangeCard extends StatelessWidget {
  const _ChangeCard({required this.option, required this.onTap});

  final _CodeOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('my_code_change'),
      showBorder: true,
      showShadow: false,
      onTap: onTap,
      child: Row(
        children: [
          IconTile(
            icon: option.personal ? LucideIcons.user : LucideIcons.building2,
            size: AppSizes.iconTile,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.personal ? 'Persona natural' : 'Empresa',
                  style: AppTypography.cardDescription,
                ),
                Text(option.name, style: AppTypography.cardTitle),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cambiar',
                style: AppTypography.link.copyWith(
                  color: AppColors.brand700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              const AppIcon(
                LucideIcons.chevronDown,
                size: 16,
                color: AppColors.brand700,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// El cuerpo de la hoja: las opciones, agrupadas en persona y empresas.
class _ChooserBody extends StatelessWidget {
  const _ChooserBody({required this.options, required this.current});

  final List<_CodeOption> options;
  final String current;

  @override
  Widget build(BuildContext context) {
    final personal = options.where((option) => option.personal).toList();
    final companies = options.where((option) => !option.personal).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.xs,
        AppSpacing.screenHorizontal,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          if (personal.isNotEmpty) _group(context, 'Persona natural', personal),
          if (companies.isNotEmpty) _group(context, 'Tus empresas', companies),
        ],
      ),
    );
  }

  Widget _group(BuildContext context, String label, List<_CodeOption> group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text(
          label,
          style: AppTypography.fieldLabel.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        for (final option in group)
          ChoiceRadioCard(
            key: Key('my_code_option_${option.rif}'),
            title: option.name,
            description: 'RIF ${option.rif}',
            selected: option.rif == current,
            onTap: () => Navigator.of(context).pop(option.rif),
          ),
      ],
    );
  }
}
