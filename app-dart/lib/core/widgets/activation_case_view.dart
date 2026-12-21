import 'package:flutter/material.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/person_companies_section.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Primera palabra de [fullName] con mayuscula inicial, como la saluda
/// «Activa tu cuenta» (el SAIME la manda completa y en mayusculas), o `null`
/// si no hay nombre.
String? activationFirstName(String? fullName) {
  final word = (fullName ?? '').trim().split(RegExp(r'\s+')).first;
  if (word.isEmpty) return null;
  return word[0].toUpperCase() + word.substring(1).toLowerCase();
}

/// «Tu cuenta» de «Activa tu cuenta» (`act-cuenta` del diseno del 26/11,
/// `grupos/activar.tsx`): el caso de la persona, recien despues del rostro.
///
/// La comparten la reactivacion (tenia usuario del portal) y «Soy nuevo»:
/// con [existingAccount] es la cuenta que ya existia y solo falta la clave
/// nueva; sin ella, la cuenta se crea. Nada de esto se muestra antes de
/// confirmar la identidad: con una cedula sola nadie ve datos ajenos.
class ActivationCaseView extends StatefulWidget {
  /// Crea la vista.
  const ActivationCaseView({
    required this.process,
    required this.onContinue,
    required this.existingAccount,
    this.firstName,
    this.username,
    this.companies,
    this.onBack,
    super.key,
  });

  /// Punto del proceso «Activa tu cuenta».
  final ProcessStep process;

  /// «Continuar»: sigue con el correo. Devuelve el error a mostrar, o
  /// `null` si siguio. Mientras espera, el boton carga.
  final Future<String?> Function() onContinue;

  /// Nombre que devolvio el SAIME. Puede faltar o venir completo y en
  /// mayusculas: se usa solo la primera palabra.
  final String? firstName;

  /// `true` si la persona ya tenia cuenta en el portal y solo crea su clave
  /// nueva; `false` si la cuenta se crea.
  final bool existingAccount;

  /// Usuario del portal, si el proceso lo devolvio. Puede faltar aunque la
  /// cuenta exista: entonces no se muestra.
  final String? username;

  /// Empresas de la persona (B-35). `null` si no se pudieron leer: entonces
  /// no se pinta la seccion, ni se dice que no tiene.
  final PersonCompanies? companies;

  /// Flecha de volver.
  final VoidCallback? onBack;

  @override
  State<ActivationCaseView> createState() => _ActivationCaseViewState();
}

class _ActivationCaseViewState extends State<ActivationCaseView> {
  bool _submitting = false;
  String? _error;

  bool get _hadAccount => widget.existingAccount;

  Future<void> _continue() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onContinue();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  String get _title {
    final name = activationFirstName(widget.firstName);
    final rest = _hadAccount
        ? 'encontramos tu cuenta'
        : 'vamos a crear tu cuenta';
    if (name == null) return rest[0].toUpperCase() + rest.substring(1);
    return '$name, $rest';
  }

  @override
  Widget build(BuildContext context) {
    final hadAccount = _hadAccount;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: _title,
      subtitle: hadAccount
          ? 'Ya tenías usuario en el portal. Lo conservas y creas tu clave '
                'nueva.'
          : 'Es tu primera vez en el SENIAT en línea. Te toma pocos minutos.',
      footer: AppButton.primary(
        key: const Key('activation_case_continue'),
        label: 'Continuar',
        showArrow: true,
        isLoading: _submitting,
        onPressed: _submitting ? null : _continue,
      ),
      children: [
        if (_error case final error?)
          InfoBanner.error(
            key: const Key('activation_case_error'),
            message: error,
          ),
        if (widget.username case final username?)
          CredentialCard(
            value: username,
            label: 'Tu usuario',
            note: 'Es el mismo de siempre.',
          ),
        if (widget.companies case final companies?)
          PersonCompaniesSection(companies: companies, withNotice: true),
        const SizedBox(height: AppSpacing.xxs),
        const Text('Lo que sigue', style: AppTypography.sectionTitle),
        GroupedList(
          rows: [
            ListRow(
              icon: LucideIcons.mail,
              title: 'Correo y teléfono',
              description: hadAccount
                  ? 'Confirmas que siguen siendo tuyos con un código.'
                  : 'Los verificas con un código.',
            ),
            ListRow(
              icon: LucideIcons.mapPin,
              title: 'Domicilio fiscal',
              description: hadAccount
                  ? 'Lo confirmas o lo corriges.'
                  : 'Escribes dónde vives o trabajas.',
            ),
            ListRow(
              icon: LucideIcons.keyRound,
              title: hadAccount ? 'Clave nueva' : 'Usuario y clave',
              description: 'Sirven en la app y en el portal web.',
            ),
          ],
        ),
      ],
    );
  }
}
