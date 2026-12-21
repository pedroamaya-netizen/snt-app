import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// Avatar de la cuenta: las iniciales. El backend no guarda fotos.
class ProfileAvatar extends StatelessWidget {
  /// Crea el avatar.
  const ProfileAvatar({required this.initials, super.key, this.size = 56});

  /// Lo que se ve.
  final String initials;

  /// Lado del avatar.
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.brand900, AppColors.brand700],
            ),
          ),
          child: Center(
            child: Text(
              initials,
              style: AppTypography.optionTitle.copyWith(
                color: AppColors.textOnDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
