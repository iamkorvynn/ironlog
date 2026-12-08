import 'package:flutter/material.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';

class VolumeChip extends StatelessWidget {
  final double volumeKg;
  final String unit;

  const VolumeChip({
    super.key,
    required this.volumeKg,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.accentGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.accentGold.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.fitness_center_rounded,
            size: 13,
            color: AppTheme.accentGold,
          ),
          const SizedBox(width: 5),
          Text(
            UnitConverter.formatVolume(volumeKg, unit),
            style: AppTheme.numeralStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.accentGold,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
