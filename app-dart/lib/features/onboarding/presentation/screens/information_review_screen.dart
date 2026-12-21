import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/phone_mask_formatter.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

/// Resumen de la informacion reunida antes de terminar la activacion.
///
/// No navega: informa que se quiere editar mediante callbacks. El router
/// decide a que tramo volver y garantiza que, al completarlo, se regrese a
/// este resumen en los dos caminos de persona natural.
///
/// Es la de "Soy nuevo" (`ob-revision-nueva`): corrige cada dato por separado.
/// Quien ya tenia cuenta hace su onboarding por la reactivacion, que no tiene
/// revision (decision del 2026-11-11).
class InformationReviewScreen extends StatelessWidget {
  /// Crea la pantalla de revision.
  const InformationReviewScreen({
    required this.process,
    required this.data,
    required this.onContinue,
    super.key,
    this.onBack,
    this.onEditAddress,
    this.onEditEmail,
    this.onEditPhone,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Datos acumulados por el onboarding.
  final OnboardingData data;

  /// Confirma el resumen y continua el flujo.
  final VoidCallback onContinue;

  /// Regresa al paso anterior.
  final VoidCallback? onBack;

  /// Corrige el domicilio fiscal.
  final VoidCallback? onEditAddress;

  /// Corrige el correo.
  final VoidCallback? onEditEmail;

  /// Corrige el telefono.
  final VoidCallback? onEditPhone;

  /// Cedula con puntos y guion: `V-12.345.678`.
  static String _formatId(String nationality, String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '${nationality.toUpperCase()}-$grouped';
  }

  String get _fullName {
    final saime = data.saimeIdentity;
    return [saime?.givenNames, saime?.surnames]
        .whereType<String>()
        .join(' ')
        .ifEmpty(data.identity?.fullName ?? 'Tu identidad');
  }

  /// Filas de "Revise sus datos" (`ob-revision-nueva` de SeniatApp 2).
  ///
  /// El correo, el telefono y el domicilio se corrigen aunque el expediente
  /// ya este abierto: el codigo nuevo reemplaza el contacto en el servidor y
  /// el domicilio se reemplaza con `PUT`. La identidad viene del SAIME: se
  /// ve, no se cambia.
  List<ListRow> get _newPersonRows => [
    ListRow(
      icon: LucideIcons.idCard,
      title: _fullName,
      description:
          '${_formatId(data.nationality, data.idNumber)}, rostro validado '
          'con el SAIME',
    ),
    ListRow(
      icon: LucideIcons.mail,
      title: 'Correo',
      description: data.email.value,
      onTap: onEditEmail,
    ),
    ListRow(
      icon: LucideIcons.phone,
      title: 'Teléfono',
      description: PhoneMaskFormatter.mask(data.phone.value),
      onTap: onEditPhone,
    ),
    ListRow(
      icon: LucideIcons.mapPin,
      title: 'Domicilio fiscal',
      description: data.address.oneLine,
      onTap: onEditAddress,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ProcessScaffold.at(
      process,
      onBack: onBack,
      title: 'Revisa tus datos',
      subtitle: 'Presiona cualquier opción para corregir.',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: _newPersonRows,
        ),
        AppButton.primary(
          key: const Key('information_review_continue'),
          label: 'Todo está correcto',
          showArrow: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

extension on String {
  /// Este texto, o [fallback] si esta vacio.
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
