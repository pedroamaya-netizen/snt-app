import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Tema visual de la app.
///
/// El tema se arma a partir de [AppColors] y [AppTypography]: aca no hay ningun
/// color ni tamano de fuente literal. Los widgets de la app deberian leer del
/// tema (`Theme.of(context)`) y no de las constantes. La app es **solo clara**:
/// el widget raiz fija [ThemeMode.light] y se ve igual aunque el dispositivo
/// use modo oscuro.
abstract final class AppTheme {
  /// Tema claro. Es el que corresponde al diseno.
  static ThemeData get light => _base(
    ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      onPrimary: AppColors.textOnDark,
      secondary: AppColors.blue,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.neutral200,
      error: AppColors.error,
      // Material tine de azul las superficies elevadas (dialogos, hojas,
      // menus) con estos tonos. El diseno las quiere blancas.
      surfaceContainerLowest: AppColors.surfaceWhite,
      surfaceContainerLow: AppColors.surfaceWhite,
      surfaceContainer: AppColors.surfaceWhite,
      surfaceContainerHigh: AppColors.surfaceWhite,
      surfaceContainerHighest: AppColors.neutral100,
    ),
  );

  static ThemeData _base(ColorScheme colorScheme) {
    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: AppTypography.fontFamily,
      // Densidad estándar en todas las plataformas: con la adaptativa, Chrome
      // de escritorio (el mockup) achica los campos ~8 px y el selector de la
      // letra del RIF, de 44 fijos, queda más alto que el número.
      visualDensity: VisualDensity.standard,
      textTheme: AppTypography.textTheme.apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      iconTheme: const IconThemeData(color: AppColors.textSecondary),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      // El `Campo` del kit v3: 44 de alto, radio 12, borde de 1px, y al
      // enfocar el borde azul medio con un halo de 4px (`_HaloInputBorder`).
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surfaceWhite,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 13,
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        suffixIconConstraints: const BoxConstraints(minWidth: 40),
        border: _inputBorder(AppColors.border),
        enabledBorder: _inputBorder(AppColors.border),
        disabledBorder: _inputBorder(AppColors.border),
        focusedBorder: _inputBorder(
          AppColors.brand500,
          halo: AppColors.focusRing,
        ),
        errorBorder: _inputBorder(colorScheme.error, width: 1.5),
        focusedErrorBorder: _inputBorder(
          colorScheme.error,
          width: 1.5,
          halo: AppColors.errorRing,
        ),
        labelStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        hintStyle: AppTypography.fieldInput.copyWith(
          color: AppColors.neutral400,
        ),
        errorStyle: AppTypography.fieldMessage.copyWith(
          color: colorScheme.error,
        ),
        helperStyle: AppTypography.fieldMessage.copyWith(
          color: AppColors.textSecondary,
        ),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.neutral200,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceWhite,
        side: const BorderSide(color: AppColors.border),
        labelStyle: AppTypography.textTheme.labelMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        titleTextStyle: AppTypography.textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        contentTextStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: AppColors.neutral600,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.navy,
        linearTrackColor: AppColors.brand100,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static InputBorder _inputBorder(
    Color color, {
    double width = 1,
    Color? halo,
  }) {
    return _HaloInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
      halo: halo,
    );
  }
}

/// Borde de campo con el halo de 4px del kit v3 alrededor.
///
/// `OutlineInputBorder` no sabe dibujar un halo, y una sombra en un
/// contenedor externo envolveria tambien el mensaje de error, que el
/// `TextFormField` dibuja debajo. Pintarlo desde el propio borde lo deja
/// pegado al campo.
class _HaloInputBorder extends OutlineInputBorder {
  const _HaloInputBorder({
    super.borderRadius,
    super.borderSide,
    this.halo,
  });

  /// Color del halo; `null` no dibuja ninguno.
  final Color? halo;

  @override
  _HaloInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) {
    return _HaloInputBorder(
      borderSide: borderSide ?? this.borderSide,
      borderRadius: borderRadius ?? this.borderRadius,
      halo: halo,
    );
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (halo != null) {
      final outer = borderRadius.toRRect(rect).inflate(2);
      canvas.drawRRect(
        outer,
        Paint()
          ..color = halo!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }
}
