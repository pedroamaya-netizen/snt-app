import 'package:flutter/widgets.dart';

/// Marca de negrita: `**Nombre**`, como `MARCA_NEGRITA` de `kit.tsx`.
///
/// No va pegada a otro asterisco ni lleva un espacio por dentro, asi que no
/// toca un dato enmascarado como `V-33***333` o `m***a@correo.com`.
final _boldMarker = RegExp(r'(?<!\*)\*\*([^*\s](?:[^*]*[^*\s])?)\*\*(?!\*)');

/// Grosor de lo marcado: el `font-semibold` del kit.
const _strong = TextStyle(fontWeight: FontWeight.w600);

/// Si [text] lleva alguna negrita marcada con `**`.
bool hasBoldMarkup(String text) => _boldMarker.hasMatch(text);

/// [text] sin las marcas `**`, para buscar o comparar (`sinMarcas` del kit).
///
/// Solo quita las marcas validas: un dato enmascarado queda como esta.
String stripBoldMarkup(String text) =>
    text.replaceAllMapped(_boldMarker, (match) => match[1]!);

/// Los tramos de [text]: lo marcado con `**` con [strongStyle] y lo demas
/// sin estilo propio (hereda el del [TextSpan] que los contenga).
///
/// [strongStyle] por omision solo sube el grosor a semibold.
List<TextSpan> boldMarkupSpans(String text, {TextStyle? strongStyle}) {
  final spans = <TextSpan>[];
  var start = 0;
  for (final match in _boldMarker.allMatches(text)) {
    if (match.start > start) {
      spans.add(TextSpan(text: text.substring(start, match.start)));
    }
    spans.add(TextSpan(text: match[1], style: strongStyle ?? _strong));
    start = match.end;
  }
  if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
  return spans;
}

/// Texto que pinta en negrita lo que va entre `**`.
///
/// Es el `u()` del kit del diseno del 21/11. DECISIONES, punto 10: "Nombres
/// de botones y opciones en negrita, nunca entre comillas". En el codigo el
/// texto se escribe `'Presiona **Recuperar mis datos**.'` y esta pieza quita
/// las marcas. Sin marcas se comporta como un [Text] comun.
///
/// La usan los mensajes de `InfoBanner`, `OutcomeView` y `EmptyStateView`,
/// asi que un mensaje con `**` sale bien en cualquiera de ellos.
class MarkupText extends StatelessWidget {
  /// Crea el texto.
  const MarkupText(
    this.text, {
    super.key,
    this.style,
    this.strongStyle,
    this.textAlign,
  });

  /// El texto, con las negritas entre `**`.
  final String text;

  /// Estilo de todo el texto.
  final TextStyle? style;

  /// Estilo de lo marcado. Por omision, el de [style] en semibold.
  final TextStyle? strongStyle;

  /// Alineacion.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    if (!hasBoldMarkup(text)) {
      return Text(text, style: style, textAlign: textAlign);
    }
    return Text.rich(
      TextSpan(children: boldMarkupSpans(text, strongStyle: strongStyle)),
      style: style,
      textAlign: textAlign,
    );
  }
}
