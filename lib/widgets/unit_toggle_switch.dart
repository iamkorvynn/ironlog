import 'package:flutter/material.dart';
import 'package:ironlog/utils/app_theme.dart';

class UnitToggleSwitch extends StatelessWidget {
  final String currentUnit;
  final ValueChanged<String> onChanged;

  const UnitToggleSwitch({
    super.key,
    required this.currentUnit,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isKg = currentUnit.toLowerCase() == 'kg';
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C0E12) : AppTheme.lightSurfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentButton(
            label: 'KG',
            isSelected: isKg,
            onTap: () => onChanged('kg'),
          ),
          _SegmentButton(
            label: 'LBS',
            isSelected: !isKg,
            onTap: () => onChanged('lbs'),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentGold : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'sans-serif-condensed',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: isSelected
                ? AppTheme.onGold
                : AppTheme.secondaryTextColor(context),
          ),
        ),
      ),
    );
  }
}
