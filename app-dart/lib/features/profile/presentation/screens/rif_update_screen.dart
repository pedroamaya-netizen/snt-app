import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';

const _unavailable = 'No disponible';

/// "Actualizar RIF": el `ActualizarRif` del prototipo v3, tres pasos y el
/// resultado.
///
/// 1. Datos actuales (solo lectura). 2. Modificaciones: la dirección fiscal.
/// 3. Confirmación con el valor anterior y el nuevo.
///
/// **Solo cambia el domicilio fiscal.** El correo y los telefonos se cambian
/// en Editar perfil, con codigo al dato nuevo (auth-service, desde el
/// 2026-11-16), y backend saco esas escrituras de `tax-payer` (guia del
/// 2026-11-30, punto 4). Las otras direcciones se administran en Domicilios.
/// La escritura es inmediata y no una solicitud pendiente, asi que no hay
/// numero de solicitud. Si no se guarda, el error queda en la confirmacion.
///
/// **Sin domicilio fiscal en el padron, el asistente lo registra.** Desde
/// backend `12887e1c` (develop, 2026-11-16) el `PUT addresses/me` del titular
/// crea la fila si no existe: el paso 1 lo dice, el 2 arranca vacio y la
/// confirmacion muestra cada dato como nuevo.
class RifUpdateScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const RifUpdateScreen({
    required this.catalogs,
    super.key,
    this.onBack,
    this.startWithAddress = false,
    this.onViewReceipt,
    this.onHome,
    this.blockedMessage,
    this.onBlockedRetry,
  });

  /// Reintentar junto a [blockedMessage], cuando el bloqueo es porque no se
  /// pudieron leer los permisos y no porque falten.
  final VoidCallback? onBlockedRetry;

  /// Por que no se puede actualizar aqui, o `null` si se puede. Con la
  /// sesion de una empresa, el domicilio pide `MANAGE_COMPANY_DATA` (T1): sin
  /// el permiso el servidor responde 403 al final del asistente.
  final String? blockedMessage;

  /// Fuente de los catalogos del domicilio.
  final AddressCatalogRepository catalogs;

  /// Sale del asistente desde el paso 1.
  final VoidCallback? onBack;

  /// `true` al venir de Domicilios: arranca en el paso 2 (anexo B de la spec,
  /// inconsistencia 1).
  final bool startWithAddress;

  /// Vuelve al comprobante, avisando que hubo cambios.
  final VoidCallback? onViewReceipt;

  /// Vuelve al Inicio.
  final VoidCallback? onHome;

  @override
  ConsumerState<RifUpdateScreen> createState() => _RifUpdateScreenState();
}

class _RifUpdateScreenState extends ConsumerState<RifUpdateScreen> {
  static const _steps = ['Datos actuales', 'Modificaciones', 'Confirmación'];

  late int _step = widget.startWithAddress ? 2 : 1;
  final _addressFormKey = GlobalKey<FormState>();

  /// Ultimo valor del bloque del domicilio. Sobrevive a ir y volver del
  /// paso 2: el bloque se vuelve a montar con el.
  FiscalAddress? _address;
  String? _stepError;

  void _goTo(int step) {
    setState(() {
      _step = step;
      _stepError = null;
    });
  }

  void _back() {
    if (ref.read(rifUpdateProvider).isSubmitting) return;
    switch (_step) {
      case 1:
        widget.onBack?.call();
      case 4:
        widget.onViewReceipt?.call();
      default:
        _goTo(_step - 1);
    }
  }

  /// Valida el paso 2, fija el pedido y pasa a la confirmacion.
  void _continueFromChanges(FiscalAddress? current) {
    if (!(_addressFormKey.currentState?.validate() ?? false)) return;
    // Sin tocar el formulario, `_address` sigue en `null`: es el actual.
    final address = _address ?? current;
    // Pedir el mismo domicilio no es un cambio: igual pasaria por una
    // escritura que audita y renueva el certificado.
    if (address == null || (current != null && address.sameAs(current))) {
      setState(
        () => _stepError = current == null
            ? 'Completa la dirección fiscal para continuar.'
            : 'Modifica al menos un dato de la dirección fiscal para '
                  'continuar.',
      );
      return;
    }
    setState(() => _stepError = null);
    ref.read(rifUpdateProvider.notifier).setRequest(address: address);
    _goTo(3);
  }

