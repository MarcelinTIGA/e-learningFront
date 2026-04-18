import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';

/// Badge prix d'une formation (vert pour gratuit, or pour payant).
class FormationPriceBadge extends StatelessWidget {
  final num prix;
  final double fontSize;

  const FormationPriceBadge({
    super.key,
    required this.prix,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final isFree = prix == 0;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: isFree
            ? AppColors.success.withValues(alpha: 0.1)
            : AppColors.accent.withValues(alpha: 0.1),
        borderRadius: AppRadius.button,
      ),
      child: Text(
        Formatters.price(prix),
        style: TextStyle(
          color: isFree ? AppColors.success : AppColors.accent,
          fontWeight: FontWeight.bold,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
