import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/file_picker_service.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/catalog_import_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog.dart';
import 'package:seniat/features/invoicing/domain/entities/catalog_import.dart';
import 'package:seniat/features/invoicing/presentation/catalog_notifier.dart';

/// Importar mi catalogo desde un archivo CSV (en Excel: Archivo › Guardar
/// como › CSV).
///
/// Tres pasos, como en la web: bajar la plantilla, elegir el archivo y revisar
/// antes de importar. Cada fila se valida aqui (nombre, IVA, largo del codigo)
/// y las que tienen observaciones se omiten o se corrigen en el archivo; las
/// que ya estan en el catalogo piden decidir si se actualizan o se agregan
/// repetidas. El core vuelve a validar todo y, si rechaza alguna fila, no
/// importa nada.
///
/// Al terminar vuelve con `true` si se importo algo.
class CatalogImportScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CatalogImportScreen({super.key});

  @override
  ConsumerState<CatalogImportScreen> createState() =>
      _CatalogImportScreenState();
}

class _CatalogImportScreenState extends ConsumerState<CatalogImportScreen> {
  String? _fileName;
  List<CatalogImportRow> _rows = const [];
  CatalogImportMode _mode = CatalogImportMode.update;
  String? _fileError;
  String? _importError;
  List<CatalogImportProblem> _rejected = const [];
  bool _busy = false;

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _shareTemplate(BuildContext context) async {
    final origin = _originOf(context);
    try {
      await ref
          .read(fileShareServiceProvider)
          .share(
            bytes: utf8.encode(catalogImportTemplate()),
            fileName: 'plantilla-catalogo.csv',
            mimeType: 'text/csv',
            origin: origin,
          );
    } on Object {
      if (!mounted) return;
      setState(
        () => _fileError =
            'No pudimos compartir la plantilla. Inténtalo de '
            'nuevo.',
      );
    }
  }

  Future<void> _pick() async {
    final PickedFile? file;
    try {
      file = await ref
          .read(filePickerServiceProvider)
          .pickFile(
            extensions: const ['csv'],
          );
    } on Object {
      if (!mounted) return;
      setState(() => _fileError = 'No pudimos abrir el selector de archivos.');
      return;
    }
    if (file == null || !mounted) return;
    final text = utf8.decode(file.bytes, allowMalformed: true);
    final rows = parseCatalogCsv(text);
    setState(() {
      if (rows == null || rows.isEmpty) {
        _fileError =
            'El archivo está vacío o le faltan las columnas de la plantilla.';
        return;
      }
      _fileError = null;
      _importError = null;
      _rejected = const [];
      _fileName = file!.name;
      _rows = rows;
    });
  }

  void _toggle(CatalogImportRow row) => setState(
    () => _rows = [
      for (final r in _rows)
        if (r.row == row.row) r.copyWith(omitted: !r.omitted) else r,
    ],
  );