  /// Escribe lo pedido. Con algo guardado pasa al resultado, que dice dato
  /// por dato como salio; si no se guardo nada, el error queda en la
  /// confirmacion con "Reintentar".
  Future<void> _send() async {
    final result = await ref.read(rifUpdateProvider.notifier).submit();
    if (!mounted) return;
    final savedAny = result.requested.any(
      (field) => result.outcomeOf(field) is WriteSaved,
    );
    if (savedAny) _goTo(4);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.blockedMessage case final blocked?) {
      return InternalScaffold(
        title: 'Actualizar RIF',
        onBack: widget.onBack,
        children: [
          InfoBanner.info(
            key: const Key('rif_update_blocked'),
            message: blocked,
          ),
          if (widget.onBlockedRetry case final retry?)
            AppButton.secondary(
              key: const Key('company_session_retry'),
              label: 'Reintentar',
              icon: LucideIcons.refreshCw,
              onPressed: retry,
            ),
        ],
      );
    }
    final profile = ref.watch(profileProvider);
    final address = ref.watch(fiscalAddressProvider);
    final update = ref.watch(rifUpdateProvider);
    final failed = profile.hasError || address.hasError;
    final ready = profile.hasValue && address.hasValue;
    final current = address.value;
    // `null` con datos es "el padron no tiene domicilio fiscal": la misma
    // escritura lo crea.
    final noAddress = ready && current == null;

    final (title, subtitle) = switch (_step) {
      1 => (
        _steps[0],
        'Presiona para actualizar algún dato.',
      ),
      2 => (
        _steps[1],
        noAddress
            ? 'Escribe la dirección de tu domicilio fiscal.'
            : 'Cambia solo los datos de la dirección que necesitas '
                  'actualizar.',
      ),
      3 => (_steps[2], null),
      _ => (null, null),
    };

