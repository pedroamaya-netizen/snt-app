import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';

/// "Tus datos personales" de "Soy nuevo".
///
/// `new-person/registration` exige nombre, apellido, nacimiento, sexo y
/// estado civil cuando SAIME no los devolvio. Desde «Activa tu cuenta»
/// (2026-11-30) se piden **solo** si el registro dijo que falta uno, despues
/// del domicilio; si SAIME trae un dato, el servidor usa el suyo. El diseno
/// no tiene este paso.
///
/// Entrega los datos con [onContinue] y espera su respuesta: mientras tanto
/// el boton carga y no admite otro toque.
class PersonalDataScreen extends StatefulWidget {
  /// Crea la pantalla.
  const PersonalDataScreen({
    required this.process,
    required this.onContinue,
    super.key,
    this.initial,
    this.saimeName,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Lo que la persona ya habia escrito, si vuelve a esta pantalla.
  final PersonalData? initial;

  /// Nombre completo que devolvio SAIME, si lo devolvio. Solo de referencia:
  /// no se sabe que parte son nombres y que parte apellidos.
  final String? saimeName;

  /// Entrega los datos. Devuelve el error a mostrar, o `null` si siguio.
  final Future<String?> Function(PersonalData) onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<PersonalDataScreen> createState() => _PersonalDataScreenState();
}

const _sexOptions = [
  CatalogOption(code: 'M', label: 'Masculino'),
  CatalogOption(code: 'F', label: 'Femenino'),
];

final _maritalOptions = <CatalogOption>[
  for (final status in MaritalStatus.values)
    CatalogOption(code: '${status.code}', label: status.label),
];

String _formatDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

class _PersonalDataScreenState extends State<PersonalDataScreen> {
  late final TextEditingController _firstName;
  late final TextEditingController _secondName;
  late final TextEditingController _firstSurname;
  late final TextEditingController _secondSurname;
  late final TextEditingController _birthDateText;

  /// La fecha que se envia. [_birthDateText] solo la muestra: la pone el
  /// calendario.
  DateTime? _birthDate;
  Sex? _sex;
  MaritalStatus? _maritalStatus;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _firstName = TextEditingController(text: initial?.firstName ?? '');
    _secondName = TextEditingController(text: initial?.secondName ?? '');
    _firstSurname = TextEditingController(text: initial?.firstSurname ?? '');
    _secondSurname = TextEditingController(text: initial?.secondSurname ?? '');
    _birthDate = initial?.birthDate;
    _birthDateText = TextEditingController(
      text: _birthDate == null ? '' : _formatDate(_birthDate!),
    );
    _sex = initial?.sex;
    _maritalStatus = initial?.maritalStatus;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _secondName.dispose();
    _firstSurname.dispose();
    _secondSurname.dispose();
    _birthDateText.dispose();
    super.dispose();
  }

  /// Abre el calendario. La fecha se elige y no se escribe, y termina hoy:
  /// el servidor rechaza una fecha futura.
  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(today.year - 30),
      firstDate: DateTime(1900),
      lastDate: today,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _birthDate = selected;
      _birthDateText.text = _formatDate(selected);
    });
  }

  bool get _canSubmit =>
      _firstName.text.trim().isNotEmpty &&
      _firstSurname.text.trim().isNotEmpty &&
      _birthDate != null &&
      _sex != null &&
      _maritalStatus != null;

  Future<void> _submit() async {
    if (!_canSubmit || _submitting) return;
    String? optional(TextEditingController controller) {
      final text = controller.text.trim();
      return text.isEmpty ? null : text;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onContinue(
      PersonalData(
        firstName: _firstName.text.trim(),
        secondName: optional(_secondName),
        firstSurname: _firstSurname.text.trim(),
        secondSurname: optional(_secondSurname),
        birthDate: _birthDate!,
        sex: _sex!,
        maritalStatus: _maritalStatus!,
      ),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  CatalogOption? get _sexOption => switch (_sex) {
    Sex.male => _sexOptions.first,
    Sex.female => _sexOptions.last,
    null => null,
  };

  CatalogOption? get _maritalOption {
    for (final option in _maritalOptions) {
      if (option.code == '${_maritalStatus?.code}') return option;
    }
    return null;
  }

  AppTextField _name(
    String key,
    String label,
    TextEditingController controller, {
    bool required = false,
  }) => AppTextField(
    key: Key('personal_data_$key'),
    label: label,
    isRequired: required,
    controller: controller,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.next,
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final saimeName = widget.saimeName;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Tus datos personales',
      subtitle: 'Con ellos abriremos tu expediente en el SENIAT.',
      children: [
        if (saimeName != null)
          InfoBanner.info(
            key: const Key('personal_data_saime_name'),
            message:
                'El SAIME te identificó como $saimeName. Si el SAIME tiene '
                'tus datos, se usarán esos.',
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            _name('first_name', 'Primer nombre', _firstName, required: true),
            _name('second_name', 'Segundo nombre', _secondName),
            _name(
              'first_surname',
              'Primer apellido',
              _firstSurname,
              required: true,
            ),
            _name('second_surname', 'Segundo apellido', _secondSurname),
            AppTextField(
              key: const Key('personal_data_birth_date'),
              label: 'Fecha de nacimiento',
              isRequired: true,
              controller: _birthDateText,
              hint: 'DD/MM/AAAA',
              suffixIcon: LucideIcons.calendar,
              onTap: _pickBirthDate,
            ),
            CatalogSelectField(
              fieldKey: 'personal_data_sex',
              label: 'Sexo',
              placeholder: 'Selecciona',
              options: _sexOptions,
              value: _sexOption,
              onChanged: (option) => setState(
                () =>
                    _sex = option.code == Sex.male.code ? Sex.male : Sex.female,
              ),
              onRetry: () {},
            ),
            CatalogSelectField(
              fieldKey: 'personal_data_marital_status',
              label: 'Estado civil',
              placeholder: 'Selecciona tu estado civil',
              options: _maritalOptions,
              value: _maritalOption,
              onChanged: (option) => setState(
                () => _maritalStatus = MaritalStatus.values.firstWhere(
                  (status) => '${status.code}' == option.code,
                ),
              ),
              onRetry: () {},
            ),
          ],
        ),
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('personal_data_error'),
            message: error,
          ),
        AppButton.primary(
          key: const Key('personal_data_submit'),
          label: 'Continuar',
          showArrow: true,
          isLoading: _submitting,
          onPressed: _canSubmit && !_submitting ? _submit : null,
        ),
      ],
    );
  }
}
