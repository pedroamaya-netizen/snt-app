import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// "Su nacionalidad": solo para una cedula `E` en "Soy nuevo", antes del
/// domicilio. El servidor la exige en el registro y el diseno no trae el
/// campo (decision de Ezequiel, 2026-11-08).
class NationalityScreen extends StatefulWidget {
  /// Crea la pantalla.
  const NationalityScreen({
    required this.process,
    required this.loadCountries,
    required this.onContinue,
    super.key,
    this.initial,
    this.onBack,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// Pide el catalogo de paises.
  final Future<Result<List<CatalogOption>>> Function() loadCountries;

  /// Pais ya elegido, si vuelve a la pantalla.
  final CatalogOption? initial;

  /// Sigue con el pais elegido.
  final ValueChanged<CatalogOption> onContinue;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  State<NationalityScreen> createState() => _NationalityScreenState();
}

class _NationalityScreenState extends State<NationalityScreen> {
  List<CatalogOption>? _countries;
  CatalogOption? _selected;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await widget.loadCountries();
    if (!mounted) return;
    setState(() {
      _loading = false;
      switch (result) {
        case Success(:final value):
          _countries = value;
        case Error(:final failure):
          _error = failure.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: '¿Cuál es tu nacionalidad?',
      subtitle:
          'Tu cédula es de extranjero. Elige el país de tu nacionalidad para '
          'registrarte.',
      footer: AppButton.primary(
        key: const Key('nationality_continue'),
        label: 'Continuar',
        showArrow: true,
        onPressed: selected == null ? null : () => widget.onContinue(selected),
      ),
      children: [
        CatalogSelectField(
          fieldKey: 'nationality_country',
          label: 'Nacionalidad',
          placeholder: 'Selecciona el país',
          options: _countries,
          value: _selected,
          isLoading: _loading,
          errorMessage: _error,
          onChanged: (option) => setState(() => _selected = option),
          onRetry: () => unawaited(_load()),
        ),
      ],
    );
  }
}
