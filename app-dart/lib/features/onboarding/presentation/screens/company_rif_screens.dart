import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/presentation/saren_providers.dart';

/// Paso 1 del camino del RIF: buscar la empresa en SAREN.
class CompanyRifScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CompanyRifScreen({
    required this.process,
    required this.onFound,
    super.key,
    this.onBack,
    this.initialRif,
  });

  /// Paso de activacion que muestra el encabezado.
  final ProcessStep process;

  /// Se llama con la empresa que devolvio SAREN, personas incluidas.
  final ValueChanged<SarenCompany> onFound;

  /// Accion de volver.
  final VoidCallback? onBack;

  /// RIF crudo escrito desde otra entrada; precarga el campo sin buscar
  /// para que la persona revise la empresa antes de consultar SAREN.
  final String? initialRif;

  @override
  ConsumerState<CompanyRifScreen> createState() => _CompanyRifScreenState();
}

/// En que punto de la busqueda esta la pantalla.
enum _Status {
  /// Sin buscar.
  idle,

  /// Consultando SAREN.
  searching,

  /// SAREN devolvio la empresa.
  found,

  /// La consulta fallo; el motivo esta en `_failure`.
  failed,
}

class _CompanyRifScreenState extends ConsumerState<CompanyRifScreen> {
  final _numberController = TextEditingController();

  String _prefix = 'J';
  _Status _status = _Status.idle;

  /// Por que fallo la ultima consulta. Solo vale con [_Status.failed].
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    final rif = widget.initialRif;
    if (rif != null && RegExp(r'^[JGVE]\d{9}$').hasMatch(rif)) {
      _prefix = rif[0];
      _numberController.text = rif.substring(1);
    }
  }

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  String get _number => _numberController.text.trim();

  bool get _canSearch =>
      _number.length == 9 &&
      _status != _Status.searching &&
      _status != _Status.found;

  Future<void> _search() async {
    setState(() => _status = _Status.searching);

    final result = await ref
        .read(sarenRepositoryProvider)
        .findCompany(letter: _prefix, number: _number);
    if (!mounted) return;

    switch (result) {
      case Error(:final failure):
        setState(() {
          _status = _Status.failed;
          _failure = failure;
        });
      case Success(value: final company):
        setState(() => _status = _Status.found);

        // El comp muestra "Cargando datos…" antes de pasar a la ficha: es el
        // instante previo a navegar, no un estado donde haya que tocar de
        // nuevo.
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        widget.onFound(company);
        // Al volver del panel se puede buscar de nuevo.
        _resetSearch();
    }
  }

  /// Otro RIF es otra empresa: lo consultado deja de valer.
  void _resetSearch() => setState(() {
    _status = _Status.idle;
    _failure = null;
  });

  @override
  Widget build(BuildContext context) {
    return ProcessScaffold.at(
      widget.process,
      onBack: widget.onBack,
      title: 'Activa tu empresa con RIF asignado',
      subtitle:
          'La empresa ya tiene RIF del SAREN. Completa su expediente en el '
          'SENIAT.',
      children: [
        DocumentNumberField(
          key: const Key('company_rif_number'),
          label: 'Número de RIF asignado',
          type: _prefix,
          types: const ['J', 'G', 'V', 'E'],
          onTypeChanged: (value) {
            _prefix = value;
            _resetSearch();
          },
          controller: _numberController,
          hint: '123456789',
          helperText: 'Los nueve dígitos, sin guiones.',
          enabled: _status != _Status.searching,
          onChanged: (_) => _resetSearch(),
        ),
        if (_status == _Status.failed && _failure != null) ...[
          _FailureBanner(failure: _failure!),
        ],
        if (_status == _Status.found) ...[
          const InfoBanner.success(
            message: 'Empresa encontrada en el SAREN. Cargando sus datos…',
          ),
        ],
        AppButton.primary(
          key: const Key('company_rif_search'),
          label: 'Buscar empresa',
          showArrow: true,
          isLoading: _status == _Status.searching,
          onPressed: _canSearch ? _search : null,
        ),
      ],
    );
  }
}

/// Aviso de una consulta a SAREN que fallo.
///
/// El 404 y el 400 tienen texto propio porque dicen algo del RIF escrito. El
/// resto —SAREN caido, sin conexion— no es culpa de la persona: se muestra el
/// mensaje del fallo, y el boton sigue habilitado para reintentar.
class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) => switch (failure) {
    NotFoundFailure() => const InfoBanner.error(
      title: 'RIF no encontrado en el SAREN',
      message:
          'Verifica el número o consulta si sus datos están pendientes de '
          'sincronización.',
    ),
    ValidationFailure() => const InfoBanner.error(
      title: 'RIF no válido',
      message: 'Revisa la letra y los 9 dígitos del RIF.',
    ),
    _ => InfoBanner.error(
      title: 'No pudimos consultar el SAREN',
      message: failure.message,
    ),
  };
}
