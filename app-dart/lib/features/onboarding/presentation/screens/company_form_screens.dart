import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/company_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

// Formulario de la empresa nueva del camino B, en tres pantallas: datos y
// registro mercantil, actividad economica y resumen. La direccion fiscal va
// entre la primera y la segunda, con la pantalla de domicilio que ya existe.
// Cada pantalla recibe la solicitud y devuelve la version editada: el estado
// vive en el notifier y la navegacion en el router.

/// Tope de los textos de la actividad economica.
const _activityTextLimit = 160;

/// Tope del protocolo del registro mercantil.
const _protocolLimit = 20;

/// Un catalogo que se pide una vez y se puede reintentar.
class _Catalog<T> {
  List<T>? items;
  bool loading = false;
  String? error;

  Future<void> load(
    Future<Result<List<T>>> Function() fetch,
    VoidCallback changed,
  ) async {
    loading = true;
    error = null;
    changed();
    final result = await fetch();
    loading = false;
    switch (result) {
      case Success(:final value):
        items = value;
      case Error(:final failure):
        error = failure.message;
    }
    changed();
  }

  void clear() {
    items = null;
    error = null;
    loading = false;
  }
}

/// `15/01/2021`.
String _formatDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

/// Datos de la empresa y de su registro mercantil.
///
/// Es la primera pantalla donde la persona ve la empresa: llega despues de
/// validar su cedula, su cuenta y su onboarding. Lo que trajo SAREN viene
/// precargado y se puede corregir; la oficina se elige del catalogo del
/// padron porque sus codigos no son los de SAREN.
class CompanyDataScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyDataScreen({
    required this.process,
    required this.application,
    required this.catalogs,
    required this.onNext,
    super.key,
    this.onBack,
  });

  /// Paso del proceso de activacion de la empresa.
  final ProcessStep process;

  /// Solicitud con lo que ya se sabe.
  final NewCompanyApplication application;

  /// Tipos, clases y oficinas.
  final CompanyCatalogRepository catalogs;

  /// Sigue con la solicitud editada.
  final ValueChanged<NewCompanyApplication> onNext;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<CompanyDataScreen> createState() => _CompanyDataScreenState();
}

class _CompanyDataScreenState extends State<CompanyDataScreen> {
  late final _legalName = TextEditingController(
    text: widget.application.legalName,
  );
  late final _tradeName = TextEditingController(
    text: widget.application.tradeName,
  );
  late final _email = TextEditingController(text: widget.application.email);
  late final _number = TextEditingController(
    text: widget.application.registryNumber,
  );
  late final _volume = TextEditingController(
    text: widget.application.registryVolume,
  );
  late final _folio = TextEditingController(
    text: widget.application.registryFolio,
  );
  late final _protocol = TextEditingController(
    text: widget.application.registryProtocol,
  );
  late CatalogOption? _society = widget.application.societyType;
  late CatalogOption? _class = widget.application.companyClass;
  late CatalogOption? _office = widget.application.registryOffice;
  late DateTime? _date = widget.application.incorporationDate;

  final _societies = _Catalog<CatalogOption>();
  final _classes = _Catalog<CatalogOption>();
  final _offices = _Catalog<CatalogOption>();

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  Future<void> _loadAll() => Future.wait([
    _societies.load(widget.catalogs.societyTypes, _changed),
    _classes.load(widget.catalogs.companyClasses, _changed),
    _offices.load(widget.catalogs.registryOffices, _changed),
  ]);

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in [
      _legalName,
      _tradeName,
      _email,
      _number,
      _volume,
      _folio,
      _protocol,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool get _emailValid => _emailPattern.hasMatch(_email.text.trim());

  bool get _canContinue =>
      _legalName.text.trim().isNotEmpty &&
      _emailValid &&
      _society != null &&
      _class != null &&
      _office != null &&
      _number.text.trim().isNotEmpty &&
      _volume.text.trim().isNotEmpty &&
      _folio.text.trim().isNotEmpty &&
      _protocol.text.trim().isNotEmpty &&
      _date != null;

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: DateTime(1900),
      lastDate: today,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Fecha de constitución',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null || !mounted) return;
    setState(() => _date = selected);
  }

  void _next() => widget.onNext(
    widget.application.copyWith(
      legalName: _legalName.text.trim(),
      tradeName: _tradeName.text.trim(),
      email: _email.text.trim(),
      societyType: _society,
      companyClass: _class,
      registryOffice: _office,
      registryNumber: _number.text.trim(),
      registryVolume: _volume.text.trim(),
      registryFolio: _folio.text.trim(),
      registryProtocol: _protocol.text.trim(),
      incorporationDate: _date,
    ),
  );

