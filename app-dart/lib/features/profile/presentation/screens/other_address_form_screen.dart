import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/profile/domain/other_address.dart';

/// Agregar o editar una de las otras direcciones: el `FormDireccion` del
/// diseno (SeniatApp 3, `perfil-datos.tsx`).
///
/// El selector «Nombre o etiqueta» del diseno es aca el tipo de direccion:
/// el padron no guarda etiquetas, y el tipo es lo que el backend pide
/// (`addressTypeCode`). La ubicacion usa los mismos campos que el domicilio
/// fiscal.
///
/// No navega ni escribe: [onSubmit] lo hace y devuelve el texto a mostrar, o
/// `null` si ya salio de la pantalla.
class OtherAddressFormScreen extends StatefulWidget {
  /// Crea el formulario. Sin [editing], agrega.
  const OtherAddressFormScreen({
    required this.catalogs,
    required this.onSubmit,
    super.key,
    this.editing = false,
    this.initial,
    this.onBack,
    this.blockedMessage,
    this.onBlockedRetry,
  });

  /// `true` si edita una direccion: cambia el titulo.
  final bool editing;

  /// La direccion que se edita. Con [editing] y sin ella, la direccion ya
  /// no esta en la lista y el router lo dice con [blockedMessage].
  final OtherAddress? initial;

  /// Fuente de los catalogos de la ubicacion.
  final AddressCatalogRepository catalogs;

  /// Guarda. Devuelve el texto del error, o `null` si salio bien.
  final Future<String?> Function(OtherAddressType type, FiscalAddress address)
  onSubmit;

  /// Vuelve a Domicilios. Tambien es «Cancelar».
  final VoidCallback? onBack;

  /// Por que no se puede guardar aca, o `null` si se puede. Con la sesion de
  /// una empresa pide `MANAGE_COMPANY_DATA`, como el domicilio fiscal.
  final String? blockedMessage;

  /// Reintentar junto a [blockedMessage], cuando no se pudieron leer los
  /// permisos.
  final VoidCallback? onBlockedRetry;

  /// Texto al guardar sin cambios: la escritura audita y renueva el
  /// certificado aunque no cambie nada.
  static const unchangedMessage =
      'Modifica al menos un dato de la dirección para guardar.';

  @override
  State<OtherAddressFormScreen> createState() => _OtherAddressFormScreenState();
}

class _OtherAddressFormScreenState extends State<OtherAddressFormScreen> {
  static final List<CatalogOption> _typeOptions = [
    for (final type in OtherAddressType.values)
      CatalogOption(code: type.code, label: type.label),
  ];

  final _formKey = GlobalKey<FormState>();
  late OtherAddressType? _type = widget.initial?.type;

  /// Ultimo valor de los campos. Los campos lo avisan en el primer frame.
  late FiscalAddress _address =
      widget.initial?.address ?? const FiscalAddress();
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final type = _type;
    if (type == null) return;
    final initial = widget.initial;
    if (initial != null &&
        initial.type == type &&
        _address.sameAs(initial.address)) {
      setState(() => _error = OtherAddressFormScreen.unchangedMessage);
      return;
    }

    setState(() => _saving = true);
    final message = await widget.onSubmit(type, _address);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.editing ? 'Editar dirección' : 'Agregar dirección';
    if (widget.blockedMessage case final blocked?) {
      return InternalScaffold(
        title: title,
        onBack: widget.onBack,
        children: [
          InfoBanner.info(
            key: const Key('other_address_blocked'),
            message: blocked,
          ),
          if (widget.onBlockedRetry case final retry?)
            AppButton.secondary(
              key: const Key('other_address_blocked_retry'),
              label: 'Reintentar',
              icon: LucideIcons.refreshCw,
              onPressed: retry,
            ),
        ],
      );
    }

    return InternalScaffold(
      title: title,
      onBack: _saving ? null : widget.onBack,
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CatalogSelectField(
                fieldKey: 'other_address_type',
                label: 'Tipo de dirección',
                placeholder: 'Selecciona un tipo',
                options: _typeOptions,
                value: _typeOptions
                    .where((option) => option.code == _type?.code)
                    .firstOrNull,
                onChanged: _saving
                    ? null
                    : (option) => setState(() {
                        _type = OtherAddressType.fromCode(option.code);
                        _error = null;
                      }),
                // La lista es de la app: no hay carga que reintentar.
                onRetry: () {},
              ),
              const SizedBox(height: AppSpacing.md),
              FiscalAddressFields(
                initial: _address,
                catalogs: widget.catalogs,
                enabled: !_saving,
                // Sin setState: el valor solo se lee al guardar. El error de
                // la repetida se va cuando la persona toca el formulario.
                onChanged: (value) {
                  _address = value;
                  if (_error != null && !_saving) {
                    setState(() => _error = null);
                  }
                },
              ),
            ],
          ),
        ),
        // Encima del boton: es donde la persona esta mirando al tocarlo.
        if (_error case final message?)
          InfoBanner.error(
            key: const Key('other_address_error'),
            message: message,
          ),
        AppButton.primary(
          key: const Key('other_address_save'),
          label: 'Guardar dirección',
          isLoading: _saving,
          onPressed: _saving ? null : () => unawaited(_save()),
        ),
        AppButton.ghost(
          key: const Key('other_address_cancel'),
          label: 'Cancelar',
          onPressed: _saving ? null : widget.onBack,
        ),
      ],
    );
  }
}
