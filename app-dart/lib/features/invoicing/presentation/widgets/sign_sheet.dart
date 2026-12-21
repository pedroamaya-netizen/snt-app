import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Hoja de firma compartida: el resumen, «Firmar» (biometria del sistema) y
/// la clave del certificado. El core verifica la clave en cada firma.
///
/// La contingencia (`ContingencySignSheet`) todavia usa su version minima:
/// deberia migrar a esta hoja.
///
/// No llama a nadie: [onBiometrics] confirma la biometria (`null` si salio
/// bien, o el problema a mostrar) y [onSign] firma con la clave. La clave solo
/// vive en el campo y se borra al terminar; no se guarda ni se registra.
///
/// Con [requiresKey] en `false` (la cuenta firma con la llave del telefono)
/// nunca hay campo de clave: al confirmarse la biometria se llama a [onSign]
/// con una clave vacia, que quien firma ignora. Un fallo queda en la hoja y
/// «Intentar de nuevo» vuelve a pedir la biometria.
class SignSheet extends StatefulWidget {
  /// Crea la hoja.
  const SignSheet({
    required this.rows,
    required this.onBiometrics,
    required this.onSign,
    this.requiresKey = true,
    this.enabled = true,
    this.startLabel = 'Firmar',
    super.key,
  });

  /// Filas «dato, valor» del resumen.
  final List<(String, String)> rows;

  /// Confirma la biometria: `null` si se confirmo, o el problema a mostrar.
  final Future<String?> Function() onBiometrics;

  /// Firma con la clave del certificado.
  final Future<SignResult> Function(String key) onSign;

  /// Si pide la clave del certificado. `false` cuando se firma con el
  /// telefono.
  final bool requiresKey;

  /// `false` mientras lo que se va a firmar no esta completo (por ejemplo,
  /// el monto en divisas del pago mixto): el boton de empezar se apaga.
  final bool enabled;

  /// El texto del boton que empieza la firma.
  final String startLabel;

  /// Abre la hoja. Devuelve el documento emitido, o `null` si se cerro sin
  /// firmar o si [onSign] respondio `SignAccepted` (quien firma guarda lo
  /// emitido en su estado).
  static Future<FiscalDocument?> show(
    BuildContext context, {
    required String title,
    required List<(String, String)> rows,
    required Future<String?> Function() onBiometrics,
    required Future<SignResult> Function(String key) onSign,
    bool requiresKey = true,
  }) => showAppBottomSheet<FiscalDocument>(
    context,
    title: title,
    child: SignSheet(
      rows: rows,
      onBiometrics: onBiometrics,
      onSign: onSign,
      requiresKey: requiresKey,
    ),
  );

  @override
  State<SignSheet> createState() => _SignSheetState();
}

class _SignSheetState extends State<SignSheet> {
  final _key = TextEditingController();
  bool _keyStep = false;
  bool _busy = false;
  bool _locked = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final problem = await widget.onBiometrics();
    if (!mounted) return;
    if (problem == null && !widget.requiresKey) {
      await _sign('');
      return;
    }
    setState(() {
      _busy = false;
      if (problem == null) {
        _keyStep = true;
      } else {
        _error = problem;
      }
    });
  }

  Future<void> _confirm() async {
    if (_busy || _key.text.isEmpty || _locked) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await _sign(_key.text);
  }

  Future<void> _sign(String key) async {
    final result = await widget.onSign(key);
    if (!mounted) return;
    switch (result) {
      case SignDone(:final document):
        _key.clear();
        Navigator.of(context).pop(document);
      case SignAccepted():
        _key.clear();
        Navigator.of(context).pop();
      case SignWrongKey(:final message, :final attemptsLeft):
        _key.clear();
        setState(() {
          _busy = false;
          _error = attemptsLeft == null
              ? message
              : 'La clave no es correcta. ${_attempts(attemptsLeft)}';
        });
      case SignLocked(:final message, :final until):
        _key.clear();
        setState(() {
          _busy = false;
          _locked = true;
          _error = until == null
              ? message
              : 'Demasiados intentos fallidos. Podrás firmar de nuevo a las '
                    '${formatLockedUntil(until)} (hora de Caracas).';
        });
      case SignFailed(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
    }
  }

  static String _attempts(int left) =>
      left == 1 ? 'Te queda 1 intento.' : 'Te quedan $left intentos.';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      for (final (label, value) in widget.rows) _Row(label, value),
      if (_keyStep) ...[
        const Text(
          'Escribe la clave de tu certificado para firmar.',
          style: AppTypography.paragraph,
        ),
        AppTextField.signingKey(
          key: const Key('sign_sheet_key'),
          label: 'Clave de firma',
          hint: 'La de tu certificado',
          prefixIcon: LucideIcons.lock,
          controller: _key,
          enabled: !_busy && !_locked,
          onChanged: (_) => setState(() => _error = null),
        ),
      ] else
        Text(
          widget.requiresKey
              ? 'Confirmarás con tu rostro o tu huella y la clave de tu '
                    'certificado.'
              : 'Confirmarás con tu rostro o tu huella.',
          style: AppTypography.cardDescription,
        ),
      if (_error case final error?)
        InfoBanner.error(key: const Key('sign_sheet_error'), message: error),
      if (_keyStep)
        AppButton.primary(
          key: const Key('sign_sheet_confirm'),
          label: 'Firmar y emitir',
          isLoading: _busy,
          onPressed: _key.text.isNotEmpty && !_locked && widget.enabled
              ? _confirm
              : null,
        )
      else
        AppButton.primary(
          key: const Key('sign_sheet_start'),
          label: _error != null && !widget.requiresKey
              ? 'Intentar de nuevo'
              : widget.startLabel,
          icon: LucideIcons.fingerprint,
          isLoading: _busy,
          onPressed: widget.enabled ? _start : null,
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: AppSpacing.sm,
    children: [
      Text(label, style: AppTypography.dataLabel),
      Text(value, style: AppTypography.dataValue),
    ],
  );
}
