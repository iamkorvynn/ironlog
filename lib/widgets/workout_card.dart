import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ironlog/models/workout.dart';
import 'package:ironlog/utils/app_theme.dart';
import 'package:ironlog/utils/unit_converter.dart';
import 'package:ironlog/widgets/pr_badge.dart';

class WorkoutCard extends StatelessWidget {
  final Workout workout;
  final String unit;
  final VoidCallback onTap;
  final bool hasPr;

  const WorkoutCard({
    super.key,
    required this.workout,
    required this.unit,
    required this.onTap,
    this.hasPr = false,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTheme.secondaryTextColor(context);
    final weekday = DateFormat('EEE').format(workout.startTime).toUpperCase();
    final dayNum = DateFormat('d').format(workout.startTime);
    final exerciseCount = workout.exercises.length;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              // Gold date marker badge
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppTheme.accentGold,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      weekday,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.onGold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      dayNum,
                      style: AppTheme.numeralStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.onGold,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // Workout info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            workout.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasPr) ...[
                          const SizedBox(width: 8),
                          const PrBadge(label: 'PR', isGold: false, fontSize: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          UnitConverter.formatDuration(
                            workout.durationSeconds,
                            verbal: true,
                          ),
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        Text('·', style: TextStyle(color: secondary)),
                        Text(
                          UnitConverter.formatVolume(
                              workout.totalVolumeKg, unit),
                          style: AppTheme.numeralStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                        Text('·', style: TextStyle(color: secondary)),
                        Text(
                          '${workout.totalSets} sets',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        if (exerciseCount > 0) ...[
                          Text('·', style: TextStyle(color: secondary)),
                          Text(
                            '$exerciseCount ${exerciseCount == 1 ? 'exercise' : 'exercises'}',
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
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
