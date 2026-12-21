import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/featured_card.dart';
import 'package:seniat/core/widgets/header_round_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/quick_access_grid.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_home.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_logic.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_access_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoicing_certificate_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_row.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_search_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_access_views.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/issued_indicators_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/month_summary_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';

/// Pestañas de la lista de documentos.
enum DocumentTab {
  /// Facturas y notas que emitio el contribuyente.
  issued,

  /// Las que recibio de un proveedor.
  received,

  /// Proformas emitidas.
  proformas,
}

/// Inicio de la facturacion: «Tus facturas».
///
/// Resumen del mes, la llamada a facturar con QR, los accesos y la lista de
/// documentos (emitidos, recibidos y proformas) con buscador. Es una ruta
/// empujada, sin barra inferior: el contenido deja libre la barra de
/// navegacion del sistema.
///
/// No navega: cada destino es un callback y el router decide a donde va.
class InvoicingScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const InvoicingScreen({
    super.key,
    this.initialTab = DocumentTab.issued,
    this.onBack,
    this.onNewInvoice,
    this.onNewProforma,
    this.onQrInvoice,
    this.onBooks,
    this.onCertificate,
    this.onMyCode,
    this.onCatalog,
    this.onCustomization,
    this.onDocument,
    this.onWithholdings,
    this.onDispatches,
    this.onDpp,
    this.onIslrReturn,
    this.now = DateTime.now,
  });

  /// La pestaña de documentos con la que abre.
  final DocumentTab initialTab;

  /// Volver. Sin callback no hay flecha.
  final VoidCallback? onBack;

  /// «Factura» y el «+» del encabezado.
  final VoidCallback? onNewInvoice;

  /// «Proforma».
  final VoidCallback? onNewProforma;

  /// «Facturar con QR».
  final VoidCallback? onQrInvoice;

  /// «Libros».
  final VoidCallback? onBooks;

  /// «Certificado» y el boton del aviso del certificado.
  final VoidCallback? onCertificate;

  /// «Mi código».
  final VoidCallback? onMyCode;

  /// «Mi catálogo».
  final VoidCallback? onCatalog;

  /// «Personalización»: el logo de los documentos (11/12).
  final VoidCallback? onCustomization;

  /// Abre un documento, con su id.
  final ValueChanged<String>? onDocument;

  /// «Retenciones por emitir»: los comprobantes pendientes del agente.
  final VoidCallback? onWithholdings;

  /// Ordenes de entrega y guias de despacho (11/12).
  final VoidCallback? onDispatches;

  /// «Aporte DPP» (forma 99019). Sin callback, el acceso no se dibuja: el
  /// router lo pasa solo si el core ofrece la declaracion.
  final VoidCallback? onDpp;

  /// «Renta (ISLR)»: declaracion definitiva y estimada. Sin callback, el
  /// acceso no se dibuja: el router lo pasa solo si el core la ofrece.
  final VoidCallback? onIslrReturn;

  /// El reloj: decide cual es «el mes en curso». Los tests lo fijan.
  final DateTime Function() now;

  /// Cuantos documentos se muestran antes de «Ver más».
  static const pageSize = 15;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(invoicingHomeProvider);
    final data = home.asData?.value;
    // Solo el nombre: un cambio de otro campo de la identidad o del perfil
    // no redibuja la pantalla.
    final identityName = ref.watch(
      sessionTaxpayerProvider.select((identity) => identity?.displayName),
    );
    final profileLabel = ref.watch(
      activeProfileProvider.select(profileContextLabel),
    );
    final holder = (data?.holderName.isNotEmpty ?? false)
        ? data!.holderName
        : (identityName ?? profileLabel);

    final access = ref.watch(invoicingAccessProvider).asData?.value;
    final limited = access != null && access.isLimited;
    final mayCreate = ref.watch(
      invoicingCanProvider(InvoicingPermission.createInvoices),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: holder,
            onBack: onBack,
            // El «+» lleva a la factura nueva; solo si el modulo deja emitir
            // y el rol de la persona incluye crear facturas.
            trailing: (data?.module.canIssue ?? false) && mayCreate && !limited
                ? HeaderRoundButton(
                    icon: LucideIcons.plus,
                    label: 'Nueva factura',
                    onPressed: () => onNewInvoice?.call(),
                  )
                : null,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: switch (home) {
                // Acceso en espera o rechazado: solo se explica (modo
                // limitado de la web), sin tocar nada de la facturacion.
                _ when access != null && limited => InvoicingLimitedAccessView(
                  access: access,
                  onRequestAgain: ref
                      .read(invoicingAccessProvider.notifier)
                      .requestAgain,
                  onReload: ref.read(invoicingAccessProvider.notifier).reload,
                ),
                AsyncData(:final value) => _content(context, ref, value),
                AsyncError(:final error) => _ErrorView(
                  failure: failureOf(error),
                ),
                _ => const InvoicingHomeSkeleton(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, InvoicingHome home) {
    final module = home.module;
    // Lo que el rol de la persona incluye (UX; el core valida de todos
    // modos). Sin dato del acceso, nada se restringe.
    final mayView = ref.watch(
      invoicingCanProvider(InvoicingPermission.viewInvoices),
    );
    final mayCreate = ref.watch(
      invoicingCanProvider(InvoicingPermission.createInvoices),
    );
    final mayWithhold = ref.watch(
      invoicingCanProvider(InvoicingPermission.generateWithholdings),
    );
    final mayCertificate = ref.watch(
      invoicingCanProvider(InvoicingPermission.manageCertificate),
    );
    final roleLabel = invoicingRoleLabel(
      ref.watch(invoicingAccessProvider).asData?.value?.roleCode,
    );
    final canIssue = module.canIssue && mayCreate;
    final checksLocalKey =
        module.certificateStatus == CertificateStatus.active &&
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
        const Text('Tus facturas', style: AppTypography.taskTitle),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          roleLabel == null
              ? 'RIF ${home.taxId}'
              : 'RIF ${home.taxId} · $roleLabel',
          key: const Key('invoicing_role_line'),
          style: AppTypography.tabSubtitle,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (module.certificateStatus != CertificateStatus.active &&
            mayCertificate) ...[
          _CertificateBanner(
            inProcess: module.certificateStatus == CertificateStatus.inProcess,
            onPressed: onCertificate,
          ),
          const SizedBox(height: AppSpacing.lg),
        ] else if (missingDeviceKey && mayCertificate) ...[
          _MissingDeviceKeyBanner(onPressed: onCertificate),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (mayView) ...[
          MonthSummaryCard(summary: summarizeMonth(home.issued, now())),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (pendingWithholdingCount(home.withholding) case final pending
            when pending > 0 && mayWithhold) ...[
          InfoBanner.warning(
            key: const Key('invoicing_withholdings_banner'),
            title: pending == 1
                ? 'Tienes 1 retención por emitir'
                : 'Tienes $pending retenciones por emitir',
            message:
                'Como agente de retención, emite el comprobante de los '
                'documentos que recibiste con IVA.',
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(
            key: const Key('invoicing_withholdings_button'),
            label: 'Ver retenciones pendientes',
            icon: LucideIcons.receipt,
            onPressed: onWithholdings,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (canIssue) ...[
          // 07/12: la tarjeta grande abre la factura nueva con el icono del
          // acceso «Factura»; «Facturar con QR» paso a ese acceso chico.
          FeaturedCard(
            semanticLabel: 'Facturar',
            onTap: onNewInvoice,
            arrow: LucideIcons.chevronRight,
            leading: const AppIconBadge(
              icon: LucideIcons.filePlus2,
              background: AppColors.brand50,
              foreground: AppColors.brand700,
            ),
            title: Text(
              'Facturar',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: const Text(
              'Escribe la Cédula o el RIF de tu cliente.',
              style: AppTypography.cardDescription,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        QuickAccessGrid(
          compact: true,
          // Orden pedido el 26/11/2026: Certificado, Mi catalogo, Mi codigo,
          // Proforma, Factura y Libros; despues, Personalizacion (11/12). El certificado muestra su estado para
          // no tener que entrar a verlo.
          items: [
            QuickAccessItem(
              icon: LucideIcons.shieldCheck,
              title: 'Certificado',
              hint: !mayCertificate
                  ? 'Sin permiso'
                  : missingDeviceKey
                  ? 'Sin llave aquí'
                  : certificateStatusLabel(certificateValidationOf(module)),
              onTap: mayCertificate ? onCertificate : null,
            ),
            // No depende del modulo: el catalogo se arma aunque no se pueda
            // emitir.
            QuickAccessItem(
              icon: LucideIcons.store,
              title: 'Mi catálogo',
              hint: mayView ? null : 'Sin permiso',
              onTap: mayView ? onCatalog : null,
            ),
            // Mi codigo no depende del modulo ni del backend.
            QuickAccessItem(
              icon: LucideIcons.qrCode,
              title: 'Mi código',
              onTap: onMyCode,
            ),
            // Proforma abre el asistente y «Con QR» el lector cuando el modulo
            // deja emitir.
            QuickAccessItem(
              icon: LucideIcons.fileText,
              title: 'Proforma',
              hint: mayCreate ? null : 'Sin permiso',
              onTap: canIssue ? onNewProforma : null,
            ),
            QuickAccessItem(
              icon: LucideIcons.scanLine,
              title: 'Con QR',
              hint: mayCreate ? null : 'Sin permiso',
              onTap: canIssue ? onQrInvoice : null,
            ),
            QuickAccessItem(
              icon: LucideIcons.bookOpen,
              title: 'Libros',
              hint: mayView ? null : 'Sin permiso',
              onTap:
                  mayView && module.actions.contains(InvoicingAction.viewIssued)
                  ? onBooks
                  : null,
            ),
            // El logo de los documentos (11/12); se carga sin certificado.
            QuickAccessItem(
              icon: LucideIcons.palette,
              title: 'Personalización',
              onTap: onCustomization,
            ),
            // Ordenes de entrega y guias (11/12): se firman con el
            // certificado, como las facturas.
            QuickAccessItem(
              icon: LucideIcons.navigation,
              title: 'Despachos',
              hint: mayCreate ? null : 'Sin permiso',
              onTap: canIssue ? onDispatches : null,
            ),
            // El aporte DPP no es de facturacion pero se declara aqui: lo
            // ofrece el core solo a quien lo debe.
            if (onDpp != null)
              QuickAccessItem(
                icon: LucideIcons.landmark,
                title: 'Aporte DPP',
                onTap: onDpp,
              ),
            if (onIslrReturn != null)
              QuickAccessItem(
                icon: LucideIcons.fileText,
                title: 'Renta (ISLR)',
                onTap: onIslrReturn,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        if (mayView)
          InvoicingDocumentsSection(
            home: home,
            initialTab: initialTab,
            onDocument: onDocument,
            onNewInvoice: canIssue ? onNewInvoice : null,
            onNewProforma: canIssue ? onNewProforma : null,
          )
        else
          InfoBanner.info(
            key: const Key('invoicing_documents_hidden'),
            message: missingPermissionMessage(
              InvoicingPermission.viewInvoices,
            ),
          ),
      ],
    );
  }
}

/// La lista de documentos del inicio: las pestañas, el buscador, las filas
/// y «Ver más».
///
/// Tiene su propio estado (pestaña, texto buscado, cuantos se ven) para que
/// cada tecla del buscador redibuje solo esta parte y no el resumen, los
/// accesos ni el encabezado de la pantalla.
class InvoicingDocumentsSection extends StatefulWidget {
  /// Crea la seccion.
  const InvoicingDocumentsSection({
    required this.home,
    super.key,
    this.initialTab = DocumentTab.issued,
    this.pageSize = InvoicingScreen.pageSize,
    this.onDocument,
    this.onNewInvoice,
    this.onNewProforma,
  });

  /// El inicio: documentos, retenciones y si el modulo deja emitir.
  final InvoicingHome home;

  /// La pestaña elegida al abrir.
  final DocumentTab initialTab;

  /// Cuantos documentos se muestran por pagina.
  final int pageSize;

  /// Abre un documento, con su id.
  final ValueChanged<String>? onDocument;

  /// «Emitir factura» de la lista vacia.
  final VoidCallback? onNewInvoice;

  /// «Nueva proforma» de la lista vacia.
  final VoidCallback? onNewProforma;

  @override
  State<InvoicingDocumentsSection> createState() =>
      _InvoicingDocumentsSectionState();
}

class _InvoicingDocumentsSectionState extends State<InvoicingDocumentsSection> {
  final _search = TextEditingController();
  late DocumentTab _tab = widget.initialTab;
  late int _shown = widget.pageSize;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _selectTab(DocumentTab tab) => setState(() {
    _tab = tab;
    _search.clear();
    _shown = widget.pageSize;
  });

  void _clearSearch() => setState(() {
    _search.clear();
    _shown = widget.pageSize;
  });

  @override
  Widget build(BuildContext context) {
    final home = widget.home;
    final canIssue = home.module.canIssue;
    final received = _tab == DocumentTab.received;
    final base = switch (_tab) {
      DocumentTab.issued => home.issued,
      DocumentTab.received => home.received,
      DocumentTab.proformas => home.proformas,
    };
    final list = filterDocuments(base, _search.text, received: received);
    final visible = list.take(_shown).toList();
    final remaining = list.length - visible.length;
    final searching = _search.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            const Text('Documentos', style: AppTypography.tabSectionTitle),
            Text(
              countLabel(list.length),
              style: AppTypography.cardDescription.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedChoice<DocumentTab>(
          options: const [
            (DocumentTab.issued, 'Emitidas'),
            (DocumentTab.received, 'Recibidas'),
            (DocumentTab.proformas, 'Proformas'),
          ],
          selected: _tab,
          onSelected: _selectTab,
          keyOf: (tab) => 'invoicing_tab_${tab.name}',
        ),
        const SizedBox(height: AppSpacing.sm),
        DocumentSearchField(
          controller: _search,
          onChanged: (_) => setState(() => _shown = widget.pageSize),
        ),
        const SizedBox(height: AppSpacing.sm),
        // Los indicadores de la web (11/12), solo en lo emitido.
        if (_tab == DocumentTab.issued) ...[
          IssuedIndicatorsCard(
            key: const Key('issued_indicators'),
            indicators: issuedIndicators(
              home.issued,
              home.proformas,
              query: _search.text,
            ),
            searching: searching,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (list.isEmpty)
          _EmptyList(
            tab: _tab,
            searching: searching,
            canIssue: canIssue,
            onClearSearch: _clearSearch,
            onNewInvoice: widget.onNewInvoice,
            onNewProforma: widget.onNewProforma,
          )
        else ...[
          AppCard(
            padding: EdgeInsets.zero,
            showBorder: true,
            showShadow: false,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.neutral100,
                      ),
                    DocumentRow(
                      key: Key('document_row_${visible[i].id}'),
                      document: visible[i],
                      received: received,
                      withholding: withholdingTagFor(
                        visible[i],
                        home.withholding,
                        received: received,
                      ),
                      onTap: () => widget.onDocument?.call(visible[i].id),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (remaining > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            ShowMoreButton(
              key: const Key('invoicing_more_button'),
              remaining: remaining,
              pageSize: widget.pageSize,
              onPressed: () => setState(() => _shown += widget.pageSize),
            ),
          ],
        ],
      ],
    );
  }
}

/// Aviso de que el certificado no esta activo: en revision o por solicitar.
class _CertificateBanner extends StatelessWidget {
  const _CertificateBanner({required this.inProcess, required this.onPressed});

  final bool inProcess;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InfoBanner.info(
      key: const Key('invoicing_certificate_banner'),
      title: inProcess
          ? 'Tu certificado está en revisión'
          : 'Solicita tu certificado de facturación',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            inProcess
                ? 'Mientras lo aprueban, puedes guardar proformas sin firmar.'
                : 'Lo necesitas para firmar tus facturas.',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('invoicing_certificate_button'),
            label: inProcess ? 'Ver el estado' : 'Solicitar el certificado',
            size: AppButtonSize.sm,
            expanded: false,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

/// Aviso cuando el certificado esta activo en el servidor pero falta la llave
/// privada local en este telefono (reinstalacion o telefono nuevo).
class _MissingDeviceKeyBanner extends StatelessWidget {
  const _MissingDeviceKeyBanner({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InfoBanner.warning(
      key: const Key('invoicing_missing_device_key_banner'),
      title: 'Falta la llave en este teléfono',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tu certificado está activo, pero este teléfono no tiene la llave '
            'para firmar. Revócalo y solicítalo de nuevo desde aquí.',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('invoicing_missing_device_key_button'),
            label: 'Ver certificado',
            size: AppButtonSize.sm,
            expanded: false,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

/// La lista vacia: sin resultados de la busqueda, o sin documentos todavia.
class _EmptyList extends StatelessWidget {
  const _EmptyList({
    required this.tab,
    required this.searching,
    required this.canIssue,
    required this.onClearSearch,
    required this.onNewInvoice,
    required this.onNewProforma,
  });

  final DocumentTab tab;
  final bool searching;
  final bool canIssue;
  final VoidCallback onClearSearch;
  final VoidCallback? onNewInvoice;
  final VoidCallback? onNewProforma;

  @override
  Widget build(BuildContext context) {
    final title = searching
        ? 'Ningún documento coincide'
        : switch (tab) {
            DocumentTab.issued => 'Aún no has emitido facturas',
            DocumentTab.received => 'Aún no has recibido facturas',
            DocumentTab.proformas => 'Aún no tienes proformas',
          };
    final action = searching
        ? AppButton.secondary(
            key: const Key('invoicing_clear_search_button'),
            label: 'Borrar la búsqueda',
            size: AppButtonSize.sm,
            expanded: false,
            onPressed: onClearSearch,
          )
        : switch (tab) {
            DocumentTab.issued when canIssue => AppButton.primary(
              key: const Key('invoicing_empty_action'),
              label: 'Emitir factura',
              size: AppButtonSize.sm,
              expanded: false,
              onPressed: onNewInvoice,
            ),
            DocumentTab.proformas when canIssue => AppButton.primary(
              key: const Key('invoicing_empty_action'),
              label: 'Nueva proforma',
              size: AppButtonSize.sm,
              expanded: false,
              onPressed: onNewProforma,
            ),
            _ => null,
          };
    return AppCard(
      showBorder: true,
      showShadow: false,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          EmptyStateView(
            icon: tab == DocumentTab.received
                ? LucideIcons.inbox
                : LucideIcons.receipt,
            iconColor: AppColors.textSecondary,
            title: title,
            message: '',
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: action,
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends ConsumerWidget {
  const _ErrorView({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: 'No pudimos cargar tus facturas',
          message: failure.message,
        ),
        AppButton.primary(
          key: const Key('invoicing_retry_button'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(invoicingHomeProvider),
        ),
      ],
    );
  }
}
