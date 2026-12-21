import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/upper_case_formatter.dart';

/// Los campos del domicilio fiscal con los catalogos del padron.
///
/// Los textos se escriben en mayusculas, como los guarda el padron.
///
/// Lo usan el paso 7 del onboarding, la edicion del domicilio desde Perfil y
/// el asistente "Actualizar RIF": por eso vive en `core`.
///
/// La geografia es una cascada —estado, municipio, parroquia, ciudad— y el
/// codigo postal cuelga del estado, porque es lo unico por lo que el padron
/// filtra las zonas. Cambiar un nivel vacia todo lo que depende de el: una
/// parroquia de otro municipio es una direccion que el backend no rechaza y
/// que nadie puede encontrar.
///
/// No tiene `Form` propio: sus campos validan con el del padre. Avisa el
/// domicilio por [onChanged] en el primer frame —con los rotulos ya tomados
/// del catalogo— y en cada cambio. Recibe el repositorio por constructor y
/// lleva el estado de cada selector el mismo: asi se monta en un test sin
/// `ProviderScope`, y el reintento es un boton y no el de Riverpod.
class FiscalAddressFields extends StatefulWidget {
  /// Crea los campos.
  const FiscalAddressFields({
    required this.initial,
    required this.catalogs,
    required this.onChanged,
    super.key,
    this.enabled = true,
    this.geographyGrid = false,
  });

  /// `true` para el acomodo del kit v3 (`PasoDomicilio`): los selectores de
  /// la geografia de a dos por fila desde 360 de ancho.
  final bool geographyGrid;

  /// Valores iniciales. Se leen una sola vez, al montarse.
  final FiscalAddress initial;

  /// Fuente de los catalogos.
  final AddressCatalogRepository catalogs;

  /// Recibe el domicilio cada vez que cambia.
  final ValueChanged<FiscalAddress> onChanged;

  /// `false` deja los campos a la vista pero sin edicion.
  final bool enabled;

  @override
  State<FiscalAddressFields> createState() => _FiscalAddressFieldsState();
}

/// Los nueve selectores, con lo que los distingue.
enum _Select {
  state('Estado', 'Selecciona un estado'),
  municipality('Municipio', 'Selecciona un municipio'),
  parish('Parroquia', 'Selecciona una parroquia'),
  city('Ciudad', 'Selecciona una ciudad'),
  postalZone('Código postal', 'Selecciona un código postal'),
  sectorType('Tipo de sector', 'Urbanización, barrio…'),
  roadType('Tipo de vía', 'Calle, avenida…'),
  buildingType('Tipo de edificación', 'Edificio, casa…'),
  premisesType('Tipo de local', 'Apartamento, oficina…');

  const _Select(this.label, this.placeholder);

  final String label;
  final String placeholder;

  /// Los que se vacian al cambiar este.
  List<_Select> get dependents => switch (this) {
    state => const [municipality, parish, city, postalZone],
    municipality => const [parish, city],
    parish => const [city],
    _ => const [],
  };

  /// Los que se piden al elegir este.
  List<_Select> get children => switch (this) {
    state => const [municipality, postalZone],
    municipality => const [parish],
    parish => const [city],
    _ => const [],
  };
}

/// Estado de un selector.
class _Slot {
  CatalogOption? value;
  List<CatalogOption>? options;
  bool isLoading = false;
  String? error;

  /// Sube cada vez que el selector se vacia: una respuesta que llega con un
  /// numero viejo es de un padre que ya no esta elegido y se descarta.
  int generation = 0;

  void reset() {
    value = null;
    options = null;
    isLoading = false;
    error = null;
    generation++;
  }
}

/// Los campos de texto, en el orden del formulario.
enum _Text {
  sectorName(
    'Nombre del sector',
    isRequired: true,
    hint: 'Ej. La Castellana',
  ),
  roadName('Nombre de la vía', isRequired: true, hint: 'Ej. Avenida Principal'),
  buildingName(
    'Nombre o número de la edificación',
    isRequired: true,
    hint: 'Ej. Residencias El Parque',
  ),
  // El padron no tiene columna de piso: va dentro del nombre del local, igual
  // que en el ejemplo del propio backend ("PISO 4").
  premisesName(
    'Número o nombre del local',
    isRequired: true,
    hint: 'Ej. Piso 4, oficina 8-B',
  ),
  reference(
    'Punto de referencia',
    hint: 'Ej. Frente al parque, al lado del banco',
  );