    return ProcessScaffold(
      // Una hoja por paso: cada paso arranca arriba.
      key: ValueKey(_step),
      processName: 'Actualizar RIF',
      step: _step,
      totalSteps: _steps.length,
      showsStepLabel: _step <= _steps.length,
      title: title,
      subtitle: subtitle,
      onBack: _back,
      children: switch (_step) {
        // Desde Domicilios se entra directo al paso 2. Sin el domicilio
        // cargado, el formulario arrancaria vacio y no se rellena despues:
        // hasta tenerlo se ve la carga o el error del paso 1.
        1 || 2 when _step == 1 || !ready || failed => _currentData(
          profile.value,
          current,
          ready: ready,
          failed: failed,
          noAddress: noAddress,
        ),
        2 => _changes(current),
        3 => _confirmation(profile.value, current, update),
        _ => _result(update),
      },
    );
  }

  List<Widget> _currentData(
    UserProfile? profile,
    FiscalAddress? address, {
    required bool ready,
    required bool failed,
    required bool noAddress,
  }) {
    if (failed) {
      return [
        const InfoBanner.error(
          key: Key('rif_update_load_error'),
          message: 'No fue posible cargar tus datos actuales.',
        ),
        AppButton.secondary(
          label: 'Reintentar',
          icon: LucideIcons.refreshCw,
          onPressed: () => ref
            ..invalidate(profileProvider)
            ..invalidate(fiscalAddressProvider),
        ),
        const AppButton.primary(
          key: Key('rif_update_continue'),
          label: 'Continuar',
          showArrow: true,
          onPressed: null,
        ),
      ];
    }
    if (!ready || profile == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: SeniatLoader(width: 72)),
        ),
      ];
    }

    return [
      TabSection(
        title: 'Información fiscal',
        child: DataList(
          rows: [
            ('RIF', profile.taxId),
            ('Nombre(s)', profile.givenNames ?? _unavailable),
            ('Apellido(s)', profile.surnames ?? _unavailable),
            ('Correo electrónico', _maskEmail(profile.email)),
            ('Cierre fiscal', profile.fiscalYearEnd ?? _unavailable),
            ('Cargas familiares', _unavailable),
          ],
        ),
      ),
      TabSection(
        title: 'Dirección fiscal',
        child: noAddress
            ? const InfoBanner.info(
                key: Key('rif_update_no_address'),
                message:
                    'Todavía no tienes un domicilio fiscal registrado. '
                    'Puedes registrarlo en el siguiente paso.',
              )
            : DataList(
                rows: [
                  (
                    'Ciudad y estado',
                    _join(address?.city?.label, address?.state?.label),
                  ),
                  (
                    'Municipio y parroquia',
                    _join(
                      address?.municipality?.label,
                      address?.parish?.label,
                    ),
                  ),
                  ('Sector', _pair(address?.sectorType, address?.sectorName)),
                  ('Vialidad', _pair(address?.roadType, address?.roadName)),
                  (
                    'Edificación',
                    _pair(address?.buildingType, address?.buildingName),
                  ),
                  ('Local', _premises(address)),
                  ('Teléfono', profile.phone),
                ],
              ),
      ),
      AppButton.primary(
        key: const Key('rif_update_continue'),
        label: 'Continuar',
        showArrow: true,
        onPressed: () => _goTo(2),
      ),
    ];
  }

  List<Widget> _changes(FiscalAddress? current) {
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Dirección fiscal', style: AppTypography.optionTitle),
            const SizedBox(height: AppSpacing.sm),
            Form(
              key: _addressFormKey,
              child: FiscalAddressFields(
                initial: _address ?? current ?? const FiscalAddress(),
                catalogs: widget.catalogs,
                // Sin setState: el valor solo se lee al continuar.
                onChanged: (value) => _address = value,
              ),
            ),
          ],
        ),
      ),
      // Encima del boton: es donde la persona esta mirando al tocarlo.
      if (_stepError case final message?)
        InfoBanner.error(
          key: const Key('rif_update_step_error'),
          message: message,
        ),
      AppButton.primary(
        key: const Key('rif_update_continue'),
        label: 'Continuar',
        showArrow: true,
        onPressed: () => _continueFromChanges(current),
      ),
    ];
  }

  List<Widget> _confirmation(
    UserProfile? profile,
    FiscalAddress? current,
    RifUpdate update,
  ) {
    final next = update.address;
    final rows = <_Change>[
      if (next != null) ..._addressChanges(current, next),
    ];
    final failure = [
      for (final field in update.requested)
        if (update.outcomeOf(field) case WriteFailed(:final message)) message,
    ].firstOrNull;
    final busy = update.isSubmitting;

    return [
      const InfoBanner.warning(
        title: 'Revisa los cambios antes de confirmar',
        message:
            'Al enviar la solicitud, los datos se actualizarán en el padrón '
            'del SENIAT.',
      ),
      TabSection(
        title: 'Cambios solicitados',
        child: AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0)
                  const Divider(height: 1, color: AppColors.neutral100),
                _ChangeRow(change: row),
              ],
            ],
          ),
        ),
      ),
      if (failure != null)
        InfoBanner.error(
          key: const Key('rif_update_send_error'),
          title: 'No fue posible enviar la solicitud',
          message: failure,
        ),
      AppButton.primary(
        key: const Key('rif_update_send'),
        label: failure != null ? 'Reintentar' : 'Enviar solicitud',
        showArrow: true,
        isLoading: busy,
        onPressed: busy ? null : () => unawaited(_send()),
      ),
    ];
  }

  List<Widget> _result(RifUpdate update) {
    final complete = update.isComplete;
    final busy = update.isSubmitting;
    return [
      if (complete)
        const OutcomeView(
          title: 'Actualización enviada',
          message: 'Tus datos quedaron actualizados en el padrón del SENIAT.',
        )
      else ...[
        const OutcomeView(
          tone: OutcomeTone.pending,
          title: 'No se pudieron guardar todos los datos',
          message:
              'Revisa el detalle e intenta de nuevo con los datos '
              'pendientes.',
        ),
        AppCard(
          child: Column(
            children: [
              for (final field in update.requested)
                _OutcomeRow(
                  label: _fieldLabel(field),
                  outcome: update.outcomeOf(field),
                ),
            ],
          ),
        ),
        AppButton.secondary(
          key: const Key('rif_update_retry'),
          label: 'Reintentar pendientes',
          icon: LucideIcons.refreshCw,
          isLoading: busy,
          onPressed: busy
              ? null
              : () => unawaited(ref.read(rifUpdateProvider.notifier).submit()),
        ),
      ],
      AppButton.primary(
        key: const Key('rif_update_home'),
        label: 'Volver al inicio',
        onPressed: busy ? null : widget.onHome,
      ),
      AppButton.secondary(
        key: const Key('rif_update_view_receipt'),
        label: 'Ver comprobante RIF',
        icon: LucideIcons.fileText,
        onPressed: busy ? null : widget.onViewReceipt,
      ),
    ];
  }
}

typedef _Change = ({String label, String before, String after});

String _fieldLabel(RifUpdateField field) => switch (field) {
  RifUpdateField.address => 'Dirección fiscal',
};

