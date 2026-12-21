import 'package:flutter/material.dart';
import 'package:seniat/core/format/person_initials.dart';
import 'package:seniat/core/format/search_text.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

final _skippedWords = RegExp(
  r'^(y|e|de|del|la|las|el|los|c\.?a\.?|s\.?a\.?|s\.?c\.?|r\.?l\.?|&)$',
  caseSensitive: false,
);

/// Iniciales de una empresa como `inicialesEmpresa` del kit: las dos
/// primeras palabras del nombre, sin «C.A.», «de», «y»… ni lo que va
/// despues de la coma.
String companyInitials(String name) {
  final words = name
      .replaceAll(RegExp(',.*'), '')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty && !_skippedWords.hasMatch(word))
      .take(2);
  return words.map((word) => foldForSearch(word[0]).toUpperCase()).join();
}

/// Fila de una empresa o del perfil personal: la `FilaEmpresa` del kit v3
/// (simplificada el 21/11).
///
/// - Avatar de 36 con las iniciales: gris, y azul de marca solo el perfil en
///   uso.
/// - El nombre en hasta dos lineas y, debajo, solo el rol («En uso,
///   accionista» si es el perfil en uso).
/// - El RIF solo cuando lo buscado coincide con el RIF y no con el nombre.
/// - Lo buscado, en negrita. Sin chevron.
///
/// Sin la estrella de favoritas ni el numero de pendientes: las favoritas
/// quedaron fuera por ahora (Ezequiel, 2026-11-22) y los pendientes por
/// empresa no los da backend (EMP-11).
class CompanyRow extends StatelessWidget {
  /// Crea la fila.
  const CompanyRow({
    required this.name,
    required this.rif,
    required this.detail,
    required this.onTap,
    super.key,
    this.inUse = false,
    this.isPerson = false,
    this.query = '',
  });

  /// Razon social o nombre de la persona.
  final String name;

  /// RIF, formateado. Solo se ve al buscarlo.
  final String rif;

  /// El rol («Accionista») o «Perfil personal».
  final String detail;

  /// `true` si es el perfil en uso.
  final bool inUse;

  /// `true` si es el perfil personal (iniciales de persona).
  final bool isPerson;

  /// Lo que se busca, para resaltarlo.
  final String query;

  /// Lo que hace al tocarla.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final byName = findInText(name, query);
    final byRif = byName == null
        ? findInText(rif, query, ignoreDashes: true)
        : null;
    final role = detail.trim();

    // Material propio: el toque se pinta encima del blanco de la tarjeta, no
    // debajo, y la fila funciona en cualquier pantalla.
    return Semantics(
      selected: inUse,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompanyAvatar(
                    initials: isPerson
                        ? personInitials(name)
                        : companyInitials(name),
                    inUse: inUse,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Highlighted(
                          text: name,
                          range: byName,
                          style: AppTypography.optionTitle,
                          maxLines: 2,
                        ),
                        if (role.isNotEmpty || inUse) ...[
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: [
                                if (inUse)
                                  const TextSpan(
                                    text: 'En uso, ',
                                    style: TextStyle(
                                      color: AppColors.brand700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                TextSpan(
                                  text: inUse
                                      ? role.toLowerCase()
                                      : _capitalized(role),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardDescription,
                          ),
                        ],
                        if (byRif != null) ...[
                          const SizedBox(height: 2),
                          _Highlighted(
                            text: rif,
                            range: byRif,
                            style: AppTypography.cardDescription,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _capitalized(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
}

/// Avatar con iniciales de una empresa o persona (`AvatarEmpresa` del
/// kit): gris, y azul de marca solo el perfil en uso. 36 en las filas, 44 en
/// la tarjeta de Perfil y 52 en la ficha.
class CompanyAvatar extends StatelessWidget {
  /// Crea el avatar.
  const CompanyAvatar({
    required this.initials,
    super.key,
    this.inUse = false,
    this.size = 36,
  });

  /// Iniciales: [companyInitials] o [personInitials].
  final String initials;

  /// `true` si es el perfil en uso.
  final bool inUse;

  /// Lado, en puntos.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: inUse ? AppColors.brand900 : AppColors.neutral100,
        borderRadius: BorderRadius.circular(
          size > 40 ? AppRadius.lg : AppRadius.md,
        ),
      ),
      child: Text(
        initials,
        textScaler: TextScaler.noScaling,
        style: AppTypography.avatarInitials.copyWith(
          color: inUse ? AppColors.textOnDark : AppColors.neutral600,
        ),
      ),
    ),
  );
}

/// [text] con [range] en negrita (`Resaltado` del kit).
class _Highlighted extends StatelessWidget {
  const _Highlighted({
    required this.text,
    required this.range,
    required this.style,
    this.maxLines,
  });

  final String text;
  final ({int start, int end})? range;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final range = this.range;
    final overflow = maxLines == null ? null : TextOverflow.ellipsis;
    if (range == null) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, range.start)),
          TextSpan(
            text: text.substring(range.start, range.end),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          TextSpan(text: text.substring(range.end)),
        ],
      ),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Tarjeta blanca de un grupo de filas de empresa (`GrupoEmpresas` del kit):
/// sin borde, con la sombra minima y separadores sangrados desde el texto.
class CompanyGroupCard extends StatelessWidget {
  /// Crea la tarjeta.
  const CompanyGroupCard({required this.rows, super.key});

  /// Las filas, en orden.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: companyGroupDecoration,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const CompanyRowDivider(),
            row,
          ],
        ],
      ),
    ),
  );
}

/// Fondo de [CompanyGroupCard], para pintarlo tambien detras de una lista
/// que se construye a demanda.
const companyGroupDecoration = BoxDecoration(
  color: AppColors.surfaceWhite,
  borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl)),
  boxShadow: AppColors.softShadow,
);

/// Separador entre filas de empresa, sangrado desde el texto (64).
class CompanyRowDivider extends StatelessWidget {
  /// Crea el separador.
  const CompanyRowDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(left: 64),
    child: Divider(height: 1, thickness: 1, color: AppColors.neutral100),
  );
}

/// Titulo de un grupo de empresas, fuera de su tarjeta («Mis empresas»,
/// «Todas», «Resultados (3)»): 13, semibold, gris.
class CompanyGroupTitle extends StatelessWidget {
  /// Crea el titulo.
  const CompanyGroupTitle(this.text, {super.key});

  /// El titulo.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.xxs, bottom: AppSpacing.xs),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.cardDescription.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
