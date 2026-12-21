import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/company_session/company_session_unavailable.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/phone_mask_formatter.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_scaffold.dart';

/// Agregar una sucursal: el `NuevoEstablecimiento` del prototipo v3,
/// ajustado a `POST /api/taxpayers/companies/me/branches`.
///
/// Del diseño se quitaron el tipo, el nombre y el inicio de actividades
/// (Ezequiel, 2026-11-15): el endpoint registra siempre una sucursal
/// comercial y no guarda esos datos. La direccion va por partes con los
/// catalogos del padron —el mismo formulario del domicilio fiscal— en vez del
/// texto libre del diseño, porque el endpoint las exige todas.
///
/// Se registra directo en el padron, sin «Por verificar». Al terminar, la
/// lista de establecimientos se vuelve a pedir.
class NewBranchScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const NewBranchScreen({super.key, this.onBack, this.onDone});

  /// Vuelve a la lista sin agregar nada.
  final VoidCallback? onBack;

  /// Vuelve a la lista tras agregarla.
  final VoidCallback? onDone;

  /// Por que no se muestra el formulario: el alta pide
  /// `MANAGE_COMPANY_DATA` (T1).
  static const noPermissionMessage =
      'Tu cargo en la empresa no permite cambiar sus datos ni registrar '
      'sucursales.';

  /// Texto para una direccion incompleta.
  static const incompleteMessage =
      'Completa los datos obligatorios de la dirección.';

  @override
  ConsumerState<NewBranchScreen> createState() => _NewBranchScreenState();
}

class _NewBranchScreenState extends ConsumerState<NewBranchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();

  /// Lo ultimo que aviso el formulario. Sin `setState`: solo se lee al
  /// continuar.
  FiscalAddress _address = const FiscalAddress();

  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String get _phoneDigits => PhoneMaskFormatter.digitsOf(_phone.text);

  static String? _validatePhone(String? value) {
    final digits = PhoneMaskFormatter.digitsOf(value ?? '');
    if (digits.isEmpty || digits.length == 11) return null;
    return 'Escribe los 11 dígitos, por ejemplo 0241 123 4567.';
  }

  List<(String, String)> get _summary => [
    ('Tipo', 'Sucursal comercial'),
    ('Dirección', _address.oneLine),
    if (_address.reference.trim() case final reference
        when reference.isNotEmpty)
      ('Referencia', reference),
    if (_phoneDigits.isNotEmpty)
      ('Teléfono', PhoneMaskFormatter.mask(_phoneDigits)),
  ];

  Future<void> _continue() async {
    setState(() => _error = null);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || !_address.hasRequiredFields) {
      setState(() => _error = NewBranchScreen.incompleteMessage);
      return;
    }

    final confirmed = await showAppBottomSheet<bool>(
      context,
      title: 'Confirma la sucursal',
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.primary(
              key: const Key('branch_confirm'),
              label: 'Agregar',
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.secondary(
              key: const Key('branch_cancel'),
              label: 'Volver',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: DataList(rows: _summary),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final result = await ref
        .read(establishmentsRepositoryProvider)
        .addBranch(_address, phoneDigits: _phoneDigits);
    if (!mounted) return;
    switch (result) {
      case Success():
        ref.invalidate(establishmentsProvider);
        setState(() {
          _busy = false;
          _done = true;
        });
      case Error(:final failure):
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Falla cerrado: sin saber los permisos no se ofrece el alta. Mientras
    // cargan, la carga; despues, el formulario o el motivo.
    final session = ref.watch(companySessionProvider);
    final allowed = ref.watch(
      companyCanProvider(CompanyAction.manageCompanyData),
    );
    if (!_done && !allowed) {
      return CompanyScaffold(
        title: 'Agregar sucursal',
        onBack: widget.onBack,
        childrenBuilder: (context, workspace) => [
          if (session.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            )
          else if (session.hasError)
            const CompanySessionUnavailable()
          else
            const EmptyStateView(
              icon: LucideIcons.shield,
              iconColor: AppColors.textSecondary,
              title: 'Sin permisos para esta acción',
              message: NewBranchScreen.noPermissionMessage,
            ),
        ],
      );
    }
    return CompanyScaffold(
      title: _done ? 'Sucursal agregada' : 'Agregar sucursal',
      onBack: _busy ? null : (_done ? widget.onDone : widget.onBack),
      footer: _done
          ? AppButton.primary(
              key: const Key('branch_done'),
              label: 'Volver a establecimientos',
              onPressed: widget.onDone,
            )
          : AppButton.primary(
              key: const Key('branch_continue'),
              label: 'Continuar',
              isLoading: _busy,
              onPressed: _busy ? null : _continue,
            ),
      childrenBuilder: (context, workspace) =>
          _done ? _doneView(workspace) : _form(),
    );
  }

  List<Widget> _doneView(CompanyWorkspace workspace) => [
    OutcomeView(
      title: 'Sucursal agregada',
      message: 'Quedó registrada en el RIF de ${workspace.legalName}.',
    ),
    DataList(rows: _summary),
  ];

  List<Widget> _form() => [
    const InfoBanner.info(
      message: 'Se registra como sucursal comercial en el RIF de la empresa.',
    ),
    Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FiscalAddressFields(
            initial: const FiscalAddress(),
            catalogs: ref.watch(addressCatalogRepositoryProvider),
            onChanged: (value) => _address = value,
            enabled: !_busy,
            geographyGrid: true,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField.phone(
            key: const Key('branch_phone'),
            label: 'Teléfono (opcional)',
            hint: '0241 123 4567',
            controller: _phone,
            enabled: !_busy,
            prefixIcon: LucideIcons.phone,
            inputFormatters: const [PhoneMaskFormatter()],
            validator: _validatePhone,
          ),
        ],
      ),
    ),
    if (_error case final message?)
      InfoBanner.error(key: const Key('branch_error'), message: message),
  ];
}
