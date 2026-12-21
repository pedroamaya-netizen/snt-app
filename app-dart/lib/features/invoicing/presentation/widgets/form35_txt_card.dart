import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/presentation/withholding_providers.dart';

/// «TXT de retenciones (forma 35)»: descarga el archivo que arma el core con
/// los comprobantes que el agente emitio en el mes [period], por quincena o
/// del mes completo, y lo ofrece en la hoja de compartir sin tocarlo
/// (Windows-1252).
///
/// Solo se dibuja si la cuenta es agente de retencion
/// ([isWithholdingAgentProvider]).
class Form35TxtCard extends ConsumerStatefulWidget {
  /// Crea la tarjeta.
  const Form35TxtCard({required this.period, super.key});

  /// El mes del libro que se ve (`AAAAMM`).
  final String period;

  @override
  ConsumerState<Form35TxtCard> createState() => _Form35TxtCardState();
}

/// `0` es el mes completo; `1` y `2`, las quincenas.
const _wholeMonth = 0;

class _Form35TxtCardState extends ConsumerState<Form35TxtCard> {
  int _choice = _wholeMonth;
  bool _busy = false;
  String? _problem;

  Fortnight? get _fortnight => switch (_choice) {
    1 => Fortnight.first,
    2 => Fortnight.second,
    _ => null,
  };

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _download(BuildContext context) async {
    if (_busy) return;
    final origin = _originOf(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    final result = await ref
        .read(withholdingRepositoryProvider)
        .form35Txt(period: widget.period, fortnight: _fortnight);
    if (!mounted) return;
    String? problem;
    switch (result) {
      case Success(:final value):
        try {
          await ref
              .read(fileShareServiceProvider)
              .share(
                bytes: value.bytes,
                fileName: value.fileName,
                mimeType: 'text/plain',
                origin: origin,
              );
        } on Object catch (error, stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(exception: error, stack: stackTrace),
          );
          problem = 'No pudimos compartir el archivo. Intenta de nuevo.';
        }
      case Error(:final failure):
        problem = failure.message;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final agent = ref.watch(isWithholdingAgentProvider).value ?? false;
    if (!agent) return const SizedBox.shrink();
    return AppCard(
      key: const Key('form35_card'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          const Text(
            'TXT de retenciones (forma 35)',
            style: AppTypography.cardTitle,
          ),
          const Text(
            'Los comprobantes que emitiste como agente, listos para cargar '
            'en la declaración. Cada nota de crédito tiene que ir en el '
            'mismo archivo que su factura: si su factura es de otra quincena '
            'o de otro mes, el portal la rechaza.',
            style: AppTypography.cardDescription,
          ),
          SegmentedChoice<int>(
            options: const [
              (_wholeMonth, 'Mes'),
              (1, '1 al 15'),
              (2, '16 al fin'),
            ],
            selected: _choice,
            onSelected: (value) => setState(() => _choice = value),
            keyOf: (value) => 'form35_choice_$value',
          ),
          Builder(
            builder: (context) => AppButton.secondary(
              key: const Key('form35_download'),
              label: 'Descargar TXT',
              icon: LucideIcons.download,
              size: AppButtonSize.md,
              isLoading: _busy,
              onPressed: _busy ? null : () => unawaited(_download(context)),
            ),
          ),
          if (_problem case final problem?)
            InfoBanner.error(
              key: const Key('form35_error'),
              message: problem,
            ),
        ],
      ),
    );
  }
}