  Widget _text(
    String key,
    String label,
    TextEditingController controller, {
    bool required = true,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? helperText,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppTextField(
      key: Key(key),
      label: label,
      controller: controller,
      isRequired: required,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      helperText: helperText,
      textCapitalization: TextCapitalization.characters,
      onChanged: (_) => setState(() {}),
    ),
  );

  Widget _select(
    String key,
    String label,
    String placeholder,
    _Catalog<CatalogOption> catalog,
    CatalogOption? value,
    ValueChanged<CatalogOption> onChanged,
    Future<Result<List<CatalogOption>>> Function() fetch,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: CatalogSelectField(
      fieldKey: key,
      label: label,
      placeholder: placeholder,
      options: catalog.items,
      value: value,
      isLoading: catalog.loading,
      errorMessage: catalog.error,
      onChanged: (option) => setState(() => onChanged(option)),
      onRetry: () => unawaited(catalog.load(fetch, _changed)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = _date;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Datos de la empresa',
      subtitle: 'Revisa lo que trajo el SAREN y completa el resto.',
      children: [
        _text('company_data_legal_name', 'Razón social', _legalName),
        _text(
          'company_data_trade_name',
          'Nombre comercial',
          _tradeName,
          required: false,
          helperText: 'Si lo dejas vacío se usa la razón social.',
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField.email(
            key: const Key('company_data_email'),
            label: 'Correo de la empresa',
            controller: _email,
            isRequired: true,
            helperText: 'No puede ser el correo de otro contribuyente.',
            onChanged: (_) => setState(() {}),
          ),
        ),
        _select(
          'company_data_society',
          'Tipo de sociedad',
          'Elige el tipo',
          _societies,
          _society,
          (option) => _society = option,
          widget.catalogs.societyTypes,
        ),
        _select(
          'company_data_class',
          'Clase de empresa',
          'Elige la clase',
          _classes,
          _class,
          (option) => _class = option,
          widget.catalogs.companyClasses,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Registro mercantil', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        _select(
          'company_data_office',
          'Oficina de registro',
          'Elige la oficina',
          _offices,
          _office,
          (option) => _office = option,
          widget.catalogs.registryOffices,
        ),
        _text('company_data_number', 'Número', _number),
        _text('company_data_volume', 'Tomo', _volume),
        _text('company_data_folio', 'Folio', _folio),
        _text(
          'company_data_protocol',
          'Protocolo',
          _protocol,
          inputFormatters: [
            LengthLimitingTextInputFormatter(_protocolLimit),
          ],
        ),
        Text('Fecha de constitución *', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        AppButton.secondary(
          key: const Key('company_data_date'),
          onPressed: _pickDate,
          icon: LucideIcons.calendar,
          label: date == null ? 'Elegir fecha' : _formatDate(date),
        ),
        AppButton.primary(
          key: const Key('company_data_next'),
          label: 'Continuar',
          showArrow: true,
          onPressed: _canContinue ? _next : null,
        ),
      ],
    );
  }
}

/// Actividad economica: el arbol hasta un CIIU, como se identifica la
/// empresa, su actividad principal y su sector.
///
/// El arbol se recorre grupo, division y clase; la actividad solo se pide si
/// la clase elegida no es terminal. Cambiar un nivel borra los de abajo.
class CompanyActivityScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyActivityScreen({
    required this.process,
    required this.application,
    required this.catalogs,
    required this.onNext,
    super.key,
    this.onBack,
  });

  /// Paso del proceso de activacion de la empresa.
  final ProcessStep process;

  /// Solicitud con lo que ya se sabe.
  final NewCompanyApplication application;

  /// Arbol de actividades.
  final CompanyCatalogRepository catalogs;

  /// Sigue con la solicitud editada.
  final ValueChanged<NewCompanyApplication> onNext;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<CompanyActivityScreen> createState() => _CompanyActivityScreenState();
}

class _CompanyActivityScreenState extends State<CompanyActivityScreen> {
  late final _identification = TextEditingController(
    text: widget.application.activityIdentification,
  );
  late final _main = TextEditingController(
    text: widget.application.mainActivity,
  );
  late CompanySector? _sector = widget.application.sector;

  final _groups = _Catalog<ActivityNode>();
  final _divisions = _Catalog<ActivityNode>();
  final _classes = _Catalog<ActivityNode>();
  final _activities = _Catalog<ActivityNode>();

  ActivityNode? _group;
  ActivityNode? _division;
  ActivityNode? _class;
  ActivityNode? _activity;

  /// La actividad que ya traia la solicitud, si no se tocaron los niveles.
  late CatalogOption? _kept = widget.application.activity;

  @override
  void initState() {
    super.initState();
    unawaited(_groups.load(widget.catalogs.activityGroups, _changed));
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _identification.dispose();
    _main.dispose();
    super.dispose();
  }

  /// El nodo terminal elegido, o la actividad que ya traia la solicitud.
  CatalogOption? get _ciiu {
    final chosenClass = _class;
    if (chosenClass != null) {
      return chosenClass.terminal ? chosenClass.option : _activity?.option;
    }
    return _kept;
  }

  bool get _canContinue =>
      _ciiu != null &&
      _identification.text.trim().isNotEmpty &&
      _main.text.trim().isNotEmpty &&
      _sector != null;

  void _pickGroup(ActivityNode node) {
    _group = node;
    _division = _class = _activity = null;
    _kept = null;
    _divisions.clear();
    _classes.clear();
    _activities.clear();
    unawaited(
      _divisions.load(
        () => widget.catalogs.activityDivisions(node.option.code),
        _changed,
      ),
    );
  }

  void _pickDivision(ActivityNode node) {
    _division = node;
    _class = _activity = null;
    _classes.clear();
    _activities.clear();
    unawaited(
      _classes.load(
        () => widget.catalogs.activityClasses(node.option.code),
        _changed,
      ),
    );
  }

  void _pickClass(ActivityNode node) {
    _class = node;
    _activity = null;
    _activities.clear();
    if (!node.terminal) {
      unawaited(
        _activities.load(
          () => widget.catalogs.activities(node.option.code),
          _changed,
        ),
      );
    }
  }

  Widget _level(
    String key,
    String label,
    String placeholder,
    _Catalog<ActivityNode> catalog,
    ActivityNode? value,
    ValueChanged<ActivityNode> onChanged,
    Future<Result<List<ActivityNode>>> Function() fetch,
  ) {
    final nodes = catalog.items;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CatalogSelectField(
        fieldKey: key,
        label: label,
        placeholder: placeholder,
        options: nodes == null ? null : [for (final n in nodes) n.option],
        value: value?.option,
        isLoading: catalog.loading,
        errorMessage: catalog.error,
        onChanged: (option) => setState(
          () => onChanged(
            nodes!.firstWhere((node) => node.option.code == option.code),
          ),
        ),
        onRetry: () => unawaited(catalog.load(fetch, _changed)),
      ),
    );
  }

  void _next() => widget.onNext(
    widget.application.copyWith(
      activity: _ciiu,
      activityIdentification: _identification.text.trim(),
      mainActivity: _main.text.trim(),
      sector: _sector,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final group = _group;
    final division = _division;
    final chosenClass = _class;
    final kept = _kept;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Actividad económica',
      subtitle: 'Elige la actividad hasta llegar a su código CIIU.',
      children: [
        if (kept != null && group == null) ...[
          InfoBanner.info(message: 'Actividad elegida: ${kept.label}'),
          const SizedBox(height: AppSpacing.md),
        ],
        _level(
          'company_activity_group',
          'Grupo',
          'Elige el grupo',
          _groups,
          group,
          _pickGroup,
          widget.catalogs.activityGroups,
        ),
        if (group != null)
          _level(
            'company_activity_division',
            'División',
            'Elige la división',
            _divisions,
            division,
            _pickDivision,
            () => widget.catalogs.activityDivisions(group.option.code),
          ),
        if (division != null)
          _level(
            'company_activity_class',
            'Clase',
            'Elige la clase',
            _classes,
            chosenClass,
            _pickClass,
            () => widget.catalogs.activityClasses(division.option.code),
          ),
        if (chosenClass != null && !chosenClass.terminal)
          _level(
            'company_activity_activity',
            'Actividad',
            'Elige la actividad',
            _activities,
            _activity,
            (node) => _activity = node,
            () => widget.catalogs.activities(chosenClass.option.code),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField(
            key: const Key('company_activity_identification'),
            label: 'Cómo se identifica la empresa',
            controller: _identification,
            isRequired: true,
            maxLines: 2,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              LengthLimitingTextInputFormatter(_activityTextLimit),
            ],
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField(
            key: const Key('company_activity_main'),
            label: 'Actividad principal',
            controller: _main,
            isRequired: true,
            maxLines: 2,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              LengthLimitingTextInputFormatter(_activityTextLimit),
            ],
            onChanged: (_) => setState(() {}),
          ),
        ),
        Text('Sector *', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final sector in CompanySector.values)
              ChoiceChip(
                key: Key('company_activity_sector_${sector.wireValue}'),
                label: Text(sector.label),
                selected: _sector == sector,
                onSelected: (_) => setState(() => _sector = sector),
              ),
          ],
        ),
        AppButton.primary(
          key: const Key('company_activity_next'),
          label: 'Continuar',
          showArrow: true,
          onPressed: _canContinue ? _next : null,
        ),
      ],
    );
  }
}

