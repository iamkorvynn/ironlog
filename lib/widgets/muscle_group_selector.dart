import 'package:flutter/material.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/constants.dart';

class MuscleGroupSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const MuscleGroupSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppTheme.cardColor(context);
    final border = AppTheme.borderColor(context);
    final secondary = AppTheme.secondaryTextColor(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: AppConstants.muscleGroups.map((group) {
          final isSelected = group == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSelected(group),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.accentGold : surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppTheme.accentGold : border,
                  ),
                ),
                child: Text(
                  group,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppTheme.onGold : secondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