/// `mariana.salas@x` -> `maria***@x`. Lo que no es un correo ("No
/// registrado") se muestra tal cual.
String _maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) return email;
  final visible = at < 5 ? at : 5;
  return '${email.substring(0, visible)}***${email.substring(at)}';
}

String _pair(CatalogOption? type, String? name) {
  final parts = [
    type?.label,
    name?.trim(),
  ].nonNulls.where((part) => part.isNotEmpty);
  return parts.isEmpty ? _unavailable : parts.join(' ');
}

String _join(String? first, String? second) {
  final parts = [first, second].nonNulls;
  return parts.isEmpty ? _unavailable : parts.join(', ');
}

String _premises(FiscalAddress? address) =>
    address == null || !address.hasPremises
    ? _unavailable
    : _pair(address.premisesType, address.premisesName);

/// Las partes del domicilio que cambiaron.
///
/// Las de catalogo se comparan por codigo: el rotulo del padron y el del
/// catalogo pueden diferir sin que haya cambio.
/// Una parte del domicilio: rotulo, como se muestra y con que se compara.
typedef _AddressPart = (
  String label,
  String Function(FiscalAddress?) show,
  Object? Function(FiscalAddress?) identity,
);

List<_Change> _addressChanges(FiscalAddress? before, FiscalAddress after) {
  String text(String? value) => (value ?? '').trim().toUpperCase();
  final parts = <_AddressPart>[
    ('Estado', (a) => a?.state?.label ?? _unavailable, (a) => a?.state?.code),
    (
      'Municipio',
      (a) => a?.municipality?.label ?? _unavailable,
      (a) => a?.municipality?.code,
    ),
    (
      'Parroquia',
      (a) => a?.parish?.label ?? _unavailable,
      (a) => a?.parish?.code,
    ),
    ('Ciudad', (a) => a?.city?.label ?? _unavailable, (a) => a?.city?.code),
    (
      'Código postal',
      (a) => a?.postalZone?.label ?? _unavailable,
      (a) => a?.postalZone?.code,
    ),
    (
      'Sector',
      (a) => _pair(a?.sectorType, a?.sectorName),
      (a) => (a?.sectorType?.code, text(a?.sectorName)),
    ),
    (
      'Vialidad',
      (a) => _pair(a?.roadType, a?.roadName),
      (a) => (a?.roadType?.code, text(a?.roadName)),
    ),
    (
      'Edificación',
      (a) => _pair(a?.buildingType, a?.buildingName),
      (a) => (a?.buildingType?.code, text(a?.buildingName)),
    ),
    (
      'Local',
      _premises,
      (a) => (
        a?.premisesType?.code,
        a != null && a.hasPremises ? text(a.premisesName) : '',
      ),
    ),
    (
      'Punto de referencia',
      (a) {
        final value = a?.reference.trim() ?? '';
        return value.isEmpty ? _unavailable : value;
      },
      (a) => text(a?.reference),
    ),
  ];
  return [
    for (final (label, show, identity) in parts)
      if (identity(before) != identity(after))
        (
          label: label,
          // Sin domicilio previo no hay valor anterior que mostrar.
          before: before == null ? 'No registrado' : show(before),
          after: show(after),
        ),
  ];
}

/// Un cambio: el dato, y debajo el valor anterior y el nuevo, uno sobre el
/// otro para que un correo o una direccion larga no se partan.
class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change});

  final _Change change;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(change.label, style: AppTypography.dataValue),
          const SizedBox(height: 6),
          Text(
            'Valor anterior',
            style: AppTypography.tagLabel.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(change.before, style: AppTypography.dataLabel),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Valor nuevo',
            style: AppTypography.tagLabel.copyWith(
              color: AppColors.brand700,
            ),
          ),
          Text(change.after, style: AppTypography.dataValue),
        ],
      ),
    );
  }
}

class _OutcomeRow extends StatelessWidget {
  const _OutcomeRow({required this.label, required this.outcome});

  final String label;
  final WriteOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, color, status) = switch (outcome) {
      WriteSaved() => (
        LucideIcons.circleCheck,
        AppColors.success,
        'Guardado',
      ),
      WriteFailed(:final message) => (
        LucideIcons.circleAlert,
        AppColors.error,
        'No se pudo guardar: $message',
      ),
      WritePending() => (
        LucideIcons.clock,
        AppColors.textSecondary,
        'Pendiente',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(status, style: text.bodySmall?.copyWith(color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