  Future<void> _import(List<CatalogImportRow> rows) async {
    setState(() {
      _busy = true;
      _importError = null;
      _rejected = const [];
    });
    final result = await ref
        .read(catalogProvider.notifier)
        .importProducts(rows, _mode);
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        showAppToast(
          context,
          'Importaste ${_products(value.total)}',
          text: value.updated > 0
              ? '${value.created} nuevos y ${value.updated} actualizados.'
              : null,
        );
        Navigator.of(context).pop(true);
      case Error(:final failure):
        setState(() {
          _busy = false;
          _importError = failure.message;
          _rejected = switch (failure.cause) {
            CatalogImportRejected(:final problems) => problems,
            _ => const [],
          };
        });
    }
  }

  static String _products(int count) =>
      count == 1 ? '1 producto' : '$count productos';

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider).value ?? Catalog.empty;
    final included = [
      for (final row in _rows)
        if (!row.omitted) row,
    ];
    final invalid = [
      for (final row in included)
        if (catalogImportProblems(row).isNotEmpty) row,
    ];
    final valid = [
      for (final row in included)
        if (catalogImportProblems(row).isEmpty) row,
    ];
    final duplicates = catalogImportDuplicates(catalog, valid);
    final tooMany = valid.length > catalogImportMaxRows;
    final canImport = !_busy && invalid.isEmpty && valid.isNotEmpty && !tooMany;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Mi catálogo',
            title: 'Importar desde Excel',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              bottom: _rows.isEmpty,
              child: ListView(
                key: const Key('catalog_import_list'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xl,
                ),
                children: [
                  const Text(
                    'Importar desde Excel',
                    style: AppTypography.taskTitle,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  const Text(
                    'La plantilla trae las columnas nombre, seccion, iva y '
                    'codigo. En iva escribe 16, 8, 31 o E (exento). La llenas '
                    'en Excel y la guardas como CSV.',
                    style: AppTypography.tabSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Builder(
                    builder: (context) => AppButton.secondary(
                      key: const Key('catalog_import_template'),
                      label: 'Descargar plantilla',
                      icon: LucideIcons.fileText,
                      onPressed: () => unawaited(_shareTemplate(context)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.primary(
                    key: const Key('catalog_import_pick'),
                    label: _rows.isEmpty
                        ? 'Elegir mi archivo CSV'
                        : 'Elegir otro archivo',
                    icon: LucideIcons.upload,
                    onPressed: _busy ? null : () => unawaited(_pick()),
                  ),
                  if (_fileError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    InfoBanner.error(
                      key: const Key('catalog_import_file_error'),
                      message: _fileError,
                    ),
                  ],
                  if (_rows.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      '$_fileName · ${_rows.length} '
                      '${_rows.length == 1 ? 'fila' : 'filas'}',
                      key: const Key('catalog_import_summary'),
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    const Text(
                      'Las secciones nuevas se crean solas.',
                      style: AppTypography.dataLabel,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final row in _rows) ...[
                      _RowCard(row: row, onToggle: () => _toggle(row)),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (invalid.isNotEmpty)
                      const InfoBanner.warning(
                        key: Key('catalog_import_invalid'),
                        message:
                            'Omite las filas con observaciones, o '
                            'corrígelas en tu archivo y elígelo de nuevo.',
                      ),
                    if (duplicates.isNotEmpty && invalid.isEmpty) ...[
                      Text(
                        '${duplicates.length} '
                        '${duplicates.length == 1 ? 'ya está' : 'ya están'} '
                        'en tu catálogo (mismo nombre y sección)',
                        key: const Key('catalog_import_duplicates'),
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _ModeOption(
                        keyName: 'update',
                        label: 'Actualizar los existentes',
                        detail:
                            'Se cambian el IVA y el código por los del '
                            'archivo.',
                        selected: _mode == CatalogImportMode.update,
                        onTap: () =>
                            setState(() => _mode = CatalogImportMode.update),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _ModeOption(
                        keyName: 'add',
                        label: 'Agregar como nuevos',
                        detail: 'Quedan repetidos en la misma sección.',
                        selected: _mode == CatalogImportMode.add,
                        onTap: () =>
                            setState(() => _mode = CatalogImportMode.add),
                      ),
                    ],
                    if (tooMany)
                      const InfoBanner.warning(
                        key: Key('catalog_import_too_many'),
                        message:
                            'Importa hasta 2.000 filas por archivo: '
                            'divide el tuyo en partes.',
                      ),
                    if (_importError != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      InfoBanner.error(
                        key: const Key('catalog_import_error'),
                        message: _importError,
                        child: _rejected.isEmpty
                            ? null
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final p in _rejected)
                                    Text(
                                      'Fila ${p.row}: ${p.message}',
                                      style: AppTypography.dataLabel,
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (_rows.isNotEmpty)
            BottomActionBar(
              children: [
                AppButton.primary(
                  key: const Key('catalog_import_confirm'),
                  label: 'Importar ${_products(valid.length)}',
                  icon: LucideIcons.check,
                  isLoading: _busy,
                  onPressed: canImport ? () => unawaited(_import(valid)) : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.row, required this.onToggle});

  final CatalogImportRow row;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final problems = catalogImportProblems(row);
    final vat = importVatOf(row.vat);
    final detail = [
      if (row.section.trim().isNotEmpty) row.section.trim(),
      if (vat != null) 'IVA ${vat.label}',
      if (row.code.trim().isNotEmpty) row.code.trim(),
    ].join(' · ');
    return Opacity(
      opacity: row.omitted ? 0.5 : 1,
      child: AppCard(
        key: Key('catalog_import_row_${row.row}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xxs,
          children: [
            Text(
              'Fila ${row.row}',
              style: AppTypography.dataLabel,
            ),
            Text(
              row.name.trim().isEmpty ? '(sin nombre)' : row.name.trim(),
              style: AppTypography.cardTitle,
            ),
            if (detail.isNotEmpty) Text(detail, style: AppTypography.dataLabel),
            if (problems.isNotEmpty && !row.omitted)
              Text(
                problems.join(' · '),
                key: Key('catalog_import_problem_${row.row}'),
                style: AppTypography.dataLabel.copyWith(color: AppColors.error),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton.ghost(
                key: Key('catalog_import_toggle_${row.row}'),
                label: row.omitted ? 'Incluir' : 'Omitir',
                size: AppButtonSize.sm,
                onPressed: onToggle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.keyName,
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String keyName;
  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: AppCard(
      key: Key('catalog_import_mode_$keyName'),
      onTap: onTap,
      showBorder: true,
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          AppIcon(
            selected ? LucideIcons.check : LucideIcons.circle,
            size: 20,
            color: selected ? AppColors.brand700 : AppColors.neutral500,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.cardTitle),
                Text(detail, style: AppTypography.dataLabel),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
