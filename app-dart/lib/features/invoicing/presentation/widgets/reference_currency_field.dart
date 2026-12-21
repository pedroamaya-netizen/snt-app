import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';

/// «Moneda de referencia» (11/12): en que moneda se muestra el equivalente
/// del total. Es el `ReferenceCurrencyField` de la web en su forma compacta.
///
/// Va dentro del resumen, debajo del equivalente y de la tasa
/// (`DocumentSummaryCard.referenceControl`, 14/12): por eso no repite la
/// tasa. Solo cambia el equivalente: el documento sigue en bolivares y el
/// IGTF y el pago mixto en dolares.
///
/// Con una sola moneda con tasa se muestra igual, deshabilitado, para que se
/// sepa que existe. Sin ninguna no se muestra (salvo el aviso de
/// [fallbackNotice]).
class ReferenceCurrencyField extends StatelessWidget {
  /// Crea el selector.
  const ReferenceCurrencyField({
    required this.currency,
    required this.options,
    required this.onChanged,
    this.fallbackNotice,
    super.key,
  });

  /// La moneda con que queda el documento (ya resuelta: si la elegida no
  /// esta, USD).
  final String currency;

  /// Las monedas con tasa vigente.
  final List<ExchangeRate> options;

  /// Se llama con el codigo de la moneda elegida.
  final ValueChanged<String> onChanged;

  /// El aviso de que la moneda elegida dejo de tener tasa y se volvio a USD.
  final String? fallbackNotice;

  /// Si hay algo que elegir: mas de una moneda con tasa. Con una sola, el
  /// selector sale deshabilitado.
  static bool hasChoice(List<ExchangeRate> options) => options.length > 1;

  /// Si el campo pinta algo: el selector (alguna moneda con tasa) o el
  /// aviso. Si no, la pantalla no lo incluye (un hueco vacio sumaria su
  /// espaciado).
  static bool shows(List<ExchangeRate> options, String? fallbackNotice) =>
      options.isNotEmpty || fallbackNotice != null;

  @override
  Widget build(BuildContext context) {
    final notice = fallbackNotice;
    final warning = notice == null
        ? null
        : InfoBanner.warning(
            key: const Key('reference_currency_fallback'),
            message: notice,
          );
    if (options.isEmpty) return warning ?? const SizedBox.shrink();
    final selected = referenceRateOf(currency, options);
    CatalogOption option(ExchangeRate rate) => CatalogOption(
      code: rate.currency,
      label: referenceOptionLabel(rate.currency, options),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        CatalogSelectField(
          fieldKey: 'reference_currency',
          label: 'Moneda de referencia',
          placeholder: 'Elige la moneda',
          options: [for (final rate in options) option(rate)],
          value: selected == null ? null : option(selected),
          onChanged: hasChoice(options) ? (o) => onChanged(o.code) : null,
          onRetry: () {},
        ),
        ?warning,
      ],
    );
  }
}
