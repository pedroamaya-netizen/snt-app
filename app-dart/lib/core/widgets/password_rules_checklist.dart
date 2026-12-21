import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/certificate_key_rules.dart';
import 'package:seniat/core/widgets/strong_password_rules.dart';

/// Una regla que la contrasena tiene que cumplir.
///
/// Cada una sabe evaluarse a si misma. Tenerlas como enum y no como cuatro
/// `if` sueltos hace que la lista que ve el usuario y la condicion que habilita
/// el boton salgan de la **misma** fuente: es imposible que la UI muestre las
/// cuatro tildadas y el boton siga deshabilitado.
enum PasswordRule {
  /// Largo minimo.
  minLength('Mínimo 8 caracteres'),

  /// Al menos una letra mayuscula.
  uppercase('Al menos una mayúscula'),

  /// Al menos un digito.
  digit('Al menos un número'),

  /// Al menos un simbolo.
  symbol('Al menos un símbolo');

  const PasswordRule(this.label);

  /// Texto que se muestra al usuario.
  final String label;

  /// Largo minimo exigido por [minLength].
  static const minimumLength = 8;

  /// `true` si [password] cumple esta regla.
  bool isSatisfiedBy(String password) => switch (this) {
    PasswordRule.minLength => password.length >= minimumLength,
    PasswordRule.uppercase => password.contains(RegExp('[A-ZÁÉÍÓÚÑ]')),
    PasswordRule.digit => password.contains(RegExp('[0-9]')),
    PasswordRule.symbol => password.contains(RegExp(r'[^\w\s]')),
  };

  /// `true` si [password] cumple **todas** las reglas.
  static bool allSatisfiedBy(String password) =>
      values.every((rule) => rule.isSatisfiedBy(password));
}

/// Lista de reglas de seguridad que se van tildando mientras se escribe.
///
/// Se muestran desde el principio en vez de aparecer como error al enviar: una
/// regla que el usuario descubre recien cuando falla el envio lo obliga a
/// adivinar dos veces.
class PasswordRulesChecklist extends StatelessWidget {
  /// Crea la lista con las reglas de [PasswordRule].
  const PasswordRulesChecklist({
    required this.password,
    super.key,
    this.confirmation,
  }) : _set = _RuleSet.standard,
       _custom = const [];

  /// Crea la lista con las reglas fuertes ([StrongPasswordRule]), las de
  /// "Olvidé mi contraseña".
  const PasswordRulesChecklist.strong({
    required this.password,
    super.key,
    this.confirmation,
  }) : _set = _RuleSet.strong,
       _custom = const [];

  /// Crea la lista con reglas propias ya evaluadas, como las del usuario
  /// nuevo (`ListaReglas` del kit v3).
  const PasswordRulesChecklist.custom({
    required List<({String label, bool isSatisfied})> rules,
    super.key,
  }) : _set = _RuleSet.custom,
       _custom = rules,
       password = '',
       confirmation = null;

  /// Crea la lista con las reglas de la clave de firma del certificado de
  /// facturacion ([CertificateKeyRule]).
  const PasswordRulesChecklist.certificateKey({
    required this.password,
    super.key,
    this.confirmation,
  }) : _set = _RuleSet.certificateKey,
       _custom = const [];

  /// Contrasena que se esta evaluando.
  final String password;

  /// Repeticion de la contrasena. Con ella, la ultima fila es "Las dos
  /// claves coinciden", como en `Requisitos` del kit v3.
  final String? confirmation;

  final _RuleSet _set;

  final List<({String label, bool isSatisfied})> _custom;

  List<({String label, bool isSatisfied})> get _rules => switch (_set) {
    _RuleSet.standard => [
      for (final rule in PasswordRule.values)
        (label: rule.label, isSatisfied: rule.isSatisfiedBy(password)),
    ],
    _RuleSet.strong => [
      for (final rule in StrongPasswordRule.values)
        (label: rule.label, isSatisfied: rule.isSatisfiedBy(password)),
    ],
    _RuleSet.custom => _custom,
    _RuleSet.certificateKey => [
      for (final rule in CertificateKeyRule.values)
        (label: rule.label, isSatisfied: rule.isSatisfiedBy(password)),
    ],
  };

  /// Las reglas del juego elegido y, con [confirmation], la coincidencia.
  List<({String label, bool isSatisfied})> get _rows => [
    ..._rules,
    if (confirmation != null)
      (
        label: 'Las dos claves coinciden',
        isSatisfied: password.isNotEmpty && password == confirmation,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, rule) in rows.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.xs),
          _RuleRow(label: rule.label, isSatisfied: rule.isSatisfied),
        ],
      ],
    );
  }
}

/// Cual de los dos juegos de reglas muestra la lista.
enum _RuleSet { standard, strong, custom, certificateKey }

/// Una linea de la lista, con su marcador de cumplida o pendiente.
class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.isSatisfied});

  final String label;
  final bool isSatisfied;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // El estado no puede depender solo del color y del glifo: se anuncia.
      label: '$label: ${isSatisfied ? "cumplida" : "pendiente"}',
      excludeSemantics: true,
      child: Row(
        children: [
          AppIcon(
            LucideIcons.circleCheck,
            size: 16,
            color: isSatisfied ? AppColors.success : AppColors.neutral300,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              label,
              style: AppTypography.ruleLabel.copyWith(
                color: isSatisfied
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
