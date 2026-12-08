import 'package:flutter/material.dart';
import 'package:ironlog/models/exercise.dart';
import 'package:ironlog/models/personal_record.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final PersonalRecord? best1RmPr;
  final String unit;
  final VoidCallback onTap;

  const ExerciseCard({
    super.key,
    required this.exercise,
    this.best1RmPr,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPr = best1RmPr != null;
    final secondary = AppTheme.secondaryTextColor(context);
    final borderColor = hasPr
        ? AppTheme.accentGold.withValues(alpha: 0.45)
        : AppTheme.borderColor(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hasPr
                      ? AppTheme.accentGold.withValues(alpha: 0.15)
                      : AppTheme.elevatedSurfaceColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasPr
                      ? Icons.emoji_events_rounded
                      : Icons.fitness_center_rounded,
                  color: hasPr ? AppTheme.accentGold : secondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            exercise.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasPr) ...[
                          const SizedBox(width: 6),
                          const PrBadge(label: 'PR', isGold: true, fontSize: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          exercise.muscleGroup,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: secondary,
                          ),
                        ),
                        if (exercise.isCustom) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentGold.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Custom',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.accentGold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (hasPr)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      UnitConverter.formatWeight(best1RmPr!.value, unit),
                      style: AppTheme.numeralStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.accentGold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Best 1RM',
                      style: TextStyle(fontSize: 11, color: secondary),
                    ),
                  ],
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: secondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
