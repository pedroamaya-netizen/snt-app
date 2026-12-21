import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_card.dart';

/// Modo limitado de la empresa: pide la cedula de quien va a operar
/// (`home-empresa-limitado` del prototipo v3).
///
/// El modo limitado es una decision de producto, no una restriccion tecnica:
/// entrar con la credencial **de la empresa** no dice quien esta operando, y
/// declarar o firmar sin trazabilidad de la persona no es aceptable.
///
/// **No confirma la identidad.** Escribir una cedula solo dice a quien apunta;
/// la prueba es el login de la persona. A donde lleva la cedula lo decide el
/// router con [onDocument], y el boton carga mientras tanto.
class CompanyPanelScreen extends StatefulWidget {
  /// Crea el panel.
  const CompanyPanelScreen({
    required this.process,
    required this.rif,
    required this.onDocument,
    super.key,
    this.legalName,
    this.onBack,
    this.showsStepLabel = true,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// RIF formateado de la empresa.
  final String rif;

  /// Razon social. `null` en el camino B: escribir un RIF no revela nada.
  final String? legalName;

  /// Recibe la letra y el numero de la cedula.
  final FutureOr<void> Function(String nationality, String number) onDocument;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// `false` en el camino B, donde este paso no se numera.
  final bool showsStepLabel;

  @override
  State<CompanyPanelScreen> createState() => _CompanyPanelScreenState();
}

class _CompanyPanelScreenState extends State<CompanyPanelScreen> {
  static const _minDigits = 6;
  static const _maxDigits = 8;

  final _number = TextEditingController();
  String _nationality = 'V';
  bool _checking = false;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    final digits = _number.text.trim().length;
    return !_checking && digits >= _minDigits && digits <= _maxDigits;
  }

  Future<void> _submit() async {
    setState(() => _checking = true);
    await widget.onDocument(_nationality, _number.text.trim());
    // Con el siguiente paso apilado encima la pantalla sigue montada: al
    // volver, el boton tiene que estar disponible otra vez.
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) => ProcessScaffold.at(
    widget.process,
    onBack: widget.onBack,
    showsStepLabel: widget.showsStepLabel,
    title: 'Identifica quién ingresa',
    subtitle:
        'Para proteger a la empresa, indica qué persona autorizada usa esta '
        'cuenta.',
    children: [
      CompanyCard(
        rif: widget.rif,
        legalName: widget.legalName,
        tag: 'Modo limitado',
      ),
      DocumentNumberField(
        key: const Key('authorized_identity_field'),
        label: 'Número de cédula',
        type: _nationality,
        types: const ['V', 'E'],
        onTypeChanged: (value) => setState(() => _nationality = value),
        controller: _number,
        maxLength: _maxDigits,
        helperText: 'Solo números, sin puntos ni guiones.',
        enabled: !_checking,
        onChanged: (_) => setState(() {}),
      ),
      AppButton.primary(
        key: const Key('authorized_identity_submit'),
        label: 'Verificar cédula',
        showArrow: true,
        isLoading: _checking,
        onPressed: _canSubmit ? _submit : null,
      ),
    ],
  );
}
