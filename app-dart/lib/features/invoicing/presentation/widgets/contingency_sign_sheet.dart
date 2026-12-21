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
import 'package:seniat/features/invoicing/presentation/contingency_registration_notifier.dart';

/// Hoja de firma del registro de una factura de papel: el resumen, «Firmar»
/// (biometria) y luego la clave.
///
/// **Temporal**: es la version minima local del chunk B11. El chunk A3 la
/// reemplaza por la hoja de firma compartida de todo el modulo.
///
/// No llama a nadie: [onStart] abre la firma (biometria y `POST /firmas`) y
/// [onConfirm] la confirma con la clave de firma. La clave solo vive en el
/// campo y se borra al terminar; no se guarda ni se registra. Acepta la clave
/// alfanumerica nueva y tambien un PIN numerico viejo: el core firma con
/// cualquier texto de hasta 64 caracteres.
class ContingencySignSheet extends StatefulWidget {
  /// Crea la hoja.
  const ContingencySignSheet({
    required this.issuerName,
    required this.receiverName,
    required this.number,
    required this.control,
    required this.totalCents,
    required this.onStart,
    required this.onConfirm,
    super.key,
  });

  /// Quien emite.
  final String issuerName;

  /// A quien se le factura.
  final String receiverName;

  /// Numero de la factura.
  final String number;

  /// Numero de control.
  final String control;

  /// Total a pagar, en centimos.
  final int totalCents;

  /// Confirma la biometria y abre la firma.
  final Future<SignStart> Function() onStart;

  /// Confirma la firma con la clave.
  final Future<PinResult> Function(String pin) onConfirm;

  /// Abre la hoja y la cierra al terminar (registrada, repetida o cerrada).
  static Future<void> show(
    BuildContext context, {
    required String issuerName,
    required String receiverName,
    required String number,
    required String control,
    required int totalCents,
    required Future<SignStart> Function() onStart,
    required Future<PinResult> Function(String pin) onConfirm,
  }) => showAppBottomSheet<void>(
    context,
    title: 'Firmar y registrar',
    child: ContingencySignSheet(
      issuerName: issuerName,
      receiverName: receiverName,
      number: number,
      control: control,
      totalCents: totalCents,
      onStart: onStart,
      onConfirm: onConfirm,
    ),
  );

  @override
  State<ContingencySignSheet> createState() => _ContingencySignSheetState();
}

class _ContingencySignSheetState extends State<ContingencySignSheet> {
  final _pin = TextEditingController();
  bool _pinStep = false;
  bool _busy = false;
  bool _locked = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  bool get _pinReady => _pin.text.isNotEmpty;

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onStart();
    if (!mounted) return;
    switch (result) {
      case SignReady():
        setState(() {
          _busy = false;
          _pinStep = true;
        });
      case SignRefused(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case SignDuplicate():
        Navigator.of(context).pop();
    }
  }

  Future<void> _confirm() async {
    if (_busy || !_pinReady || _locked) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onConfirm(_pin.text);
    if (!mounted) return;
    switch (result) {
      case PinAccepted() || PinDuplicate():
        _pin.clear();
        Navigator.of(context).pop();
      case PinWrong(:final message, :final attemptsLeft):
        _pin.clear();
        setState(() {
          _busy = false;
          _error = attemptsLeft == null
              ? message
              : 'La clave no es correcta. ${_attempts(attemptsLeft)}';
        });
      case PinLocked(:final message, :final until):
        _pin.clear();
        setState(() {
          _busy = false;
          _locked = true;
          _error = until == null
              ? message
              : 'Demasiados intentos fallidos. Podrás firmar de nuevo a las '
                    '${formatLockedUntil(until)} (hora de Caracas).';
        });
      case PinFailed(:final message):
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
      _Row('Emisor', widget.issuerName),
      _Row('Receptor', widget.receiverName),
      _Row('Factura Nº', widget.number),
      _Row('Nº de control', widget.control),
      _Row('Total a pagar', formatCents(widget.totalCents)),
      if (_pinStep) ...[
        const Text(
          'Escribe tu clave de firma para registrar la factura.',
          style: AppTypography.paragraph,
        ),
        AppTextField.signingKey(
          key: const Key('contingency_sign_pin'),
          label: 'Clave de firma',
          hint: 'La de tu certificado',
          prefixIcon: LucideIcons.lock,
          controller: _pin,
          enabled: !_busy && !_locked,
          onChanged: (_) => setState(() => _error = null),
        ),
      ],
      if (_error case final error?)
        InfoBanner.error(
          key: const Key('contingency_sign_error'),
          message: error,
        ),
      if (_pinStep)
        AppButton.primary(
          key: const Key('contingency_sign_confirm'),
          label: 'Confirmar y registrar',
          isLoading: _busy,
          onPressed: _pinReady && !_locked ? _confirm : null,
        )
      else
        AppButton.primary(
          key: const Key('contingency_sign_start'),
          label: 'Firmar',
          icon: LucideIcons.fingerprint,
          isLoading: _busy,
          onPressed: _start,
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
