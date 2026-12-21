import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/presentation/widgets/address_confirmed_card.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Paso 7: completar el domicilio fiscal con los catalogos del padron. Perfil
/// usa el mismo formulario para editar el domicilio registrado.
///
/// Los campos y su cascada viven en [FiscalAddressFields], que comparte con
/// el asistente "Actualizar RIF". Esta pantalla pone el encabezado, el `Form`
/// que los valida y el boton.
class AddressFormScreen extends StatefulWidget {
  /// Crea la pantalla.
  const AddressFormScreen({
    required this.address,
    required this.catalogs,
    required this.onReview,
    super.key,
    this.onBack,
    this.showsStep = true,
    this.process,
    this.title = 'Domicilio',
    this.subtitle = 'Será tu domicilio fiscal.',
    this.onConfirm,
    this.onConfirmed,
    this.onExit,
    this.exitLabel = 'Ir al inicio de sesión',
  });

  /// Salida cuando el domicilio no se puede escribir (solo en la vista v3).
  /// Con el, reemplaza a "Continuar": reintentar no sirve, y sin el la
  /// persona queda atrapada en el paso.
  final VoidCallback? onExit;

  /// Texto del boton de [onExit].
  final String exitLabel;

  /// Punto del proceso. Con el, la vista v3 (`PasoDomicilio`): confirma en
  /// el lugar y, a los 1,8 s, llama a [onConfirmed]. Sin el, la de hoy.
  final ProcessStep? process;

  /// Titulo de la vista v3; la empresa usa su domicilio fiscal propio.
  final String title;

  /// Bajada de la vista v3.
  final String subtitle;

  /// Escribe el domicilio antes de confirmarlo en el lugar (solo en la vista
  /// v3). Devuelve `null` si salio bien, o el mensaje de error. Sin el, se
  /// confirma sin escribir: "soy nuevo" lo manda despues de la revision.
  final Future<String?> Function(FiscalAddress address)? onConfirm;

  /// Sigue despues de confirmar en el lugar (solo en la vista v3).
  final VoidCallback? onConfirmed;

  /// Espera entre "Domicilio confirmado" y [onConfirmed] (`pasos.tsx`).
  static const confirmedFor = Duration(milliseconds: 1800);

  /// Valores iniciales: vacios la primera vez en el onboarding, los elegidos
  /// al volver a editar desde el resumen, o los del padron desde Perfil.
  final FiscalAddress address;

  /// `false` fuera del onboarding: en Perfil no hay "Paso 7 de 9".
  final bool showsStep;

  /// Fuente de los catalogos.
  final AddressCatalogRepository catalogs;

  /// Se llama con el domicilio completo al pasar a la revision.
  final ValueChanged<FiscalAddress> onReview;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late FiscalAddress _address = widget.address;

  /// `true` con el domicilio confirmado en el lugar (vista v3).
  bool _confirmed = false;
  Timer? _advance;

  /// `true` mientras [AddressFormScreen.onConfirm] esta en vuelo.
  bool _isSaving = false;

  /// Error del ultimo intento de escribir el domicilio.
  String? _error;

  /// Desplazamiento de la hoja: al confirmar, el aviso verde sale arriba y el
  /// boton quedo al final, asi que hay que subir para que se vea.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _advance?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _showConfirmation() {
    if (!_scroll.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onReview(_address);
    if (widget.process == null) return;
    if (widget.onConfirm case final confirm?) {
      setState(() {
        _isSaving = true;
        _error = null;
      });
      final error = await confirm(_address);
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error;
      });
      if (error != null) return;
    }
    unawaited(HapticFeedback.lightImpact());
    setState(() => _confirmed = true);
    _showConfirmation();
    _advance = Timer(AddressFormScreen.confirmedFor, () {
      if (!mounted) return;
      widget.onConfirmed?.call();
      // Al volver con el atras la pagina conserva su estado: el formulario
      // tiene que responder de nuevo, no quedarse atenuado y sin boton.
      setState(() => _confirmed = false);
    });
  }

  /// La direccion en dos lineas: via y edificacion; parroquia, municipio,
  /// estado y codigo postal.
  List<String> get _lines {
    String pair(CatalogOption? type, String name) =>
        [type?.label ?? '', name].where((p) => p.trim().isNotEmpty).join(' ');
    final street = [
      pair(_address.roadType, _address.roadName),
      pair(_address.buildingType, _address.buildingName),
      if (_address.hasPremises)
        pair(_address.premisesType, _address.premisesName),
    ].where((p) => p.isNotEmpty).join(', ');
    final place = [
      _address.parish?.label ?? '',
      _address.municipality?.label ?? '',
      _address.state?.label ?? '',
      _address.postalZone?.label ?? '',
    ].where((p) => p.trim().isNotEmpty).join(', ');
    return [street, place];
  }

  Widget _v3(ProcessStep process) => ProcessScaffold.at(
    process,
    scrollController: _scroll,
    onBack: widget.onBack,
    title: widget.title,
    subtitle: widget.subtitle,
    children: [
      if (_confirmed) AddressConfirmedCard(lines: _lines),
      IgnorePointer(
        key: const Key('address_form_locked'),
        ignoring: _confirmed || _isSaving,
        child: AnimatedOpacity(
          opacity: _confirmed ? 0.35 : 1,
          duration: const Duration(milliseconds: 500),
          child: ExcludeSemantics(
            excluding: _confirmed,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FiscalAddressFields(
                    initial: widget.address,
                    catalogs: widget.catalogs,
                    geographyGrid: true,
                    onChanged: (address) => setState(() => _address = address),
                  ),
                  // Junto al boton: con 14 campos, arriba no se veria.
                  if (_error case final error?) ...[
                    InfoBanner.error(
                      key: const Key('address_form_error'),
                      message: error,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (widget.onExit case final exit?)
                    AppButton.primary(
                      key: const Key('address_form_exit'),
                      label: widget.exitLabel,
                      onPressed: exit,
                    )
                  else if (!_confirmed)
                    AppButton.primary(
                      key: const Key('address_form_review'),
                      label: 'Continuar',
                      showArrow: true,
                      isLoading: _isSaving,
                      onPressed: _address.hasRequiredFields ? _submit : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final process = widget.process;
    if (process != null) return _v3(process);
    return OnboardingScaffold(
      header: OnboardingHeader(
        onBack: widget.onBack,
        step: widget.showsStep ? OnboardingStep.address.indicator : null,
        title: 'Datos del domicilio',
        subtitle: 'Completa los campos de la dirección.',
      ),
      bottomBar: BottomActionBar(
        children: [
          AppButton.primary(
            key: const Key('address_form_review'),
            label: 'Revisar y confirmar',
            icon: LucideIcons.arrowRight,
            iconPosition: AppButtonIconPosition.trailing,
            onPressed: _submit,
          ),
        ],
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FiscalAddressFields(
                initial: widget.address,
                catalogs: widget.catalogs,
                // Sin setState: el valor solo se lee al enviar.
                onChanged: (address) => _address = address,
              ),
              const InfoBanner.warning(
                message:
                    'Los campos con * son obligatorios para actualizar el '
                    'domicilio fiscal.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