  const _Text(this.label, {this.isRequired = false, this.hint});

  final String label;
  final bool isRequired;
  final String? hint;
}

/// Lo unico que se puede escribir en un texto del domicilio, ya en
/// mayusculas: letras del espanol, digitos, espacio y `. , - / #`.
///
/// Un emoji o un simbolo llegan al padron como `?` y salen asi en el
/// comprobante de RIF: se cortan al teclear y al pegar.
const _addressCharacter = r'A-Z0-9ÁÉÍÓÚÜÑ .,\-/#';

final _addressAllowed = FilteringTextInputFormatter.allow(
  RegExp('[$_addressCharacter]'),
);
final _addressRejected = RegExp('[^$_addressCharacter]');

/// Sin espacios dobles: al quitar un emoji entre dos palabras quedarian dos,
/// y el comprobante los muestra como un hueco.
final _singleSpaces = FilteringTextInputFormatter.deny(RegExp('(?<= ) '));

/// [value] como quedaria escrito en el formulario: en mayusculas y sin lo
/// que el teclado no dejaria poner.
@visibleForTesting
String sanitizeAddressText(String value) => value
    .toUpperCase()
    .replaceAll(_addressRejected, '')
    .replaceAll(RegExp(' {2,}'), ' ')
    .trim();

class _FiscalAddressFieldsState extends State<FiscalAddressFields> {
  final Map<_Select, _Slot> _slots = {
    for (final select in _Select.values) select: _Slot(),
  };
  // Lo precargado pasa por la misma regla que lo tecleado: un domicilio a
  // medio escribir en minusculas se veria distinto, y uno del padron con
  // emojis los volveria a mandar al guardar.
  late final Map<_Text, TextEditingController> _texts = {
    for (final (field, value) in [
      (_Text.sectorName, widget.initial.sectorName),
      (_Text.roadName, widget.initial.roadName),
      (_Text.buildingName, widget.initial.buildingName),
      (_Text.premisesName, widget.initial.premisesName),
      (_Text.reference, widget.initial.reference),
    ])
      field: TextEditingController(text: sanitizeAddressText(value)),
  };

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _slots[_Select.state]!.value = initial.state;
    _slots[_Select.municipality]!.value = initial.municipality;
    _slots[_Select.parish]!.value = initial.parish;
    _slots[_Select.city]!.value = initial.city;
    _slots[_Select.postalZone]!.value = initial.postalZone;
    _slots[_Select.sectorType]!.value = initial.sectorType;
    _slots[_Select.roadType]!.value = initial.roadType;
    _slots[_Select.buildingType]!.value = initial.buildingType;
    _slots[_Select.premisesType]!.value = initial.premisesType;

    for (final controller in _texts.values) {
      controller.addListener(_notify);
    }

    // Se pide todo lo que ya tiene sus padres elegidos: los cinco planos
    // siempre, y la geografia hasta donde llegue lo que venia elegido.
    for (final select in _Select.values) {
      unawaited(_load(select));
    }