/// Resumen antes de inscribir y activar (`empresa-resumen-activacion` del
/// prototipo v3).
///
/// Conserva un "Editar" por seccion: el formulario es real y es la unica
/// forma de corregir. Sin "Recaudos": la app no carga esos documentos, y
/// decir que estan cargados seria falso.
class CompanySummaryScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanySummaryScreen({
    required this.process,
    required this.application,
    required this.activatedBy,
    required this.onEditData,
    required this.onEditAddress,
    required this.onEditActivity,
    required this.onSubmit,
    super.key,
    this.people = const [],
    this.errorMessage,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// La solicitud.
  final NewCompanyApplication application;

  /// Nombre de quien activa: la persona de la sesion.
  final String activatedBy;

  /// Personas que SAREN registra. Aca se pueden mostrar: quien lee inicio
  /// sesion y su cedula esta entre ellas. SAREN puede mandarlas sin nombre o
  /// sin cargo.
  final List<AuthorizedPerson> people;

  /// Vuelve a los datos.
  final VoidCallback onEditData;

  /// Vuelve a la direccion.
  final VoidCallback onEditAddress;

  /// Vuelve a la actividad.
  final VoidCallback onEditActivity;

  /// Inscribe la empresa.
  final VoidCallback onSubmit;

  /// Por que fallo el intento anterior, si fallo.
  final String? errorMessage;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = application;
    final date = app.incorporationDate;
    final error = errorMessage;
    return ProcessScaffold.at(
      process,
      onBack: onBack,
      title: 'Resumen de activación',
      subtitle: 'Revisa antes de confirmar.',
      children: [
        if (error != null) InfoBanner.error(message: error),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Empresa', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            _Section(
              editKey: 'company_summary_edit_data',
              title: 'Datos de la empresa',
              onEdit: onEditData,
              rows: [
                ('Razón social', app.legalName),
                ('RIF', formatRif(app.rif)),
                if (app.tradeName.isNotEmpty)
                  ('Nombre comercial', app.tradeName),
                ('Contactos', app.email),
                ('Tipo de sociedad', app.societyType?.label ?? ''),
                ('Clase de empresa', app.companyClass?.label ?? ''),
                ('Oficina de registro', app.registryOffice?.label ?? ''),
                (
                  'Número · Tomo · Folio',
                  '${app.registryNumber} · ${app.registryVolume} · '
                      '${app.registryFolio}',
                ),
                ('Protocolo', app.registryProtocol),
                (
                  'Fecha de constitución',
                  date == null ? '' : _formatDate(date),
                ),
              ],
            ),
            _Section(
              editKey: 'company_summary_edit_address',
              title: 'Domicilio fiscal',
              onEdit: onEditAddress,
              rows: [('Dirección', app.address.oneLine)],
            ),
            _Section(
              editKey: 'company_summary_edit_activity',
              title: 'Actividad económica',
              onEdit: onEditActivity,
              rows: [
                ('Actividad', app.activity?.label ?? ''),
                ('Se identifica como', app.activityIdentification),
                ('Actividad principal', app.mainActivity),
                ('Sector', app.sector?.label ?? ''),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text('Personas', style: theme.textTheme.titleLarge),
            AppCard(
              child: Column(
                children: [
                  KeyValueRow(label: 'Activador', value: activatedBy),
                  for (final person in people)
                    if (person.fullName.isNotEmpty)
                      KeyValueRow(
                        label: person.role.isEmpty ? 'Persona' : person.role,
                        value: person.fullName,
                      ),
                ],
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text('Consentimientos', style: theme.textTheme.titleLarge),
            const ListRow(
              icon: LucideIcons.shieldCheck,
              title: 'Uso de datos, trazabilidad y expediente SENIAT',
            ),
          ],
        ),
        AppButton.primary(
          key: const Key('company_summary_submit'),
          label: 'Confirmar y activar empresa',
          showArrow: true,
          onPressed: app.isComplete ? onSubmit : null,
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.editKey,
    required this.title,
    required this.onEdit,
    required this.rows,
  });

  final String editKey;
  final String title;
  final VoidCallback onEdit;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              TextButton(
                key: Key(editKey),
                onPressed: onEdit,
                child: const Text('Editar'),
              ),
            ],
          ),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value.isEmpty ? 'Falta completar' : value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: value.isEmpty ? AppColors.error : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