    // El padre arranca con el domicilio que armaria este widget, y no con el
    // que recibio: sin local, por ejemplo, el nombre del local no viaja.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notify();
    });
  }

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _code(_Select select) => _slots[select]!.value?.code;

  /// `true` si los padres de [select] estan elegidos.
  bool _canRequest(_Select select) {
    final state = _code(_Select.state);
    final municipality = _code(_Select.municipality);
    return switch (select) {
      _Select.municipality || _Select.postalZone => state != null,
      _Select.parish => state != null && municipality != null,
      _Select.city =>
        state != null && municipality != null && _code(_Select.parish) != null,
      _ => true,
    };
  }

  /// La consulta de [select]. Solo se llama si [_canRequest].
  Future<Result<List<CatalogOption>>> _request(_Select select) {
    final catalogs = widget.catalogs;
    final state = _code(_Select.state) ?? '';
    final municipality = _code(_Select.municipality) ?? '';
    final parish = _code(_Select.parish) ?? '';
    return switch (select) {
      _Select.state => catalogs.states(),
      _Select.municipality => catalogs.municipalities(state: state),
      _Select.parish => catalogs.parishes(
        state: state,
        municipality: municipality,
      ),
      _Select.city => catalogs.cities(
        state: state,
        municipality: municipality,
        parish: parish,
      ),
      _Select.postalZone => catalogs.postalZones(state: state),
      _Select.sectorType => catalogs.sectorTypes(),
      _Select.roadType => catalogs.roadTypes(),
      _Select.buildingType => catalogs.buildingTypes(),
      _Select.premisesType => catalogs.premisesTypes(),
    };
  }

  Future<void> _load(_Select select) async {
    if (!_canRequest(select)) return;
    final slot = _slots[select]!;
    final generation = slot.generation;
    final request = _request(select);
    setState(() {
      slot
        ..isLoading = true
        ..error = null;
    });

    final result = await request;
    if (!mounted || slot.generation != generation) return;
    setState(() {
      slot.isLoading = false;
      switch (result) {
        case Success(:final value):
          slot.options = value;
          // El valor que precarga Perfil trae el texto de la fila del padron,
          // que no tiene por que ser el del catalogo. Se toma la opcion real
          // para que la revision muestre lo mismo que el selector.
          final code = slot.value?.code;
          for (final option in value) {
            if (option.code == code) slot.value = option;
          }
        case Error(:final failure):
          slot.error = failure.message;
      }
    });
    _notify();
  }

  void _choose(_Select select, CatalogOption option) {
    if (_slots[select]!.value == option) return;
    setState(() {
      _slots[select]!.value = option;
      for (final dependent in select.dependents) {
        _slots[dependent]!.reset();
      }
    });
    _notify();
    for (final child in select.children) {
      unawaited(_load(child));
    }
  }

  bool get _hasPremises {
    final premises = _slots[_Select.premisesType]!.value;
    return premises != null &&
        premises.code != CatalogOption.premisesNotApplicable.code;
  }

  String _text(_Text field) => _texts[field]!.text.trim();

  FiscalAddress _current() => FiscalAddress(
    state: _slots[_Select.state]!.value,
    municipality: _slots[_Select.municipality]!.value,
    parish: _slots[_Select.parish]!.value,
    city: _slots[_Select.city]!.value,
    postalZone: _slots[_Select.postalZone]!.value,
    sectorType: _slots[_Select.sectorType]!.value,
    sectorName: _text(_Text.sectorName),
    roadType: _slots[_Select.roadType]!.value,
    roadName: _text(_Text.roadName),
    buildingType: _slots[_Select.buildingType]!.value,
    buildingName: _text(_Text.buildingName),
    premisesType: _slots[_Select.premisesType]!.value,
    premisesName: _hasPremises ? _text(_Text.premisesName) : '',
    reference: _text(_Text.reference),
  );

  void _notify() => widget.onChanged(_current());

  String? _requiredValidator(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Completa este campo.' : null;

  Widget _select(_Select select) {
    final slot = _slots[select]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: CatalogSelectField(
        fieldKey: 'address_select_${select.name}',
        label: select.label,
        placeholder: select.placeholder,
        options: slot.options,
        value: slot.value,
        isLoading: slot.isLoading,
        errorMessage: slot.error,
        onChanged: widget.enabled && _canRequest(select)
            ? (option) => _choose(select, option)
            : null,
        onRetry: () => unawaited(_load(select)),
      ),
    );
  }

  Widget _field(_Text field) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppTextField(
      key: Key('address_field_${field.name}'),
      label: field.label,
      controller: _texts[field],
      enabled: widget.enabled,
      isRequired: field.isRequired,
      hint: field.hint,
      // El padron guarda el domicilio en mayusculas: se escribe asi. El
      // filtro va despues, porque solo conoce las mayusculas.
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        const UpperCaseFormatter(),
        _addressAllowed,
        _singleSpaces,
      ],
      textInputAction: field == _Text.reference
          ? TextInputAction.done
          : TextInputAction.next,
      validator: field.isRequired ? _requiredValidator : null,
    ),
  );

  /// Ancho desde el cual la geografia va de a dos por fila.
  static const _gridMinWidth = 360.0;

  Widget _geography() {
    final selects = [
      _Select.state,
      _Select.municipality,
      _Select.parish,
      _Select.city,
      _Select.postalZone,
    ];
    if (!widget.geographyGrid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final select in selects) _select(select)],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _gridMinWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final select in selects) _select(select)],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < selects.length; i += 2)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _select(selects[i])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: i + 1 < selects.length
                        ? _select(selects[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _geography(),
        _select(_Select.sectorType),
        _field(_Text.sectorName),
        _select(_Select.roadType),
        _field(_Text.roadName),
        _select(_Select.buildingType),
        _field(_Text.buildingName),
        _select(_Select.premisesType),
        if (_hasPremises) _field(_Text.premisesName),
        _field(_Text.reference),
      ],
    );
  }
}
